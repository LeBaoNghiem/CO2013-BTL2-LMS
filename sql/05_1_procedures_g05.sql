-- =====================================================================
-- 05_1 - Mục 2.1 (Nghiêm): thêm / sửa / xóa trên bảng COURSE
--   sp_Insert_Course, sp_Update_Course, sp_Delete_Course
--   + 2 thủ tục dùng chung: sp_Validate_Course_Fields, sp_Lock_Course
-- Mã lỗi đánh theo luật bị vi phạm (cùng lỗi = cùng mã, dù thủ tục nào gọi):
--   51xxx mã khóa học khi thêm, 52xxx sửa, 53xxx xóa, 54xxx kiểm tra dùng chung.
-- THROW coi ký tự phần trăm là ký tự định dạng: thông báo có '%' bị trả về RỖNG. Vì vậy thông báo nào
-- chèn chuỗi (mã, tên, trạng thái, do người dùng nhập hay đọc từ bảng) cũng REPLACE '%' -> '%%'.
-- Tham số chuỗi khai báo rộng hơn cột (mã VARCHAR(100)): SQL Server tự cắt giá trị dài hơn kiểu tham số
-- mà không báo lỗi, mã 23 ký tự bị cắt còn 20 có thể trúng một khóa học khác.
-- =====================================================================
USE BTL2_LMS;
GO

-- Kiểm tra các trường chung của Insert/Update. Là thủ tục chứ không phải hàm vì hàm không được THROW.
-- Người gọi phải TRIM các chuỗi trước khi truyền vào.
CREATE OR ALTER PROCEDURE dbo.sp_Validate_Course_Fields
    @Course_Name     NVARCHAR(400),
    @Description     NVARCHAR(MAX),
    @Passing_Score   DECIMAL(10, 4),
    @Organization_ID VARCHAR(100),
    @Lecturer_ID     VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Msg NVARCHAR(400);

    IF @Course_Name IS NULL OR @Course_Name = N''
    BEGIN
        SET @Msg = N'Tên khóa học không được để trống.';
        THROW 54001, @Msg, 1;
    END;

    IF LEN(@Course_Name) > 200
    BEGIN
        SET @Msg = CONCAT(N'Tên khóa học dài ', LEN(@Course_Name), N' ký tự, tối đa 200 ký tự.');
        THROW 54002, @Msg, 1;
    END;

    IF @Description IS NULL OR @Description = N''
    BEGIN
        SET @Msg = N'Mô tả khóa học không được để trống.';
        THROW 54003, @Msg, 1;
    END;

    IF @Passing_Score IS NULL OR @Passing_Score < 0 OR @Passing_Score > 1
    BEGIN
        SET @Msg = CONCAT(N'Điểm đạt ', ISNULL(CAST(@Passing_Score AS NVARCHAR(20)), N'(trống)'),
                          N' không hợp lệ, phải nằm trong đoạn [0, 1] (ví dụ 0.65 nghĩa là đạt 65 phần trăm).');
        THROW 54004, @Msg, 1;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.ORGANIZATION WHERE Organization_ID = @Organization_ID)
    BEGIN
        SET @Msg = REPLACE(CONCAT(N'Tổ chức ', ISNULL(N'''' + @Organization_ID + N'''', N'(trống)'), N' không tồn tại.'),
                           N'%', N'%%');
        THROW 54005, @Msg, 1;
    END;

    -- Phân biệt "không có người dùng này" với "có nhưng không phải giảng viên"
    IF NOT EXISTS (SELECT 1 FROM dbo.LECTURER WHERE User_ID = @Lecturer_ID)
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.[USER] WHERE User_ID = @Lecturer_ID)
            SET @Msg = CONCAT(N'Người dùng ''', @Lecturer_ID, N''' không phải giảng viên nên không thể phụ trách khóa học.');
        ELSE
            SET @Msg = CONCAT(N'Giảng viên ', ISNULL(N'''' + @Lecturer_ID + N'''', N'(trống)'), N' không tồn tại.');
        SET @Msg = REPLACE(@Msg, N'%', N'%%');
        THROW 54006, @Msg, 1;
    END;
END;
GO

-- Khóa học phải tồn tại; trả trạng thái hiện tại qua tham số OUTPUT.
-- Phải gọi BÊN TRONG giao dịch: UPDLOCK, HOLDLOCK giữ dòng tới khi giao dịch kết thúc,
-- để không ai sửa hay xóa chen vào giữa lúc kiểm tra và lúc UPDATE/DELETE.
CREATE OR ALTER PROCEDURE dbo.sp_Lock_Course
    @Course_ID VARCHAR(100),
    @Status    NVARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Msg NVARCHAR(400);
    SET @Status = NULL;

    SELECT @Status = Publication_Status
    FROM dbo.COURSE WITH (UPDLOCK, HOLDLOCK)
    WHERE Course_ID = @Course_ID;

    -- Publication_Status là NOT NULL, nên còn NULL nghĩa là không tìm thấy dòng
    IF @Status IS NULL
    BEGIN
        SET @Msg = REPLACE(CONCAT(N'Khóa học ', ISNULL(N'''' + @Course_ID + N'''', N'(trống)'), N' không tồn tại.'),
                           N'%', N'%%');
        THROW 54007, @Msg, 1;
    END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Insert_Course
    @Course_ID       VARCHAR(100),
    @Course_Name     NVARCHAR(400),
    @Description     NVARCHAR(MAX),
    @Passing_Score   DECIMAL(10, 4),
    @Organization_ID VARCHAR(100),
    @Lecturer_ID     VARCHAR(100),
    @Creation_Date   DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Msg NVARCHAR(400);

    -- LEN() không đếm dấu cách cuối: không TRIM thì tên 200 ký tự + dấu cách lọt kiểm tra rồi lỗi 2628.
    -- Course_ID không TRIM: mã có dấu cách bị từ chối hẳn (51002).
    SET @Course_Name     = TRIM(@Course_Name);
    SET @Description     = TRIM(@Description);
    SET @Organization_ID = TRIM(@Organization_ID);
    SET @Lecturer_ID     = TRIM(@Lecturer_ID);

    -- Chặn NULL trước khi kiểm tra trùng: "Course_ID = NULL" không bao giờ đúng
    IF @Course_ID IS NULL OR TRIM(@Course_ID) = ''
    BEGIN
        SET @Msg = N'Mã khóa học không được để trống.';
        THROW 51001, @Msg, 1;
    END;

    -- Chỉ nhận chữ cái không dấu, chữ số, '_' và '-' (chặn cả dấu cách, tab, '%').
    -- Collation nhị phân để [A-Z] chỉ là 26 chữ cái Latin: với collation tiếng Việt, [A-Z] khớp cả chữ có dấu.
    -- Chữ có dấu không có trong bảng mã của cột VARCHAR bị đổi thành '?' khi truyền vào, nên cũng bị chặn ở đây.
    IF @Course_ID COLLATE Latin1_General_BIN LIKE '%[^A-Za-z0-9_-]%'
    BEGIN
        SET @Msg = REPLACE(CONCAT(N'Mã khóa học ''', @Course_ID, N''' chỉ được gồm chữ cái không dấu, chữ số, ',
                                  N'dấu gạch dưới hoặc gạch ngang, không có dấu cách.'), N'%', N'%%');
        THROW 51002, @Msg, 1;
    END;

    IF LEN(@Course_ID) > 20
    BEGIN
        SET @Msg = CONCAT(N'Mã khóa học dài ', LEN(@Course_ID), N' ký tự, tối đa 20 ký tự.');
        THROW 51003, @Msg, 1;
    END;

    IF EXISTS (SELECT 1 FROM dbo.COURSE WHERE Course_ID = @Course_ID)
    BEGIN
        SET @Msg = REPLACE(CONCAT(N'Mã khóa học ''', @Course_ID, N''' đã tồn tại. Hãy chọn mã khác.'), N'%', N'%%');
        THROW 51004, @Msg, 1;
    END;

    EXEC dbo.sp_Validate_Course_Fields @Course_Name, @Description, @Passing_Score, @Organization_ID, @Lecturer_ID;

    -- Khóa học mới luôn là Draft
    INSERT INTO dbo.COURSE
        (Course_ID, Course_Name, [Description], Publication_Status,
         Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES
        (@Course_ID, @Course_Name, @Description, N'Draft',
         COALESCE(@Creation_Date, CAST(GETDATE() AS DATE)), @Passing_Score, @Organization_ID, @Lecturer_ID);
END;
GO

-- Sửa mọi trường trừ Course_ID (khóa chính) và Creation_Date.
-- Điều kiện xuất bản (55003), hạ Draft khi đã có học viên, đổi giảng viên sau khi chấm
-- và ràng buộc điều phối viên do trigger trg_COURSE_Update kiểm tra ngay trong câu UPDATE dưới đây; thủ tục không lặp lại.
-- Muốn báo trước cho người dùng thì giao diện gọi ufn_Course_Publish_Violations (Checklist Xuất bản).
CREATE OR ALTER PROCEDURE dbo.sp_Update_Course
    @Course_ID          VARCHAR(100),
    @Course_Name        NVARCHAR(400),
    @Description        NVARCHAR(MAX),
    @Publication_Status NVARCHAR(100),
    @Passing_Score      DECIMAL(10, 4),
    @Organization_ID    VARCHAR(100),
    @Lecturer_ID        VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Msg        NVARCHAR(2000);
    DECLARE @Old_Status NVARCHAR(20);
    -- Người gọi đã mở giao dịch (ví dụ test) thì chỉ đặt điểm lưu, không ROLLBACK giao dịch của họ
    DECLARE @OwnTran BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;

    SET @Course_Name        = TRIM(@Course_Name);
    SET @Description        = TRIM(@Description);
    SET @Publication_Status = TRIM(@Publication_Status);
    SET @Organization_ID    = TRIM(@Organization_ID);
    SET @Lecturer_ID        = TRIM(@Lecturer_ID);

    BEGIN TRY
        IF @OwnTran = 1 BEGIN TRAN; ELSE SAVE TRAN sp_Update_Course;

        EXEC dbo.sp_Lock_Course @Course_ID, @Old_Status OUTPUT;

        IF @Publication_Status IS NULL OR @Publication_Status NOT IN (N'Draft', N'Published')
        BEGIN
            SET @Msg = REPLACE(CONCAT(N'Trạng thái ', ISNULL(N'''' + @Publication_Status + N'''', N'(trống)'),
                                      N' không hợp lệ, chỉ nhận Draft hoặc Published.'), N'%', N'%%');
            THROW 52001, @Msg, 1;
        END;
        -- Collation không phân biệt hoa thường nên 'published' cũng qua kiểm tra trên: lưu lại đúng dạng chuẩn
        SET @Publication_Status = IIF(@Publication_Status = N'Draft', N'Draft', N'Published');

        EXEC dbo.sp_Validate_Course_Fields @Course_Name, @Description, @Passing_Score, @Organization_ID, @Lecturer_ID;

        UPDATE dbo.COURSE
        SET Course_Name        = @Course_Name,
            [Description]      = @Description,
            Publication_Status = @Publication_Status,
            Passing_Score      = @Passing_Score,
            Organization_ID    = @Organization_ID,
            Lecturer_ID        = @Lecturer_ID
        WHERE Course_ID = @Course_ID;

        IF @OwnTran = 1 COMMIT;
    END TRY
    BEGIN CATCH
        -- XACT_ABORT ON làm giao dịch hỏng (XACT_STATE() = -1) thì không quay về điểm lưu được,
        -- để người gọi ROLLBACK
        IF @OwnTran = 1 AND @@TRANCOUNT > 0 ROLLBACK;
        ELSE IF @OwnTran = 0 AND XACT_STATE() = 1 ROLLBACK TRAN sp_Update_Course;
        THROW;
    END CATCH;
END;
GO

-- Xóa khóa học cùng nội dung soạn thảo (dọn khóa tạo nhầm hoặc bỏ dở).
-- CHỈ xóa khóa Draft: khóa Published có thể đã có học viên, điểm, chứng chỉ. Trigger COURSE chỉ cho
-- hạ về Draft khi chưa có ENROLLMENT/FINANCIAL_AID, nên khóa Draft không có dữ liệu học viên.
-- Chặn thêm khi khóa đang là tiên quyết của khóa khác, hoặc khi xóa vi phạm ràng buộc điều phối viên.
CREATE OR ALTER PROCEDURE dbo.sp_Delete_Course
    @Course_ID VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Msg            NVARCHAR(2000);
    DECLARE @Status         NVARCHAR(20);
    DECLARE @Course_Name    NVARCHAR(200);
    DECLARE @Org_ID         VARCHAR(20);
    DECLARE @Lecturer_ID    VARCHAR(20);
    DECLARE @Coord_ID       VARCHAR(20);
    DECLARE @Coord_Start    DATE;
    DECLARE @Other_Count    INT;
    DECLARE @Other_Min_Date DATE;
    DECLARE @Targets        NVARCHAR(MAX);
    DECLARE @OwnTran BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;

    BEGIN TRY
        IF @OwnTran = 1 BEGIN TRAN; ELSE SAVE TRAN sp_Delete_Course;

        EXEC dbo.sp_Lock_Course @Course_ID, @Status OUTPUT;

        SELECT @Course_Name = Course_Name, @Org_ID = Organization_ID, @Lecturer_ID = Lecturer_ID
        FROM dbo.COURSE
        WHERE Course_ID = @Course_ID;

        IF @Status <> N'Draft'
        BEGIN
            SET @Msg = REPLACE(CONCAT(N'Không thể xóa khóa học ''', @Course_ID, N''' (', @Course_Name,
                       N') vì đang ở trạng thái ', @Status, N'. Chỉ được xóa khóa học Draft. ',
                       N'Hãy chuyển về Draft trước (chỉ làm được khi chưa có học viên ghi danh hay hồ sơ hỗ trợ tài chính).'),
                       N'%', N'%%');
            THROW 53001, @Msg, 1;
        END;

        SELECT @Targets = STRING_AGG(CONCAT(c.Course_ID, N' (', c.Course_Name, N')'), N', ')
        FROM dbo.PREREQUISITE AS p
        JOIN dbo.COURSE AS c ON c.Course_ID = p.Target_Course_ID
        WHERE p.Prerequisite_Course_ID = @Course_ID;

        IF @Targets IS NOT NULL
        BEGIN
            SET @Msg = REPLACE(CONCAT(N'Không thể xóa khóa học ''', @Course_ID, N''' vì đang là khóa tiên quyết của: ',
                       @Targets, N'. Hãy gỡ quan hệ tiên quyết trước.'), N'%', N'%%');
            THROW 53002, @Msg, 1;
        END;

        -- Điều phối viên phải dạy >= 1 khóa của tổ chức, và Coordinator_Start_Date
        -- >= ngày tạo khóa sớm nhất người đó dạy cho tổ chức. Chỉ vi phạm khi khóa bị xóa
        -- do chính điều phối viên dạy.
        SELECT @Coord_ID = Coordinator_ID, @Coord_Start = Coordinator_Start_Date
        FROM dbo.ORGANIZATION
        WHERE Organization_ID = @Org_ID;

        IF @Coord_ID = @Lecturer_ID   -- tổ chức chưa có điều phối viên: so sánh với NULL không đúng, bỏ qua
        BEGIN
            SELECT @Other_Count = COUNT(*), @Other_Min_Date = MIN(Creation_Date)
            FROM dbo.COURSE
            WHERE Organization_ID = @Org_ID
              AND Lecturer_ID = @Coord_ID
              AND Course_ID <> @Course_ID;

            IF @Other_Count = 0
            BEGIN
                SET @Msg = REPLACE(CONCAT(N'Không thể xóa khóa học ''', @Course_ID, N''' vì đây là khóa duy nhất giảng viên ''',
                           @Coord_ID, N''' dạy cho tổ chức ''', @Org_ID, N''' mà người này đang điều phối. ',
                           N'Hãy đổi hoặc gỡ điều phối viên của tổ chức trước.'), N'%', N'%%');
                THROW 53003, @Msg, 1;
            END;

            IF @Other_Min_Date > @Coord_Start
            BEGIN
                SET @Msg = REPLACE(CONCAT(N'Không thể xóa khóa học ''', @Course_ID, N''' vì khi đó khóa sớm nhất giảng viên ''',
                           @Coord_ID, N''' dạy cho tổ chức ''', @Org_ID, N''' được tạo ngày ',
                           CONVERT(NVARCHAR(10), @Other_Min_Date, 23), N', sau ngày bắt đầu điều phối ',
                           CONVERT(NVARCHAR(10), @Coord_Start, 23), N'.'), N'%', N'%%');
                THROW 53004, @Msg, 1;
            END;
        END;

        -- Mọi khóa ngoại là NO ACTION (không tự xóa dây chuyền) nên xóa từ bảng lá lên bảng gốc
        DELETE FROM dbo.QUESTION_OPTION
        WHERE Assessment_ID IN (SELECT Assessment_ID FROM dbo.ASSESSMENT WHERE Course_ID = @Course_ID);

        DELETE FROM dbo.QUESTION
        WHERE Assessment_ID IN (SELECT Assessment_ID FROM dbo.ASSESSMENT WHERE Course_ID = @Course_ID);

        DELETE FROM dbo.QUIZ
        WHERE Assessment_ID IN (SELECT Assessment_ID FROM dbo.ASSESSMENT WHERE Course_ID = @Course_ID);

        DELETE FROM dbo.ASSIGNMENT
        WHERE Assessment_ID IN (SELECT Assessment_ID FROM dbo.ASSESSMENT WHERE Course_ID = @Course_ID);

        DELETE FROM dbo.ASSESSMENT WHERE Course_ID = @Course_ID;

        DELETE FROM dbo.LECTURE_MATERIAL
        WHERE Lecture_ID IN (SELECT Lecture_ID FROM dbo.LECTURE WHERE Course_ID = @Course_ID);

        DELETE FROM dbo.LECTURE      WHERE Course_ID = @Course_ID;
        DELETE FROM dbo.SECTION      WHERE Course_ID = @Course_ID;
        DELETE FROM dbo.PREREQUISITE WHERE Target_Course_ID = @Course_ID;
        DELETE FROM dbo.COURSE       WHERE Course_ID = @Course_ID;

        IF @OwnTran = 1 COMMIT;
    END TRY
    BEGIN CATCH
        IF @OwnTran = 1 AND @@TRANCOUNT > 0 ROLLBACK;
        ELSE IF @OwnTran = 0 AND XACT_STATE() = 1 ROLLBACK TRAN sp_Delete_Course;
        THROW;
    END CATCH;
END;
GO
