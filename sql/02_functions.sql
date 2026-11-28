-- =====================================================================
-- 02 - Hàm (Ngô Gia Bảo):
--   1. dbo.ufn_Effective_Grade
--   2. dbo.ufn_Calc_Final_Score (Mục 2.4a — CURSOR, IF, WHILE)
--   3. dbo.ufn_Check_Certificate_Eligible (Mục 2.4b — CURSOR, IF, WHILE)
-- =====================================================================
USE BTL2_LMS;
GO

-- ---------------------------------------------------------------------
-- 1. Hàm tính điểm hiệu dụng sau trừ phạt nộp muộn
--    Trả -1.00 nếu tham số NULL, @Grade < 0 hoặc không tồn tại ASSIGNMENT.
-- ---------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.ufn_Effective_Grade
(
    @Assessment_ID VARCHAR(20),
    @Grade         DECIMAL(6, 2),
    @Submit_Time   DATETIME2(0)
)
RETURNS DECIMAL(6, 2)
AS
BEGIN
    IF @Assessment_ID IS NULL OR @Grade IS NULL OR @Submit_Time IS NULL OR @Grade < 0
        RETURN CAST(-1.00 AS DECIMAL(6, 2));

    DECLARE @Deadline             DATETIME2(0);
    DECLARE @Late_Penalty_Percent DECIMAL(5, 2);

    SELECT
        @Deadline             = a.Deadline,
        @Late_Penalty_Percent = asg.Late_Penalty_Percent
    FROM dbo.ASSESSMENT AS a
    JOIN dbo.ASSIGNMENT AS asg
      ON asg.Assessment_ID = a.Assessment_ID
    WHERE a.Assessment_ID = @Assessment_ID;

    IF @Deadline IS NULL
        RETURN CAST(-1.00 AS DECIMAL(6, 2));

    IF @Submit_Time <= @Deadline
        RETURN @Grade;

    RETURN CAST(@Grade * (1.0 - @Late_Penalty_Percent / 100.0) AS DECIMAL(6, 2));
END;
GO

-- ---------------------------------------------------------------------
-- 2. Mục 2.4a: Hàm tính điểm tổng kết khóa học Final_Score
--    Trả -1.0000 nếu tham số NULL hoặc chưa có ENROLLMENT.
--    Dùng CURSOR + WHILE + IF duyệt qua mọi ASSESSMENT của khóa học.
-- ---------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.ufn_Calc_Final_Score
(
    @Student_ID VARCHAR(20),
    @Course_ID  VARCHAR(20)
)
RETURNS DECIMAL(5, 4)
AS
BEGIN
    IF @Student_ID IS NULL OR @Course_ID IS NULL
        RETURN CAST(-1.0000 AS DECIMAL(5, 4));

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.ENROLLMENT
        WHERE Student_ID = @Student_ID
          AND Course_ID  = @Course_ID
    )
        RETURN CAST(-1.0000 AS DECIMAL(5, 4));

    DECLARE @Final_Score     DECIMAL(10, 6) = 0.0;
    DECLARE @Assessment_ID   VARCHAR(20);
    DECLARE @Assessment_Type NVARCHAR(20);
    DECLARE @Max_Score       DECIMAL(6, 2);
    DECLARE @Weight          DECIMAL(5, 4);

    DECLARE @ScoreResult     DECIMAL(6, 2);
    DECLARE @RawGrade        DECIMAL(6, 2);
    DECLARE @Submit_Time     DATETIME2(0);

    DECLARE cur_Asm CURSOR LOCAL FAST_FORWARD FOR
        SELECT Assessment_ID, Assessment_Type, Max_Score, Weight
        FROM dbo.ASSESSMENT
        WHERE Course_ID = @Course_ID;

    OPEN cur_Asm;
    FETCH NEXT FROM cur_Asm INTO @Assessment_ID, @Assessment_Type, @Max_Score, @Weight;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @ScoreResult = 0.00;

        IF @Assessment_Type = N'Quiz'
        BEGIN
            SELECT @ScoreResult = COALESCE(MAX(Score), 0.00)
            FROM dbo.ATTEMPT
            WHERE Assessment_ID = @Assessment_ID
              AND Student_ID    = @Student_ID
              AND Submit_Time IS NOT NULL;
        END
        ELSE IF @Assessment_Type = N'Assignment'
        BEGIN
            SET @RawGrade    = NULL;
            SET @Submit_Time = NULL;

            SELECT TOP (1)
                @RawGrade    = Grade,
                @Submit_Time = Submit_Time
            FROM dbo.SUBMISSION
            WHERE Assessment_ID = @Assessment_ID
              AND Student_ID    = @Student_ID
              AND Grade IS NOT NULL
            ORDER BY Submission_Order DESC;

            IF @RawGrade IS NOT NULL
            BEGIN
                SET @ScoreResult = dbo.ufn_Effective_Grade(@Assessment_ID, @RawGrade, @Submit_Time);
                IF @ScoreResult < 0 SET @ScoreResult = 0.00;
            END
        END

        IF @Max_Score > 0
            SET @Final_Score = @Final_Score + (CAST(@Weight AS DECIMAL(10, 6)) * (CAST(@ScoreResult AS DECIMAL(10, 6)) / CAST(@Max_Score AS DECIMAL(10, 6))));

        FETCH NEXT FROM cur_Asm INTO @Assessment_ID, @Assessment_Type, @Max_Score, @Weight;
    END

    CLOSE cur_Asm;
    DEALLOCATE cur_Asm;

    IF @Final_Score < 0.0 SET @Final_Score = 0.0;
    IF @Final_Score > 1.0 SET @Final_Score = 1.0;

    RETURN CAST(ROUND(@Final_Score, 4) AS DECIMAL(5, 4));
END;
GO

-- ---------------------------------------------------------------------
-- 3. Mục 2.4b: Hàm kiểm tra điều kiện hoàn thành & cấp chứng chỉ
--    Thứ tự kiểm:
--      0. Validate tham số & ENROLLMENT -> N'INVALID: ...'
--      1. Academic_Status <> N'Dropped'
--      2. CURSOR + IF + WHILE kiểm toàn bộ LECTURE (Progress=100)
--         và toàn bộ ASSESSMENT (ScoreResult >= Passing_Grade)
--      3. Gọi ufn_Calc_Final_Score >= COURSE.Passing_Score
--      4. Kiểm cuối Enrollment_Type = N'Audit' -> N'AUDIT_ONLY: ...'
--      5. Đạt cả 4 -> N'ELIGIBLE'
-- ---------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.ufn_Check_Certificate_Eligible
(
    @Student_ID VARCHAR(20),
    @Course_ID  VARCHAR(20)
)
RETURNS NVARCHAR(200)
AS
BEGIN
    IF @Student_ID IS NULL OR @Course_ID IS NULL
        RETURN N'INVALID: Thiếu tham số Student_ID hoặc Course_ID.';

    DECLARE @Enrollment_Type NVARCHAR(20);
    DECLARE @Academic_Status NVARCHAR(20);
    DECLARE @Passing_Score   DECIMAL(5, 4);

    SELECT
        @Enrollment_Type = e.Enrollment_Type,
        @Academic_Status = e.Academic_Status,
        @Passing_Score   = c.Passing_Score
    FROM dbo.ENROLLMENT AS e
    JOIN dbo.COURSE AS c
      ON c.Course_ID = e.Course_ID
    WHERE e.Student_ID = @Student_ID
      AND e.Course_ID  = @Course_ID;

    IF @Enrollment_Type IS NULL
        RETURN N'INVALID: Không tìm thấy bản ghi ghi danh cho cặp học viên và khóa học này.';

    -- 1. Kiểm trạng thái Dropped
    IF @Academic_Status = N'Dropped'
        RETURN N'Học viên đã hủy ghi danh (Dropped), không đủ điều kiện hoàn thành.';

    -- 2a. Con trỏ 1: Kiểm tra 100% học liệu LECTURE
    DECLARE @Unfinished_Lectures INT = 0;
    DECLARE @Lecture_ID          VARCHAR(20);
    DECLARE @Progress            INT;

    DECLARE cur_Lec CURSOR LOCAL FAST_FORWARD FOR
        SELECT Lecture_ID
        FROM dbo.LECTURE
        WHERE Course_ID = @Course_ID;

    OPEN cur_Lec;
    FETCH NEXT FROM cur_Lec INTO @Lecture_ID;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Progress = NULL;
        SELECT @Progress = Progress
        FROM dbo.VIEWS_LECTURE
        WHERE Student_ID = @Student_ID
          AND Lecture_ID = @Lecture_ID;

        IF @Progress IS NULL OR @Progress < 100
            SET @Unfinished_Lectures = @Unfinished_Lectures + 1;

        FETCH NEXT FROM cur_Lec INTO @Lecture_ID;
    END

    CLOSE cur_Lec;
    DEALLOCATE cur_Lec;

    IF @Unfinished_Lectures > 0
        RETURN CONCAT(N'Chưa hoàn thành toàn bộ học liệu (còn ', @Unfinished_Lectures, N' bài giảng chưa đạt 100%).');

    -- 2b. Con trỏ 2: Kiểm tra đạt Passing_Grade ở mọi ASSESSMENT
    DECLARE @Failed_Assessments INT = 0;
    DECLARE @First_Failed_Asm   VARCHAR(20) = NULL;
    DECLARE @Assessment_ID      VARCHAR(20);
    DECLARE @Assessment_Type    NVARCHAR(20);
    DECLARE @Passing_Grade      DECIMAL(6, 2);
    DECLARE @ScoreResult        DECIMAL(6, 2);
    DECLARE @RawGrade           DECIMAL(6, 2);
    DECLARE @Submit_Time        DATETIME2(0);

    DECLARE cur_AsmCheck CURSOR LOCAL FAST_FORWARD FOR
        SELECT Assessment_ID, Assessment_Type, Passing_Grade
        FROM dbo.ASSESSMENT
        WHERE Course_ID = @Course_ID;

    OPEN cur_AsmCheck;
    FETCH NEXT FROM cur_AsmCheck INTO @Assessment_ID, @Assessment_Type, @Passing_Grade;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @ScoreResult = 0.00;

        IF @Assessment_Type = N'Quiz'
        BEGIN
            SELECT @ScoreResult = COALESCE(MAX(Score), 0.00)
            FROM dbo.ATTEMPT
            WHERE Assessment_ID = @Assessment_ID
              AND Student_ID    = @Student_ID
              AND Submit_Time IS NOT NULL;
        END
        ELSE IF @Assessment_Type = N'Assignment'
        BEGIN
            SET @RawGrade    = NULL;
            SET @Submit_Time = NULL;

            SELECT TOP (1)
                @RawGrade    = Grade,
                @Submit_Time = Submit_Time
            FROM dbo.SUBMISSION
            WHERE Assessment_ID = @Assessment_ID
              AND Student_ID    = @Student_ID
              AND Grade IS NOT NULL
            ORDER BY Submission_Order DESC;

            IF @RawGrade IS NOT NULL
            BEGIN
                SET @ScoreResult = dbo.ufn_Effective_Grade(@Assessment_ID, @RawGrade, @Submit_Time);
                IF @ScoreResult < 0 SET @ScoreResult = 0.00;
            END
        END

        IF @ScoreResult < @Passing_Grade
        BEGIN
            SET @Failed_Assessments = @Failed_Assessments + 1;
            IF @First_Failed_Asm IS NULL SET @First_Failed_Asm = @Assessment_ID;
        END

        FETCH NEXT FROM cur_AsmCheck INTO @Assessment_ID, @Assessment_Type, @Passing_Grade;
    END

    CLOSE cur_AsmCheck;
    DEALLOCATE cur_AsmCheck;

    IF @Failed_Assessments > 0
        RETURN CONCAT(N'Chưa đạt điểm tối thiểu ở ', @Failed_Assessments, N' bài đánh giá (ví dụ: ', @First_Failed_Asm, N').');

    -- 3. Gọi lại 2.4a kiểm tra Final_Score >= Passing_Score
    DECLARE @Final_Score DECIMAL(5, 4) = dbo.ufn_Calc_Final_Score(@Student_ID, @Course_ID);
    IF @Final_Score < @Passing_Score
        RETURN CONCAT(N'Điểm tổng kết (', CAST(@Final_Score AS NVARCHAR(10)), N') chưa đạt ngưỡng khóa học (', CAST(@Passing_Score AS NVARCHAR(10)), N').');

    -- 4. Kiểm tra hình thức ghi danh Audit (đặt cuối cùng để ENROLLMENT -> Completed vẫn nhận AUDIT_ONLY)
    IF @Enrollment_Type = N'Audit'
        RETURN N'AUDIT_ONLY: Đủ điều kiện học thuật nhưng Audit không được cấp chứng chỉ.';

    -- 5. Đạt cả 4 điều kiện
    RETURN N'ELIGIBLE';
END;
GO

PRINT N'Đã tạo 3 hàm trong 02_functions.sql.';
GO