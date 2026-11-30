-- ============================================================
-- BTL2 - HE QUAN TRI CO SO DU LIEU - CO2013
-- CV-06: TRIGGERS Nguyên
-- Thanh vien: Nguyen Thanh Nguyen
-- File: sql/04_3_triggers_g02.sql
-- Database: BTL2_LMS
-- Tham chieu: docs/SCHEMA_SPEC.md
-- ============================================================

USE BTL2_LMS;
GO

-- ============================================================
-- TRIGGER 01: ENROLLMENT
-- Muc 2.2.1
-- ============================================================

CREATE OR ALTER TRIGGER dbo.TRG_ENROLLMENT_Validate
ON dbo.ENROLLMENT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg NVARCHAR(2048);

    -- ========================================================
    -- PHAN A. KIEM TRA UPDATE
    -- ========================================================

    IF EXISTS (SELECT 1 FROM inserted)
       AND EXISTS (SELECT 1 FROM deleted)
    BEGIN

        -- A1. Khong cho phep sua khoa chinh.

        IF UPDATE(Student_ID) OR UPDATE(Course_ID)
        BEGIN
            SET @Msg = N'Không được thay đổi khóa chính của ghi danh.';
            ;THROW 52001, @Msg, 1;
        END;

        -- A2. Khong duoc sua ghi danh da cap chung chi.

        IF EXISTS (
            SELECT 1
            FROM deleted d
            INNER JOIN dbo.CERTIFICATE c
                ON c.Student_ID = d.Student_ID
               AND c.Course_ID = d.Course_ID
        )
        BEGIN
            SET @Msg = N'Không được cập nhật ghi danh đã cấp chứng chỉ.';
            ;THROW 52002, @Msg, 1;
        END;

        -- A3. Chi cho phep chuyen trang thai mot chieu.
        -- In_Progress -> Completed hoac Dropped.

        IF EXISTS (
            SELECT 1
            FROM inserted i
            INNER JOIN deleted d
                ON i.Student_ID = d.Student_ID
               AND i.Course_ID = d.Course_ID
            WHERE i.Academic_Status <> d.Academic_Status
              AND NOT (
                  d.Academic_Status = N'In_Progress'
                  AND i.Academic_Status IN (
                      N'Completed',
                      N'Dropped'
                  )
              )
        )
        BEGIN
            SET @Msg = N'Chuyển trạng thái học tập không hợp lệ.';
            ;THROW 52003, @Msg, 1;
        END;

        -- A4. Bao ve ngay ghi danh so voi hoat dong da co.

        IF UPDATE(Enrollment_Date)
        BEGIN

            -- Ngay hoan thanh bai giang.

            IF EXISTS (
                SELECT 1
                FROM inserted i
                INNER JOIN dbo.VIEWS_LECTURE v
                    ON v.Student_ID = i.Student_ID
                INNER JOIN dbo.LECTURE l
                    ON l.Lecture_ID = v.Lecture_ID
                   AND l.Course_ID = i.Course_ID
                WHERE v.Completion_Date IS NOT NULL
                  AND v.Completion_Date < i.Enrollment_Date
            )
            BEGIN
                SET @Msg = N'Ngày ghi danh không được sau ngày hoàn thành bài giảng.';
                ;THROW 52004, @Msg, 1;
            END;

            -- Thoi diem bat dau lam Quiz.

            IF EXISTS (
                SELECT 1
                FROM inserted i
                INNER JOIN dbo.ATTEMPT a
                    ON a.Student_ID = i.Student_ID
                INNER JOIN dbo.ASSESSMENT asm
                    ON asm.Assessment_ID = a.Assessment_ID
                   AND asm.Course_ID = i.Course_ID
                WHERE a.Start_Time < i.Enrollment_Date
            )
            BEGIN
                SET @Msg = N'Ngày ghi danh không được sau thời điểm bắt đầu Quiz.';
                ;THROW 52005, @Msg, 1;
            END;

            -- Thoi diem nop Assignment.

            IF EXISTS (
                SELECT 1
                FROM inserted i
                INNER JOIN dbo.SUBMISSION s
                    ON s.Student_ID = i.Student_ID
                INNER JOIN dbo.ASSESSMENT asm
                    ON asm.Assessment_ID = s.Assessment_ID
                   AND asm.Course_ID = i.Course_ID
                WHERE s.Submit_Time < i.Enrollment_Date
            )
            BEGIN
                SET @Msg = N'Ngày ghi danh không được sau thời điểm nộp bài.';
                ;THROW 52006, @Msg, 1;
            END;

        END;

        -- A5. Kiem tra dieu kien hoan thanh khoa hoc.

        IF UPDATE(Academic_Status)
        BEGIN
            IF EXISTS (
                SELECT 1
                FROM inserted i
                INNER JOIN deleted d
                    ON i.Student_ID = d.Student_ID
                   AND i.Course_ID = d.Course_ID
                CROSS APPLY (
                    SELECT dbo.ufn_Check_Certificate_Eligible(
                        i.Student_ID,
                        i.Course_ID
                    ) AS Eligibility
                ) r
                WHERE d.Academic_Status = N'In_Progress'
                  AND i.Academic_Status = N'Completed'
                  AND (
                      r.Eligibility IS NULL
                      OR (
                          r.Eligibility <> N'ELIGIBLE'
                          AND r.Eligibility NOT LIKE N'AUDIT_ONLY:%'
                      )
                  )
            )
            BEGIN
                SET @Msg = N'Học viên chưa đủ điều kiện hoàn thành khóa học.';
                ;THROW 52007, @Msg, 1;
            END;
        END;

    END;

    -- ========================================================
    -- PHAN B. KIEM TRA INSERT
    -- ========================================================

    IF EXISTS (SELECT 1 FROM inserted)
       AND NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN

        -- B1. Trang thai ghi danh ban dau.

        IF EXISTS (
            SELECT 1
            FROM inserted
            WHERE Academic_Status <> N'In_Progress'
        )
        BEGIN
            SET @Msg = N'Ghi danh mới phải có trạng thái In_Progress.';
            ;THROW 52008, @Msg, 1;
        END;

        -- B2. Chi ghi danh khoa hoc Published.

        IF EXISTS (
            SELECT 1
            FROM inserted i
            INNER JOIN dbo.COURSE c
                ON c.Course_ID = i.Course_ID
            WHERE c.Publication_Status <> N'Published'
        )
        BEGIN
            SET @Msg = N'Chỉ được ghi danh vào khóa học đã xuất bản.';
            ;THROW 52009, @Msg, 1;
        END;

        -- B3. Hoan thanh tat ca khoa hoc tien quyet.

        IF EXISTS (
            SELECT 1
            FROM inserted i
            INNER JOIN dbo.PREREQUISITE p
                ON p.Target_Course_ID = i.Course_ID
            WHERE NOT EXISTS (
                SELECT 1
                FROM dbo.ENROLLMENT e
                WHERE e.Student_ID = i.Student_ID
                  AND e.Course_ID = p.Prerequisite_Course_ID
                  AND e.Academic_Status = N'Completed'
            )
        )
        BEGIN
            SET @Msg = N'Học viên chưa hoàn thành tất cả khóa học tiên quyết.';
            ;THROW 52010, @Msg, 1;
        END;

    END;

    -- ========================================================
    -- PHAN C. KIEM TRA FINANCIAL AID
    -- Ap dung cho INSERT va UPDATE.
    -- ========================================================

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN

        IF NOT EXISTS (SELECT 1 FROM deleted)
           OR UPDATE(Enrollment_Type)
           OR UPDATE(Enrollment_Date)
        BEGIN

            IF EXISTS (
                SELECT 1
                FROM inserted i
                WHERE i.Enrollment_Type = N'Financial_Aid'
                  AND NOT EXISTS (
                      SELECT 1
                      FROM dbo.FINANCIAL_AID f
                      WHERE f.Student_ID = i.Student_ID
                        AND f.Course_ID = i.Course_ID
                        AND f.[Status] = N'Approved'
                        AND f.Decision_Date IS NOT NULL
                        AND f.Decision_Date <= i.Enrollment_Date
                  )
            )
            BEGIN
                SET @Msg = N'Ghi danh diện hỗ trợ tài chính cần hồ sơ đã được phê duyệt hợp lệ.';
                ;THROW 52011, @Msg, 1;
            END;

        END;

    END;

    -- ========================================================
    -- PHAN D. KIEM TRA DELETE
    -- ========================================================

    IF EXISTS (SELECT 1 FROM deleted)
       AND NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN

        -- D1. Bao ve chung chi.

        IF EXISTS (
            SELECT 1
            FROM deleted d
            INNER JOIN dbo.CERTIFICATE c
                ON c.Student_ID = d.Student_ID
               AND c.Course_ID = d.Course_ID
        )
        BEGIN
            SET @Msg = N'Không được xóa ghi danh đã cấp chứng chỉ.';
            ;THROW 52012, @Msg, 1;
        END;

        -- D2. Bao ve lich su xem bai giang.

        IF EXISTS (
            SELECT 1
            FROM deleted d
            INNER JOIN dbo.VIEWS_LECTURE v
                ON v.Student_ID = d.Student_ID
            INNER JOIN dbo.LECTURE l
                ON l.Lecture_ID = v.Lecture_ID
               AND l.Course_ID = d.Course_ID
        )
        BEGIN
            SET @Msg = N'Không được xóa ghi danh đã có lịch sử xem bài giảng.';
            ;THROW 52013, @Msg, 1;
        END;

        -- D3. Bao ve lich su lam Quiz.

        IF EXISTS (
            SELECT 1
            FROM deleted d
            INNER JOIN dbo.ATTEMPT a
                ON a.Student_ID = d.Student_ID
            INNER JOIN dbo.ASSESSMENT asm
                ON asm.Assessment_ID = a.Assessment_ID
               AND asm.Course_ID = d.Course_ID
        )
        BEGIN
            SET @Msg = N'Không được xóa ghi danh đã có lượt làm Quiz.';
            ;THROW 52014, @Msg, 1;
        END;

        -- D4. Bao ve lich su nop Assignment.

        IF EXISTS (
            SELECT 1
            FROM deleted d
            INNER JOIN dbo.SUBMISSION s
                ON s.Student_ID = d.Student_ID
            INNER JOIN dbo.ASSESSMENT asm
                ON asm.Assessment_ID = s.Assessment_ID
               AND asm.Course_ID = d.Course_ID
        )
        BEGIN
            SET @Msg = N'Không được xóa ghi danh đã có bài nộp.';
            ;THROW 52015, @Msg, 1;
        END;

        -- D5. Bao ve khoa hoc tien quyet.

        IF EXISTS (
            SELECT 1
            FROM deleted d
            INNER JOIN dbo.PREREQUISITE p
                ON p.Prerequisite_Course_ID = d.Course_ID
            INNER JOIN dbo.ENROLLMENT e
                ON e.Student_ID = d.Student_ID
               AND e.Course_ID = p.Target_Course_ID
            WHERE d.Academic_Status = N'Completed'
        )
        BEGIN
            SET @Msg = N'Không được xóa ghi danh đang thỏa mãn điều kiện tiên quyết.';
            ;THROW 52016, @Msg, 1;
        END;

    END;

END;
GO
-- ============================================================
-- TRIGGER 02: FINANCIAL_AID
-- Bao ve ho so ho tro tai chinh dang duoc su dung
-- ============================================================

CREATE OR ALTER TRIGGER dbo.TRG_FINANCIAL_AID_Validate
ON dbo.FINANCIAL_AID
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiem tra cac ho so dang duoc ghi danh
    -- dien Financial_Aid su dung.

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN dbo.ENROLLMENT e
            ON e.Student_ID = d.Student_ID
           AND e.Course_ID = d.Course_ID
        WHERE e.Enrollment_Type = N'Financial_Aid'
          AND NOT EXISTS (
              SELECT 1
              FROM dbo.FINANCIAL_AID f
              WHERE f.Student_ID = e.Student_ID
                AND f.Course_ID = e.Course_ID
                AND f.[Status] = N'Approved'
                AND f.Decision_Date IS NOT NULL
                AND f.Decision_Date <= e.Enrollment_Date
          )
    )
    BEGIN
        DECLARE @Msg NVARCHAR(2048);

        SET @Msg =
            N'Không được xóa hoặc thay đổi hồ sơ hỗ trợ tài chính đang được ghi danh sử dụng.';

        ;THROW 52017, @Msg, 1;
    END;
END;
GO
-- ============================================================
-- TRIGGER 03: PREREQUISITE
-- Kiem tra rang buoc khoa hoc tien quyet
-- ============================================================

CREATE OR ALTER TRIGGER dbo.TRG_PREREQUISITE_Validate
ON dbo.PREREQUISITE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg NVARCHAR(2048);
    DECLARE @HasCycle BIT = 0;

    -- Khong xu ly neu cau lenh khong tac dong dong nao.

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    -- ========================================================
    -- PHAN A. BAO VE KHOA HOC DA CO GHI DANH
    -- ========================================================

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.ENROLLMENT e
            ON e.Course_ID = i.Target_Course_ID
    )
    OR EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN dbo.ENROLLMENT e
            ON e.Course_ID = d.Target_Course_ID
    )
    BEGIN
        SET @Msg =
            N'Không được thêm hoặc sửa điều kiện tiên quyết của khóa học đã có ghi danh.';

        ;THROW 52018, @Msg, 1;
    END;

    -- ========================================================
    -- PHAN B. PHAT HIEN CHU TRINH BANG RECURSIVE CTE
    -- ========================================================

    ;WITH PrerequisitePaths AS
    (
        SELECT
            r.Course_ID AS Root_Course_ID,
            c.Course_ID AS Current_Course_ID,
            CAST('|' + CONVERT(VARCHAR(40), CONVERT(VARBINARY(20), r.Course_ID), 2)
                + '|' + CONVERT(VARCHAR(40), CONVERT(VARBINARY(20), c.Course_ID), 2)
                + '|' AS VARCHAR(MAX)) AS Visited_Path,
            CAST(CASE WHEN r.Course_ID = c.Course_ID THEN 1 ELSE 0 END AS BIT) AS Has_Cycle
        FROM inserted i
        INNER JOIN dbo.COURSE r ON r.Course_ID = i.Target_Course_ID
        INNER JOIN dbo.COURSE c ON c.Course_ID = i.Prerequisite_Course_ID

        UNION ALL

        SELECT
            pp.Root_Course_ID,
            c.Course_ID,
            CAST(pp.Visited_Path
                + CONVERT(VARCHAR(40), CONVERT(VARBINARY(20), c.Course_ID), 2)
                + '|' AS VARCHAR(MAX)),
            CAST(CASE WHEN CHARINDEX(
                '|' + CONVERT(VARCHAR(40), CONVERT(VARBINARY(20), c.Course_ID), 2) + '|',
                pp.Visited_Path) > 0 THEN 1 ELSE 0 END AS BIT)
        FROM PrerequisitePaths pp
        INNER JOIN dbo.PREREQUISITE p ON p.Target_Course_ID = pp.Current_Course_ID
        INNER JOIN dbo.COURSE c ON c.Course_ID = p.Prerequisite_Course_ID
        WHERE pp.Has_Cycle = 0
    )
    SELECT TOP (1) @HasCycle = 1
    FROM PrerequisitePaths
    WHERE Has_Cycle = 1
    OPTION (MAXRECURSION 0);

    -- Tu choi thao tac neu phat hien chu trinh.

    IF @HasCycle = 1
    BEGIN
        SET @Msg =
            N'Quan hệ khóa học tiên quyết không được tạo thành chu trình.';

        ;THROW 52019, @Msg, 1;
    END;
END;
GO
-- ============================================================
-- TRIGGER 04: VIEWS_LECTURE
-- Kiem tra dieu kien xem va hoan thanh bai giang
-- ============================================================

CREATE OR ALTER TRIGGER dbo.TRG_VIEWS_LECTURE_Validate
ON dbo.VIEWS_LECTURE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg NVARCHAR(2048);

    -- Khong xu ly neu khong co dong nao bi tac dong.

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    -- ========================================================
    -- PHAN A. KIEM TRA HOC VIEN DA GHI DANH
    -- ========================================================

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.LECTURE l
            ON l.Lecture_ID = i.Lecture_ID
        WHERE NOT EXISTS (
            SELECT 1
            FROM dbo.ENROLLMENT e
            WHERE e.Student_ID = i.Student_ID
              AND e.Course_ID = l.Course_ID
        )
    )
    BEGIN
        SET @Msg =
            N'Học viên phải ghi danh vào khóa học trước khi xem bài giảng.';

        ;THROW 52020, @Msg, 1;
    END;

    -- ========================================================
    -- PHAN B. KIEM TRA TRANG THAI GHI DANH
    -- ========================================================

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.LECTURE l
            ON l.Lecture_ID = i.Lecture_ID
        INNER JOIN dbo.ENROLLMENT e
            ON e.Student_ID = i.Student_ID
           AND e.Course_ID = l.Course_ID
        WHERE e.Academic_Status = N'Dropped'
    )
    BEGIN
        SET @Msg =
            N'Học viên đã bỏ khóa học không được cập nhật tiến độ xem bài giảng.';

        ;THROW 52021, @Msg, 1;
    END;

    -- ========================================================
    -- PHAN C. KIEM TRA NGAY HOAN THANH BAI GIANG
    -- ========================================================

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.LECTURE l
            ON l.Lecture_ID = i.Lecture_ID
        INNER JOIN dbo.ENROLLMENT e
            ON e.Student_ID = i.Student_ID
           AND e.Course_ID = l.Course_ID
        WHERE i.Completion_Date IS NOT NULL
          AND i.Completion_Date < e.Enrollment_Date
    )
    BEGIN
        SET @Msg =
            N'Ngày hoàn thành bài giảng không được trước ngày ghi danh.';

        ;THROW 52022, @Msg, 1;
    END;

END;
GO
-- ============================================================
-- TRIGGER 05: SECTION
-- Bao ve khoa chinh va cau truc khoa hoc Published
-- ============================================================

CREATE OR ALTER TRIGGER dbo.TRG_SECTION_Validate
ON dbo.SECTION
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg NVARCHAR(2048);

    IF NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- ========================================================
    -- PHAN A. KHONG CHO PHEP THAY DOI KHOA CHINH
    -- ========================================================

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        IF UPDATE(Course_ID) OR UPDATE(Section_Order)
        BEGIN
            SET @Msg =
                N'Không được thay đổi khóa chính của SECTION.';

            ;THROW 52023, @Msg, 1;
        END;
    END;

    -- ========================================================
    -- PHAN B. KIEM TRA KHOA HOC SAU KHI XOA SECTION
    -- ========================================================

    IF NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM (
                SELECT DISTINCT Course_ID
                FROM deleted
            ) d
            INNER JOIN dbo.COURSE c
                ON c.Course_ID = d.Course_ID
            CROSS APPLY
                dbo.ufn_Course_Publish_Violations(
                    c.Course_ID
                ) v
            WHERE c.Publication_Status = N'Published'
        )
        BEGIN
            SET @Msg =
                N'Không được xóa SECTION làm khóa học Published vi phạm điều kiện xuất bản.';

            ;THROW 52024, @Msg, 1;
        END;
    END;

END;
GO
-- ============================================================
-- TRIGGER 06: LECTURE
-- Bao ve cau truc bai giang cua khoa hoc
-- ============================================================

CREATE OR ALTER TRIGGER dbo.TRG_LECTURE_Validate
ON dbo.LECTURE
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Msg NVARCHAR(2048);
    DECLARE @NeedPublishCheck BIT = 0;

    IF NOT EXISTS (SELECT 1 FROM inserted)
       AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- ========================================================
    -- PHAN A. KHONG CHO PHEP THAY DOI COURSE_ID
    -- ========================================================

    IF EXISTS (SELECT 1 FROM inserted)
       AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF UPDATE(Course_ID)
        BEGIN
            SET @Msg =
                N'Không được thay đổi Course_ID của bài giảng.';

            ;THROW 52025, @Msg, 1;
        END;
    END;

    -- ========================================================
    -- PHAN B. XAC DINH THAO TAC CAN KIEM TRA PUBLISH
    -- ========================================================

    -- Truong hop DELETE bai giang.

    IF EXISTS (SELECT 1 FROM deleted)
       AND NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN
        SET @NeedPublishCheck = 1;
    END;

    -- Truong hop UPDATE chuyen bai giang giua cac SECTION.

    IF EXISTS (SELECT 1 FROM inserted)
       AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF UPDATE(Section_Order)
        BEGIN
            SET @NeedPublishCheck = 1;
        END;
    END;

    -- ========================================================
    -- PHAN C. KIEM TRA TINH HOP LE CUA KHOA HOC PUBLISHED
    -- ========================================================

    IF @NeedPublishCheck = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM (
                SELECT Course_ID
                FROM deleted

                UNION

                SELECT Course_ID
                FROM inserted
            ) affected
            INNER JOIN dbo.COURSE c
                ON c.Course_ID = affected.Course_ID
            CROSS APPLY
                dbo.ufn_Course_Publish_Violations(
                    c.Course_ID
                ) v
            WHERE c.Publication_Status = N'Published'
        )
        BEGIN
            SET @Msg =
                N'Không được xóa hoặc chuyển bài giảng làm khóa học Published vi phạm điều kiện xuất bản.';

            ;THROW 52026, @Msg, 1;
        END;
    END;

END;
GO