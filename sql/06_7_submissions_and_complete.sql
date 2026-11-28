-- =====================================================================
-- 06_7 - Dữ liệu mẫu Pha 7 (Ngô Gia Bảo):
--   1. SUBMISSION Đợt 1 (8 dòng)
--   2. Chốt ENROLLMENT -> Completed (6 cặp)
--   3. Cấp CERTIFICATE (5 dòng; loại trừ USR003/CRS001 diện Audit)
--   4. ENROLLMENT Đợt 2 trên CRS004 (2 dòng sau khi xong tiên quyết CRS001)
--   5. Chốt ENROLLMENT -> Dropped cho (USR004, CRS001)
--   6. SUBMISSION Đợt 2 (1 dòng nộp muộn sát ngưỡng đạt trên ASM008)
-- =====================================================================
USE BTL2_LMS;
GO

-- 1. SUBMISSION Đợt 1 (8 dòng)
INSERT INTO dbo.SUBMISSION (
    Assessment_ID, Student_ID, Submission_Order, Submit_Time,
    Content_Link, Grade, Feedback, Grading_Date, Lecturer_ID
)
VALUES
    -- (ASM002, USR001, 1 & 2): Lần 2 đạt 9.00, chấm lúc 2026-09-06 16:30:00 (CourseCompletionTime)
    ('ASM002', 'USR001', 1, '2026-09-04 10:00:00', 'https://sub.lms.edu.vn/asm002-usr001-1.pdf',
     6.00, N'Đạt yêu cầu cơ bản, cần bổ sung phần tối ưu truy vấn.', '2026-09-05 10:00:00', 'USR007'),

    ('ASM002', 'USR001', 2, '2026-09-06 14:00:00', 'https://sub.lms.edu.vn/asm002-usr001-2.pdf',
     9.00, N'Bài làm đầy đủ, phân tích rõ ràng.', '2026-09-06 16:30:00', 'USR007'),

    -- (ASM002, USR002, 1): Nộp muộn (sau 2026-09-10 23:59:00), phạt 20% -> 10.00 còn 8.00
    ('ASM002', 'USR002', 1, '2026-09-11 08:00:00', 'https://sub.lms.edu.vn/asm002-usr002-1.pdf',
     10.00, N'Nội dung xuất sắc nhưng nộp muộn sau hạn chót.', '2026-09-11 17:00:00', 'USR007'),

    -- (ASM002, USR003, 1): Đúng hạn, đạt 7.00 -> Final_Score = 0.6600 (Audit)
    ('ASM002', 'USR003', 1, '2026-09-06 15:00:00', 'https://sub.lms.edu.vn/asm002-usr003-1.pdf',
     7.00, N'Đạt chuẩn tối thiểu.', '2026-09-07 09:00:00', 'USR007'),

    -- (ASM004, USR003, 1): Đúng hạn, chấm cùng ngày lúc 18:00:00 -> Final_Score = 0.9000
    ('ASM004', 'USR003', 1, '2026-09-08 10:00:00', 'https://sub.lms.edu.vn/asm004-usr003-1.pdf',
     8.00, N'Code sạch, chạy đúng yêu cầu.', '2026-09-08 18:00:00', 'USR008'),

    -- (ASM004, USR005, 1): Đúng hạn, đạt 9.00 -> Final_Score = 0.9500
    ('ASM004', 'USR005', 1, '2026-09-07 15:00:00', 'https://sub.lms.edu.vn/asm004-usr005-1.pdf',
     9.00, N'Giải pháp tốt, trình bày khoa học.', '2026-09-08 09:00:00', 'USR008'),

    -- (ASM006, USR005, 1): Đúng hạn, đạt 8.50 -> Final_Score = 0.9100
    ('ASM006', 'USR005', 1, '2026-09-08 14:00:00', 'https://sub.lms.edu.vn/asm006-usr005-1.pdf',
     8.50, N'Phân tích dữ liệu lớn thuyết phục.', '2026-09-09 10:00:00', 'USR009'),

    -- (ASM006, USR004, 1): Bài chưa chấm (chốt cứng Submit_Time = '2026-09-20 10:00:00' cho TC-G03-TRG13-02)
    ('ASM006', 'USR004', 1, '2026-09-20 10:00:00', 'https://sub.lms.edu.vn/asm006-usr004-1.pdf',
     NULL, NULL, NULL, NULL);
GO

-- 2. Chốt ENROLLMENT -> Completed cho 6 cặp đạt đủ điều kiện học thuật
UPDATE dbo.ENROLLMENT
SET Academic_Status = N'Completed'
WHERE (Student_ID = 'USR001' AND Course_ID = 'CRS001')
   OR (Student_ID = 'USR002' AND Course_ID = 'CRS001')
   OR (Student_ID = 'USR003' AND Course_ID = 'CRS001')
   OR (Student_ID = 'USR003' AND Course_ID = 'CRS002')
   OR (Student_ID = 'USR005' AND Course_ID = 'CRS002')
   OR (Student_ID = 'USR005' AND Course_ID = 'CRS003');
GO

-- 3. Cấp CERTIFICATE (5 dòng; không cấp cho USR003/CRS001 vì là Audit)
INSERT INTO dbo.CERTIFICATE (Certificate_ID, Issue_Date, Verify_URL, Student_ID, Course_ID)
VALUES
    ('CRT001', '2026-09-06 18:00:00', 'https://verify.lms.edu.vn/CRT001', 'USR001', 'CRS001'),
    ('CRT002', '2026-09-11 19:00:00', 'https://verify.lms.edu.vn/CRT002', 'USR002', 'CRS001'),
    ('CRT003', '2026-09-09 09:00:00', 'https://verify.lms.edu.vn/CRT003', 'USR003', 'CRS002'),
    ('CRT004', '2026-09-08 14:00:00', 'https://verify.lms.edu.vn/CRT004', 'USR005', 'CRS002'),
    ('CRT005', '2026-09-10 08:30:00', 'https://verify.lms.edu.vn/CRT005', 'USR005', 'CRS003');
GO

-- 4. ENROLLMENT Đợt 2 (2 dòng trên CRS004 sau khi đã hoàn thành tiên quyết CRS001)
INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type, Academic_Status)
VALUES
    ('USR001', 'CRS004', '2026-09-12', N'Paid',          N'In_Progress'),
    ('USR002', 'CRS004', '2026-09-12', N'Financial_Aid', N'In_Progress');
GO

-- 5. Chốt ENROLLMENT -> Dropped cho (USR004, CRS001)
UPDATE dbo.ENROLLMENT
SET Academic_Status = N'Dropped'
WHERE Student_ID = 'USR004' AND Course_ID = 'CRS001';
GO

-- 6. SUBMISSION Đợt 2 (1 bài nộp muộn sát điểm đạt: 8.00 phạt 25% = 6.00 = Passing_Grade)
INSERT INTO dbo.SUBMISSION (
    Assessment_ID, Student_ID, Submission_Order, Submit_Time,
    Content_Link, Grade, Feedback, Grading_Date, Lecturer_ID
)
VALUES
    ('ASM008', 'USR001', 1, '2026-09-21 09:00:00', 'https://sub.lms.edu.vn/asm008-usr001-1.pdf',
     8.00, N'Bài làm khá nhưng nộp muộn, áp dụng phạt 25%.', '2026-09-21 15:30:00', 'USR007');
GO

PRINT N'Đã nạp dữ liệu mẫu Pha 7 trong 06_7_submissions_and_complete.sql.';
GO