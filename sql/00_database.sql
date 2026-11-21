-- =====================================================================
-- BTL2 CO2013 - Nhóm L01_6h50
-- 00: tạo lại cơ sở dữ liệu BTL2_LMS. Chạy lại file này sẽ XÓA toàn bộ dữ liệu.
-- Collation tiếng Việt để so sánh và ORDER BY chuỗi đúng thứ tự chữ Việt.
-- =====================================================================
USE master;
GO
IF DB_ID(N'BTL2_LMS') IS NOT NULL
BEGIN
    ALTER DATABASE BTL2_LMS SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE BTL2_LMS;
END
GO
CREATE DATABASE BTL2_LMS COLLATE Vietnamese_100_CI_AS;
GO
PRINT N'Đã tạo cơ sở dữ liệu BTL2_LMS.';
GO
