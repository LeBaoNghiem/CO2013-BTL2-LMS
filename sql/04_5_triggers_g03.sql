-- =====================================================================
-- 04_5 - Triggers (Ngô Gia Bảo):
--   1. trg_CERTIFICATE_RB10 ON dbo.CERTIFICATE (AFTER INSERT, UPDATE)
--   2. trg_SUBMISSION_RB13  ON dbo.SUBMISSION  (AFTER INSERT, UPDATE)
-- Quy ước: set-based, chỉ dùng THROW >= 50000 (KHÔNG gọi ROLLBACK trong trigger).
-- =====================================================================
USE BTL2_LMS;
GO

-- ---------------------------------------------------------------------
-- 1. Trigger trên CERTIFICATE
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_CERTIFICATE_RB10
ON dbo.CERTIFICATE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    -- Khóa PK Certificate_ID và cặp (Student_ID, Course_ID) khi UPDATE
    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            FULL OUTER JOIN deleted AS d
              ON d.Certificate_ID = i.Certificate_ID
            WHERE i.Certificate_ID IS NULL
               OR d.Certificate_ID IS NULL
               OR i.Student_ID <> d.Student_ID
               OR i.Course_ID  <> d.Course_ID
        )
            THROW 50301, N'Không được phép thay đổi Certificate_ID, Student_ID hoặc Course_ID của chứng chỉ.', 1;
    END

    -- Bắt buộc tồn tại ENROLLMENT ở trạng thái Completed
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        LEFT JOIN dbo.ENROLLMENT AS e
          ON e.Student_ID = i.Student_ID
         AND e.Course_ID  = i.Course_ID
        WHERE e.Student_ID IS NULL
           OR e.Academic_Status <> N'Completed'
    )
        THROW 50302, N'Chỉ được cấp chứng chỉ khi học viên đã ghi danh và hoàn thành khóa học (Academic_Status = Completed).', 1;

    -- Gọi lại Hàm 2.4b: chỉ chấp nhận N'ELIGIBLE' (chặn Audit và các ca chưa đạt)
    DECLARE @ErrMsg NVARCHAR(400);
    SELECT TOP (1)
        @ErrMsg = N'Không đủ điều kiện cấp chứng chỉ: ' + dbo.ufn_Check_Certificate_Eligible(i.Student_ID, i.Course_ID)
    FROM inserted AS i
    WHERE dbo.ufn_Check_Certificate_Eligible(i.Student_ID, i.Course_ID) <> N'ELIGIBLE';

    IF @ErrMsg IS NOT NULL
        THROW 50303, @ErrMsg, 1;

    -- Kiểm tra Issue_Date >= CourseCompletionTime (dùng MAX(dt) từ UNION ALL 3 nguồn, KHÔNG dùng GREATEST)
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        CROSS APPLY (
            SELECT MAX(src.dt) AS Completion_Time
            FROM (
                -- Nguồn 1: Ngày hoàn thành học liệu (DATE -> DATETIME2(0))
                SELECT CAST(vl.Completion_Date AS DATETIME2(0)) AS dt
                FROM dbo.VIEWS_LECTURE AS vl
                JOIN dbo.LECTURE AS l
                  ON l.Lecture_ID = vl.Lecture_ID
                WHERE vl.Student_ID = i.Student_ID
                  AND l.Course_ID   = i.Course_ID
                  AND vl.Progress   = 100
                  AND vl.Completion_Date IS NOT NULL

                UNION ALL

                -- Nguồn 2: Thời điểm nộp các lượt ATTEMPT hợp lệ
                SELECT att.Submit_Time AS dt
                FROM dbo.ATTEMPT AS att
                JOIN dbo.ASSESSMENT AS a
                  ON a.Assessment_ID = att.Assessment_ID
                WHERE att.Student_ID = i.Student_ID
                  AND a.Course_ID    = i.Course_ID
                  AND att.Submit_Time IS NOT NULL

                UNION ALL

                -- Nguồn 3: Thời điểm chấm của lần nộp SUBMISSION mới nhất đã chấm ở mỗi bài tập
                SELECT ranked.Grading_Date AS dt
                FROM (
                    SELECT
                        s.Grading_Date,
                        ROW_NUMBER() OVER (PARTITION BY s.Assessment_ID ORDER BY s.Submission_Order DESC) AS rn
                    FROM dbo.SUBMISSION AS s
                    JOIN dbo.ASSESSMENT AS a
                      ON a.Assessment_ID = s.Assessment_ID
                    WHERE s.Student_ID = i.Student_ID
                      AND a.Course_ID  = i.Course_ID
                      AND s.Grade IS NOT NULL
                      AND s.Grading_Date IS NOT NULL
                ) AS ranked
                WHERE ranked.rn = 1
            ) AS src
        ) AS comp
        WHERE comp.Completion_Time IS NOT NULL
          AND i.Issue_Date < comp.Completion_Time
    )
        THROW 50304, N'Ngày giờ cấp chứng chỉ (Issue_Date) không được sớm hơn thời điểm hoàn thành khóa học (CourseCompletionTime).', 1;
END;
GO

-- ---------------------------------------------------------------------
-- 2. Trigger trên SUBMISSION
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_SUBMISSION_RB13
ON dbo.SUBMISSION
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    -- Kiểm tra các bất biến khi UPDATE
    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        -- 1. Cấm đổi khóa chính (Assessment_ID, Student_ID, Submission_Order)
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            FULL OUTER JOIN deleted AS d
              ON d.Assessment_ID    = i.Assessment_ID
             AND d.Student_ID       = i.Student_ID
             AND d.Submission_Order = i.Submission_Order
            WHERE i.Assessment_ID IS NULL
               OR d.Assessment_ID IS NULL
        )
            THROW 50311, N'Không được phép thay đổi khóa chính (Assessment_ID, Student_ID, Submission_Order) của bài nộp.', 1;

        -- 2. Cấm sửa Content_Link hoặc Submit_Time sau khi bài đã được chấm điểm
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN deleted AS d
              ON d.Assessment_ID    = i.Assessment_ID
             AND d.Student_ID       = i.Student_ID
             AND d.Submission_Order = i.Submission_Order
            WHERE d.Grade IS NOT NULL
              AND (i.Content_Link <> d.Content_Link OR i.Submit_Time <> d.Submit_Time)
        )
            THROW 50312, N'Không được sửa nội dung (Content_Link) hoặc thời điểm nộp (Submit_Time) sau khi bài đã được chấm điểm.', 1;
    END

    -- 3. Học viên phải đang ghi danh ở trạng thái In_Progress
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        LEFT JOIN dbo.ENROLLMENT AS e
          ON e.Student_ID = i.Student_ID
         AND e.Course_ID  = a.Course_ID
        WHERE e.Student_ID IS NULL
           OR e.Academic_Status <> N'In_Progress'
    )
        THROW 50313, N'Chỉ học viên đang ghi danh ở trạng thái In_Progress mới được nộp hoặc cập nhật bài tập.', 1;

    -- 4. Thời điểm nộp phải >= Enrollment_Date và > ASSESSMENT.Creation_Date
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        JOIN dbo.ENROLLMENT AS e
          ON e.Student_ID = i.Student_ID
         AND e.Course_ID  = a.Course_ID
        WHERE i.Submit_Time < CAST(e.Enrollment_Date AS DATETIME2(0))
           OR i.Submit_Time <= a.Creation_Date
    )
        THROW 50314, N'Thời điểm nộp bài (Submit_Time) phải từ ngày ghi danh trở đi và sau thời điểm tạo bài đánh giá.', 1;

    -- 5. Chính sách nộp muộn: nếu Submit_Time > Deadline thì bắt buộc Allow_Late = 1
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        JOIN dbo.ASSIGNMENT AS asg
          ON asg.Assessment_ID = i.Assessment_ID
        WHERE i.Submit_Time > a.Deadline
          AND asg.Allow_Late = 0
    )
        THROW 50315, N'Bài tập không cho phép nộp muộn sau hạn chót Deadline.', 1;

    -- 6. Khi bài nộp đã được chấm: Lecturer_ID phải đúng giảng viên phụ trách khóa học và Grade <= Max_Score
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        JOIN dbo.COURSE AS c
          ON c.Course_ID = a.Course_ID
        WHERE i.Grade IS NOT NULL
          AND i.Lecturer_ID <> c.Lecturer_ID
    )
        THROW 50316, N'Giảng viên chấm bài (Lecturer_ID) phải là giảng viên trực tiếp phụ trách khóa học đó.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        WHERE i.Grade IS NOT NULL
          AND i.Grade > a.Max_Score
    )
        THROW 50317, N'Điểm chấm (Grade) không được vượt quá điểm tối đa (Max_Score) của bài tập.', 1;
END;
GO

PRINT N'Đã tạo trigger CERTIFICATE và SUBMISSION trong 04_5_triggers_g03.sql.';
GO