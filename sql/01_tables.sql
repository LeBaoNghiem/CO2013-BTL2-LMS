-- =====================================================================
-- 01 - Câu 1.1 (2đ): tạo TẤT CẢ 25 bảng theo Bảng 1 (tab:schema) & docs/SCHEMA_SPEC.md,
-- kèm PK, FK (ON DELETE/UPDATE NO ACTION), UNIQUE, NOT NULL, CHECK và UQ_ORGANIZATION_Coordinator.
-- Chốt [21/11 BTL2]: chỉ lưu 2 cột dẫn xuất (ANSWER.Earned_Score, ATTEMPT.Score) NOT NULL DEFAULT 0;
-- tách file theo thành viên để chạy nối tiếp bằng scripts/run-sql.mjs:
--   - 01_1_tables_g04.sql: 13 bảng (USER..LECTURE) + CHECK của 13 bảng + UQ_ORGANIZATION_Coordinator
--   - 01_2_tables_g02.sql: 12 bảng còn lại (LECTURE_MATERIAL..FINANCIAL_AID) + CHECK của 12 bảng
-- Ràng buộc nào khai báo được ở đây thì không dùng trigger.
-- USER là từ khóa của SQL Server: luôn viết [USER]. Chuỗi tiếng Việt dùng NVARCHAR.
-- Mốc thời gian so sánh cùng ngày dùng DATETIME2(0); ngày thuần lịch dùng DATE.
-- =====================================================================
USE BTL2_LMS;
GO
