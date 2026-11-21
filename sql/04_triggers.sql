-- =====================================================================
-- 04 - Trigger (câu 1.1 và 2.2), tách đơn chủ sở hữu 1 bảng = 1 file (04_1..04_5):
--   - 04_1_triggers_g05.sql (COURSE, ORGANIZATION):
-- COURSE CRUD/Publish (ufn_Course_Publish_Violations), khóa đổi Lecturer_ID sau chấm, hai phía
--   - 04_2_triggers_g04.sql (ATTEMPT, ANSWER, ANSWER_OPTION):
-- Câu 2.2.2 (ANSWER.Earned_Score -> ATTEMPT.Score + guard theo View), phía ATTEMPT, 
--   - 04_3_triggers_g02.sql (ENROLLMENT, FINANCIAL_AID, PREREQUISITE, VIEWS_LECTURE, SECTION, LECTURE):
-- Câu 2.2.1 (ENROLLMENT ), (In_Progress -> Completed|Dropped, gọi 2.4b, khóa sau CERTIFICATE),
-- CTE chu trình PREREQUISITE & khóa sau enroll, chiều ngược, SECTION/LECTURE TVF
--   - 04_4_triggers_g01.sql ([USER], STUDENT, LECTURER, [ADMIN], ASSESSMENT, QUIZ, ASSIGNMENT, QUESTION, QUESTION_OPTION):
-- Trigger 8A (USER/ASSESSMENT), phía QUIZ, SUM(Points), SUM(Weight),
--       khóa thang điểm khi khóa Published đã có ENROLLMENT
--   - 04_5_triggers_g03.sql (CERTIFICATE, SUBMISSION):
-- trên CERTIFICATE (gọi 2.4b = ELIGIBLE & CourseCompletionTime), SUBMISSION & bất biến chấm bài
-- Lưu ý [21/11 BTL2]: chỉ lưu 2 cột dẫn xuất (Earned_Score -> Score); trigger tính điểm không tự chuyển Academic_Status sang 'Completed'.
-- =====================================================================
USE BTL2_LMS;
GO
