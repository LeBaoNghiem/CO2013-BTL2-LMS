-- =====================================================================
-- 06_3_assessments.sql — Dữ liệu mẫu Pha 3 (Nguyễn Hữu Duy)
-- Bảng: ASSESSMENT (11), QUIZ (6), ASSIGNMENT (5), QUESTION (12), QUESTION_OPTION (38)
-- Phụ thuộc: 06_1_people.sql, 06_2_catalog_draft.sql
-- =====================================================================
USE BTL2_LMS;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1. ASSESSMENT (11 dòng = 6 Quiz + 5 Assignment; tổng Weight mỗi khóa = 1.0000)
INSERT INTO dbo.ASSESSMENT (
    Assessment_ID, Assessment_Type, Assessment_Name,
    Creation_Date, Deadline, Max_Score, Passing_Grade, Weight,
    Course_ID, Section_Order
)
VALUES
    ('ASM001', N'Quiz',       N'Kiểm tra kiến thức nền tảng SQL',      '2026-08-10 08:00:00', '2026-10-15 23:59:00', 10.00, 6.00, 0.4000, 'CRS001', 1),
    ('ASM002', N'Assignment', N'Bài tập thiết kế lược đồ CSDL',        '2026-08-12 09:00:00', '2026-09-10 23:59:00', 10.00, 5.00, 0.6000, 'CRS001', 2),
    ('ASM003', N'Quiz',       N'Kiểm tra cú pháp Python cơ bản',       '2026-08-12 08:00:00', '2026-10-20 23:59:00', 10.00, 6.00, 0.5000, 'CRS002', 1),
    ('ASM004', N'Assignment', N'Bài tập xử lý dữ liệu với Pandas',      '2026-08-14 09:00:00', '2026-10-25 23:59:00', 10.00, 6.00, 0.5000, 'CRS002', 2),
    ('ASM005', N'Quiz',       N'Kiểm tra kiến trúc Big Data',           '2026-08-15 08:00:00', '2026-11-30 23:59:00', 10.00, 7.00, 0.4000, 'CRS003', 1),
    ('ASM006', N'Assignment', N'Bài tập phân tích tập dữ liệu lớn',     '2026-08-16 09:00:00', '2026-10-30 23:59:00', 10.00, 6.00, 0.6000, 'CRS003', 2),
    ('ASM007', N'Quiz',       N'Kiểm tra tối ưu hóa chỉ mục',           '2026-08-22 08:00:00', '2026-11-15 23:59:00', 10.00, 6.00, 0.5000, 'CRS004', 1),
    ('ASM008', N'Assignment', N'Bài tập phân tích Execution Plan',      '2026-08-23 09:00:00', '2026-09-20 12:00:00', 10.00, 6.00, 0.5000, 'CRS004', 1),
    ('ASM009', N'Quiz',       N'Kiểm tra tổng hợp kiến trúc DBMS',      '2026-08-18 08:00:00', '2026-11-20 23:59:00', 10.00, 7.00, 1.0000, 'CRS005', 1),
    ('ASM010', N'Assignment', N'Bài tập xây dựng REST API Express',     '2026-09-02 09:00:00', '2026-11-25 23:59:00', 10.00, 5.00, 0.6000, 'CRS006', 1),
    ('ASM011', N'Quiz',       N'Kiểm tra nhanh Event Loop Node.js',     '2026-09-02 08:00:00', '2026-11-25 23:59:00', 10.00, 6.00, 0.4000, 'CRS006', 1);
GO

-- 2. QUIZ (6 dòng)
INSERT INTO dbo.QUIZ (Assessment_ID, Open_Time, Duration, Max_Attempts)
VALUES
    ('ASM001', '2026-09-01 08:00:00', 30, 3),
    ('ASM003', '2026-09-01 08:00:00', 45, 2),
    ('ASM005', '2026-09-01 08:00:00', 40, 3),
    ('ASM007', '2026-09-12 08:00:00', 30, 2),
    ('ASM009', '2026-09-05 08:00:00', 30, 2),
    ('ASM011', '2026-09-10 08:00:00', 20, 2);
GO

-- 3. ASSIGNMENT (5 dòng)
INSERT INTO dbo.ASSIGNMENT (Assessment_ID, [Description], Late_Penalty_Percent, Allow_Late)
VALUES
    ('ASM002', N'Thiết kế ERD và chuẩn hóa 3NF cho hệ thống quản lý đào tạo.', 20.00, 1),
    ('ASM004', N'Làm sạch và tổng hợp dữ liệu bán hàng bằng thư viện Pandas.',   0.00, 0),
    ('ASM006', N'Viết pipeline phân tích log truy cập bằng PySpark.',            10.00, 1),
    ('ASM008', N'Tối ưu 3 câu truy vấn chậm và giải thích Execution Plan.',      25.00, 1),
    ('ASM010', N'Xây dựng REST API CRUD khóa học kết nối SQL Server.',            0.00, 0);
GO

-- 4. QUESTION (12 dòng = 2 câu/Quiz)
INSERT INTO dbo.QUESTION (Assessment_ID, Question_Order, Content, Points, Question_Type)
VALUES
    ('ASM001', 1, N'Mệnh đề nào dùng để lọc nhóm sau khi GROUP BY trong SQL?',                   4.00, N'Single_Choice'),
    ('ASM001', 2, N'Những ràng buộc nào đảm bảo tính toàn vẹn thực thể và tham chiếu?',         6.00, N'Multiple_Choice'),
    ('ASM003', 1, N'Kiểu dữ liệu nào trong Python là bất biến (immutable)?',                     4.00, N'Single_Choice'),
    ('ASM003', 2, N'Những cấu trúc dữ liệu nào có sẵn trong thư viện chuẩn Python?',            6.00, N'Multiple_Choice'),
    ('ASM005', 1, N'Thành phần nào lưu trữ dữ liệu phân tán trong hệ sinh thái Hadoop?',        4.00, N'Single_Choice'),
    ('ASM005', 2, N'Những đặc trưng nào thuộc mô hình 3V của dữ liệu lớn?',                     6.00, N'Multiple_Choice'),
    ('ASM007', 1, N'Cấu trúc dữ liệu phổ biến nhất cho Clustered Index trong SQL Server là gì?', 4.00, N'Single_Choice'),
    ('ASM007', 2, N'Những yếu tố nào giúp giảm chi phí quét bảng (Table Scan)?',                6.00, N'Multiple_Choice'),
    ('ASM009', 1, N'Giao dịch ACID đảm bảo tính chất nào khi có sự cố mất điện?',               5.00, N'Single_Choice'),
    ('ASM009', 2, N'Những thành phần nào tham gia quản lý bộ đệm và nhật ký ghi?',              5.00, N'Multiple_Choice'),
    ('ASM011', 1, N'Cơ chế nào giúp Node.js xử lý I/O bất đồng bộ trên một luồng chính?',       5.00, N'Single_Choice'),
    ('ASM011', 2, N'Phương thức nào dùng để khởi tạo máy chủ HTTP trong Express?',               5.00, N'Single_Choice');
GO

-- 5. QUESTION_OPTION (38 dòng)
INSERT INTO dbo.QUESTION_OPTION (Assessment_ID, Question_Order, Option_Order, Option_Content, Is_Correct)
VALUES
    -- ASM001 (Q1: #1; Q2: #1, #3)
    ('ASM001', 1, 1, N'HAVING', 1),
    ('ASM001', 1, 2, N'WHERE', 0),
    ('ASM001', 1, 3, N'ORDER BY', 0),
    ('ASM001', 2, 1, N'PRIMARY KEY', 1),
    ('ASM001', 2, 2, N'ORDER BY', 0),
    ('ASM001', 2, 3, N'FOREIGN KEY', 1),
    ('ASM001', 2, 4, N'GROUP BY', 0),

    -- ASM003 (Q1: #2; Q2: #1, #2)
    ('ASM003', 1, 1, N'list', 0),
    ('ASM003', 1, 2, N'tuple', 1),
    ('ASM003', 1, 3, N'dict', 0),
    ('ASM003', 2, 1, N'list', 1),
    ('ASM003', 2, 2, N'set', 1),
    ('ASM003', 2, 3, N'dataframe', 0),
    ('ASM003', 2, 4, N'tensor', 0),

    -- ASM005 (Q1: #1; Q2: #2, #3)
    ('ASM005', 1, 1, N'HDFS', 1),
    ('ASM005', 1, 2, N'CSS', 0),
    ('ASM005', 1, 3, N'HTML', 0),
    ('ASM005', 2, 1, N'Version', 0),
    ('ASM005', 2, 2, N'Volume', 1),
    ('ASM005', 2, 3, N'Velocity', 1),

    -- ASM007 (Q1: #3; Q2: #1, #3)
    ('ASM007', 1, 1, N'Hash Table', 0),
    ('ASM007', 1, 2, N'Linked List', 0),
    ('ASM007', 1, 3, N'B-Tree', 1),
    ('ASM007', 2, 1, N'Tạo Non-Clustered Index phù hợp', 1),
    ('ASM007', 2, 2, N'Dùng SELECT * mọi nơi', 0),
    ('ASM007', 2, 3, N'Viết điều kiện WHERE SARGable', 1),

    -- ASM009 (Q1: #1; Q2: #1, #2)
    ('ASM009', 1, 1, N'Durability', 1),
    ('ASM009', 1, 2, N'Scalability', 0),
    ('ASM009', 1, 3, N'Availability', 0),
    ('ASM009', 2, 1, N'Buffer Pool Manager', 1),
    ('ASM009', 2, 2, N'Write-Ahead Log (WAL)', 1),
    ('ASM009', 2, 3, N'HTML Parser', 0),

    -- ASM011 (Q1: #2; Q2: #1)
    ('ASM011', 1, 1, N'Thread Pool', 0),
    ('ASM011', 1, 2, N'Event Loop', 1),
    ('ASM011', 1, 3, N'Fork Join', 0),
    ('ASM011', 2, 1, N'app.listen()', 1),
    ('ASM011', 2, 2, N'app.compile()', 0),
    ('ASM011', 2, 3, N'app.migrate()', 0);
GO

PRINT N'Đã nạp dữ liệu mẫu Pha 3 (06_3_assessments.sql).';
GO
