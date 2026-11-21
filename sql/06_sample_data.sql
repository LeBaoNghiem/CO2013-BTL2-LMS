-- =====================================================================
-- 06 - Câu 1.2: dữ liệu mẫu có ý nghĩa, >= 5 dòng/bảng (chuỗi tiếng Việt viết N'...').
-- Chạy SAU trigger (04) và thủ tục (05) theo 8 pha đơn chủ sở hữu trong docs/SAMPLE_DATA_CONTRACT.md:
--   06_1_people.sql                    ([USER], USER_PHONE, STUDENT, LECTURER, LECTURER_DEGREE, [ADMIN])
--   06_2_catalog_draft.sql             (ORGANIZATION NULL Coord, COURSE Draft, PREREQUISITE, SECTION, LECTURE, LECTURE_MATERIAL)
--   06_3_assessments.sql               (ASSESSMENT, QUIZ, ASSIGNMENT, QUESTION, QUESTION_OPTION)
--   06_4_publish.sql                   (gắn Coordinator cho ORGANIZATION, Published 5 khóa)
--   06_5_enroll_and_views.sql          (FINANCIAL_AID, ENROLLMENT đợt 1, VIEWS_LECTURE)
--   06_6_quiz_activity.sql             (ATTEMPT Submit_Time=NULL -> ANSWER -> ANSWER_OPTION -> nộp + 1 lượt chưa nộp)
--   06_7_submissions_and_complete.sql  (SUBMISSION, chốt Completed -> CERTIFICATE, ENROLLMENT đợt 2, Dropped, SUBMISSION muộn)
--   06_9_verify.sql                    (tự kiểm >= 5 dòng/25 bảng, toàn phần 8A, đối chiếu điểm & V_STUDENT_STATS)
-- =====================================================================
USE BTL2_LMS;
GO
