-- =====================================================================
-- 02_1 - Hàm bảng nội tuyến dùng chung kiểm tra điều kiện xuất bản khóa học:
--   dbo.ufn_Course_Publish_Violations(@Course_ID)
-- Nguồn chân lý duy nhất cho:
--   1. Trigger COURSE (chuyển Draft -> Published, đổi Organization_ID khi Published)
--   2. Trigger trên SECTION / LECTURE / ASSESSMENT / QUIZ / QUESTION / QUESTION_OPTION
--      khi thao tác DML trên khóa học đang ở trạng thái 'Published'
--   3. Thủ tục sp_Update_Course (Mục 2.1) để báo lỗi cụ thể từng điều kiện thiếu
--   4. Giao diện Checklist Xuất bản trên Web App (Mục 3.1 / 3.2)
--
-- Cách dùng trong trigger set-based:
--   SELECT TOP (1) @Msg = v.Violation_Message
--   FROM inserted AS c
--   CROSS APPLY dbo.ufn_Course_Publish_Violations(c.Course_ID) AS v
--   WHERE c.Publication_Status = N'Published';
--
-- Cách dùng trên Web App:
--   SELECT Rule_Code, Object_Ref, Violation_Message
--   FROM dbo.ufn_Course_Publish_Violations(@Course_ID);
-- =====================================================================
USE BTL2_LMS;
GO

CREATE OR ALTER FUNCTION dbo.ufn_Course_Publish_Violations
(
    @Course_ID VARCHAR(50)
)
RETURNS TABLE
AS
RETURN
(
    -- 0. Kiểm tra sự tồn tại của khóa học
    SELECT
        CAST('COURSE_NOT_FOUND' AS VARCHAR(30)) AS Rule_Code,
        CAST(COALESCE(@Course_ID, 'NULL') AS VARCHAR(50)) AS Object_Ref,
        CAST(
            N'Không tìm thấy khóa học ' + ISNULL(CAST(@Course_ID AS NVARCHAR(50)), N'(NULL)') + N'.'
            AS NVARCHAR(400)
        ) AS Violation_Message
    WHERE @Course_ID IS NULL
       OR NOT EXISTS (
           SELECT 1
           FROM dbo.COURSE AS c
           WHERE c.Course_ID = @Course_ID
       )

    UNION ALL

    -- 1. Tổ chức cung cấp phải có giảng viên điều phối hợp lệ
    SELECT
        'COORDINATOR',
        CAST(c.Organization_ID AS VARCHAR(50)),
        N'Tổ chức ' + o.Organization_ID + N' (' + o.Organization_Name
            + N') chưa có giảng viên điều phối hợp lệ.'
    FROM dbo.COURSE AS c
    JOIN dbo.ORGANIZATION AS o
      ON o.Organization_ID = c.Organization_ID
    WHERE c.Course_ID = @Course_ID
      AND (
          o.Coordinator_ID IS NULL
          OR o.Coordinator_Start_Date IS NULL
          OR NOT EXISTS (
              SELECT 1
              FROM dbo.COURSE AS c2
              WHERE c2.Organization_ID = o.Organization_ID
                AND c2.Lecturer_ID = o.Coordinator_ID
          )
          OR o.Coordinator_Start_Date < (
              SELECT MIN(c3.Creation_Date)
              FROM dbo.COURSE AS c3
              WHERE c3.Organization_ID = o.Organization_ID
                AND c3.Lecturer_ID = o.Coordinator_ID
          )
      )

    UNION ALL

    -- 2. Khóa học phải có ít nhất 1 tuần học (SECTION)
    SELECT
        'MIN-SECTION',
        CAST(c.Course_ID AS VARCHAR(50)),
        N'Khóa học ' + c.Course_ID + N' phải có ít nhất 1 tuần học (SECTION) trước khi xuất bản.'
    FROM dbo.COURSE AS c
    WHERE c.Course_ID = @Course_ID
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.SECTION AS s
          WHERE s.Course_ID = c.Course_ID
      )

    UNION ALL

    -- 3. Khóa học phải có ít nhất 1 học liệu (LECTURE)
    SELECT
        'MIN-LECTURE',
        CAST(c.Course_ID AS VARCHAR(50)),
        N'Khóa học ' + c.Course_ID + N' phải có ít nhất 1 học liệu (LECTURE) trước khi xuất bản.'
    FROM dbo.COURSE AS c
    WHERE c.Course_ID = @Course_ID
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.LECTURE AS l
          WHERE l.Course_ID = c.Course_ID
      )

    UNION ALL

    -- 4. Khóa học phải có ít nhất 1 bài đánh giá (ASSESSMENT)
    SELECT
        'MIN-ASSESSMENT',
        CAST(c.Course_ID AS VARCHAR(50)),
        N'Khóa học ' + c.Course_ID + N' phải có ít nhất 1 bài đánh giá (ASSESSMENT) trước khi xuất bản.'
    FROM dbo.COURSE AS c
    WHERE c.Course_ID = @Course_ID
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.ASSESSMENT AS a
          WHERE a.Course_ID = c.Course_ID
      )

    UNION ALL

    -- 5. Tổng trọng số Weight của mọi ASSESSMENT phải trong [0.9999, 1.0000] (không vượt 1.0)
    SELECT
        'WEIGHT-SUM',
        CAST(a.Course_ID AS VARCHAR(50)),
        N'Tổng trọng số Weight các bài đánh giá hiện là '
            + CONVERT(NVARCHAR(20), SUM(CAST(a.Weight AS DECIMAL(10, 4))))
            + N', bắt buộc bằng 1.0000 (chấp nhận làm tròn xuống 0.9999, không vượt 1.0000) khi xuất bản.'
    FROM dbo.ASSESSMENT AS a
    WHERE a.Course_ID = @Course_ID
    GROUP BY a.Course_ID
    HAVING COUNT(*) > 0
       AND (
           SUM(CAST(a.Weight AS DECIMAL(10, 4))) < 0.9999
           OR SUM(CAST(a.Weight AS DECIMAL(10, 4))) > 1.0000
       )

    UNION ALL

    -- 6. 8A toàn phần & rời nhau: Mỗi ASSESSMENT phải có đúng 1 bản ghi lớp con tương ứng trong QUIZ hoặc ASSIGNMENT
    SELECT
        'ASSESSMENT-SUBCLASS',
        CAST(a.Assessment_ID AS VARCHAR(50)),
        N'Bài đánh giá ' + a.Assessment_ID + N' (loại ' + a.Assessment_Type
            + N') chưa có đúng 1 bản ghi lớp con tương ứng trong QUIZ/ASSIGNMENT (8A).'
    FROM dbo.ASSESSMENT AS a
    LEFT JOIN dbo.QUIZ AS qz
           ON qz.Assessment_ID = a.Assessment_ID
    LEFT JOIN dbo.ASSIGNMENT AS asg
           ON asg.Assessment_ID = a.Assessment_ID
    WHERE a.Course_ID = @Course_ID
      AND (
          (a.Assessment_Type = N'Quiz' AND qz.Assessment_ID IS NULL)
          OR (a.Assessment_Type = N'Assignment' AND asg.Assessment_ID IS NULL)
          OR (qz.Assessment_ID IS NOT NULL AND asg.Assessment_ID IS NOT NULL)
      )

    UNION ALL

    -- 7. & 1.2.2: Mỗi QUIZ phải có ít nhất 1 câu hỏi (QUESTION)
    SELECT
        'QUIZ-MIN-QUESTION',
        CAST(a.Assessment_ID AS VARCHAR(50)),
        N'Bài kiểm tra ' + a.Assessment_ID + N' (' + a.Assessment_Name
            + N') phải có ít nhất 1 câu hỏi (QUESTION).'
    FROM dbo.ASSESSMENT AS a
    JOIN dbo.QUIZ AS qz
      ON qz.Assessment_ID = a.Assessment_ID
    WHERE a.Course_ID = @Course_ID
      AND NOT EXISTS (
          SELECT 1
          FROM dbo.QUESTION AS q
          WHERE q.Assessment_ID = qz.Assessment_ID
      )

    UNION ALL

    -- 8. Tổng Points của các câu hỏi trong mỗi QUIZ phải bằng Max_Score (dung sai 0.0001)
    SELECT
        'QUIZ-POINTS',
        CAST(a.Assessment_ID AS VARCHAR(50)),
        N'Bài kiểm tra ' + a.Assessment_ID + N' có tổng điểm câu hỏi ('
            + CONVERT(NVARCHAR(20), SUM(CAST(q.Points AS DECIMAL(10, 2))))
            + N') khác Max_Score (' + CONVERT(NVARCHAR(20), CAST(a.Max_Score AS DECIMAL(10, 2)))
            + N').'
    FROM dbo.ASSESSMENT AS a
    JOIN dbo.QUIZ AS qz
      ON qz.Assessment_ID = a.Assessment_ID
    JOIN dbo.QUESTION AS q
      ON q.Assessment_ID = qz.Assessment_ID
    WHERE a.Course_ID = @Course_ID
    GROUP BY a.Assessment_ID, a.Max_Score
    HAVING COUNT(*) > 0
       AND ABS(SUM(CAST(q.Points AS DECIMAL(10, 2))) - CAST(a.Max_Score AS DECIMAL(10, 2))) > 0.0001

    UNION ALL

    -- 9. Mỗi câu hỏi phải có từ 2 phương án lựa chọn (QUESTION_OPTION) trở lên
    SELECT
        'MIN-OPTIONS',
        CAST(q.Assessment_ID + '#Q' + CAST(q.Question_Order AS VARCHAR(10)) AS VARCHAR(50)),
        N'Câu hỏi ' + q.Assessment_ID + N' #' + CAST(q.Question_Order AS NVARCHAR(10))
            + N' mới có ' + CAST(COUNT(qo.Option_Order) AS NVARCHAR(10))
            + N' phương án, yêu cầu tối thiểu 2 phương án.'
    FROM dbo.ASSESSMENT AS a
    JOIN dbo.QUIZ AS qz
      ON qz.Assessment_ID = a.Assessment_ID
    JOIN dbo.QUESTION AS q
      ON q.Assessment_ID = qz.Assessment_ID
    LEFT JOIN dbo.QUESTION_OPTION AS qo
           ON qo.Assessment_ID = q.Assessment_ID
          AND qo.Question_Order = q.Question_Order
    WHERE a.Course_ID = @Course_ID
    GROUP BY q.Assessment_ID, q.Question_Order
    HAVING COUNT(qo.Option_Order) < 2

    UNION ALL

    -- 10. Single_Choice có đúng 1 đáp án đúng; Multiple_Choice có ít nhất 1 đáp án đúng
    SELECT
        'CORRECT-OPTION',
        CAST(q.Assessment_ID + '#Q' + CAST(q.Question_Order AS VARCHAR(10)) AS VARCHAR(50)),
        N'Câu hỏi ' + q.Assessment_ID + N' #' + CAST(q.Question_Order AS NVARCHAR(10))
            + N' (' + q.Question_Type + N') hiện có '
            + CAST(COUNT(CASE WHEN qo.Is_Correct = 1 THEN 1 END) AS NVARCHAR(10))
            + N' đáp án đúng (không hợp lệ theo ).'
    FROM dbo.ASSESSMENT AS a
    JOIN dbo.QUIZ AS qz
      ON qz.Assessment_ID = a.Assessment_ID
    JOIN dbo.QUESTION AS q
      ON q.Assessment_ID = qz.Assessment_ID
    LEFT JOIN dbo.QUESTION_OPTION AS qo
           ON qo.Assessment_ID = q.Assessment_ID
          AND qo.Question_Order = q.Question_Order
    WHERE a.Course_ID = @Course_ID
    GROUP BY q.Assessment_ID, q.Question_Order, q.Question_Type
    HAVING (
        q.Question_Type = N'Single_Choice'
        AND COUNT(CASE WHEN qo.Is_Correct = 1 THEN 1 END) <> 1
    )
    OR (
        q.Question_Type = N'Multiple_Choice'
        AND COUNT(CASE WHEN qo.Is_Correct = 1 THEN 1 END) < 1
    )
);
GO

PRINT N'Đã tạo hàm dbo.ufn_Course_Publish_Violations.';
GO
