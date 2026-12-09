USE BTL2_LMS;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- khi them/sua/xoa lua chon: chan neu bai da nop hoac single_choice chon > 1, xong tinh lai earned_score
CREATE OR ALTER TRIGGER dbo.trg_ANSWER_OPTION_Score
ON dbo.ANSWER_OPTION
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @Msg NVARCHAR(2048);
    DECLARE @Keys TABLE (
        Assessment_ID  VARCHAR(20) NOT NULL,
        Student_ID     VARCHAR(20) NOT NULL,
        Attempt_Order  INT         NOT NULL,
        Question_Order INT         NOT NULL,
        PRIMARY KEY (Assessment_ID, Student_ID, Attempt_Order, Question_Order)
    );

    INSERT INTO @Keys (Assessment_ID, Student_ID, Attempt_Order, Question_Order)
    SELECT Assessment_ID, Student_ID, Attempt_Order, Question_Order FROM inserted
    UNION
    SELECT Assessment_ID, Student_ID, Attempt_Order, Question_Order FROM deleted;

    SELECT TOP (1) @Msg = CONCAT(N'Lượt thi (', k.Assessment_ID, N', ', k.Student_ID, N', ', k.Attempt_Order,
                                 N') đã nộp bài, không được thay đổi phương án đã chọn.')
    FROM @Keys AS k
    JOIN dbo.ATTEMPT AS att
      ON att.Assessment_ID = k.Assessment_ID
     AND att.Student_ID = k.Student_ID
     AND att.Attempt_Order = k.Attempt_Order
    WHERE att.Submit_Time IS NOT NULL;
    IF @Msg IS NOT NULL THROW 51601, @Msg, 1;

    SELECT TOP (1) @Msg = CONCAT(N'Câu ', k.Question_Order, N' của ', k.Assessment_ID,
                                 N' là Single_Choice nên chỉ được chọn tối đa 1 phương án.')
    FROM @Keys AS k
    JOIN dbo.QUESTION AS q
      ON q.Assessment_ID = k.Assessment_ID
     AND q.Question_Order = k.Question_Order
    WHERE q.Question_Type = N'Single_Choice'
      AND (
          SELECT COUNT(*)
          FROM dbo.ANSWER_OPTION AS ao
          WHERE ao.Assessment_ID = k.Assessment_ID
            AND ao.Student_ID = k.Student_ID
            AND ao.Attempt_Order = k.Attempt_Order
            AND ao.Question_Order = k.Question_Order
      ) > 1;
    IF @Msg IS NOT NULL THROW 51602, @Msg, 1;

    UPDATE ans
    SET Earned_Score = v.Expected_Earned_Score
    FROM dbo.ANSWER AS ans
    JOIN @Keys AS k
      ON k.Assessment_ID = ans.Assessment_ID
     AND k.Student_ID = ans.Student_ID
     AND k.Attempt_Order = ans.Attempt_Order
     AND k.Question_Order = ans.Question_Order
    JOIN dbo.V_ANSWER_EXPECTED AS v
      ON v.Assessment_ID = ans.Assessment_ID
     AND v.Student_ID = ans.Student_ID
     AND v.Attempt_Order = ans.Attempt_Order
     AND v.Question_Order = ans.Question_Order
    WHERE ans.Earned_Score <> v.Expected_Earned_Score;
END;
GO

-- dung instead of de chan sua khoa hoac xoa answer tren bai da nop truoc khi sql server check fk
CREATE OR ALTER TRIGGER dbo.trg_ANSWER_Lock
ON dbo.ANSWER
INSTEAD OF UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @Msg NVARCHAR(2048);

    SELECT TOP (1) @Msg = CONCAT(N'Lượt thi (', d.Assessment_ID, N', ', d.Student_ID, N', ', d.Attempt_Order,
                                 N') đã nộp bài, không được sửa hoặc xóa câu trả lời.')
    FROM deleted AS d
    JOIN dbo.ATTEMPT AS att
      ON att.Assessment_ID = d.Assessment_ID
     AND att.Student_ID = d.Student_ID
     AND att.Attempt_Order = d.Attempt_Order
    WHERE att.Submit_Time IS NOT NULL;

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        IF UPDATE(Assessment_ID) OR UPDATE(Student_ID) OR UPDATE(Attempt_Order) OR UPDATE(Question_Order)
        BEGIN
            IF @Msg IS NOT NULL THROW 51611, @Msg, 1;
            THROW 51612, N'Không được thay đổi khóa (Assessment_ID, Student_ID, Attempt_Order, Question_Order) của ANSWER.', 1;
        END;

        UPDATE ans
        SET Earned_Score = i.Earned_Score
        FROM dbo.ANSWER AS ans
        JOIN inserted AS i
          ON i.Assessment_ID = ans.Assessment_ID
         AND i.Student_ID = ans.Student_ID
         AND i.Attempt_Order = ans.Attempt_Order
         AND i.Question_Order = ans.Question_Order;
    END
    ELSE
    BEGIN
        IF @Msg IS NOT NULL THROW 51611, @Msg, 1;

        DELETE ans
        FROM dbo.ANSWER AS ans
        JOIN deleted AS d
          ON d.Assessment_ID = ans.Assessment_ID
         AND d.Student_ID = ans.Student_ID
         AND d.Attempt_Order = ans.Attempt_Order
         AND d.Question_Order = ans.Question_Order;
    END;
END;
GO

-- chan sua earned_score lech voi v_answer_expected, sau do cap nhat lai attempt.score
CREATE OR ALTER TRIGGER dbo.trg_ANSWER_Score
ON dbo.ANSWER
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted) RETURN;

    DECLARE @Msg NVARCHAR(2048);

    IF NOT EXISTS (SELECT 1 FROM deleted) OR NOT EXISTS (SELECT 1 FROM inserted)
    BEGIN
        SELECT TOP (1) @Msg = CONCAT(N'Lượt thi (', x.Assessment_ID, N', ', x.Student_ID, N', ', x.Attempt_Order,
                                     N') đã nộp bài, không được thêm hoặc xóa câu trả lời.')
        FROM (
            SELECT Assessment_ID, Student_ID, Attempt_Order FROM inserted
            UNION
            SELECT Assessment_ID, Student_ID, Attempt_Order FROM deleted
        ) AS x
        JOIN dbo.ATTEMPT AS att
          ON att.Assessment_ID = x.Assessment_ID
         AND att.Student_ID = x.Student_ID
         AND att.Attempt_Order = x.Attempt_Order
        WHERE att.Submit_Time IS NOT NULL;
        IF @Msg IS NOT NULL THROW 51621, @Msg, 1;
    END;

    SELECT TOP (1) @Msg = CONCAT(N'Earned_Score của câu ', i.Question_Order, N' trong lượt (', i.Assessment_ID, N', ',
                                 i.Student_ID, N', ', i.Attempt_Order, N') phải bằng ', v.Expected_Earned_Score,
                                 N' theo phương án đã chọn, không được ghi trực tiếp ', i.Earned_Score, N'.')
    FROM inserted AS i
    JOIN dbo.V_ANSWER_EXPECTED AS v
      ON v.Assessment_ID = i.Assessment_ID
     AND v.Student_ID = i.Student_ID
     AND v.Attempt_Order = i.Attempt_Order
     AND v.Question_Order = i.Question_Order
    WHERE i.Earned_Score <> v.Expected_Earned_Score;
    IF @Msg IS NOT NULL THROW 51622, @Msg, 1;

    UPDATE att
    SET Score = v.Expected_Score
    FROM dbo.ATTEMPT AS att
    JOIN (
        SELECT Assessment_ID, Student_ID, Attempt_Order FROM inserted
        UNION
        SELECT Assessment_ID, Student_ID, Attempt_Order FROM deleted
    ) AS k
      ON k.Assessment_ID = att.Assessment_ID
     AND k.Student_ID = att.Student_ID
     AND k.Attempt_Order = att.Attempt_Order
    JOIN dbo.V_ATTEMPT_EXPECTED AS v
      ON v.Assessment_ID = att.Assessment_ID
     AND v.Student_ID = att.Student_ID
     AND v.Attempt_Order = att.Attempt_Order
    WHERE att.Score <> v.Expected_Score;
END;
GO

-- kiem tra bang attempt: khoa pk, bao ve cot score va check rb-11 / rb-16
CREATE OR ALTER TRIGGER dbo.trg_ATTEMPT_Check
ON dbo.ATTEMPT
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    DECLARE @Msg NVARCHAR(2048);
    DECLARE @IsInsert BIT = CASE WHEN EXISTS (SELECT 1 FROM deleted) THEN 0 ELSE 1 END;

    IF @IsInsert = 0 AND (UPDATE(Assessment_ID) OR UPDATE(Student_ID) OR UPDATE(Attempt_Order))
        THROW 51631, N'Không được thay đổi khóa (Assessment_ID, Student_ID, Attempt_Order) của lượt thi.', 1;

    -- doi chieu score voi v_attempt_expected va chan sua gio thi sau khi da nop
    IF UPDATE(Score)
    BEGIN
        SELECT TOP (1) @Msg = CONCAT(N'Score của lượt (', i.Assessment_ID, N', ', i.Student_ID, N', ', i.Attempt_Order,
                                     N') phải bằng tổng Earned_Score = ', v.Expected_Score,
                                     N', không được ghi trực tiếp ', i.Score, N'.')
        FROM inserted AS i
        JOIN dbo.V_ATTEMPT_EXPECTED AS v
          ON v.Assessment_ID = i.Assessment_ID
         AND v.Student_ID = i.Student_ID
         AND v.Attempt_Order = i.Attempt_Order
        WHERE i.Score <> v.Expected_Score;
        IF @Msg IS NOT NULL THROW 51632, @Msg, 1;
    END;

    IF @IsInsert = 0 AND (UPDATE(Start_Time) OR UPDATE(Submit_Time))
       AND EXISTS (
           SELECT 1
           FROM inserted AS i
           JOIN deleted AS d
             ON d.Assessment_ID = i.Assessment_ID
            AND d.Student_ID = i.Student_ID
            AND d.Attempt_Order = i.Attempt_Order
           WHERE d.Submit_Time IS NOT NULL
             AND (i.Start_Time <> d.Start_Time OR i.Submit_Time IS NULL OR i.Submit_Time <> d.Submit_Time)
       )
        THROW 51633, N'Lượt thi đã nộp, không được sửa Start_Time hoặc Submit_Time.', 1;

    -- dieu kien khi bat dau luot thi: dang in_progress, trong khung gio mo quiz va khong vuot max_attempts
    IF @IsInsert = 1 OR UPDATE(Start_Time)
    BEGIN
        SELECT TOP (1) @Msg = CONCAT(N'Học viên ', i.Student_ID, N' chưa ghi danh hoặc không còn ở trạng thái In_Progress trong khóa ',
                                     a.Course_ID, N' nên không được làm ', i.Assessment_ID, N'.')
        FROM inserted AS i
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        LEFT JOIN dbo.ENROLLMENT AS e
          ON e.Student_ID = i.Student_ID
         AND e.Course_ID = a.Course_ID
        WHERE e.Student_ID IS NULL OR e.Academic_Status <> N'In_Progress';
        IF @Msg IS NOT NULL THROW 51634, @Msg, 1;

        SELECT TOP (1) @Msg = CONCAT(N'Start_Time ', CONVERT(VARCHAR(19), i.Start_Time, 120),
                                     N' sớm hơn ngày ghi danh ', CONVERT(VARCHAR(10), e.Enrollment_Date, 120), N'.')
        FROM inserted AS i
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        JOIN dbo.ENROLLMENT AS e
          ON e.Student_ID = i.Student_ID
         AND e.Course_ID = a.Course_ID
        WHERE i.Start_Time < CAST(e.Enrollment_Date AS DATETIME2(0));
        IF @Msg IS NOT NULL THROW 51635, @Msg, 1;

        SELECT TOP (1) @Msg = CONCAT(N'Start_Time của ', i.Assessment_ID, N' phải nằm trong [',
                                     CONVERT(VARCHAR(19), q.Open_Time, 120), N', ', CONVERT(VARCHAR(19), a.Deadline, 120), N').')
        FROM inserted AS i
        JOIN dbo.QUIZ AS q
          ON q.Assessment_ID = i.Assessment_ID
        JOIN dbo.ASSESSMENT AS a
          ON a.Assessment_ID = i.Assessment_ID
        WHERE i.Start_Time < q.Open_Time OR i.Start_Time >= a.Deadline;
        IF @Msg IS NOT NULL THROW 51636, @Msg, 1;

        SELECT TOP (1) @Msg = CONCAT(i.Assessment_ID, N' chỉ cho phép tối đa ', q.Max_Attempts,
                                     N' lượt, không thể tạo lượt thứ ', i.Attempt_Order, N'.')
        FROM inserted AS i
        JOIN dbo.QUIZ AS q
          ON q.Assessment_ID = i.Assessment_ID
        WHERE i.Attempt_Order > q.Max_Attempts;
        IF @Msg IS NOT NULL THROW 51637, @Msg, 1;
    END;

    -- luot thi moi phai chua nop: tao luot, chon dap an roi moi cap nhat submit_time
    IF @IsInsert = 1 AND EXISTS (SELECT 1 FROM inserted WHERE Submit_Time IS NOT NULL)
        THROW 51642, N'Lượt thi mới phải có Submit_Time = NULL: tạo lượt, chọn đáp án rồi mới cập nhật Submit_Time để nộp bài.', 1;

    -- dieu kien khi nop bai: khong qua deadline, dung duration tinh theo dateadd va khong co answer bo trong
    IF @IsInsert = 1 OR UPDATE(Submit_Time)
    BEGIN
        DECLARE @Submitted TABLE (
            Assessment_ID VARCHAR(20)  NOT NULL,
            Student_ID    VARCHAR(20)  NOT NULL,
            Attempt_Order INT          NOT NULL,
            Start_Time    DATETIME2(0) NOT NULL,
            Submit_Time   DATETIME2(0) NOT NULL,
            PRIMARY KEY (Assessment_ID, Student_ID, Attempt_Order)
        );

        INSERT INTO @Submitted (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time)
        SELECT i.Assessment_ID, i.Student_ID, i.Attempt_Order, i.Start_Time, i.Submit_Time
        FROM inserted AS i
        LEFT JOIN deleted AS d
          ON d.Assessment_ID = i.Assessment_ID
         AND d.Student_ID = i.Student_ID
         AND d.Attempt_Order = i.Attempt_Order
        WHERE i.Submit_Time IS NOT NULL
          AND d.Submit_Time IS NULL;

        IF EXISTS (SELECT 1 FROM @Submitted)
        BEGIN
            SELECT TOP (1) @Msg = CONCAT(N'Học viên ', s.Student_ID, N' không còn ở trạng thái In_Progress nên không được nộp ',
                                         s.Assessment_ID, N'.')
            FROM @Submitted AS s
            JOIN dbo.ASSESSMENT AS a
              ON a.Assessment_ID = s.Assessment_ID
            LEFT JOIN dbo.ENROLLMENT AS e
              ON e.Student_ID = s.Student_ID
             AND e.Course_ID = a.Course_ID
            WHERE e.Student_ID IS NULL OR e.Academic_Status <> N'In_Progress';
            IF @Msg IS NOT NULL THROW 51638, @Msg, 1;

            SELECT TOP (1) @Msg = CONCAT(N'Submit_Time ', CONVERT(VARCHAR(19), s.Submit_Time, 120),
                                         N' vượt quá Deadline ', CONVERT(VARCHAR(19), a.Deadline, 120), N' của ', s.Assessment_ID, N'.')
            FROM @Submitted AS s
            JOIN dbo.ASSESSMENT AS a
              ON a.Assessment_ID = s.Assessment_ID
            WHERE s.Submit_Time > a.Deadline;
            IF @Msg IS NOT NULL THROW 51639, @Msg, 1;

            SELECT TOP (1) @Msg = CONCAT(N'Submit_Time ', CONVERT(VARCHAR(19), s.Submit_Time, 120),
                                         N' vượt quá thời lượng ', q.Duration, N' phút tính từ Start_Time ',
                                         CONVERT(VARCHAR(19), s.Start_Time, 120), N'.')
            FROM @Submitted AS s
            JOIN dbo.QUIZ AS q
              ON q.Assessment_ID = s.Assessment_ID
            WHERE s.Submit_Time > DATEADD(MINUTE, q.Duration, s.Start_Time);
            IF @Msg IS NOT NULL THROW 51640, @Msg, 1;

            SELECT TOP (1) @Msg = CONCAT(N'Câu ', ans.Question_Order, N' của lượt (', s.Assessment_ID, N', ',
                                         s.Student_ID, N', ', s.Attempt_Order, N') chưa chọn phương án nào, không thể nộp bài.')
            FROM @Submitted AS s
            JOIN dbo.ANSWER AS ans
              ON ans.Assessment_ID = s.Assessment_ID
             AND ans.Student_ID = s.Student_ID
             AND ans.Attempt_Order = s.Attempt_Order
            WHERE NOT EXISTS (
                SELECT 1
                FROM dbo.ANSWER_OPTION AS ao
                WHERE ao.Assessment_ID = ans.Assessment_ID
                  AND ao.Student_ID = ans.Student_ID
                  AND ao.Attempt_Order = ans.Attempt_Order
                  AND ao.Question_Order = ans.Question_Order
            );
            IF @Msg IS NOT NULL THROW 51641, @Msg, 1;
        END;
    END;
END;
GO
