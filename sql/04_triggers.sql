-- =====================================================================
-- 04 - Trigger (câu 1.1 và 2.2), tách theo thành viên (04_1..04_5) để chạy theo thứ tự:
-- - 04_1_triggers_g05.sql: COURSE CRUD/Publish guard (dùng ufn_Course_Publish_Violations), hai phía
--   - 04_2_triggers_g04.sql: Câu 2.2.2 (ANSWER.Earned_Score -> ATTEMPT.Score + guard theo V_ANSWER/ATTEMPT_EXPECTED),
-- cả phía QUIZ, (ANSWER/ANSWER_OPTION/Single_Choice/kiểm tra lúc nộp)
-- - 04_3_triggers_g02.sql: Câu 2.2.1 (ENROLLMENT ), CTE chống chu trình PREREQUISITE & khóa sau enroll,
-, bất biến SECTION, LECTURE guard, trigger SECTION/LECTURE gọi TVF Publish
-- - 04_4_triggers_g01.sql: Trigger 8A (USER/ASSESSMENT INSERT,UPDATE), SUM(Points), SUM(Weight),
--                            khóa thang điểm khi khóa Published đã có ENROLLMENT
-- - 04_5_triggers_g03.sql: hai phía (gọi lại 2.4b, luồng In_Progress -> Completed|Dropped, khóa xóa/sửa sau CERTIFICATE),
-- SUBMISSION & bất biến chấm bài, khóa COURSE.Lecturer_ID khi đã có SUBMISSION
-- Lưu ý [21/11 BTL2]: chỉ lưu 2 cột dẫn xuất (Earned_Score -> Score); trigger tính điểm không tự chuyển Academic_Status sang 'Completed'.
-- =====================================================================
USE BTL2_LMS;
GO
