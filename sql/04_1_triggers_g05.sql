-- =====================================================================
-- 04_1 - Trigger (Nghiêm): bảng COURSE và ORGANIZATION
--   trg_COURSE_Insert, trg_COURSE_Update, trg_COURSE_Delete, trg_ORGANIZATION_Upsert
--   + hàm dùng chung ufn_Org_Coordinator_Violations cho 3 trigger.
-- Đặc tả: docs/SCHEMA_SPEC.md §4. Kiểm thử: sql/test_g05.sql (TC-G05-TRG-01..13).
-- Quy ước nhóm: trigger chỉ THROW, không ROLLBACK; xử lý cả tập dòng inserted/deleted.
-- Mã lỗi theo luật: 55001 khóa mới phải Draft, 55002 đổi khóa chính, 55003 chưa đủ điều kiện
--   xuất bản, 55004 hạ Draft khi đã có học viên, 55005 đổi giảng viên sau khi chấm,
--   55006 điều phối viên.
-- Thông báo có chèn mã đều REPLACE '%' -> '%%': THROW coi '%' là ký tự định dạng, thông báo bị trả về rỗng.
-- =====================================================================
USE BTL2_LMS;
GO

-- Ràng buộc điều phối viên trên trạng thái hiện tại của một tổ chức. Trả 1 dòng nếu vi phạm, 0 dòng nếu hợp lệ:
--   có điều phối viên: người đó phải dạy >= 1 khóa của tổ chức, và Coordinator_Start_Date
--     không được trước ngày tạo khóa đầu tiên người đó dạy cho tổ chức;
--   không có điều phối viên: tổ chức không được có khóa Published.
CREATE OR ALTER FUNCTION dbo.ufn_Org_Coordinator_Violations
(
    @Organization_ID VARCHAR(20)
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        o.Organization_ID,
        CAST(CASE
            WHEN o.Coordinator_ID IS NULL THEN
                N'Tổ chức ''' + o.Organization_ID + N''' đang có khóa học Published nên phải có giảng viên điều phối.'
            WHEN t.Course_Count = 0 THEN
                N'Giảng viên điều phối ''' + o.Coordinator_ID + N''' không dạy khóa học nào của tổ chức '''
                + o.Organization_ID + N'''.'
            ELSE
                N'Ngày bắt đầu điều phối ' + CONVERT(NVARCHAR(10), o.Coordinator_Start_Date, 23)
                + N' của tổ chức ''' + o.Organization_ID + N''' đứng trước ngày tạo khóa học đầu tiên giảng viên '''
                + o.Coordinator_ID + N''' dạy cho tổ chức (' + CONVERT(NVARCHAR(10), t.First_Date, 23) + N').'
        END AS NVARCHAR(400)) AS Violation_Message
    FROM dbo.ORGANIZATION AS o
    -- Hàm gộp không GROUP BY luôn trả đúng 1 dòng (COUNT = 0 khi không có khóa nào)
    CROSS APPLY (
        SELECT COUNT(*) AS Course_Count, MIN(c.Creation_Date) AS First_Date
        FROM dbo.COURSE AS c
        WHERE c.Organization_ID = o.Organization_ID
          AND c.Lecturer_ID = o.Coordinator_ID
    ) AS t
    WHERE o.Organization_ID = @Organization_ID
      AND (
            (o.Coordinator_ID IS NULL
             AND EXISTS (SELECT 1 FROM dbo.COURSE AS p
                         WHERE p.Organization_ID = o.Organization_ID
                           AND p.Publication_Status = N'Published'))
         OR (o.Coordinator_ID IS NOT NULL
             AND (t.Course_Count = 0 OR o.Coordinator_Start_Date < t.First_Date))
      )
);
GO

-- Khóa học mới phải là Draft (ràng buộc chuyển trạng thái: CHECK không phân biệt được thêm mới hay sửa)
CREATE OR ALTER TRIGGER dbo.trg_COURSE_Insert
ON dbo.COURSE
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Msg  NVARCHAR(2000);
    DECLARE @List NVARCHAR(MAX);

    SELECT @List = STRING_AGG(Course_ID, ', ')
    FROM inserted
    WHERE Publication_Status <> N'Draft';

    IF @List IS NOT NULL
    BEGIN
        SET @Msg = REPLACE(CONCAT(N'Khóa học mới phải ở trạng thái Draft (', @List,
                                  N'). Hãy soạn đủ nội dung rồi mới xuất bản.'), N'%', N'%%');
        THROW 55001, @Msg, 1;
    END;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_COURSE_Update
ON dbo.COURSE
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Msg  NVARCHAR(2000);
    DECLARE @List NVARCHAR(MAX);

    -- 1. Cấm đổi khóa chính. Phải đứng đầu: các bước sau ghép inserted với deleted theo Course_ID.
    IF UPDATE(Course_ID)
        THROW 55002, N'Không được đổi mã khóa học (khóa chính) vì tuần học, học liệu, bài đánh giá, ghi danh... đang tham chiếu tới mã này.', 1;

    IF UPDATE(Publication_Status)
    BEGIN
        -- 2. Khóa đã có học viên ghi danh hoặc hồ sơ hỗ trợ tài chính thì không được hạ về Draft
        SELECT @List = STRING_AGG(i.Course_ID, ', ')
        FROM inserted AS i
        JOIN deleted AS d ON d.Course_ID = i.Course_ID
        WHERE d.Publication_Status = N'Published'
          AND i.Publication_Status = N'Draft'
          AND (EXISTS (SELECT 1 FROM dbo.ENROLLMENT    AS e WHERE e.Course_ID = i.Course_ID)
            OR EXISTS (SELECT 1 FROM dbo.FINANCIAL_AID AS f WHERE f.Course_ID = i.Course_ID));

        IF @List IS NOT NULL
        BEGIN
            SET @Msg = REPLACE(CONCAT(N'Không thể chuyển về Draft các khóa học đã có học viên ghi danh hoặc hồ sơ hỗ trợ tài chính: ',
                                      @List, N'.'), N'%', N'%%');
            THROW 55004, @Msg, 1;
        END;
    END;

    -- 3. Khóa Published vừa xuất bản hoặc vừa đổi tổ chức phải đạt mọi điều kiện xuất bản.
    -- Đổi tổ chức cũng phải xét lại vì điều kiện "tổ chức có điều phối viên" phụ thuộc tổ chức.
    IF UPDATE(Publication_Status) OR UPDATE(Organization_ID)
    BEGIN
        SELECT @List = STRING_AGG(CONCAT(i.Course_ID, N': ', v.Violation_Message), N' | ')
        FROM inserted AS i
        JOIN deleted AS d ON d.Course_ID = i.Course_ID
        CROSS APPLY dbo.ufn_Course_Publish_Violations(i.Course_ID) AS v
        WHERE i.Publication_Status = N'Published'
          AND (d.Publication_Status = N'Draft' OR d.Organization_ID <> i.Organization_ID);

        IF @List IS NOT NULL
        BEGIN
            SET @Msg = REPLACE(CONCAT(N'Chưa thể xuất bản. ', @List), N'%', N'%%');
            THROW 55003, @Msg, 1;
        END;
    END;

    -- 4. Chiều ngược của ràng buộc chấm bài: bài tự luận đã chấm phải do giảng viên phụ trách khóa chấm,
    -- nên khóa đã có bài chấm thì không được đổi giảng viên.
    IF UPDATE(Lecturer_ID)
    BEGIN
        SELECT @List = STRING_AGG(i.Course_ID, ', ')
        FROM inserted AS i
        JOIN deleted AS d ON d.Course_ID = i.Course_ID
        WHERE i.Lecturer_ID <> d.Lecturer_ID
          AND EXISTS (SELECT 1
                      FROM dbo.SUBMISSION AS s
                      JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = s.Assessment_ID
                      WHERE a.Course_ID = i.Course_ID
                        AND s.Lecturer_ID IS NOT NULL);

        IF @List IS NOT NULL
        BEGIN
            SET @Msg = REPLACE(CONCAT(N'Không thể đổi giảng viên phụ trách vì khóa học đã có bài tự luận được chấm: ',
                                      @List, N'.'), N'%', N'%%');
            THROW 55005, @Msg, 1;
        END;
    END;

    -- 5. Xét cả tổ chức cũ (deleted) lẫn tổ chức mới (inserted) của các khóa bị sửa
    IF UPDATE(Organization_ID) OR UPDATE(Lecturer_ID) OR UPDATE(Creation_Date)
    BEGIN
        SELECT @List = STRING_AGG(v.Violation_Message, N' | ')
        FROM (SELECT Organization_ID FROM inserted
              UNION
              SELECT Organization_ID FROM deleted) AS a
        CROSS APPLY dbo.ufn_Org_Coordinator_Violations(a.Organization_ID) AS v;

        IF @List IS NOT NULL
        BEGIN
            SET @Msg = REPLACE(CONCAT(N'Thao tác làm vi phạm ràng buộc điều phối viên: ', @List), N'%', N'%%');
            THROW 55006, @Msg, 1;
        END;
    END;
END;
GO

-- Chính sách chỉ xóa khóa Draft nằm ở sp_Delete_Course. Trigger chỉ giữ ràng buộc điều phối viên cho mọi đường xóa.
CREATE OR ALTER TRIGGER dbo.trg_COURSE_Delete
ON dbo.COURSE
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Msg  NVARCHAR(2000);
    DECLARE @List NVARCHAR(MAX);

    SELECT @List = STRING_AGG(v.Violation_Message, N' | ')
    FROM (SELECT DISTINCT Organization_ID FROM deleted) AS a
    CROSS APPLY dbo.ufn_Org_Coordinator_Violations(a.Organization_ID) AS v;

    IF @List IS NOT NULL
    BEGIN
        SET @Msg = REPLACE(CONCAT(N'Thao tác làm vi phạm ràng buộc điều phối viên: ', @List), N'%', N'%%');
        THROW 55006, @Msg, 1;
    END;
END;
GO

-- Ràng buộc điều phối viên phía ORGANIZATION: gắn, đổi, gỡ điều phối viên hoặc đổi ngày bắt đầu điều phối
CREATE OR ALTER TRIGGER dbo.trg_ORGANIZATION_Upsert
ON dbo.ORGANIZATION
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Msg  NVARCHAR(2000);
    DECLARE @List NVARCHAR(MAX);

    -- Với INSERT, UPDATE(cột) luôn đúng nên tổ chức mới luôn được kiểm tra
    IF NOT (UPDATE(Coordinator_ID) OR UPDATE(Coordinator_Start_Date))
        RETURN;

    SELECT @List = STRING_AGG(v.Violation_Message, N' | ')
    FROM inserted AS i
    CROSS APPLY dbo.ufn_Org_Coordinator_Violations(i.Organization_ID) AS v;

    IF @List IS NOT NULL
    BEGIN
        SET @Msg = REPLACE(CONCAT(N'Thao tác làm vi phạm ràng buộc điều phối viên: ', @List), N'%', N'%%');
        THROW 55006, @Msg, 1;
    END;
END;
GO
