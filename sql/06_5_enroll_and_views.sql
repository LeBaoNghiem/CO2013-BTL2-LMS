-- ============================================================
-- BTL2 - HE QUAN TRI CO SO DU LIEU - CO2013
-- CV-11b: SAMPLE DATA - PHASE 5
-- Thanh vien: Nguyen Thanh Nguyen
-- File: sql/06_5_enroll_and_views.sql
-- Database: BTL2_LMS
-- Tham chieu: docs/SAMPLE_DATA_CONTRACT.md
-- Tong so: 31 ban ghi
-- ============================================================

USE BTL2_LMS;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- ========================================================
    -- 1. FINANCIAL_AID (5 rows)
    -- Approved: 3
    -- Pending : 1
    -- Rejected: 1
    -- ========================================================

    INSERT INTO dbo.FINANCIAL_AID (
        Aid_ID,
        Aid_Percent,
        [Status],
        Reason,
        Request_Date,
        Decision_Date,
        Student_ID,
        Course_ID,
        Reviewer_ID
    )
    VALUES
    (
        'AID001',
        80.00,
        N'Approved',
        N'Đề nghị hỗ trợ học phí khóa học cơ sở dữ liệu.',
        '2026-09-01',
        '2026-09-02',
        'USR002',
        'CRS001',
        'USR012'
    ),
    (
        'AID002',
        50.00,
        N'Approved',
        N'Đề nghị hỗ trợ học phí khóa học nâng cao.',
        '2026-09-05',
        '2026-09-08',
        'USR002',
        'CRS004',
        'USR013'
    ),
    (
        'AID003',
        100.00,
        N'Approved',
        N'Đề nghị hỗ trợ toàn bộ học phí khóa học dữ liệu lớn.',
        '2026-09-01',
        '2026-09-03',
        'USR005',
        'CRS003',
        'USR012'
    ),
    (
        'AID004',
        NULL,
        N'Pending',
        N'Đề nghị hỗ trợ học phí khóa học Python.',
        '2026-09-04',
        NULL,
        'USR004',
        'CRS002',
        NULL
    ),
    (
        'AID005',
        0.00,
        N'Rejected',
        N'Đề nghị hỗ trợ học phí khóa học SQL Server.',
        '2026-09-01',
        '2026-09-02',
        'USR005',
        'CRS001',
        'USR014'
    );

    -- ========================================================
    -- 2. ENROLLMENT - DOT 1 (10 rows)
    -- Tat ca khoi tao In_Progress.
    -- CRS004 se duoc ghi danh o Phase 7 (06_7_submissions_and_complete.sql).
    -- ========================================================

    INSERT INTO dbo.ENROLLMENT (
        Student_ID,
        Course_ID,
        Enrollment_Date,
        Enrollment_Type,
        Academic_Status
    )
    VALUES
    (
        'USR001', 'CRS001', '2026-09-02',
        N'Paid', N'In_Progress'
    ),
    (
        'USR002', 'CRS001', '2026-09-03',
        N'Financial_Aid', N'In_Progress'
    ),
    (
        'USR003', 'CRS001', '2026-09-02',
        N'Audit', N'In_Progress'
    ),
    (
        'USR004', 'CRS001', '2026-09-02',
        N'Paid', N'In_Progress'
    ),
    (
        'USR001', 'CRS002', '2026-09-04',
        N'Paid', N'In_Progress'
    ),
    (
        'USR003', 'CRS002', '2026-09-03',
        N'Paid', N'In_Progress'
    ),
    (
        'USR005', 'CRS002', '2026-09-03',
        N'Paid', N'In_Progress'
    ),
    (
        'USR006', 'CRS002', '2026-09-04',
        N'Paid', N'In_Progress'
    ),
    (
        'USR004', 'CRS003', '2026-09-04',
        N'Paid', N'In_Progress'
    ),
    (
        'USR005', 'CRS003', '2026-09-04',
        N'Financial_Aid', N'In_Progress'
    );

    -- ========================================================
    -- 3. VIEWS_LECTURE (16 rows)
    -- 14 rows hoan thanh 100%.
    -- 2 rows dang xem do.
    -- ========================================================

    INSERT INTO dbo.VIEWS_LECTURE (
        Student_ID,
        Lecture_ID,
        Progress,
        Completion_Date
    )
    VALUES

        -- USR001 - CRS001
        ('USR001', 'LEC001', 100, '2026-09-03'),
        ('USR001', 'LEC002', 100, '2026-09-05'),

        -- USR002 - CRS001
        ('USR002', 'LEC001', 100, '2026-09-04'),
        ('USR002', 'LEC002', 100, '2026-09-06'),

        -- USR003 - CRS001 (Audit)
        ('USR003', 'LEC001', 100, '2026-09-03'),
        ('USR003', 'LEC002', 100, '2026-09-06'),

        -- USR003 - CRS002
        ('USR003', 'LEC003', 100, '2026-09-04'),
        ('USR003', 'LEC004', 100, '2026-09-07'),

        -- USR005 - CRS002
        ('USR005', 'LEC003', 100, '2026-09-04'),
        ('USR005', 'LEC004', 100, '2026-09-06'),

        -- USR006 - CRS002
        ('USR006', 'LEC003', 100, '2026-09-05'),
        ('USR006', 'LEC004', 100, '2026-09-07'),

        -- USR005 - CRS003
        ('USR005', 'LEC005', 100, '2026-09-05'),
        ('USR005', 'LEC006', 100, '2026-09-07'),

        -- Hai truong hop dang xem do
        ('USR004', 'LEC001', 50, NULL),
        ('USR001', 'LEC003', 75, NULL);

    COMMIT TRANSACTION;

    PRINT N'Phase 5: Enrollment and views inserted successfully.';
    PRINT N'Total: 31 records in 3 tables.';

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO