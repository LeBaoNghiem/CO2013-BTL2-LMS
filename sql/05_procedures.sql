-- =====================================================================
-- 05 - Thủ tục lưu trữ (tách theo thành viên 05_1..05_2, chi tiết trong docs/SCHEMA_SPEC.md):
--   - 05_1_procedures_g05.sql -- Câu 2.1: sp_Insert_Course, sp_Update_Course, sp_Delete_Course
--     (kiểm tra dữ liệu, thông báo lỗi cụ thể, xóa Draft theo thứ tự lá -> gốc với XACT_ABORT & UPDLOCK).
--   - 05_2_procedures_g01.sql -- Câu 2.3: sp_Search_Courses (2.3a mức dòng COURSE) và
--     sp_Stats_Courses_By_Org (2.3b tổng hợp mức ORGANIZATION, một nhánh 1:N, tham số chỉ cho WHERE/HAVING).
-- =====================================================================
USE BTL2_LMS;
GO
