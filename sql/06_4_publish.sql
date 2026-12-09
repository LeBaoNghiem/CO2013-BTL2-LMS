-- =====================================================================
-- 06_4 - Pha 4 dữ liệu mẫu (Nghiêm): gắn điều phối viên, xuất bản 5 khóa học
-- Hợp đồng: docs/SAMPLE_DATA_CONTRACT.md §1.2 và §2 bước 4. Kiểm thử: TC-G05-DAT-01.
-- Phải chạy SAU 06_2 (tổ chức + khóa học Draft) và 06_3 (bài đánh giá đủ trọng số),
-- vì trigger 04_1 kiểm tra ràng buộc điều phối viên khi gắn điều phối viên và điều kiện xuất bản khi Published.
-- =====================================================================
USE BTL2_LMS;
GO

-- 1. Điều phối viên trước: điều kiện xuất bản có luật "tổ chức phải có điều phối viên".
-- Ngày bắt đầu điều phối >= ngày tạo khóa đầu tiên người đó dạy cho tổ chức.
-- ORG005 giữ NULL: chỉ có khóa nháp CRS007, dùng để thử điều kiện xuất bản và ràng buộc điều phối viên.
UPDATE o
SET Coordinator_ID         = v.Coordinator_ID,
    Coordinator_Start_Date = v.Start_Date
FROM dbo.ORGANIZATION AS o
JOIN (VALUES
    ('ORG001', 'USR007', CAST('2026-08-05' AS DATE)),   -- CRS001 tạo 2026-08-01
    ('ORG002', 'USR008', CAST('2026-08-10' AS DATE)),   -- CRS002 tạo 2026-08-05
    ('ORG003', 'USR009', CAST('2026-08-12' AS DATE)),   -- CRS003 tạo 2026-08-10
    ('ORG004', 'USR010', CAST('2026-08-18' AS DATE))    -- CRS005 tạo 2026-08-15
) AS v (Organization_ID, Coordinator_ID, Start_Date)
    ON v.Organization_ID = o.Organization_ID;
GO

-- 2. Xuất bản 5 khóa. Trigger trg_COURSE_Update gọi ufn_Course_Publish_Violations cho từng khóa;
-- một khóa thiếu điều kiện thì cả câu bị hủy và runner dừng, báo đúng khóa và lỗi.
-- CRS006 (đủ điều kiện) và CRS007 (thiếu 4 điều kiện) giữ Draft cho kiểm thử và demo.
UPDATE dbo.COURSE
SET Publication_Status = N'Published'
WHERE Course_ID IN ('CRS001', 'CRS002', 'CRS003', 'CRS004', 'CRS005');
GO

DECLARE @Published INT = (SELECT COUNT(*) FROM dbo.COURSE WHERE Publication_Status = N'Published');
DECLARE @Coordinated INT = (SELECT COUNT(*) FROM dbo.ORGANIZATION WHERE Coordinator_ID IS NOT NULL);
PRINT CONCAT(N'Pha 4: ', @Coordinated, N' tổ chức có điều phối viên, ', @Published, N' khóa học Published.');
GO
