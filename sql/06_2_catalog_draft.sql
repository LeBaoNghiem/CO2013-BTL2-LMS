-- ============================================================
-- BTL2 - HE QUAN TRI CO SO DU LIEU - CO2013
-- CV-11b: SAMPLE DATA - PHASE 2
-- Thanh vien: Nguyen Thanh Nguyen
-- File: sql/06_2_catalog_draft.sql
-- Database: BTL2_LMS
-- Tham chieu: docs/SAMPLE_DATA_CONTRACT.md
-- Tong so: 45 ban ghi
-- ============================================================

USE BTL2_LMS;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- ========================================================
    -- 1. ORGANIZATION (5 rows)
    -- Coordinator se duoc gan o Phase 4 (06_4_publish.sql).
    -- ========================================================

    INSERT INTO dbo.ORGANIZATION (
        Organization_ID,
        Organization_Name,
        Contact_Info,
        Coordinator_ID,
        Coordinator_Start_Date
    )
    VALUES
    (
        'ORG001',
        N'Đại học Bách Khoa TP.HCM',
        N'contact@hcmut.example',
        NULL,
        NULL
    ),
    (
        'ORG002',
        N'Học viện Công nghệ Google Việt Nam',
        N'contact@google-academy.example',
        NULL,
        NULL
    ),
    (
        'ORG003',
        N'Viện Nghiên cứu Dữ liệu IBM',
        N'contact@ibm-research.example',
        NULL,
        NULL
    ),
    (
        'ORG004',
        N'Trung tâm Đào tạo Coursera Partner',
        N'contact@coursera-partner.example',
        NULL,
        NULL
    ),
    (
        'ORG005',
        N'Khởi nghiệp EdTech Miền Nam',
        N'contact@edtech.example',
        NULL,
        NULL
    );

    -- ========================================================
    -- 2. COURSE (7 rows)
    -- Tat ca khoa hoc khoi tao o trang thai Draft.
    -- ========================================================

    INSERT INTO dbo.COURSE (
        Course_ID,
        Course_Name,
        Description,
        Publication_Status,
        Creation_Date,
        Passing_Score,
        Organization_ID,
        Lecturer_ID
    )
    VALUES
    (
        'CRS001',
        N'Cơ sở dữ liệu SQL Server',
        N'Kiến thức nền tảng về cơ sở dữ liệu quan hệ, SQL Server và truy vấn SQL.',
        N'Draft',
        '2026-08-01',
        0.6000,
        'ORG001',
        'USR007'
    ),
    (
        'CRS002',
        N'Lập trình Python ứng dụng',
        N'Kiến thức lập trình Python và ứng dụng trong xử lý dữ liệu.',
        N'Draft',
        '2026-08-05',
        0.6500,
        'ORG002',
        'USR008'
    ),
    (
        'CRS003',
        N'Phân tích dữ liệu lớn',
        N'Các kỹ thuật lưu trữ, xử lý và phân tích dữ liệu lớn.',
        N'Draft',
        '2026-08-10',
        0.7000,
        'ORG003',
        'USR009'
    ),
    (
        'CRS004',
        N'Tối ưu truy vấn & Giao dịch nâng cao',
        N'Tối ưu truy vấn SQL, quản lý giao dịch và kiểm soát đồng thời.',
        N'Draft',
        '2026-08-20',
        0.6500,
        'ORG001',
        'USR007'
    ),
    (
        'CRS005',
        N'Kiến trúc Hệ quản trị CSDL',
        N'Kiến trúc lưu trữ, xử lý truy vấn và quản lý dữ liệu trong hệ quản trị CSDL.',
        N'Draft',
        '2026-08-15',
        0.7000,
        'ORG004',
        'USR010'
    ),
    (
        'CRS006',
        N'Thiết kế Web với Node.js',
        N'Xây dựng ứng dụng web và REST API bằng Node.js.',
        N'Draft',
        '2026-09-01',
        0.6000,
        'ORG002',
        'USR008'
    ),
    (
        'CRS007',
        N'Nhập môn Trí tuệ Nhân tạo (Nháp)',
        N'Giới thiệu các khái niệm nền tảng về trí tuệ nhân tạo.',
        N'Draft',
        '2026-09-05',
        0.5000,
        'ORG005',
        'USR011'
    );

    -- ========================================================
    -- 3. PREREQUISITE (5 rows)
    -- Do thi co huong khong chu trinh (DAG).
    -- ========================================================

    INSERT INTO dbo.PREREQUISITE (
        Target_Course_ID,
        Prerequisite_Course_ID
    )
    VALUES
        ('CRS004', 'CRS001'),
        ('CRS005', 'CRS001'),
        ('CRS005', 'CRS003'),
        ('CRS006', 'CRS002'),
        ('CRS007', 'CRS004');

    -- ========================================================
    -- 4. SECTION (9 rows)
    -- CRS007 khong co SECTION.
    -- ========================================================

    INSERT INTO dbo.SECTION (
        Course_ID,
        Section_Order,
        Section_Title
    )
    VALUES
        ('CRS001', 1, N'Tuần 1: Tổng quan cơ sở dữ liệu'),
        ('CRS001', 2, N'Tuần 2: Truy vấn SQL'),
        ('CRS002', 1, N'Tuần 1: Python cơ bản'),
        ('CRS002', 2, N'Tuần 2: Xử lý dữ liệu với Python'),
        ('CRS003', 1, N'Tuần 1: Tổng quan dữ liệu lớn'),
        ('CRS003', 2, N'Tuần 2: Phân tích dữ liệu lớn'),
        ('CRS004', 1, N'Tuần 1: Tối ưu truy vấn và giao dịch'),
        ('CRS005', 1, N'Tuần 1: Kiến trúc hệ quản trị CSDL'),
        ('CRS006', 1, N'Tuần 1: Phát triển Web với Node.js');

    -- ========================================================
    -- 5. LECTURE (9 rows)
    -- Duration tinh theo phut.
    -- ========================================================

    INSERT INTO dbo.LECTURE (
        Lecture_ID,
        Title,
        Duration,
        Lecture_Type,
        Course_ID,
        Section_Order
    )
    VALUES
    (
        'LEC001',
        N'Giới thiệu cơ sở dữ liệu quan hệ',
        25, N'Video', 'CRS001', 1
    ),
    (
        'LEC002',
        N'Tài liệu truy vấn SQL cơ bản',
        15, N'Reading', 'CRS001', 2
    ),
    (
        'LEC003',
        N'Giới thiệu lập trình Python',
        30, N'Video', 'CRS002', 1
    ),
    (
        'LEC004',
        N'Tài liệu xử lý dữ liệu với Python',
        20, N'Reading', 'CRS002', 2
    ),
    (
        'LEC005',
        N'Tổng quan kiến trúc Big Data',
        35, N'Video', 'CRS003', 1
    ),
    (
        'LEC006',
        N'Kỹ thuật phân tích dữ liệu lớn',
        40, N'Video', 'CRS003', 2
    ),
    (
        'LEC007',
        N'Tối ưu truy vấn và quản lý giao dịch',
        45, N'Video', 'CRS004', 1
    ),
    (
        'LEC008',
        N'Tài liệu kiến trúc hệ quản trị CSDL',
        25, N'Reading', 'CRS005', 1
    ),
    (
        'LEC009',
        N'Xây dựng ứng dụng Web với Node.js',
        20, N'Video', 'CRS006', 1
    );

    -- ========================================================
    -- 6. LECTURE_MATERIAL (10 rows)
    -- LEC001 co 2 links, LEC002..LEC009 moi bai co 1 link.
    -- ========================================================

    INSERT INTO dbo.LECTURE_MATERIAL (
        Lecture_ID,
        Material_Link
    )
    VALUES
        ('LEC001', 'https://lms.example/materials/LEC001/video.mp4'),
        ('LEC001', 'https://lms.example/materials/LEC001/slides.pdf'),
        ('LEC002', 'https://lms.example/materials/LEC002/reading.pdf'),
        ('LEC003', 'https://lms.example/materials/LEC003/video.mp4'),
        ('LEC004', 'https://lms.example/materials/LEC004/reading.pdf'),
        ('LEC005', 'https://lms.example/materials/LEC005/video.mp4'),
        ('LEC006', 'https://lms.example/materials/LEC006/video.mp4'),
        ('LEC007', 'https://lms.example/materials/LEC007/video.mp4'),
        ('LEC008', 'https://lms.example/materials/LEC008/reading.pdf'),
        ('LEC009', 'https://lms.example/materials/LEC009/video.mp4');

    COMMIT TRANSACTION;

    PRINT N'Phase 2: Catalog draft inserted successfully.';
    PRINT N'Total: 45 records in 6 tables.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO