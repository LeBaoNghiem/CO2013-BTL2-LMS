USE BTL2_LMS;
GO

-- 16 user: 6 student (usr001..006), 5 lecturer (usr007..011), 5 admin (usr012..016)
INSERT INTO dbo.[USER] (User_ID, UserName, [Password], Email, [Role], Full_Name, [Address])
VALUES
    ('USR001', 'an.nguyen',  'An@2026#Lms',    'an.nguyen@hcmut.edu.vn',  N'Student',  N'Nguyễn Văn An',      N'268 Lý Thường Kiệt, Quận 10, TP.HCM'),
    ('USR002', 'binh.tran',  'Binh@2026#Lms',  'binh.tran@hcmut.edu.vn',  N'Student',  N'Trần Thị Bình',      N'12 Nguyễn Trãi, Quận 5, TP.HCM'),
    ('USR003', 'cuong.le',   'Cuong@2026#Lms', 'cuong.le@hcmut.edu.vn',   N'Student',  N'Lê Minh Cường',      N'45 Võ Văn Ngân, TP. Thủ Đức, TP.HCM'),
    ('USR004', 'dung.pham',  'Dung@2026#Lms',  'dung.pham@hcmut.edu.vn',  N'Student',  N'Phạm Thùy Dung',     N'89 Trần Hưng Đạo, Quận 1, TP.HCM'),
    ('USR005', 'em.hoang',   'Em@2026#Lms',    'em.hoang@hcmut.edu.vn',   N'Student',  N'Hoàng Gia Em',       N'21 Phan Đăng Lưu, Bình Thạnh, TP.HCM'),
    ('USR006', 'phuc.vo',    'Phuc@2026#Lms',  'phuc.vo@hcmut.edu.vn',    N'Student',  N'Võ Hồng Phúc',       N'7 Lê Lợi, TP. Biên Hòa, Đồng Nai'),
    ('USR007', 'hoa.nguyen', 'Hoa@2026#Lms',   'hoa.nguyen@hcmut.edu.vn', N'Lecturer', N'TS. Nguyễn Thị Hoa', N'Khu phố 6, P. Linh Trung, TP. Thủ Đức, TP.HCM'),
    ('USR008', 'nam.tran',   'Nam@2026#Lms',   'nam.tran@hcmut.edu.vn',   N'Lecturer', N'ThS. Trần Văn Nam',  N'102 Cách Mạng Tháng Tám, Quận 3, TP.HCM'),
    ('USR009', 'mai.le',     'Mai@2026#Lms',   'mai.le@hcmut.edu.vn',     N'Lecturer', N'PGS.TS Lê Xuân Mai', N'56 Hai Bà Trưng, Quận 1, TP.HCM'),
    ('USR010', 'khoa.pham',  'Khoa@2026#Lms',  'khoa.pham@hcmut.edu.vn',  N'Lecturer', N'TS. Phạm Anh Khoa',  N'33 Nguyễn Văn Cừ, Ninh Kiều, Cần Thơ'),
    ('USR011', 'linh.do',    'Linh@2026#Lms',  'linh.do@hcmut.edu.vn',    N'Lecturer', N'ThS. Đỗ Mỹ Linh',    N'18 Bạch Đằng, Hải Châu, Đà Nẵng'),
    ('USR012', 'admin.tuan', 'Tuan@2026#Adm',  'admin.tuan@hcmut.edu.vn', N'Admin',    N'Nguyễn Quốc Tuấn',   N'268 Lý Thường Kiệt, Quận 10, TP.HCM'),
    ('USR013', 'admin.lan',  'Lan@2026#Adm',   'admin.lan@hcmut.edu.vn',  N'Admin',    N'Trần Ngọc Lan',      N'268 Lý Thường Kiệt, Quận 10, TP.HCM'),
    ('USR014', 'admin.hung', 'Hung@2026#Adm',  'admin.hung@hcmut.edu.vn', N'Admin',    N'Lê Mạnh Hùng',       N'268 Lý Thường Kiệt, Quận 10, TP.HCM'),
    ('USR015', 'admin.ngoc', 'Ngoc@2026#Adm',  'admin.ngoc@hcmut.edu.vn', N'Admin',    N'Phạm Bảo Ngọc',      N'268 Lý Thường Kiệt, Quận 10, TP.HCM'),
    ('USR016', 'admin.duc',  'Duc@2026#Adm',   'admin.duc@hcmut.edu.vn',  N'Admin',    N'Võ Minh Đức',        N'268 Lý Thường Kiệt, Quận 10, TP.HCM');
GO

-- sdt nguoi dung
INSERT INTO dbo.USER_PHONE (User_ID, PhoneNo)
VALUES
    ('USR001', '0901111001'),
    ('USR001', '0901111002'),
    ('USR002', '0902222001'),
    ('USR003', '0903333001'),
    ('USR007', '0907777001'),
    ('USR012', '0912121001');
GO

-- thong tin chi tiet student, lecturer, bang cap va admin
INSERT INTO dbo.STUDENT (User_ID, Education_Level, Learning_Goal)
VALUES
    ('USR001', N'Đại học năm 3',   N'Nắm vững SQL Server và tối ưu truy vấn'),
    ('USR002', N'Cử nhân CNTT',    N'Nâng cao kỹ năng cơ sở dữ liệu để chuyển sang vị trí DBA'),
    ('USR003', N'Thạc sĩ',         N'Cập nhật kiến thức lập trình Python và dữ liệu'),
    ('USR004', N'Sinh viên năm 2', N'Làm quen phân tích dữ liệu lớn'),
    ('USR005', N'Kỹ sư phần mềm',  N'Lấy chứng chỉ Python và Big Data'),
    ('USR006', N'Học sinh THPT',   N'Khám phá lập trình Python trước khi vào đại học');
GO

INSERT INTO dbo.LECTURER (User_ID, Experience)
VALUES
    ('USR007', 12),
    ('USR008', 8),
    ('USR009', 15),
    ('USR010', 6),
    ('USR011', 0);
GO

INSERT INTO dbo.LECTURER_DEGREE (User_ID, Degree)
VALUES
    ('USR007', N'Tiến sĩ Khoa học Máy tính'),
    ('USR007', N'Thạc sĩ Hệ thống Thông tin'),
    ('USR008', N'Thạc sĩ Công nghệ Thông tin'),
    ('USR008', N'Kỹ sư Phần mềm'),
    ('USR009', N'Tiến sĩ Toán Tin'),
    ('USR010', N'Tiến sĩ Kỹ thuật Máy tính'),
    ('USR011', N'Thạc sĩ Trí tuệ Nhân tạo');
GO

INSERT INTO dbo.[ADMIN] (User_ID, Access_Level, Department_Scope)
VALUES
    ('USR012', N'Level 1', N'Xét duyệt hỗ trợ tài chính'),
    ('USR013', N'Level 1', N'Xét duyệt hỗ trợ tài chính'),
    ('USR014', N'Level 2', N'Kiểm duyệt hồ sơ'),
    ('USR015', N'Level 2', N'Quản lý đối tác'),
    ('USR016', N'Level 3', N'Quản trị hệ thống');
GO
