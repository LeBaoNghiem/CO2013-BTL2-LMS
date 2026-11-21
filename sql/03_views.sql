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
