-- =====================================================================
-- 03 - Toàn bộ 5 Views (Nhâm phụ trách) cho thuộc tính dẫn xuất động và đối chiếu trigger:
--   - V_QUIZ (Close_Time = ASSESSMENT.Deadline)
--   - V_VIEWS_LECTURE (Completion_Status = 'Completed' khi Progress = 100)
--   - V_STUDENT_STATS (Enrolled_Courses_Count, Completed_Courses_Count từ ENROLLMENT)
--   - V_ANSWER_EXPECTED (tính Expected_Earned_Score cho từng ANSWER)
--   - V_ATTEMPT_EXPECTED (tính Expected_Score cho từng ATTEMPT từ ANSWER)
-- =====================================================================
USE BTL2_LMS;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- gop thong tin quiz voi assessment, lay deadline lam close_time
CREATE OR ALTER VIEW dbo.V_QUIZ
AS
SELECT
    a.Assessment_ID,
    a.Assessment_Type,
    a.Assessment_Name,
    a.Creation_Date,
    a.Deadline,
    a.Max_Score,
    a.Passing_Grade,
    a.Weight,
    a.Course_ID,
    a.Section_Order,
    q.Open_Time,
    q.Duration,
    q.Max_Attempts,
    a.Deadline AS Close_Time
FROM dbo.ASSESSMENT AS a
JOIN dbo.QUIZ AS q
  ON q.Assessment_ID = a.Assessment_ID;
GO

-- trang thai xem bai giang (du 100% thi completed)
CREATE OR ALTER VIEW dbo.V_VIEWS_LECTURE
AS
SELECT
    vl.Student_ID,
    vl.Lecture_ID,
    vl.Progress,
    vl.Completion_Date,
    CAST(CASE WHEN vl.Progress = 100 THEN N'Completed' ELSE N'In_Progress' END AS NVARCHAR(20)) AS Completion_Status
FROM dbo.VIEWS_LECTURE AS vl;
GO

-- dem so khoa da dang ky va hoan thanh cua moi sv, dung left join de giu sv chua hoc khoa nao
CREATE OR ALTER VIEW dbo.V_STUDENT_STATS
AS
SELECT
    s.User_ID AS Student_ID,
    SUM(CASE WHEN e.Course_ID IS NOT NULL THEN 1 ELSE 0 END) AS Enrolled_Courses_Count,
    SUM(CASE WHEN e.Academic_Status = N'Completed' THEN 1 ELSE 0 END) AS Completed_Courses_Count
FROM dbo.STUDENT AS s
LEFT JOIN dbo.ENROLLMENT AS e
  ON e.Student_ID = s.User_ID
GROUP BY s.User_ID;
GO

-- diem dung cua tung cau: chon du dap an dung va khong chon thua dap an sai thi an tron points
CREATE OR ALTER VIEW dbo.V_ANSWER_EXPECTED
AS
SELECT
    ans.Assessment_ID,
    ans.Student_ID,
    ans.Attempt_Order,
    ans.Question_Order,
    CAST(
        CASE
            WHEN COALESCE(x.Missed_Correct, 0) = 0
             AND COALESCE(x.Wrong_Picked, 0) = 0
             AND COALESCE(x.Correct_Picked, 0) >= 1
            THEN q.Points
            ELSE 0.00
        END AS DECIMAL(6, 2)
    ) AS Expected_Earned_Score
FROM dbo.ANSWER AS ans
JOIN dbo.QUESTION AS q
  ON q.Assessment_ID = ans.Assessment_ID
 AND q.Question_Order = ans.Question_Order
OUTER APPLY (
    SELECT
        SUM(CASE WHEN qo.Is_Correct = 1 AND ao.Option_Order IS NOT NULL THEN 1 ELSE 0 END) AS Correct_Picked,
        SUM(CASE WHEN qo.Is_Correct = 1 AND ao.Option_Order IS NULL THEN 1 ELSE 0 END) AS Missed_Correct,
        SUM(CASE WHEN qo.Is_Correct = 0 AND ao.Option_Order IS NOT NULL THEN 1 ELSE 0 END) AS Wrong_Picked
    FROM dbo.QUESTION_OPTION AS qo
    LEFT JOIN dbo.ANSWER_OPTION AS ao
      ON ao.Assessment_ID = ans.Assessment_ID
     AND ao.Student_ID = ans.Student_ID
     AND ao.Attempt_Order = ans.Attempt_Order
     AND ao.Question_Order = qo.Question_Order
     AND ao.Option_Order = qo.Option_Order
    WHERE qo.Assessment_ID = ans.Assessment_ID
      AND qo.Question_Order = ans.Question_Order
) AS x;
GO

-- tong diem luot thi cong tu cac cau tra loi
CREATE OR ALTER VIEW dbo.V_ATTEMPT_EXPECTED
AS
SELECT
    att.Assessment_ID,
    att.Student_ID,
    att.Attempt_Order,
    CAST(SUM(CASE WHEN ans.Earned_Score IS NOT NULL THEN ans.Earned_Score ELSE 0.00 END) AS DECIMAL(6, 2)) AS Expected_Score
FROM dbo.ATTEMPT AS att
LEFT JOIN dbo.ANSWER AS ans
  ON ans.Assessment_ID = att.Assessment_ID
 AND ans.Student_ID = att.Student_ID
 AND ans.Attempt_Order = att.Attempt_Order
GROUP BY att.Assessment_ID, att.Student_ID, att.Attempt_Order;
GO
