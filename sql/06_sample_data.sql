-- =====================================================================
-- 06 - Câu 1.2: dữ liệu mẫu có ý nghĩa, >= 5 dòng/bảng (chuỗi tiếng Việt viết N'...').
-- Chạy SAU trigger (04) và thủ tục (05) theo 8 pha vòng đời trong docs/SAMPLE_DATA_CONTRACT.md:
--   06_1_people.sql        (USER, STUDENT, LECTURER, ADMIN, LECTURER_DEGREE, USER_PHONE)
--   06_2_catalog_draft.sql (ORGANIZATION NULL Coord, COURSE Draft, SECTION..QUESTION_OPTION, PREREQUISITE)
--   06_3_publish.sql       (gắn Coordinator cho ORGANIZATION, Published 5 khóa)
--   06_4_enroll_A.sql      (FINANCIAL_AID, ENROLLMENT đợt 1)
--   06_5_activity.sql      (VIEWS_LECTURE, ATTEMPT Submit_Time=NULL -> ANSWER -> ANSWER_OPTION -> nộp, SUBMISSION)
--   06_6_complete.sql      (UPDATE ENROLLMENT Completed -> INSERT CERTIFICATE)
--   06_7_enroll_B.sql      (ENROLLMENT khóa có tiên quyết, Dropped, chưa nộp, nộp muộn trừ phạt)
--   06_9_verify.sql        (kiểm tra >= 5 dòng/bảng, toàn phần 8A, đối chiếu điểm & V_STUDENT_STATS)
-- =====================================================================
USE BTL2_LMS;
GO
