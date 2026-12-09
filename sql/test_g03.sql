-- =====================================================================
-- test_g03.sql — Bộ kiểm thử tự động cho Ngô Gia Bảo
-- Phạm vi: 02_functions (ufn_Effective_Grade, 2.4a ufn_Calc_Final_Score,
--          2.4b ufn_Check_Certificate_Eligible), 04_5_triggers_g03
--          (CERTIFICATE hoàn thành/chứng chỉ, SUBMISSION nộp/chấm bài tự luận), Pha 06_7.
-- Chạy sau khi đã nạp sạch CSDL (npm run db):
--   npm run db -- test_g03
-- =====================================================================
USE BTL2_LMS;
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;

DECLARE @Results TABLE (
    TC_ID  VARCHAR(30),
    Status VARCHAR(10),
    Detail NVARCHAR(400)
);
DECLARE @SubPass   INT;
DECLARE @SubFail   NVARCHAR(350);
DECLARE @SetupDone BIT;

-- =====================================================================
-- 1. Functions 02_functions.sql (TC-G03-FN-01, FN24A-01..02, FN24B-01)
-- =====================================================================

-- TC-G03-FN-01: dbo.ufn_Effective_Grade
BEGIN TRY
    IF dbo.ufn_Effective_Grade('ASM002', 8.00, '2026-09-10 23:59:00') = 8.00
       AND dbo.ufn_Effective_Grade('ASM002', 10.00, '2026-09-11 08:00:00') = 8.00
       AND dbo.ufn_Effective_Grade('ASM008', 8.00, '2026-09-21 09:00:00') = 6.00
       AND dbo.ufn_Effective_Grade('ASM004', 9.00, '2026-10-25 23:59:00') = 9.00
       AND dbo.ufn_Effective_Grade(NULL, 8.00, '2026-09-10 10:00:00') = -1.00
       AND dbo.ufn_Effective_Grade('ASM999', 8.00, '2026-09-10 10:00:00') = -1.00
       AND dbo.ufn_Effective_Grade('ASM002', -0.01, '2026-09-10 10:00:00') = -1.00
        INSERT INTO @Results VALUES ('TC-G03-FN-01', 'PASS', N'ufn_Effective_Grade đúng hạn, phạt 20%/25%/0% và trả -1.00 khi sai đầu vào.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G03-FN-01', 'FAIL', N'Sai giá trị hoàn trả từ dbo.ufn_Effective_Grade.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G03-FN-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G03-FN24A-01: dbo.ufn_Calc_Final_Score trên toàn bộ 10 cặp ghi danh mẫu
BEGIN TRY
    IF dbo.ufn_Calc_Final_Score('USR001', 'CRS001') = 0.9400
       AND dbo.ufn_Calc_Final_Score('USR002', 'CRS001') = 0.8800
       AND dbo.ufn_Calc_Final_Score('USR003', 'CRS001') = 0.6600
       AND dbo.ufn_Calc_Final_Score('USR003', 'CRS002') = 0.9000
       AND dbo.ufn_Calc_Final_Score('USR005', 'CRS002') = 0.9500
       AND dbo.ufn_Calc_Final_Score('USR005', 'CRS003') = 0.9100
       AND dbo.ufn_Calc_Final_Score('USR006', 'CRS002') = 0.2000
       AND dbo.ufn_Calc_Final_Score('USR004', 'CRS003') = 0.0000
       AND dbo.ufn_Calc_Final_Score('USR001', 'CRS004') = 0.3000
       AND dbo.ufn_Calc_Final_Score('USR004', 'CRS001') = 0.0000
        INSERT INTO @Results VALUES ('TC-G03-FN24A-01', 'PASS', N'ufn_Calc_Final_Score khớp tuyệt đối 10/10 cặp dữ liệu mẫu.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G03-FN24A-01', 'FAIL', N'Một hoặc nhiều cặp Final_Score lệch so với SAMPLE_DATA_CONTRACT.md.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G03-FN24A-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G03-FN24A-02: Giá trị canh -1.0000 của dbo.ufn_Calc_Final_Score
BEGIN TRY
    IF dbo.ufn_Calc_Final_Score(NULL, 'CRS001') = -1.0000
       AND dbo.ufn_Calc_Final_Score('USR001', NULL) = -1.0000
       AND dbo.ufn_Calc_Final_Score('USR999', 'CRS001') = -1.0000
       AND dbo.ufn_Calc_Final_Score('USR001', 'CRS005') = -1.0000
        INSERT INTO @Results VALUES ('TC-G03-FN24A-02', 'PASS', N'ufn_Calc_Final_Score trả -1.0000 cho NULL/không tồn tại/chưa ghi danh.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G03-FN24A-02', 'FAIL', N'Sai giá trị canh sentinel của ufn_Calc_Final_Score.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G03-FN24A-02', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G03-FN24B-01: dbo.ufn_Check_Certificate_Eligible (2.4b)
BEGIN TRY
    DECLARE @R1 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible('USR001', 'CRS001');
    DECLARE @R2 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible('USR003', 'CRS001');
    DECLARE @R3 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible('USR004', 'CRS001');
    DECLARE @R4 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible('USR006', 'CRS002');
    DECLARE @R5 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible('USR004', 'CRS003');
    DECLARE @S1 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible(NULL, 'CRS001');
    DECLARE @S2 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible('USR999', 'CRS001');
    DECLARE @S3 NVARCHAR(200) = dbo.ufn_Check_Certificate_Eligible('USR001', 'CRS005');

    IF @R1 = N'ELIGIBLE'
       AND @R2 LIKE N'AUDIT_ONLY:%'
       AND LEN(LTRIM(RTRIM(COALESCE(@R3, N'')))) > 0 AND @R3 <> N'ELIGIBLE' AND @R3 NOT LIKE N'AUDIT_ONLY:%' AND @R3 NOT LIKE N'INVALID:%'
       AND LEN(LTRIM(RTRIM(COALESCE(@R4, N'')))) > 0 AND @R4 <> N'ELIGIBLE' AND @R4 NOT LIKE N'AUDIT_ONLY:%' AND @R4 NOT LIKE N'INVALID:%'
       AND LEN(LTRIM(RTRIM(COALESCE(@R5, N'')))) > 0 AND @R5 <> N'ELIGIBLE' AND @R5 NOT LIKE N'AUDIT_ONLY:%' AND @R5 NOT LIKE N'INVALID:%'
       AND @S1 LIKE N'INVALID:%' AND @S2 LIKE N'INVALID:%' AND @S3 LIKE N'INVALID:%'
        INSERT INTO @Results VALUES ('TC-G03-FN24B-01', 'PASS', N'2.4b phân tách chuẩn ELIGIBLE, AUDIT_ONLY, lý do trượt/Dropped và INVALID.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G03-FN24B-01', 'FAIL', LEFT(CONCAT(N'R1=',@R1,N'; R2=',@R2,N'; R4=',@R4,N'; S3=',@S3), 400));
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G03-FN24B-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- =====================================================================
-- 2. Triggers 04_5_triggers_g03.sql (CERTIFICATE & SUBMISSION)
-- =====================================================================

-- TC-G03-TRG10-01: Chặn cấp chứng chỉ cho học viên Audit (USR003, CRS001)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.CERTIFICATE VALUES ('CRTT01','2026-09-07 10:00:00','https://verify.lms.edu.vn/CRTT01','USR003','CRS001'); SET @SubFail=N'Cho cấp chứng chỉ cho Audit.'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass=1; ELSE SET @SubFail=CONCAT(N'Msg ',ERROR_NUMBER(),N': ',ERROR_MESSAGE()); END CATCH;
INSERT INTO @Results VALUES ('TC-G03-TRG10-01', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn cấp chứng chỉ cho học viên Audit.' ELSE LEFT(@SubFail, 400) END);

-- TC-G03-TRG10-02: Chặn cấp chứng chỉ khi In_Progress / Dropped / chưa ghi danh
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.CERTIFICATE VALUES ('CRTT02','2026-09-10 10:00:00','https://verify.lms.edu.vn/CRTT02','USR006','CRS002'); SET @SubFail+=N' [In_Progress]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [C1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.CERTIFICATE VALUES ('CRTT03','2026-09-10 10:00:00','https://verify.lms.edu.vn/CRTT03','USR004','CRS001'); SET @SubFail+=N' [Dropped]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [C2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.CERTIFICATE VALUES ('CRTT04','2026-09-10 10:00:00','https://verify.lms.edu.vn/CRTT04','USR001','CRS005'); SET @SubFail+=N' [Unenrolled]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [C3 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G03-TRG10-02', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Chặn cấp chứng chỉ cho In_Progress/Dropped/Chưa ghi danh.' ELSE LEFT(@SubFail, 400) END);

-- TC-G03-TRG10-03: Biên giờ cùng ngày CourseCompletionTime (16:29:59 bị chặn vs 16:30:00 thành công)
SET @SubPass = 0; SET @SubFail = N'';
-- Ca 1 (âm UPDATE): CRT001 có CourseCompletionTime = 2026-09-06 16:30:00
BEGIN TRY BEGIN TRAN; UPDATE dbo.CERTIFICATE SET Issue_Date = '2026-09-06 16:29:59' WHERE Certificate_ID = 'CRT001'; SET @SubFail+=N' [UPDATE CRT001 sớm 1s]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U_Early ',ERROR_NUMBER(),']'); END CATCH;

-- Ca 2 (âm INSERT): hoàn tất (USR001, CRS002) lúc 2026-09-21 16:30:00 rồi thử cấp lúc 16:29:59
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    UPDATE dbo.VIEWS_LECTURE SET Progress = 100, Completion_Date = '2026-09-21' WHERE Student_ID='USR001' AND Lecture_ID='LEC003';
    INSERT INTO dbo.VIEWS_LECTURE VALUES ('USR001','LEC004',100,'2026-09-21');
    INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-21 10:00:00',NULL);
    INSERT INTO dbo.ANSWER (Assessment_ID,Student_ID,Attempt_Order,Question_Order) VALUES ('ASM003','USR001',1,1),('ASM003','USR001',1,2);
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003','USR001',1,1,2),('ASM003','USR001',1,2,1),('ASM003','USR001',1,2,2);
    UPDATE dbo.ATTEMPT SET Submit_Time='2026-09-21 10:15:00' WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1;
    INSERT INTO dbo.SUBMISSION VALUES ('ASM004','USR001',1,'2026-09-21 11:00:00','https://sub.vn/1',9.00,N'Tốt','2026-09-21 16:30:00','USR008');
    UPDATE dbo.ENROLLMENT SET Academic_Status = N'Completed' WHERE Student_ID='USR001' AND Course_ID='CRS002';
    SET @SetupDone = 1;
    INSERT INTO dbo.CERTIFICATE VALUES ('CRTT05','2026-09-21 16:29:59','https://verify.lms.edu.vn/CRTT05','USR001','CRS002');
    SET @SubFail+=N' [INSERT CRTT05 sớm 1s]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [I_Early setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),N': ',LEFT(ERROR_MESSAGE(),80),']'); END CATCH;

-- Ca 3 (dương INSERT): cùng điều kiện trên, cấp đúng biên 2026-09-21 16:30:00
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.VIEWS_LECTURE SET Progress = 100, Completion_Date = '2026-09-21' WHERE Student_ID='USR001' AND Lecture_ID='LEC003';
    INSERT INTO dbo.VIEWS_LECTURE VALUES ('USR001','LEC004',100,'2026-09-21');
    INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-21 10:00:00',NULL);
    INSERT INTO dbo.ANSWER (Assessment_ID,Student_ID,Attempt_Order,Question_Order) VALUES ('ASM003','USR001',1,1),('ASM003','USR001',1,2);
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003','USR001',1,1,2),('ASM003','USR001',1,2,1),('ASM003','USR001',1,2,2);
    UPDATE dbo.ATTEMPT SET Submit_Time='2026-09-21 10:15:00' WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1;
    INSERT INTO dbo.SUBMISSION VALUES ('ASM004','USR001',1,'2026-09-21 11:00:00','https://sub.vn/1',9.00,N'Tốt','2026-09-21 16:30:00','USR008');
    UPDATE dbo.ENROLLMENT SET Academic_Status = N'Completed' WHERE Student_ID='USR001' AND Course_ID='CRS002';
    INSERT INTO dbo.CERTIFICATE VALUES ('CRTT05','2026-09-21 16:30:00','https://verify.lms.edu.vn/CRTT05','USR001','CRS002');
    IF EXISTS (SELECT 1 FROM dbo.CERTIFICATE WHERE Certificate_ID='CRTT05') SET @SubPass+=1; ELSE SET @SubFail+=N' [Không thấy CRTT05]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; SET @SubFail+=CONCAT(N' [I_Exact ',ERROR_NUMBER(),N': ',LEFT(ERROR_MESSAGE(),80),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G03-TRG10-03', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Chuẩn xác biên giờ DATETIME2(0) cùng ngày (16:29:59 chặn / 16:30:00 qua).' ELSE LEFT(@SubFail, 400) END);

-- TC-G03-TRG10-04: Khóa UPDATE Certificate_ID / Student_ID / Course_ID
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; UPDATE dbo.CERTIFICATE SET Certificate_ID='CRTT99' WHERE Certificate_ID='CRT001'; SET @SubFail+=N' [Đổi Cert_ID]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [K1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.CERTIFICATE SET Student_ID='USR006' WHERE Certificate_ID='CRT001'; SET @SubFail+=N' [Đổi Student_ID]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [K2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.CERTIFICATE SET Course_ID='CRS005' WHERE Certificate_ID='CRT001'; SET @SubFail+=N' [Đổi Course_ID]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [K3 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G03-TRG10-04', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Khóa sửa Certificate_ID/Student_ID/Course_ID.' ELSE LEFT(@SubFail, 400) END);

-- TC-G03-TRG13-01: SUBMISSION nộp/chấm bài tự luận (9 ca âm)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.SUBMISSION VALUES ('ASM002','USR004',1,'2026-09-05 10:00:00','https://s.vn/1',NULL,NULL,NULL,NULL); SET @SubFail+=N' [Dropped]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.SUBMISSION VALUES ('ASM002','USR001',3,'2026-09-07 10:00:00','https://s.vn/2',NULL,NULL,NULL,NULL); SET @SubFail+=N' [Completed]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.SUBMISSION VALUES ('ASM008','USR001',2,'2026-09-11 23:59:59','https://s.vn/3',NULL,NULL,NULL,NULL); SET @SubFail+=N' [Sub<EnrollDate]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S3 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.SUBMISSION VALUES ('ASM004','USR001',1,'2026-10-25 23:59:01','https://s.vn/4',NULL,NULL,NULL,NULL); SET @SubFail+=N' [AllowLate=0 +1s]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S4 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.SUBMISSION SET Grade=8.00,Feedback=N'Sai GV',Grading_Date='2026-09-25 14:00:00',Lecturer_ID='USR007' WHERE Assessment_ID='ASM006' AND Student_ID='USR004' AND Submission_Order=1; SET @SubFail+=N' [Wrong Lecturer]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S5 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.SUBMISSION SET Grade=10.50,Feedback=N'Vượt Max',Grading_Date='2026-09-25 14:00:00',Lecturer_ID='USR009' WHERE Assessment_ID='ASM006' AND Student_ID='USR004' AND Submission_Order=1; SET @SubFail+=N' [Grade>Max]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S6 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.SUBMISSION SET Content_Link='https://tamper.vn/new' WHERE Assessment_ID='ASM002' AND Student_ID='USR001' AND Submission_Order=2; SET @SubFail+=N' [Sửa Link sau chấm]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S7 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.SUBMISSION SET Submit_Time='2026-09-06 13:00:00' WHERE Assessment_ID='ASM002' AND Student_ID='USR001' AND Submission_Order=2; SET @SubFail+=N' [Sửa Submit_Time sau chấm]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S8 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.SUBMISSION SET Submission_Order=2 WHERE Assessment_ID='ASM006' AND Student_ID='USR004' AND Submission_Order=1; SET @SubFail+=N' [Đổi PK SubOrder]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [S9 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G03-TRG13-01', CASE WHEN @SubPass = 9 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 9 THEN N'Ràng buộc nộp/chấm bài tự luận chặn đủ 9 ca vi phạm SUBMISSION.' ELSE LEFT(@SubFail, 400) END);

-- TC-G03-TRG13-02: Chấm bài hợp lệ trên (ASM006, USR004, 1)
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.SUBMISSION
    SET Grade = 8.50, Feedback = N'Đạt yêu cầu', Grading_Date = '2026-09-25 14:00:00', Lecturer_ID = 'USR009'
    WHERE Assessment_ID='ASM006' AND Student_ID='USR004' AND Submission_Order=1;
    IF EXISTS (SELECT 1 FROM dbo.SUBMISSION WHERE Assessment_ID='ASM006' AND Student_ID='USR004' AND Submission_Order=1 AND Grade=8.50 AND Lecturer_ID='USR009')
        INSERT INTO @Results VALUES ('TC-G03-TRG13-02', 'PASS', N'Chấm bài hợp lệ cho (ASM006, USR004, 1) thành công.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G03-TRG13-02', 'FAIL', N'Không thấy điểm chấm sau UPDATE.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G03-TRG13-02', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- =====================================================================
-- 3. Kiểm tra Dữ liệu Mẫu Pha 06_7 (TC-G03-DAT-01)
-- =====================================================================
BEGIN TRY
    IF (SELECT COUNT(*) FROM dbo.SUBMISSION) = 9
       AND (SELECT COUNT(*) FROM dbo.CERTIFICATE) = 5
       AND (SELECT COUNT(*) FROM dbo.ENROLLMENT) = 12
       AND (SELECT COUNT(*) FROM dbo.ENROLLMENT WHERE Academic_Status = N'Completed') = 6
       AND (SELECT COUNT(*) FROM dbo.ENROLLMENT WHERE Academic_Status = N'In_Progress') = 5
       AND (SELECT COUNT(*) FROM dbo.ENROLLMENT WHERE Academic_Status = N'Dropped') = 1
       AND NOT EXISTS (SELECT 1 FROM dbo.CERTIFICATE WHERE Student_ID = 'USR003' AND Course_ID = 'CRS001')
        INSERT INTO @Results VALUES ('TC-G03-DAT-01', 'PASS', N'Khớp đủ số dòng Pha 06_7 (9 SUB, 5 CERT, 12 ENR: 6/5/1, 0 Cert cho Audit).');
    ELSE
        INSERT INTO @Results VALUES ('TC-G03-DAT-01', 'FAIL', N'Sai số dòng hoặc trạng thái sau Pha 06_7.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G03-DAT-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- =====================================================================
-- Tổng kết (Tách 2 batch GO để luôn in đủ bảng kết quả trước khi THROW 59999)
-- =====================================================================
DROP TABLE IF EXISTS #TestSummary;
SELECT TC_ID, Status, Detail INTO #TestSummary FROM @Results;
SELECT TC_ID, Status, Detail FROM #TestSummary;
GO

SET NOCOUNT ON;
DECLARE @Total  INT = (SELECT COUNT(*) FROM #TestSummary);
DECLARE @Failed INT = (SELECT COUNT(*) FROM #TestSummary WHERE Status <> 'PASS');
PRINT CONCAT(N'=== KẾT QUẢ test_g03: ', @Total - @Failed, N'/', @Total, N' PASS ===');
DROP TABLE IF EXISTS #TestSummary;
IF @Failed > 0
    THROW 59999, N'Có testcase thất bại trong test_g03.sql. Xem bảng kết quả ở trên.', 1;
GO
