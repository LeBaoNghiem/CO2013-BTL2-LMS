-- =====================================================================
-- 03 - Views cho thuộc tính dẫn xuất động và làm nguồn chuẩn đối chiếu giá trị trigger:
--   - V_QUIZ (Close_Time = ASSESSMENT.Deadline) -- Duy
--   - V_VIEWS_LECTURE (Completion_Status = 'Completed' khi Progress = 100) -- Nguyên
--   - V_STUDENT_STATS (Enrolled_Courses_Count, Completed_Courses_Count từ ENROLLMENT) -- Bảo
--   - V_ANSWER_EXPECTED (tính Expected_Earned_Score cho từng ANSWER) -- Nhâm
--   - V_ATTEMPT_EXPECTED (tính Expected_Score cho từng ATTEMPT từ ANSWER) -- Nhâm
-- =====================================================================
USE BTL2_LMS;
GO
