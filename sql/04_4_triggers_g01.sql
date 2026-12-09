-- =====================================================================
-- 04_4_triggers_g01.sql — Triggers trên 9 bảng do Nguyễn Hữu Duy phụ trách:
--   [USER], STUDENT, LECTURER, [ADMIN],
--   ASSESSMENT, QUIZ, ASSIGNMENT, QUESTION, QUESTION_OPTION
-- Phạm vi: Toàn phần/rời rạc 8A, thời gian QUIZ, tổng Points, tổng Weight,
--          Khóa thang điểm (Rubric Lock), và kiểm tra Publish Integrity.
-- =====================================================================
USE BTL2_LMS;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- =====================================================================
-- 1. Nhóm 8A phân rã rời trên [USER] / STUDENT / LECTURER / [ADMIN]
-- =====================================================================

CREATE OR ALTER TRIGGER dbo.TRG_USER_8A_Update
ON dbo.[USER]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(Role) RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN deleted AS d ON d.User_ID = i.User_ID
        WHERE i.Role <> d.Role
          AND (
              (i.Role <> N'Student'  AND EXISTS (SELECT 1 FROM dbo.STUDENT  AS s WHERE s.User_ID = i.User_ID))
           OR (i.Role <> N'Lecturer' AND EXISTS (SELECT 1 FROM dbo.LECTURER AS l WHERE l.User_ID = i.User_ID))
           OR (i.Role <> N'Admin'    AND EXISTS (SELECT 1 FROM dbo.[ADMIN]  AS a WHERE a.User_ID = i.User_ID))
          )
    )
        THROW 50001, N'Không thể đổi Role của người dùng khi đã tồn tại bản ghi lớp con tương ứng (8A).', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.TRG_STUDENT_8A_InsertUpdate
ON dbo.STUDENT
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.[USER] AS u ON u.User_ID = i.User_ID
        WHERE u.Role <> N'Student'
           OR EXISTS (SELECT 1 FROM dbo.LECTURER AS l WHERE l.User_ID = i.User_ID)
           OR EXISTS (SELECT 1 FROM dbo.[ADMIN]  AS a WHERE a.User_ID = i.User_ID)
    )
        THROW 50002, N'Người dùng phải có Role = ''Student'' và không thuộc LECTURER/[ADMIN] (8A).', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.TRG_LECTURER_8A_InsertUpdate
ON dbo.LECTURER
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.[USER] AS u ON u.User_ID = i.User_ID
        WHERE u.Role <> N'Lecturer'
           OR EXISTS (SELECT 1 FROM dbo.STUDENT AS s WHERE s.User_ID = i.User_ID)
           OR EXISTS (SELECT 1 FROM dbo.[ADMIN] AS a WHERE a.User_ID = i.User_ID)
    )
        THROW 50003, N'Người dùng phải có Role = ''Lecturer'' và không thuộc STUDENT/[ADMIN] (8A).', 1;
END;
GO

CREATE OR ALTER TRIGGER dbo.TRG_ADMIN_8A_InsertUpdate
ON dbo.[ADMIN]
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN dbo.[USER] AS u ON u.User_ID = i.User_ID
        WHERE u.Role <> N'Admin'
           OR EXISTS (SELECT 1 FROM dbo.STUDENT  AS s WHERE s.User_ID = i.User_ID)
           OR EXISTS (SELECT 1 FROM dbo.LECTURER AS l WHERE l.User_ID = i.User_ID)
    )
        THROW 50004, N'Người dùng phải có Role = ''Admin'' và không thuộc STUDENT/LECTURER (8A).', 1;
END;
GO

-- =====================================================================
-- 2. Bảng ASSESSMENT (8A, Rubric Lock, Publish)
-- =====================================================================

CREATE OR ALTER TRIGGER dbo.TRG_ASSESSMENT_Rules
ON dbo.ASSESSMENT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @IsInsert BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;
    DECLARE @IsDelete BIT = CASE WHEN EXISTS (SELECT 1 FROM deleted)  AND NOT EXISTS (SELECT 1 FROM inserted) THEN 1 ELSE 0 END;
    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    -- 8A: Không cho đổi Assessment_Type khi đã có bản ghi lớp con
    IF @IsUpdate = 1 AND UPDATE(Assessment_Type)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN deleted  AS d ON d.Assessment_ID = i.Assessment_ID
            WHERE i.Assessment_Type <> d.Assessment_Type
              AND (
                  (i.Assessment_Type <> N'Quiz'       AND EXISTS (SELECT 1 FROM dbo.QUIZ       AS qz  WHERE qz.Assessment_ID  = i.Assessment_ID))
               OR (i.Assessment_Type <> N'Assignment' AND EXISTS (SELECT 1 FROM dbo.ASSIGNMENT AS asg WHERE asg.Assessment_ID = i.Assessment_ID))
              )
        )
            THROW 50010, N'Không thể đổi Assessment_Type khi bài đánh giá đã có bản ghi lớp con QUIZ/ASSIGNMENT (8A).', 1;
    END;

    -- Khóa thang điểm (Rubric Lock) khi khóa Published đã có ENROLLMENT
    IF @IsInsert = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.COURSE AS c ON c.Course_ID = i.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50011, N'Khóa học đã xuất bản và có học viên ghi danh, không thể thêm bài đánh giá mới (Khóa thang điểm).', 1;
    END;

    IF @IsDelete = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM deleted AS d
            JOIN dbo.COURSE AS c ON c.Course_ID = d.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50011, N'Khóa học đã xuất bản và có học viên ghi danh, không thể xóa bài đánh giá (Khóa thang điểm).', 1;
    END;

    IF @IsUpdate = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN deleted  AS d ON d.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID IN (i.Course_ID, d.Course_ID)
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
              AND (
                  i.Weight          <> d.Weight
               OR i.Max_Score       <> d.Max_Score
               OR i.Passing_Grade   <> d.Passing_Grade
               OR i.Deadline        <> d.Deadline
               OR i.Creation_Date   <> d.Creation_Date
               OR i.Assessment_Type <> d.Assessment_Type
               OR i.Course_ID       <> d.Course_ID
               OR i.Section_Order   <> d.Section_Order
              )
        )
            THROW 50011, N'Khóa học đã xuất bản và có học viên ghi danh, không thể sửa trọng số, thang điểm hoặc hạn nộp (Khóa thang điểm).', 1;
    END;

    -- Nếu sửa Creation_Date hoặc Deadline của QUIZ, kiểm tra Open_Time và DATEADD(MINUTE, Duration, Open_Time)
    IF @IsUpdate = 1 AND (UPDATE(Creation_Date) OR UPDATE(Deadline))
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.QUIZ AS qz ON qz.Assessment_ID = i.Assessment_ID
            WHERE qz.Open_Time <= i.Creation_Date
               OR DATEADD(MINUTE, qz.Duration, qz.Open_Time) > i.Deadline
        )
            THROW 50012, N'Thời gian mở/làm bài của QUIZ không hợp lệ so với Creation_Date hoặc Deadline.', 1;
    END;

    -- Nếu sửa Max_Score, kiểm tra tổng Points của QUESTION thuộc QUIZ
    IF @IsUpdate = 1 AND UPDATE(Max_Score)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.COURSE AS c ON c.Course_ID = i.Course_ID
            CROSS APPLY (
                SELECT COUNT(*) AS QCount, COALESCE(SUM(CAST(q.Points AS DECIMAL(10, 2))), 0.00) AS TotalPoints
                FROM dbo.QUESTION AS q
                WHERE q.Assessment_ID = i.Assessment_ID
            ) AS qp
            WHERE qp.QCount > 0
              AND (
                  (c.Publication_Status = N'Draft'     AND qp.TotalPoints > CAST(i.Max_Score AS DECIMAL(10, 2)) + 0.0001)
               OR (c.Publication_Status = N'Published' AND ABS(qp.TotalPoints - CAST(i.Max_Score AS DECIMAL(10, 2))) > 0.0001)
              )
        )
            THROW 50013, N'Tổng điểm câu hỏi không khớp với Max_Score của bài đánh giá.', 1;
    END;

    -- Tổng Weight theo khóa học (Draft <= 1.0000; Published = 1.0000)
    IF @IsInsert = 1 OR @IsDelete = 1 OR UPDATE(Weight) OR UPDATE(Course_ID)
    BEGIN
        DECLARE @AffectedCourses TABLE (Course_ID VARCHAR(20) PRIMARY KEY);
        INSERT INTO @AffectedCourses (Course_ID)
        SELECT DISTINCT Course_ID FROM inserted
        UNION
        SELECT DISTINCT Course_ID FROM deleted;

        IF EXISTS (
            SELECT 1
            FROM @AffectedCourses AS ac
            JOIN dbo.COURSE AS c ON c.Course_ID = ac.Course_ID
            CROSS APPLY (
                SELECT COUNT(*) AS AsmCount, COALESCE(SUM(CAST(a.Weight AS DECIMAL(10, 4))), 0.0000) AS TotalWeight
                FROM dbo.ASSESSMENT AS a
                WHERE a.Course_ID = c.Course_ID
            ) AS aw
            WHERE (c.Publication_Status = N'Draft'     AND aw.TotalWeight > 1.0000 + 0.0001)
               OR (c.Publication_Status = N'Published' AND (aw.AsmCount = 0 OR ABS(aw.TotalWeight - 1.0000) > 0.0001))
        )
            THROW 50014, N'Tổng trọng số Weight các bài đánh giá trong khóa học không hợp lệ: khóa Draft không được vượt 1.0000, khóa Published phải bằng 1.0000.', 1;

        -- Kiểm tra điều kiện xuất bản chung nếu có khóa Published bị tác động
        DECLARE @PubMsg NVARCHAR(400);
        SELECT TOP (1) @PubMsg = v.Violation_Message
        FROM @AffectedCourses AS ac
        JOIN dbo.COURSE AS c ON c.Course_ID = ac.Course_ID
        CROSS APPLY dbo.ufn_Course_Publish_Violations(c.Course_ID) AS v
        WHERE c.Publication_Status = N'Published';

        IF @PubMsg IS NOT NULL
            THROW 50015, @PubMsg, 1;
    END;
END;
GO

-- =====================================================================
-- 3. Bảng QUIZ (8A, Rubric Lock, Publish)
-- =====================================================================

CREATE OR ALTER TRIGGER dbo.TRG_QUIZ_Rules
ON dbo.QUIZ
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @IsInsert BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;
    DECLARE @IsDelete BIT = CASE WHEN EXISTS (SELECT 1 FROM deleted)  AND NOT EXISTS (SELECT 1 FROM inserted) THEN 1 ELSE 0 END;
    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    -- 8A: ASSESSMENT cha phải có Assessment_Type = N'Quiz' và không nằm trong ASSIGNMENT
    IF @IsInsert = 1 OR @IsUpdate = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            WHERE a.Assessment_Type <> N'Quiz'
               OR EXISTS (SELECT 1 FROM dbo.ASSIGNMENT AS asg WHERE asg.Assessment_ID = i.Assessment_ID)
        )
            THROW 50020, N'Bài đánh giá cha phải có loại ''Quiz'' và không thuộc ASSIGNMENT (8A).', 1;
    END;

    -- Khóa thang điểm (Rubric Lock) sau ENROLLMENT
    IF @IsInsert = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50021, N'Khóa học đã có học viên ghi danh, không thể thêm QUIZ mới (Khóa thang điểm).', 1;
    END;

    IF @IsDelete = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM deleted AS d
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = d.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50021, N'Khóa học đã có học viên ghi danh, không thể xóa QUIZ (Khóa thang điểm).', 1;
    END;

    IF @IsUpdate = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN deleted  AS d ON d.Assessment_ID = i.Assessment_ID
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
              AND (
                  i.Open_Time    <> d.Open_Time
               OR i.Duration     <> d.Duration
               OR i.Max_Attempts <> d.Max_Attempts
              )
        )
            THROW 50021, N'Khóa học đã có học viên ghi danh, không thể sửa Open_Time, Duration hoặc Max_Attempts (Khóa thang điểm).', 1;
    END;

    -- Open_Time > Creation_Date và DATEADD(MINUTE, Duration, Open_Time) <= Deadline
    IF @IsInsert = 1 OR @IsUpdate = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            WHERE i.Open_Time <= a.Creation_Date
               OR DATEADD(MINUTE, i.Duration, i.Open_Time) > a.Deadline
        )
            THROW 50022, N'Open_Time hoặc khoảng Duration của QUIZ vi phạm Creation_Date / Deadline.', 1;
    END;

    -- Phía QUIZ: không cho giảm Max_Attempts nhỏ hơn Attempt_Order đã phát sinh
    IF @IsUpdate = 1 AND UPDATE(Max_Attempts)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ATTEMPT AS att ON att.Assessment_ID = i.Assessment_ID
            WHERE att.Attempt_Order > i.Max_Attempts
        )
            THROW 50023, N'Không thể giảm Max_Attempts nhỏ hơn số lượt làm bài đã phát sinh.', 1;
    END;

    -- Kiểm tra Publish Integrity nếu khóa Published bị tác động
    DECLARE @PubMsg NVARCHAR(400);
    SELECT TOP (1) @PubMsg = v.Violation_Message
    FROM (
        SELECT DISTINCT a.Course_ID
        FROM (SELECT Assessment_ID FROM inserted UNION SELECT Assessment_ID FROM deleted) AS qz
        JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = qz.Assessment_ID
    ) AS ac
    JOIN dbo.COURSE AS c ON c.Course_ID = ac.Course_ID
    CROSS APPLY dbo.ufn_Course_Publish_Violations(c.Course_ID) AS v
    WHERE c.Publication_Status = N'Published';

    IF @PubMsg IS NOT NULL
        THROW 50024, @PubMsg, 1;
END;
GO

-- =====================================================================
-- 4. Bảng ASSIGNMENT (8A, Rubric Lock, Publish)
-- =====================================================================

CREATE OR ALTER TRIGGER dbo.TRG_ASSIGNMENT_Rules
ON dbo.ASSIGNMENT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @IsInsert BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;
    DECLARE @IsDelete BIT = CASE WHEN EXISTS (SELECT 1 FROM deleted)  AND NOT EXISTS (SELECT 1 FROM inserted) THEN 1 ELSE 0 END;
    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    -- 8A: ASSESSMENT cha phải có Assessment_Type = N'Assignment' và không nằm trong QUIZ
    IF @IsInsert = 1 OR @IsUpdate = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            WHERE a.Assessment_Type <> N'Assignment'
               OR EXISTS (SELECT 1 FROM dbo.QUIZ AS qz WHERE qz.Assessment_ID = i.Assessment_ID)
        )
            THROW 50030, N'Bài đánh giá cha phải có loại ''Assignment'' và không thuộc QUIZ (8A).', 1;
    END;

    -- Khóa thang điểm (Rubric Lock) sau ENROLLMENT
    IF @IsInsert = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50031, N'Khóa học đã có học viên ghi danh, không thể thêm ASSIGNMENT mới (Khóa thang điểm).', 1;
    END;

    IF @IsDelete = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM deleted AS d
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = d.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50031, N'Khóa học đã có học viên ghi danh, không thể xóa ASSIGNMENT (Khóa thang điểm).', 1;
    END;

    IF @IsUpdate = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN deleted  AS d ON d.Assessment_ID = i.Assessment_ID
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
              AND (
                  i.Allow_Late           <> d.Allow_Late
               OR i.Late_Penalty_Percent <> d.Late_Penalty_Percent
              )
        )
            THROW 50031, N'Khóa học đã có học viên ghi danh, không thể sửa chính sách nộp muộn (Khóa thang điểm).', 1;
    END;

    -- Kiểm tra Publish Integrity nếu khóa Published bị tác động
    DECLARE @PubMsg NVARCHAR(400);
    SELECT TOP (1) @PubMsg = v.Violation_Message
    FROM (
        SELECT DISTINCT a.Course_ID
        FROM (SELECT Assessment_ID FROM inserted UNION SELECT Assessment_ID FROM deleted) AS asg
        JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = asg.Assessment_ID
    ) AS ac
    JOIN dbo.COURSE AS c ON c.Course_ID = ac.Course_ID
    CROSS APPLY dbo.ufn_Course_Publish_Violations(c.Course_ID) AS v
    WHERE c.Publication_Status = N'Published';

    IF @PubMsg IS NOT NULL
        THROW 50032, @PubMsg, 1;
END;
GO

-- =====================================================================
-- 5. Bảng QUESTION (Rubric Lock, Publish)
-- =====================================================================

CREATE OR ALTER TRIGGER dbo.TRG_QUESTION_Rules
ON dbo.QUESTION
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @IsInsert BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;
    DECLARE @IsDelete BIT = CASE WHEN EXISTS (SELECT 1 FROM deleted)  AND NOT EXISTS (SELECT 1 FROM inserted) THEN 1 ELSE 0 END;
    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    -- Bất biến khóa chính (Assessment_ID, Question_Order)
    IF @IsUpdate = 1 AND (UPDATE(Question_Order) OR UPDATE(Assessment_ID))
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM deleted AS d
            WHERE NOT EXISTS (
                SELECT 1
                FROM inserted AS i
                WHERE i.Assessment_ID  = d.Assessment_ID
                  AND i.Question_Order = d.Question_Order
            )
        )
            THROW 50040, N'Không được phép thay đổi Assessment_ID hoặc Question_Order của câu hỏi.', 1;
    END;

    -- Khóa thang điểm (Rubric Lock) sau ENROLLMENT
    IF @IsInsert = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50041, N'Khóa học đã có học viên ghi danh, không thể thêm câu hỏi mới (Khóa thang điểm).', 1;
    END;

    IF @IsDelete = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM deleted AS d
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = d.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50041, N'Khóa học đã có học viên ghi danh, không thể xóa câu hỏi (Khóa thang điểm).', 1;
    END;

    IF @IsUpdate = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN deleted  AS d ON d.Assessment_ID = i.Assessment_ID AND d.Question_Order = i.Question_Order
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
              AND (i.Points <> d.Points OR i.Question_Type <> d.Question_Type)
        )
            THROW 50041, N'Khóa học đã có học viên ghi danh, không thể sửa Points hoặc Question_Type (Khóa thang điểm).', 1;
    END;

    -- Chặn chuyển Multiple_Choice -> Single_Choice khi câu hỏi đang có > 1 đáp án đúng
    IF @IsUpdate = 1 AND UPDATE(Question_Type)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.QUESTION_OPTION AS qo
              ON qo.Assessment_ID  = i.Assessment_ID
             AND qo.Question_Order = i.Question_Order
            WHERE i.Question_Type = N'Single_Choice'
              AND qo.Is_Correct   = 1
            GROUP BY i.Assessment_ID, i.Question_Order
            HAVING COUNT(*) > 1
        )
            THROW 50042, N'Không thể chuyển câu hỏi sang Single_Choice khi đang có nhiều hơn 1 đáp án đúng.', 1;
    END;

    -- Tổng Points của QUIZ so với Max_Score (Draft <= Max_Score; Published = Max_Score)
    IF @IsInsert = 1 OR @IsDelete = 1 OR UPDATE(Points)
    BEGIN
        DECLARE @AffectedQuizzes TABLE (Assessment_ID VARCHAR(20) PRIMARY KEY);
        INSERT INTO @AffectedQuizzes (Assessment_ID)
        SELECT DISTINCT Assessment_ID FROM inserted
        UNION
        SELECT DISTINCT Assessment_ID FROM deleted;

        IF EXISTS (
            SELECT 1
            FROM @AffectedQuizzes AS aq
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = aq.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            CROSS APPLY (
                SELECT COUNT(*) AS QCount, COALESCE(SUM(CAST(q.Points AS DECIMAL(10, 2))), 0.00) AS TotalPoints
                FROM dbo.QUESTION AS q
                WHERE q.Assessment_ID = a.Assessment_ID
            ) AS qp
            WHERE (c.Publication_Status = N'Draft'     AND qp.TotalPoints > CAST(a.Max_Score AS DECIMAL(10, 2)) + 0.0001)
               OR (c.Publication_Status = N'Published' AND (qp.QCount = 0 OR ABS(qp.TotalPoints - CAST(a.Max_Score AS DECIMAL(10, 2))) > 0.0001))
        )
            THROW 50043, N'Tổng điểm Points các câu hỏi vượt quá hoặc không bằng Max_Score của QUIZ.', 1;
    END;

    -- Kiểm tra Publish Integrity nếu khóa Published bị tác động
    DECLARE @PubMsg NVARCHAR(400);
    SELECT TOP (1) @PubMsg = v.Violation_Message
    FROM (
        SELECT DISTINCT a.Course_ID
        FROM (SELECT Assessment_ID FROM inserted UNION SELECT Assessment_ID FROM deleted) AS q
        JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = q.Assessment_ID
    ) AS ac
    JOIN dbo.COURSE AS c ON c.Course_ID = ac.Course_ID
    CROSS APPLY dbo.ufn_Course_Publish_Violations(c.Course_ID) AS v
    WHERE c.Publication_Status = N'Published';

    IF @PubMsg IS NOT NULL
        THROW 50044, @PubMsg, 1;
END;
GO

-- =====================================================================
-- 6. Bảng QUESTION_OPTION (Rubric Lock, Publish)
-- =====================================================================

CREATE OR ALTER TRIGGER dbo.TRG_QUESTION_OPTION_Rules
ON dbo.QUESTION_OPTION
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @IsInsert BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;
    DECLARE @IsDelete BIT = CASE WHEN EXISTS (SELECT 1 FROM deleted)  AND NOT EXISTS (SELECT 1 FROM inserted) THEN 1 ELSE 0 END;
    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    -- Bất biến khóa chính (Assessment_ID, Question_Order, Option_Order)
    IF @IsUpdate = 1 AND (UPDATE(Option_Order) OR UPDATE(Question_Order) OR UPDATE(Assessment_ID))
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM deleted AS d
            WHERE NOT EXISTS (
                SELECT 1
                FROM inserted AS i
                WHERE i.Assessment_ID  = d.Assessment_ID
                  AND i.Question_Order = d.Question_Order
                  AND i.Option_Order   = d.Option_Order
            )
        )
            THROW 50050, N'Không được phép thay đổi Option_Order hoặc khóa câu hỏi của phương án.', 1;
    END;

    -- Khóa thang điểm (Rubric Lock) sau ENROLLMENT
    IF @IsInsert = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50051, N'Khóa học đã có học viên ghi danh, không thể thêm phương án mới (Khóa thang điểm).', 1;
    END;

    IF @IsDelete = 1
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM deleted AS d
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = d.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
        )
            THROW 50051, N'Khóa học đã có học viên ghi danh, không thể xóa phương án (Khóa thang điểm).', 1;
    END;

    IF @IsUpdate = 1 AND UPDATE(Is_Correct)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted AS i
            JOIN deleted  AS d
              ON d.Assessment_ID  = i.Assessment_ID
             AND d.Question_Order = i.Question_Order
             AND d.Option_Order   = i.Option_Order
            JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = i.Assessment_ID
            JOIN dbo.COURSE AS c ON c.Course_ID = a.Course_ID
            WHERE c.Publication_Status = N'Published'
              AND EXISTS (SELECT 1 FROM dbo.ENROLLMENT AS e WHERE e.Course_ID = c.Course_ID)
              AND i.Is_Correct <> d.Is_Correct
        )
            THROW 50051, N'Khóa học đã có học viên ghi danh, không thể sửa đáp án đúng Is_Correct (Khóa thang điểm).', 1;
    END;

    -- Câu hỏi Single_Choice không được có > 1 phương án Is_Correct = 1
    IF @IsInsert = 1 OR UPDATE(Is_Correct)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM (SELECT DISTINCT Assessment_ID, Question_Order FROM inserted) AS iq
            JOIN dbo.QUESTION AS q
              ON q.Assessment_ID  = iq.Assessment_ID
             AND q.Question_Order = iq.Question_Order
            JOIN dbo.QUESTION_OPTION AS qo
              ON qo.Assessment_ID  = q.Assessment_ID
             AND qo.Question_Order = q.Question_Order
            WHERE q.Question_Type = N'Single_Choice'
              AND qo.Is_Correct   = 1
            GROUP BY q.Assessment_ID, q.Question_Order
            HAVING COUNT(*) > 1
        )
            THROW 50052, N'Câu hỏi Single_Choice chỉ được phép có tối đa 1 phương án đúng.', 1;
    END;

    -- Kiểm tra Publish Integrity nếu khóa Published bị tác động
    DECLARE @PubMsg NVARCHAR(400);
    SELECT TOP (1) @PubMsg = v.Violation_Message
    FROM (
        SELECT DISTINCT a.Course_ID
        FROM (SELECT Assessment_ID, Question_Order FROM inserted UNION SELECT Assessment_ID, Question_Order FROM deleted) AS qo
        JOIN dbo.ASSESSMENT AS a ON a.Assessment_ID = qo.Assessment_ID
    ) AS ac
    JOIN dbo.COURSE AS c ON c.Course_ID = ac.Course_ID
    CROSS APPLY dbo.ufn_Course_Publish_Violations(c.Course_ID) AS v
    WHERE c.Publication_Status = N'Published';

    IF @PubMsg IS NOT NULL
        THROW 50053, @PubMsg, 1;
END;
GO

PRINT N'Đã tạo toàn bộ triggers 04_4_triggers_g01.sql.';
GO
