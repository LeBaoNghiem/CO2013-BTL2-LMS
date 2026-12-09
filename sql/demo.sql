-- =====================================================================
-- Câu lệnh minh họa khi báo cáo: gọi thủ tục 2.1, 2.3, hàm 2.4 và thử vi phạm từng trigger.
-- Không chạy trong lần dựng CSDL mặc định. Chạy riêng:  npm run db -- demo
-- =====================================================================
USE BTL2_LMS;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- xem ket qua 5 view
PRINT N'--- 5 Views ---';
SELECT Assessment_ID, Assessment_Name, Open_Time, Duration, Max_Attempts, Close_Time FROM dbo.V_QUIZ;
SELECT Student_ID, Lecture_ID, Progress, Completion_Date, Completion_Status FROM dbo.V_VIEWS_LECTURE;
SELECT Student_ID, Enrolled_Courses_Count, Completed_Courses_Count FROM dbo.V_STUDENT_STATS;
SELECT a.Assessment_ID, a.Student_ID, a.Attempt_Order, a.Question_Order, a.Earned_Score, v.Expected_Earned_Score
FROM dbo.ANSWER AS a
JOIN dbo.V_ANSWER_EXPECTED AS v
  ON v.Assessment_ID = a.Assessment_ID AND v.Student_ID = a.Student_ID
 AND v.Attempt_Order = a.Attempt_Order AND v.Question_Order = a.Question_Order;
SELECT att.Assessment_ID, att.Student_ID, att.Attempt_Order, att.Submit_Time, att.Score, v.Expected_Score
FROM dbo.ATTEMPT AS att
JOIN dbo.V_ATTEMPT_EXPECTED AS v
  ON v.Assessment_ID = att.Assessment_ID AND v.Student_ID = att.Student_ID AND v.Attempt_Order = att.Attempt_Order;
GO

-- 2.1: them, xuat ban va xoa khoa nhap (ca duong, rollback cuoi moi khoi)
PRINT N'--- 2.1 Course CRUD (ca dương) ---';
BEGIN TRY
    BEGIN TRAN;
    EXEC dbo.sp_Insert_Course
        @Course_ID = 'CRSD01',
        @Course_Name = N'Khóa demo vấn đáp',
        @Description = N'Khóa học tạo thử khi trình diễn thủ tục 2.1',
        @Passing_Score = 0.6000,
        @Organization_ID = 'ORG005',
        @Lecturer_ID = 'USR011',
        @Creation_Date = '2026-09-20';
    SELECT Course_ID, Course_Name, Publication_Status, Creation_Date, Organization_ID, Lecturer_ID
    FROM dbo.COURSE WHERE Course_ID = 'CRSD01';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi sp_Insert_Course (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    DECLARE @Name NVARCHAR(200), @Desc NVARCHAR(MAX), @Pass DECIMAL(5, 4), @Org VARCHAR(20), @Lec VARCHAR(20);
    SELECT @Name = Course_Name, @Desc = [Description], @Pass = Passing_Score, @Org = Organization_ID, @Lec = Lecturer_ID
    FROM dbo.COURSE WHERE Course_ID = 'CRS006';
    EXEC dbo.sp_Update_Course
        @Course_ID = 'CRS006',
        @Course_Name = @Name,
        @Description = @Desc,
        @Publication_Status = N'Published',
        @Passing_Score = @Pass,
        @Organization_ID = @Org,
        @Lecturer_ID = @Lec;
    SELECT Course_ID, Publication_Status FROM dbo.COURSE WHERE Course_ID = 'CRS006';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi sp_Update_Course (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    EXEC dbo.sp_Delete_Course @Course_ID = 'CRS006';
    SELECT
        (SELECT COUNT(*) FROM dbo.COURSE WHERE Course_ID = 'CRS006') AS Course_Con_Lai,
        (SELECT COUNT(*) FROM dbo.ASSESSMENT WHERE Course_ID = 'CRS006') AS Assessment_Con_Lai,
        (SELECT COUNT(*) FROM dbo.SECTION WHERE Course_ID = 'CRS006') AS Section_Con_Lai;
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi sp_Delete_Course (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

-- 2.1: chan xoa khoa published va chan xuat ban khoa thieu dieu kien (ca am)
PRINT N'--- 2.1 Course CRUD (ca âm) ---';
BEGIN TRY
    BEGIN TRAN;
    EXEC dbo.sp_Delete_Course @Course_ID = 'CRS001';
    ROLLBACK TRAN;
    PRINT N'Không chặn: Xóa được CRS001.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn xóa CRS001 (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    DECLARE @Name7 NVARCHAR(200), @Desc7 NVARCHAR(MAX), @Pass7 DECIMAL(5, 4), @Org7 VARCHAR(20), @Lec7 VARCHAR(20);
    SELECT @Name7 = Course_Name, @Desc7 = [Description], @Pass7 = Passing_Score, @Org7 = Organization_ID, @Lec7 = Lecturer_ID
    FROM dbo.COURSE WHERE Course_ID = 'CRS007';
    EXEC dbo.sp_Update_Course
        @Course_ID = 'CRS007',
        @Course_Name = @Name7,
        @Description = @Desc7,
        @Publication_Status = N'Published',
        @Passing_Score = @Pass7,
        @Organization_ID = @Org7,
        @Lecturer_ID = @Lec7;
    ROLLBACK TRAN;
    PRINT N'Không chặn: Xuất bản được CRS007.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn xuất bản CRS007 (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

SELECT Rule_Code, Object_Ref, Violation_Message FROM dbo.ufn_Course_Publish_Violations('CRS007');
GO

-- 2.2.1: ghi danh hop le paid va financial_aid da duyet
PRINT N'--- 2.2.1 Enrollment (ca dương) ---';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type)
    VALUES ('USR006', 'CRS001', '2026-09-15', N'Paid');
    SELECT Student_ID, Course_ID, Enrollment_Date, Enrollment_Type, Academic_Status
    FROM dbo.ENROLLMENT WHERE Student_ID = 'USR006' AND Course_ID = 'CRS001';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi ghi danh Paid (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.FINANCIAL_AID (Aid_ID, Aid_Percent, Status, Reason, Request_Date, Decision_Date, Student_ID, Course_ID, Reviewer_ID)
    VALUES ('AIDD01', 50.00, N'Approved', N'Hoàn cảnh khó khăn', '2026-09-14', '2026-09-15', 'USR006', 'CRS001', 'USR012');
    INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type)
    VALUES ('USR006', 'CRS001', '2026-09-15', N'Financial_Aid');
    SELECT Student_ID, Course_ID, Enrollment_Date, Enrollment_Type, Academic_Status
    FROM dbo.ENROLLMENT WHERE Student_ID = 'USR006' AND Course_ID = 'CRS001';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi ghi danh Financial_Aid (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

-- 2.2.1: chan ghi danh thieu tien quyet, fa pending/rejected hoac khoa draft
PRINT N'--- 2.2.1 Enrollment (ca âm) ---';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type)
    VALUES ('USR006', 'CRS004', '2026-09-15', N'Paid');
    ROLLBACK TRAN;
    PRINT N'Không chặn: USR006 ghi danh CRS004 khi chưa xong CRS001.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn ghi danh khi chưa hoàn thành khóa tiên quyết (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type)
    VALUES ('USR004', 'CRS002', '2026-09-15', N'Financial_Aid');
    ROLLBACK TRAN;
    PRINT N'Không chặn: Ghi danh bằng AID004 Pending.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn ghi danh Financial_Aid với hồ sơ Pending (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type)
    VALUES ('USR005', 'CRS001', '2026-09-15', N'Financial_Aid');
    ROLLBACK TRAN;
    PRINT N'Không chặn: Ghi danh bằng AID005 Rejected.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn ghi danh Financial_Aid với hồ sơ Rejected (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type)
    VALUES ('USR001', 'CRS006', '2026-09-15', N'Paid');
    ROLLBACK TRAN;
    PRINT N'Không chặn: Ghi danh vào khóa Draft CRS006.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn ghi danh vào khóa Draft (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;
GO

-- 2.2.2: tu dong tinh earned_score -> score khi chon va bo dap an tren asm001
PRINT N'--- 2.2.2 Earned_Score -> Score trên ASM001 (ca dương) ---';
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Trace TABLE (Buoc INT IDENTITY(1, 1), Thao_Tac NVARCHAR(100), Earned_Q1 DECIMAL(6, 2), Earned_Q2 DECIMAL(6, 2), Score DECIMAL(6, 2));

    INSERT INTO dbo.ENROLLMENT (Student_ID, Course_ID, Enrollment_Date, Enrollment_Type)
    VALUES ('USR006', 'CRS001', '2026-09-10', N'Paid');
    INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time)
    VALUES ('ASM001', 'USR006', 1, '2026-09-10 10:00:00', NULL);
    INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order)
    VALUES ('ASM001', 'USR006', 1, 1), ('ASM001', 'USR006', 1, 2);
    INSERT INTO @Trace (Thao_Tac, Earned_Q1, Earned_Q2, Score)
    SELECT N'Mở lượt thi ASM001 + 2 câu trống',
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 1),
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 2),
           (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1);

    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM001', 'USR006', 1, 1, 1);
    INSERT INTO @Trace (Thao_Tac, Earned_Q1, Earned_Q2, Score)
    SELECT N'Q1 chọn #1 (đúng -> 4.00)',
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 1),
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 2),
           (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1);

    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM001', 'USR006', 1, 2, 1);
    INSERT INTO @Trace (Thao_Tac, Earned_Q1, Earned_Q2, Score)
    SELECT N'Q2 chọn #1 (thiếu -> 0.00)',
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 1),
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 2),
           (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1);

    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM001', 'USR006', 1, 2, 3);
    INSERT INTO @Trace (Thao_Tac, Earned_Q1, Earned_Q2, Score)
    SELECT N'Q2 thêm #3 (đủ #1, #3 -> 6.00, tổng 10.00)',
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 1),
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 2),
           (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1);

    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM001', 'USR006', 1, 2, 2);
    INSERT INTO @Trace (Thao_Tac, Earned_Q1, Earned_Q2, Score)
    SELECT N'Q2 thêm #2 (thừa -> 0.00, tổng 4.00)',
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 1),
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 2),
           (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1);

    DELETE FROM dbo.ANSWER_OPTION
    WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 2 AND Option_Order = 2;
    UPDATE dbo.ATTEMPT SET Submit_Time = '2026-09-10 10:20:00'
    WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1;
    INSERT INTO @Trace (Thao_Tac, Earned_Q1, Earned_Q2, Score)
    SELECT N'Bỏ #2 rồi nộp bài (tổng 10.00)',
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 1),
           (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1 AND Question_Order = 2),
           (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID = 'ASM001' AND Student_ID = 'USR006' AND Attempt_Order = 1);

    SELECT Buoc, Thao_Tac, Earned_Q1, Earned_Q2, Score FROM @Trace ORDER BY Buoc;
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi dây chuyền 2.2.2 (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

-- 2.2.2, rb-16, rb-11: chan sua diem tay, sua bai da nop, chon > 1 o single_choice, nop qua gio
PRINT N'--- 2.2.2 / câu trả lời / lượt làm quiz (ca âm) ---';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ANSWER SET Earned_Score = 99.00
    WHERE Assessment_ID = 'ASM005' AND Student_ID = 'USR004' AND Attempt_Order = 1 AND Question_Order = 1;
    ROLLBACK TRAN;
    PRINT N'Không chặn: Ghi đè Earned_Score = 99.00.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn sửa Earned_Score (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ATTEMPT SET Score = 99.00
    WHERE Assessment_ID = 'ASM005' AND Student_ID = 'USR004' AND Attempt_Order = 1;
    ROLLBACK TRAN;
    PRINT N'Không chặn: Ghi đè Score = 99.00.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn sửa Score (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM001', 'USR001', 2, 1, 2);
    ROLLBACK TRAN;
    PRINT N'Không chặn: Sửa phương án sau khi đã nộp.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn sửa phương án sau khi nộp (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM005', 'USR004', 1, 1, 2);
    ROLLBACK TRAN;
    PRINT N'Không chặn: Single_Choice chọn 2 phương án.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn chọn 2 phương án ở câu Single_Choice (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ATTEMPT SET Submit_Time = '2026-09-10 09:40:01'
    WHERE Assessment_ID = 'ASM005' AND Student_ID = 'USR004' AND Attempt_Order = 1;
    ROLLBACK TRAN;
    PRINT N'Không chặn: Nộp bài lố thời lượng 1 giây.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn nộp bài quá thời lượng (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time)
    VALUES ('ASM001', 'USR004', 1, '2026-09-10 10:00:00', NULL);
    ROLLBACK TRAN;
    PRINT N'Không chặn: Học viên Dropped vẫn làm Quiz.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn làm quiz khi đã Dropped (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;
GO

-- 2.3: tim kiem khoa hoc va thong ke theo to chuc
PRINT N'--- 2.3a sp_Search_Courses ---';
BEGIN TRY
    EXEC dbo.sp_Search_Courses @Keyword = N'SQL', @Publication_Status = N'Published';
    EXEC dbo.sp_Search_Courses @Organization_ID = 'ORG002';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi sp_Search_Courses (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;
GO

PRINT N'--- 2.3b sp_Stats_Courses_By_Org ---';
BEGIN TRY
    EXEC dbo.sp_Stats_Courses_By_Org @Min_Enrollments = 0;
    EXEC dbo.sp_Stats_Courses_By_Org @Min_Enrollments = 2;
    EXEC dbo.sp_Stats_Courses_By_Org @From_Date = '2026-09-12', @To_Date = '2026-09-30', @Min_Enrollments = 0;
    EXEC dbo.sp_Stats_Courses_By_Org @Organization_Keyword = N'Google', @Min_Enrollments = 3, @Min_Pass_Rate = 40.00;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Lỗi sp_Stats_Courses_By_Org (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;
GO

-- 2.4: tinh diem tong ket va xet dieu kien chung chi
PRINT N'--- 2.4a & 2.4b ---';
IF OBJECT_ID('dbo.ufn_Calc_Final_Score') IS NOT NULL
   AND OBJECT_ID('dbo.ufn_Check_Certificate_Eligible') IS NOT NULL
BEGIN
    EXEC sp_executesql N'
        SELECT
            e.Student_ID,
            e.Course_ID,
            e.Enrollment_Type,
            e.Academic_Status,
            dbo.ufn_Calc_Final_Score(e.Student_ID, e.Course_ID) AS Final_Score,
            dbo.ufn_Check_Certificate_Eligible(e.Student_ID, e.Course_ID) AS Certificate_Check
        FROM dbo.ENROLLMENT AS e
        ORDER BY e.Student_ID, e.Course_ID;

        SELECT
            dbo.ufn_Calc_Final_Score(''USR999'', ''CRS001'') AS Final_Score_Sai_Tham_So,
            dbo.ufn_Check_Certificate_Eligible(''USR999'', ''CRS001'') AS Check_Sai_Tham_So,
            dbo.ufn_Check_Certificate_Eligible(''USR003'', ''CRS001'') AS Check_Audit,
            dbo.ufn_Check_Certificate_Eligible(''USR006'', ''CRS002'') AS Check_Truot_Quiz;';
END
ELSE
    PRINT N'Bỏ qua 2.4: chưa nạp 02_functions.sql.';
GO

-- test nhanh cac rang buoc lien bang khac (rb-08, rb-15, khoa thang diem, rb-10, rb-18)
PRINT N'--- Ràng buộc liên bảng khác (ca âm) ---';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.PREREQUISITE (Target_Course_ID, Prerequisite_Course_ID) VALUES ('CRS001', 'CRS007');
    ROLLBACK TRAN;
    PRINT N'Không chặn: Tạo chu trình tiên quyết.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn tạo chu trình tiên quyết (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Publication_Status = N'Draft' WHERE Course_ID = 'CRS001';
    ROLLBACK TRAN;
    PRINT N'Không chặn: Hạ CRS001 về Draft.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn hạ khóa có học viên về Draft (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ASSESSMENT SET Weight = 0.5000 WHERE Assessment_ID = 'ASM001';
    ROLLBACK TRAN;
    PRINT N'Không chặn: Sửa Weight khi đã có ghi danh.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn khóa thang điểm (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.CERTIFICATE (Certificate_ID, Issue_Date, Verify_URL, Student_ID, Course_ID)
    VALUES ('CRTD01', '2026-09-10 10:00:00', 'https://verify.lms.edu.vn/CRTD01', 'USR003', 'CRS001');
    ROLLBACK TRAN;
    PRINT N'Không chặn: Cấp chứng chỉ cho học viên Audit.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn cấp chứng chỉ cho học viên Audit (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.CERTIFICATE SET Issue_Date = '2026-09-06 16:29:59' WHERE Certificate_ID = 'CRT001';
    ROLLBACK TRAN;
    PRINT N'Không chặn: Cấp CRT001 sớm hơn thời điểm hoàn thành.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn cấp chứng chỉ trước thời điểm hoàn thành (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;

BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = NULL, Coordinator_Start_Date = NULL WHERE Organization_ID = 'ORG001';
    ROLLBACK TRAN;
    PRINT N'Không chặn: Gỡ Coordinator của ORG001.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'Đã chặn gỡ điều phối viên (Msg ', ERROR_NUMBER(), N'): ', ERROR_MESSAGE());
END CATCH;
GO

