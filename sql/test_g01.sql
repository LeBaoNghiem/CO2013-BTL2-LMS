-- =====================================================================
-- test_g01.sql — Bộ kiểm thử tự động cho Nguyễn Hữu Duy
-- Phạm vi: 04_4_triggers_g01 (8A USER/ASSESSMENT + câu hỏi/phương án, thời gian QUIZ, lượt làm quiz phía QUIZ, tổng điểm câu hỏi, tổng trọng số + Rubric Lock),
--          05_2_procedures_g01 (2.3a sp_Search_Courses & 2.3b sp_Stats_Courses_By_Org),
--          Pha 06_3_assessments.
-- Chạy sau khi đã nạp sạch CSDL (npm run db):
--   npm run db -- test_g01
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
-- 1. Triggers 04_4_triggers_g01.sql (TC-G01-TRG*)
-- =====================================================================

-- TC-G01-TRG8A-01: Phân rã rời 8A trên [USER] & STUDENT/LECTURER/[ADMIN]
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.STUDENT VALUES ('USR007',N'TS',N'Mục tiêu'); SET @SubFail+=N' [LECT->STUDENT]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.LECTURER VALUES ('USR001',1); SET @SubFail+=N' [STU->LECT]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[ADMIN] VALUES ('USR001',N'Level 1',N'Scope'); SET @SubFail+=N' [STU->ADMIN]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U3 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.[USER] SET Role = N'Lecturer' WHERE User_ID = 'USR001'; SET @SubFail+=N' [Đổi USER.Role khi có con]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U4 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G01-TRG8A-01', CASE WHEN @SubPass = 4 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 4 THEN N'8A chặn đủ 4 vi phạm phân rã rời trên [USER].' ELSE LEFT(@SubFail, 400) END);

-- TC-G01-TRG8A-02: Phân rã rời 8A trên ASSESSMENT & QUIZ/ASSIGNMENT (trên Draft CRS006, tránh lẫn Rubric Lock)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.QUIZ VALUES ('ASM010','2026-09-10 08:00:00',30,1); SET @SubFail+=N' [ASG->QUIZ]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [A1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ASSIGNMENT VALUES ('ASM011',N'Desc',0.00,0); SET @SubFail+=N' [QUIZ->ASG]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [A2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSESSMENT SET Assessment_Type = N'Assignment' WHERE Assessment_ID = 'ASM011'; SET @SubFail+=N' [Đổi Assessment_Type khi có QUIZ]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [A3 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G01-TRG8A-02', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'8A chặn đủ 3 vi phạm phân rã rời trên ASSESSMENT (Draft).' ELSE LEFT(@SubFail, 400) END);

-- TC-G01-TRG05-01: thời gian QUIZ Open_Time & DATEADD Duration so với Creation_Date & Deadline
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUIZ SET Open_Time='2026-09-02 08:00:00' WHERE Assessment_ID='ASM011'; SET @SubFail+=N' [Open<=Creation]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Q1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUIZ SET Open_Time='2026-11-25 23:40:00' WHERE Assessment_ID='ASM011'; SET @SubFail+=N' [Open+20m > Deadline]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Q2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSESSMENT SET Deadline='2026-09-10 08:19:59' WHERE Assessment_ID='ASM011'; SET @SubFail+=N' [Deadline < Open+20m]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Q3 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.QUIZ SET Open_Time='2026-11-25 23:39:00' WHERE Assessment_ID='ASM011';
    SET @SubPass += 1;
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; SET @SubFail+=CONCAT(N' [RB05_OK ',ERROR_NUMBER(),N': ',LEFT(ERROR_MESSAGE(),80),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G01-TRG05-01', CASE WHEN @SubPass = 4 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 4 THEN N'Ràng buộc thời gian QUIZ chặn đúng cả 2 phía QUIZ/ASSESSMENT và cho biên DATEADD=Deadline.' ELSE LEFT(@SubFail, 400) END);

-- TC-G01-TRG17-01: tổng trọng số SUM(Weight)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ASSESSMENT VALUES ('ASMT01',N'Assignment',N'Vượt Weight','2026-09-05 08:00:00','2026-11-25 23:59:00',10.00,5.00,0.0500,'CRS006',1); SET @SubFail+=N' [Draft > 1.0]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [W1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSESSMENT SET Weight=0.8000 WHERE Assessment_ID='ASM009'; SET @SubFail+=N' [Published Weight<>1]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [W2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.SECTION VALUES ('CRS007',1,N'Tuần 1 tạm');
    INSERT INTO dbo.ASSESSMENT VALUES ('ASMT02',N'Assignment',N'Draft Weight 0.4','2026-09-06 08:00:00','2026-11-25 23:59:00',10.00,5.00,0.4000,'CRS007',1);
    SET @SubPass += 1;
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; SET @SubFail+=CONCAT(N' [W_OK ',ERROR_NUMBER(),N': ',LEFT(ERROR_MESSAGE(),80),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G01-TRG17-01', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Ràng buộc tổng trọng số chặn Draft >1 và Published <>1, cho phép Draft <1.' ELSE LEFT(@SubFail, 400) END);

-- TC-G01-TRG12-01: tổng điểm câu hỏi SUM(Points) so với Max_Score
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.QUESTION VALUES ('ASM011',3,N'Q3 vượt Max',1.00,N'Single_Choice'); SET @SubFail+=N' [Draft Points>Max]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [P1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSESSMENT SET Max_Score=9.00 WHERE Assessment_ID='ASM011'; SET @SubFail+=N' [Max_Score < SUM(Points)]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [P2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUESTION SET Points=4.00 WHERE Assessment_ID='ASM009' AND Question_Order=1; SET @SubFail+=N' [Published SUM<>Max]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [P3 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G01-TRG12-01', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Ràng buộc tổng điểm câu hỏi chặn tổng Points vượt/lệch Max_Score ở cả 2 phía.' ELSE LEFT(@SubFail, 400) END);

-- TC-G01-TRG04-01: câu hỏi/phương án bất biến thứ tự, Single_Choice, hạ Multiple->Single, xóa đáp án đúng khóa Published
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    UPDATE dbo.ASSESSMENT SET Max_Score=15.00 WHERE Assessment_ID='ASM011';
    INSERT INTO dbo.QUESTION VALUES ('ASM011',3,N'Q3 tạm',5.00,N'Multiple_Choice');
    SET @SetupDone = 1;
    UPDATE dbo.QUESTION SET Question_Order = 4 WHERE Assessment_ID='ASM011' AND Question_Order=3;
    SET @SubFail+=N' [Đổi Question_Order]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [RB04_1 setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUESTION_OPTION SET Option_Order=5 WHERE Assessment_ID='ASM011' AND Question_Order=1 AND Option_Order=3; SET @SubFail+=N' [Đổi Option_Order]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [RB04_2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUESTION_OPTION SET Is_Correct=1 WHERE Assessment_ID='ASM011' AND Question_Order=1 AND Option_Order=1; SET @SubFail+=N' [Single_Choice 2 đáp án]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [RB04_3 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    UPDATE dbo.ASSESSMENT SET Max_Score=15.00 WHERE Assessment_ID='ASM011';
    INSERT INTO dbo.QUESTION VALUES ('ASM011',3,N'Q3 Mult',5.00,N'Multiple_Choice');
    INSERT INTO dbo.QUESTION_OPTION VALUES ('ASM011',3,1,N'Đúng 1',1), ('ASM011',3,2,N'Đúng 2',1);
    SET @SetupDone = 1;
    UPDATE dbo.QUESTION SET Question_Type = N'Single_Choice' WHERE Assessment_ID='ASM011' AND Question_Order=3;
    SET @SubFail+=N' [Hạ Multiple->Single khi 2 đáp án]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [RB04_4 setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; DELETE FROM dbo.QUESTION_OPTION WHERE Assessment_ID='ASM009' AND Question_Order=1 AND Option_Order=1; SET @SubFail+=N' [Xóa đáp án đúng duy nhất CRS005]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [RB04_5 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G01-TRG04-01', CASE WHEN @SubPass = 5 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 5 THEN N'Ràng buộc câu hỏi/phương án chặn đủ 5 trường hợp thứ tự và phương án đúng.' ELSE LEFT(@SubFail, 400) END);

-- TC-G01-TRGLK-01: Khóa thang điểm sau ENROLLMENT (tách biệt khỏi câu hỏi/phương án, lượt làm quiz, tổng điểm câu hỏi, tổng trọng số) & lượt làm quiz phía QUIZ (8 âm + 2 dương)
SET @SubPass = 0; SET @SubFail = N'';
-- LK1: Cân lại Weight 0.50 + 0.50 = 1.00 trong 1 lệnh (thỏa tổng trọng số, chỉ Rubric Lock chặn)
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSESSMENT SET Weight=0.5000 WHERE Assessment_ID IN ('ASM001','ASM002'); SET @SubFail+=N' [Lock Weight]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSESSMENT SET Deadline='2026-10-30 23:59:00' WHERE Assessment_ID='ASM001'; SET @SubFail+=N' [Lock Deadline]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK2 ',ERROR_NUMBER(),']'); END CATCH;
-- LK3: Tăng Max_Attempts trên ASM007 (CRS004 có ENROLLMENT, 0 ATTEMPT -> thuần Rubric Lock)
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUIZ SET Max_Attempts=3 WHERE Assessment_ID='ASM007'; SET @SubFail+=N' [Lock MaxAtt ASM007]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK3 ',ERROR_NUMBER(),']'); END CATCH;
-- LK4: Hạ Max_Attempts < MAX(Attempt_Order) trên ASM001 (lượt làm quiz đã có 2 lượt thi)
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUIZ SET Max_Attempts=1 WHERE Assessment_ID='ASM001'; SET @SubFail+=N' [lượt làm quiz MaxAtt ASM001]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK4 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSIGNMENT SET Late_Penalty_Percent=10.00 WHERE Assessment_ID='ASM002'; SET @SubFail+=N' [Lock Penalty]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK5 ',ERROR_NUMBER(),']'); END CATCH;
-- LK6: Cân lại Points Q1/Q2 = 5.00 + 5.00 = 10.00 trong 1 lệnh (thỏa tổng điểm câu hỏi, chỉ Rubric Lock chặn)
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUESTION SET Points=5.00 WHERE Assessment_ID='ASM001' AND Question_Order IN (1,2); SET @SubFail+=N' [Lock Points]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK6 ',ERROR_NUMBER(),']'); END CATCH;
-- LK7: Hoán đổi Is_Correct #1<->#2 trên ASM001 Q1 trong 1 lệnh (thỏa câu hỏi/phương án, chỉ Rubric Lock chặn)
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUESTION_OPTION SET Is_Correct = CASE Option_Order WHEN 1 THEN 0 ELSE 1 END WHERE Assessment_ID='ASM001' AND Question_Order=1 AND Option_Order IN (1,2); SET @SubFail+=N' [Lock Is_Correct]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK7 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ASSESSMENT VALUES ('ASMTLK',N'Assignment',N'Thêm mới sau enroll','2026-09-10 08:00:00','2026-11-20 23:59:00',10.00,5.00,0.1000,'CRS001',1); SET @SubFail+=N' [Insert ASM sau enroll]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LK8 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ASSESSMENT SET Assessment_Name=N'Tên mới hợp lệ' WHERE Assessment_ID='ASM001'; SET @SubPass+=1; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; SET @SubFail+=CONCAT(N' [PosName ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.QUIZ SET Max_Attempts=1 WHERE Assessment_ID='ASM009'; SET @SubPass+=1; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRAN; SET @SubFail+=CONCAT(N' [PosASM009 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G01-TRGLK-01', CASE WHEN @SubPass = 10 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 10 THEN N'Khóa đủ 5 bảng thang điểm sau ENROLLMENT (độc lập câu hỏi/phương án, lượt làm quiz, tổng điểm câu hỏi, tổng trọng số) và vẫn cho sửa tên/0-enroll.' ELSE LEFT(@SubFail, 400) END);

-- =====================================================================
-- 2. Stored Procedures Mục 2.3 (05_2_procedures_g01.sql: TC-G01-SP23A/B)
-- =====================================================================

-- TC-G01-SP23A-01: sp_Search_Courses mặc định đủ 7 khóa & thứ tự chuẩn
BEGIN TRY
    DECLARE @SearchRes TABLE (
        RowNum             INT IDENTITY(1,1),
        Course_ID          VARCHAR(20),
        Course_Name        NVARCHAR(200),
        [Description]      NVARCHAR(MAX),
        Publication_Status NVARCHAR(20),
        Creation_Date      DATE,
        Passing_Score      DECIMAL(5,4),
        Organization_ID    VARCHAR(20),
        Organization_Name  NVARCHAR(150),
        Lecturer_ID        VARCHAR(20),
        Lecturer_Name      NVARCHAR(120),
        Enrolled_Count     INT
    );
    INSERT INTO @SearchRes (
        Course_ID, Course_Name, [Description], Publication_Status, Creation_Date,
        Passing_Score, Organization_ID, Organization_Name, Lecturer_ID, Lecturer_Name, Enrolled_Count
    )
    EXEC dbo.sp_Search_Courses;

    IF (SELECT COUNT(*) FROM @SearchRes) = 7
       AND EXISTS (SELECT 1 FROM @SearchRes WHERE RowNum = 1 AND Course_ID = 'CRS007')
       AND EXISTS (SELECT 1 FROM @SearchRes WHERE RowNum = 7 AND Course_ID = 'CRS001')
       AND EXISTS (SELECT 1 FROM @SearchRes WHERE Course_ID = 'CRS001' AND Enrolled_Count = 4)
       AND EXISTS (SELECT 1 FROM @SearchRes WHERE Course_ID = 'CRS002' AND Enrolled_Count = 4)
       AND EXISTS (SELECT 1 FROM @SearchRes WHERE Course_ID = 'CRS003' AND Enrolled_Count = 2)
       AND EXISTS (SELECT 1 FROM @SearchRes WHERE Course_ID = 'CRS004' AND Enrolled_Count = 2)
       AND EXISTS (SELECT 1 FROM @SearchRes WHERE Course_ID = 'CRS005' AND Enrolled_Count = 0)
        INSERT INTO @Results VALUES ('TC-G01-SP23A-01', 'PASS', N'sp_Search_Courses trả đúng 7 khóa, đúng ORDER BY & Enrolled_Count.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G01-SP23A-01', 'FAIL', N'Sai số dòng, thứ tự hoặc Enrolled_Count ở sp_Search_Courses.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G01-SP23A-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G01-SP23A-02: sp_Search_Courses lọc kết hợp & không khớp
BEGIN TRY
    DELETE FROM @SearchRes;
    INSERT INTO @SearchRes (
        Course_ID, Course_Name, [Description], Publication_Status, Creation_Date,
        Passing_Score, Organization_ID, Organization_Name, Lecturer_ID, Lecturer_Name, Enrolled_Count
    )
    EXEC dbo.sp_Search_Courses
        @Keyword = N'SQL',
        @Organization_ID = 'ORG001',
        @Publication_Status = N'Published',
        @Lecturer_ID = 'USR007';
    DECLARE @HitCnt INT = (SELECT COUNT(*) FROM @SearchRes);
    DECLARE @HitId  VARCHAR(20) = (SELECT TOP (1) Course_ID FROM @SearchRes);

    DELETE FROM @SearchRes;
    INSERT INTO @SearchRes (
        Course_ID, Course_Name, [Description], Publication_Status, Creation_Date,
        Passing_Score, Organization_ID, Organization_Name, Lecturer_ID, Lecturer_Name, Enrolled_Count
    )
    EXEC dbo.sp_Search_Courses @Keyword = N'Không tồn tại XYZ';

    IF @HitCnt = 1 AND @HitId = 'CRS001' AND (SELECT COUNT(*) FROM @SearchRes) = 0
        INSERT INTO @Results VALUES ('TC-G01-SP23A-02', 'PASS', N'Lọc kết hợp trả CRS001; từ khóa lạ trả 0 dòng.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G01-SP23A-02', 'FAIL', CONCAT(N'Hit=', @HitCnt, N' (', @HitId, N'), Empty=', (SELECT COUNT(*) FROM @SearchRes)));
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G01-SP23A-02', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G01-SP23B-01: sp_Stats_Courses_By_Org mặc định (không nhân bản, giữ tổ chức 0 ghi danh)
BEGIN TRY
    DECLARE @StatsRes TABLE (
        Organization_ID       VARCHAR(20),
        Organization_Name     NVARCHAR(150),
        Coordinator_Name      NVARCHAR(120),
        Total_Courses         INT,
        Total_Enrollments     INT,
        Completed_Enrollments INT,
        Total_Certificates    INT,
        Pass_Rate_Percent     DECIMAL(5,2)
    );
    INSERT INTO @StatsRes
    EXEC dbo.sp_Stats_Courses_By_Org;

    IF (SELECT COUNT(*) FROM @StatsRes) = 5
       AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID='ORG001' AND Total_Courses=2 AND Total_Enrollments=6 AND Completed_Enrollments=3 AND Total_Certificates=2 AND Pass_Rate_Percent=50.00)
       AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID='ORG002' AND Total_Courses=2 AND Total_Enrollments=4 AND Completed_Enrollments=2 AND Total_Certificates=2 AND Pass_Rate_Percent=50.00)
       AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID='ORG003' AND Total_Courses=1 AND Total_Enrollments=2 AND Completed_Enrollments=1 AND Total_Certificates=1 AND Pass_Rate_Percent=50.00)
       AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID='ORG004' AND Total_Courses=1 AND Total_Enrollments=0 AND Completed_Enrollments=0 AND Total_Certificates=0 AND Pass_Rate_Percent=0.00)
       AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID='ORG005' AND Total_Courses=1 AND Total_Enrollments=0 AND Completed_Enrollments=0 AND Total_Certificates=0 AND Pass_Rate_Percent=0.00)
        INSERT INTO @Results VALUES ('TC-G01-SP23B-01', 'PASS', N'sp_Stats_Courses_By_Org khớp 5/5 tổ chức, không nhân bản, giữ ORG004/005.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G01-SP23B-01', 'FAIL', N'Sai số tổng hợp trong sp_Stats_Courses_By_Org.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G01-SP23B-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G01-SP23B-02: Lọc ngày trong LEFT JOIN ON, HAVING & WHERE (@Organization_Keyword)
BEGIN TRY
    DELETE FROM @StatsRes;
    INSERT INTO @StatsRes
    EXEC dbo.sp_Stats_Courses_By_Org @From_Date = '2026-09-12', @To_Date = '2026-09-30', @Min_Enrollments = 0;

    DECLARE @KeepAllOrgs BIT = CASE WHEN
        (SELECT COUNT(*) FROM @StatsRes) = 5
        AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID='ORG001' AND Total_Enrollments=2)
        AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID='ORG002' AND Total_Enrollments=0)
    THEN 1 ELSE 0 END;

    DELETE FROM @StatsRes;
    INSERT INTO @StatsRes
    EXEC dbo.sp_Stats_Courses_By_Org @Min_Enrollments = 3, @Min_Pass_Rate = 40.00;

    DECLARE @HavingOk BIT = CASE WHEN
        (SELECT COUNT(*) FROM @StatsRes) = 2
        AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID = 'ORG001')
        AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID = 'ORG002')
    THEN 1 ELSE 0 END;

    DELETE FROM @StatsRes;
    INSERT INTO @StatsRes
    EXEC dbo.sp_Stats_Courses_By_Org @Organization_Keyword = N'Bách Khoa';

    IF @KeepAllOrgs = 1 AND @HavingOk = 1
       AND (SELECT COUNT(*) FROM @StatsRes) = 1
       AND EXISTS (SELECT 1 FROM @StatsRes WHERE Organization_ID = 'ORG001')
        INSERT INTO @Results VALUES ('TC-G01-SP23B-02', 'PASS', N'Đủ lọc LEFT JOIN ON, HAVING (@Min_Pass_Rate) và WHERE (@Organization_Keyword).');
    ELSE
        INSERT INTO @Results VALUES ('TC-G01-SP23B-02', 'FAIL', CONCAT(N'KeepAll=',@KeepAllOrgs,N', Having=',@HavingOk,N', WhereCnt=',(SELECT COUNT(*) FROM @StatsRes)));
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G01-SP23B-02', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- =====================================================================
-- 3. Kiểm tra Dữ liệu Mẫu Pha 06_3_assessments (TC-G01-DAT-01)
-- =====================================================================
BEGIN TRY
    DECLARE @MissingAsmSub INT = (
        SELECT COUNT(*) FROM dbo.ASSESSMENT a
        LEFT JOIN dbo.QUIZ q       ON q.Assessment_ID = a.Assessment_ID
        LEFT JOIN dbo.ASSIGNMENT g ON g.Assessment_ID = a.Assessment_ID
        WHERE (a.Assessment_Type = N'Quiz'       AND q.Assessment_ID IS NULL)
           OR (a.Assessment_Type = N'Assignment' AND g.Assessment_ID IS NULL)
    );
    DECLARE @BadWeightCourses INT = (
        SELECT COUNT(*) FROM (
            SELECT Course_ID FROM dbo.ASSESSMENT
            WHERE Course_ID IN ('CRS001','CRS002','CRS003','CRS004','CRS005','CRS006')
            GROUP BY Course_ID
            HAVING SUM(CAST(Weight AS DECIMAL(10,4))) < 0.9999
                OR SUM(CAST(Weight AS DECIMAL(10,4))) > 1.0000
        ) x
    );
    DECLARE @BadQuizPts INT = (
        SELECT COUNT(*) FROM (
            SELECT a.Assessment_ID FROM dbo.ASSESSMENT a
            JOIN dbo.QUIZ qz ON qz.Assessment_ID = a.Assessment_ID
            LEFT JOIN dbo.QUESTION q ON q.Assessment_ID = qz.Assessment_ID
            GROUP BY a.Assessment_ID, a.Max_Score
            HAVING ABS(COALESCE(SUM(q.Points), 0) - a.Max_Score) > 0.0001
        ) y
    );
    IF (SELECT COUNT(*) FROM dbo.ASSESSMENT) = 11
       AND (SELECT COUNT(*) FROM dbo.QUIZ) = 6
       AND (SELECT COUNT(*) FROM dbo.ASSIGNMENT) = 5
       AND (SELECT COUNT(*) FROM dbo.QUESTION) = 12
       AND (SELECT COUNT(*) FROM dbo.QUESTION_OPTION) = 38
       AND @MissingAsmSub = 0 AND @BadWeightCourses = 0 AND @BadQuizPts = 0
        INSERT INTO @Results VALUES ('TC-G01-DAT-01', 'PASS', N'Đủ số dòng Pha 06_3, 0 thiếu 8A ASSESSMENT, tổng Weight=1 và Points=Max_Score.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G01-DAT-01', 'FAIL', CONCAT(N'Missing8A=', @MissingAsmSub, N', BadW=', @BadWeightCourses, N', BadPts=', @BadQuizPts));
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G01-DAT-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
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
PRINT CONCAT(N'=== KẾT QUẢ test_g01: ', @Total - @Failed, N'/', @Total, N' PASS ===');
DROP TABLE IF EXISTS #TestSummary;
IF @Failed > 0
    THROW 59999, N'Có testcase thất bại trong test_g01.sql. Xem bảng kết quả ở trên.', 1;
GO
