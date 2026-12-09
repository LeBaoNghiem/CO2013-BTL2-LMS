-- =====================================================================
-- test_g04.sql — Bộ kiểm thử tự động cho Hà Văn Nhâm
-- Phạm vi: 01_1_tables_g04 (13 bảng), 03_views (5 Views), 04_2_triggers_g04
--          (Mục 2.2.2 + câu trả lời + lượt làm quiz), Pha 06_1 & 06_6.
-- Chạy sau khi đã nạp sạch CSDL (npm run db):
--   npm run db -- test_g04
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
-- 1. DDL Nhóm 1 — 13 bảng (01_1_tables_g04.sql: TC-G04-DDL-01..04)
-- =====================================================================

-- TC-G04-DDL-01: Tồn tại đủ 13 bảng, mọi FK NO ACTION, tồn tại UQ_ORGANIZATION_Coordinator
BEGIN TRY
    DECLARE @G1Tables TABLE (Name SYSNAME);
    INSERT INTO @G1Tables (Name) VALUES
        ('USER'),('USER_PHONE'),('STUDENT'),('LECTURER'),('LECTURER_DEGREE'),('ADMIN'),
        ('ORGANIZATION'),('COURSE'),('PREREQUISITE'),('ENROLLMENT'),('CERTIFICATE'),('SECTION'),('LECTURE');

    DECLARE @FoundCnt INT = (
        SELECT COUNT(*) FROM sys.tables t JOIN @G1Tables g ON g.Name = t.name WHERE t.schema_id = SCHEMA_ID('dbo')
    );
    DECLARE @BadFKCnt INT = (
        SELECT COUNT(*)
        FROM sys.foreign_keys fk
        JOIN sys.tables t ON t.object_id = fk.parent_object_id
        JOIN @G1Tables g ON g.Name = t.name
        WHERE fk.delete_referential_action <> 0 OR fk.update_referential_action <> 0
    );
    IF @FoundCnt = 13
       AND @BadFKCnt = 0
       AND EXISTS (
           SELECT 1 FROM sys.indexes
           WHERE name = 'UQ_ORGANIZATION_Coordinator'
             AND object_id = OBJECT_ID('dbo.ORGANIZATION')
             AND is_unique = 1
             AND has_filter = 1
       )
        INSERT INTO @Results VALUES ('TC-G04-DDL-01', 'PASS', N'Đủ 13 bảng, 100% FK NO ACTION, có Filtered Unique Index điều phối viên.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G04-DDL-01', 'FAIL', CONCAT(N'Tables=', @FoundCnt, N'/13, BadFK=', @BadFKCnt));
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G04-DDL-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G04-DDL-02: UQ_ORGANIZATION_Coordinator & CHECK ghép đôi điều phối viên
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ORGANIZATION (Organization_ID, Organization_Name, Contact_Info, Coordinator_ID, Coordinator_Start_Date)
    VALUES
        ('ORGT11', N'Org NULL 1', N'a@tmp.vn', NULL, NULL),
        ('ORGT12', N'Org NULL 2', N'b@tmp.vn', NULL, NULL);
    SET @SubPass += 1;
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @SubFail += CONCAT(N' [2 NULL Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ORGANIZATION (Organization_ID, Organization_Name, Contact_Info, Coordinator_ID, Coordinator_Start_Date)
    VALUES ('ORGT13', N'Org lệch cặp', N'c@tmp.vn', 'USR011', NULL);
    SET @SubFail += N' [Lệch cặp Coord/Date không bị CHECK chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() = 547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass += 1;
    ELSE SET @SubFail += CONCAT(N' [Lệch cặp Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST14', N'Khóa tạm ORG005', N'Mô tả', N'Draft', '2026-09-01', 0.6000, 'ORG005', 'USR007');
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = 'USR007', Coordinator_Start_Date = '2026-09-10' WHERE Organization_ID = 'ORG005';
    SET @SubFail += N' [Trùng Coordinator giữa ORG001 & ORG005 không bị UQ chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() = 2601 SET @SubPass += 1;
    ELSE SET @SubFail += CONCAT(N' [UQ Coord Msg ', ERROR_NUMBER(), N']');
END CATCH;
INSERT INTO @Results VALUES ('TC-G04-DDL-02', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Cho phép nhiều NULL, chặn cặp lệch (547) và chặn trùng Coordinator (2601).' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-DDL-03: CHECK constraints của 13 bảng Nhóm 1 (14 phép thử Msg 547 CHECK)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[USER] VALUES ('   ','u_b','p','ub@a.b',N'Student',N'A',N'A'); SET @SubFail += N' [User_ID blank]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[USER] VALUES ('USR 9','u_s','p','us@a.b',N'Student',N'A',N'A'); SET @SubFail += N' [User_ID space]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[USER] VALUES ('USRT9','u_e','p','bad@@a.b',N'Student',N'A',N'A'); SET @SubFail += N' [Email invalid]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U3 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[USER] VALUES ('USRT9','u_r','p','ur@a.b',N'Guest',N'A',N'A'); SET @SubFail += N' [Role invalid]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U4 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[USER] VALUES ('USRT9','u_f','p','uf@a.b',N'Student',N'   ',N'A'); SET @SubFail += N' [Full_Name blank]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [U5 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.USER_PHONE VALUES ('USR001','090 123456'); SET @SubFail += N' [Phone space]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [P1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.LECTURER SET Experience = -1 WHERE User_ID = 'USR007'; SET @SubFail += N' [Experience=-1]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [L1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.COURSE VALUES ('CRST9',N'K',N'M',N'Draft','2026-09-01',1.2000,'ORG005','USR011'); SET @SubFail += N' [Passing_Score=1.2]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [C1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.PREREQUISITE VALUES ('CRS006','CRS006'); SET @SubFail += N' [Self prereq]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [PR1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ENROLLMENT VALUES ('USR006','CRS001','2026-09-10',N'VIP',N'In_Progress'); SET @SubFail += N' [EnrollType VIP]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [E1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ENROLLMENT VALUES ('USR006','CRS001','2026-09-10',N'Paid',N'Suspended'); SET @SubFail += N' [AcadStatus Suspended]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [E2 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.CERTIFICATE VALUES ('CRTT9','2026-09-10 10:00:00','ftp://bad.url','USR001','CRS002'); SET @SubFail += N' [Verify_URL ftp]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [CERT1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.SECTION VALUES ('CRS006',0,N'Tuần 0'); SET @SubFail += N' [Section_Order=0]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [SEC1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.LECTURE VALUES ('LECT9',N'B',0,N'Video','CRS006',1); SET @SubFail += N' [Duration=0]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()=547 AND ERROR_MESSAGE() LIKE N'%CHECK%' SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [LEC1 ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-DDL-03', CASE WHEN @SubPass = 14 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 14 THEN N'Đủ 14 ràng buộc CHECK Nhóm 1 ném Msg 547 (CHECK).' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-DDL-04: UNIQUE constraints (Msg 2627)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[USER] VALUES ('USRT1','an.nguyen','p','new1@a.b',N'Student',N'A',N'A'); SET @SubFail += N' [Dup UserName]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() = 2627 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [UN ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.[USER] VALUES ('USRT2','new_u','p','an.nguyen@hcmut.edu.vn',N'Student',N'A',N'A'); SET @SubFail += N' [Dup Email]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() = 2627 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [EM ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.CERTIFICATE VALUES ('CRTTX','2026-09-06 18:30:00','https://verify.lms.edu.vn/CRTTX','USR001','CRS001'); SET @SubFail += N' [Dup Cert(USR001,CRS001)]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() = 2627 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [CERT ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-DDL-04', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Đủ 3 ràng buộc UNIQUE Nhóm 1 ném Msg 2627.' ELSE LEFT(@SubFail, 400) END);

-- =====================================================================
-- 2. Toàn bộ 5 Views (03_views.sql: TC-G04-VW-01..04)
-- =====================================================================

-- TC-G04-VW-01: V_QUIZ
BEGIN TRY
    IF (SELECT COUNT(*) FROM dbo.V_QUIZ) = 6
       AND NOT EXISTS (SELECT 1 FROM dbo.V_QUIZ WHERE Close_Time <> Deadline)
       AND EXISTS (SELECT 1 FROM dbo.V_QUIZ WHERE Assessment_ID = 'ASM001' AND Close_Time = '2026-10-15 23:59:00')
        INSERT INTO @Results VALUES ('TC-G04-VW-01', 'PASS', N'V_QUIZ đủ 6 dòng với Close_Time = Deadline.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G04-VW-01', 'FAIL', N'V_QUIZ sai số dòng hoặc Close_Time <> Deadline.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G04-VW-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G04-VW-02: V_VIEWS_LECTURE
BEGIN TRY
    IF (SELECT COUNT(*) FROM dbo.V_VIEWS_LECTURE) = 16
       AND (SELECT COUNT(*) FROM dbo.V_VIEWS_LECTURE WHERE Completion_Status = N'Completed') = 14
       AND (SELECT COUNT(*) FROM dbo.V_VIEWS_LECTURE WHERE Completion_Status = N'In_Progress') = 2
        INSERT INTO @Results VALUES ('TC-G04-VW-02', 'PASS', N'V_VIEWS_LECTURE đủ 16 dòng (14 Completed, 2 In_Progress).');
    ELSE
        INSERT INTO @Results VALUES ('TC-G04-VW-02', 'FAIL', N'V_VIEWS_LECTURE sai phân loại Completed/In_Progress.');
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G04-VW-02', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G04-VW-03: V_STUDENT_STATS + biên học viên 0 ghi danh
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.[USER] (User_ID, UserName, Password, Email, Role, Full_Name, Address)
    VALUES ('USRT01', 'zero.enroll', 'Pass@123', 'zero@hcmut.edu.vn', N'Student', N'Học viên 0 ghi danh', N'TP.HCM');
    INSERT INTO dbo.STUDENT (User_ID, Education_Level, Learning_Goal)
    VALUES ('USRT01', N'Đại học', N'Thử nghiệm LEFT JOIN');

    IF EXISTS (SELECT 1 FROM dbo.V_STUDENT_STATS WHERE Student_ID = 'USR001' AND Enrolled_Courses_Count = 3 AND Completed_Courses_Count = 1)
       AND EXISTS (SELECT 1 FROM dbo.V_STUDENT_STATS WHERE Student_ID = 'USR002' AND Enrolled_Courses_Count = 2 AND Completed_Courses_Count = 1)
       AND EXISTS (SELECT 1 FROM dbo.V_STUDENT_STATS WHERE Student_ID = 'USR003' AND Enrolled_Courses_Count = 2 AND Completed_Courses_Count = 2)
       AND EXISTS (SELECT 1 FROM dbo.V_STUDENT_STATS WHERE Student_ID = 'USR004' AND Enrolled_Courses_Count = 2 AND Completed_Courses_Count = 0)
       AND EXISTS (SELECT 1 FROM dbo.V_STUDENT_STATS WHERE Student_ID = 'USR005' AND Enrolled_Courses_Count = 2 AND Completed_Courses_Count = 2)
       AND EXISTS (SELECT 1 FROM dbo.V_STUDENT_STATS WHERE Student_ID = 'USR006' AND Enrolled_Courses_Count = 1 AND Completed_Courses_Count = 0)
       AND EXISTS (SELECT 1 FROM dbo.V_STUDENT_STATS WHERE Student_ID = 'USRT01' AND Enrolled_Courses_Count = 0 AND Completed_Courses_Count = 0)
        INSERT INTO @Results VALUES ('TC-G04-VW-03', 'PASS', N'V_STUDENT_STATS khớp đủ 6 SV mẫu + SV 0 ghi danh (0,0).');
    ELSE
        INSERT INTO @Results VALUES ('TC-G04-VW-03', 'FAIL', N'V_STUDENT_STATS sai số liệu hoặc thiếu LEFT JOIN.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G04-VW-03', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G04-VW-04: V_ANSWER_EXPECTED & V_ATTEMPT_EXPECTED khớp 100% dữ liệu mẫu
BEGIN TRY
    DECLARE @MisAns INT = (
        SELECT COUNT(*) FROM dbo.ANSWER a
        LEFT JOIN dbo.V_ANSWER_EXPECTED v
          ON v.Assessment_ID = a.Assessment_ID AND v.Student_ID = a.Student_ID AND v.Attempt_Order = a.Attempt_Order AND v.Question_Order = a.Question_Order
        WHERE a.Earned_Score <> COALESCE(v.Expected_Earned_Score, -1)
    );
    DECLARE @MisAtt INT = (
        SELECT COUNT(*) FROM dbo.ATTEMPT att
        LEFT JOIN dbo.V_ATTEMPT_EXPECTED v
          ON v.Assessment_ID = att.Assessment_ID AND v.Student_ID = att.Student_ID AND v.Attempt_Order = att.Attempt_Order
        WHERE att.Score <> COALESCE(v.Expected_Score, -1)
    );
    IF @MisAns = 0 AND @MisAtt = 0
        INSERT INTO @Results VALUES ('TC-G04-VW-04', 'PASS', N'0 sai lệch giữa cột dẫn xuất lưu trữ và V_ANSWER/ATTEMPT_EXPECTED.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G04-VW-04', 'FAIL', CONCAT(N'MisAns=', @MisAns, N', MisAtt=', @MisAtt));
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G04-VW-04', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- =====================================================================
-- 3. Triggers 04_2_triggers_g04.sql (Mục 2.2.2 + câu trả lời + lượt làm quiz)
-- =====================================================================

-- TC-G04-TRG222-01: Dây chuyền Earned_Score -> Score trên INSERT/DELETE nhiều bước
BEGIN TRY
    BEGIN TRAN;
    DECLARE @Ok222 BIT = 1;
    INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time)
    VALUES ('ASM003', 'USR001', 1, '2026-09-10 10:00:00', NULL);
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 0.00 SET @Ok222 = 0;

    INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order)
    VALUES ('ASM003', 'USR001', 1, 1), ('ASM003', 'USR001', 1, 2);

    -- Chọn đúng Q1 (#2 -> 4.00)
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003', 'USR001', 1, 1, 2);
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 4.00 SET @Ok222 = 0;

    -- Q2 chọn thiếu (#1 -> Earned=0, Score=4.00)
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003', 'USR001', 1, 2, 1);
    IF (SELECT Earned_Score FROM dbo.ANSWER WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1 AND Question_Order=2) <> 0.00 SET @Ok222 = 0;

    -- Q2 chọn đủ (#1, #2 -> Earned=6.00, Score=10.00)
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003', 'USR001', 1, 2, 2);
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 10.00 SET @Ok222 = 0;

    -- Q2 chọn thừa (#1, #2, #3 -> Earned=0.00, Score=4.00)
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003', 'USR001', 1, 2, 3);
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 4.00 SET @Ok222 = 0;

    -- Bỏ phương án thừa #3 -> Score quay lại 10.00
    DELETE FROM dbo.ANSWER_OPTION WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1 AND Question_Order=2 AND Option_Order=3;
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 10.00 SET @Ok222 = 0;

    -- UPDATE ANSWER_OPTION Q1 từ đáp án đúng #2 -> sai #3 (Score 10 -> 6), rồi sửa lại #2 (6 -> 10)
    UPDATE dbo.ANSWER_OPTION SET Option_Order = 3
    WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1 AND Question_Order=1 AND Option_Order=2;
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 6.00 SET @Ok222 = 0;
    UPDATE dbo.ANSWER_OPTION SET Option_Order = 2
    WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1 AND Question_Order=1 AND Option_Order=3;
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 10.00 SET @Ok222 = 0;

    -- Xóa ANSWER Q1 (phải xóa ANSWER_OPTION Q1 trước do NO ACTION) -> Score=6.00
    DELETE FROM dbo.ANSWER_OPTION WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1 AND Question_Order=1;
    DELETE FROM dbo.ANSWER WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1 AND Question_Order=1;
    IF (SELECT Score FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1) <> 6.00 SET @Ok222 = 0;
    IF (SELECT Academic_Status FROM dbo.ENROLLMENT WHERE Student_ID='USR001' AND Course_ID='CRS002') <> N'In_Progress' SET @Ok222 = 0;

    IF @Ok222 = 1
        INSERT INTO @Results VALUES ('TC-G04-TRG222-01', 'PASS', N'Dây chuyền 2.2.2 tự tính chuẩn xác qua INSERT/UPDATE/DELETE (0->4->4->10->4->10->6->10->6).');
    ELSE
        INSERT INTO @Results VALUES ('TC-G04-TRG222-01', 'FAIL', N'Sai giá trị trung gian của Earned_Score hoặc Score.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G04-TRG222-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G04-TRG222-02: Bảo vệ giá trị ANSWER.Earned_Score (cấm chèn/sửa sai View)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ANSWER VALUES ('ASM005','USR004',1,2,9.00); SET @SubFail += N' [INSERT Earned=9]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [INS ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ANSWER SET Earned_Score = 99.00 WHERE Assessment_ID='ASM005' AND Student_ID='USR004' AND Attempt_Order=1 AND Question_Order=1; SET @SubFail += N' [UPDATE Earned=99]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [UPD ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG222-02', CASE WHEN @SubPass = 2 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 2 THEN N'Chặn ghi đè ANSWER.Earned_Score trái công thức.' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-TRG222-03: Bảo vệ giá trị ATTEMPT.Score (cấm chèn/sửa sai View)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT VALUES ('ASM003','USR001',1,'2026-09-10 10:00:00',NULL,10.00); SET @SubFail += N' [INSERT Score=10]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [INS ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ATTEMPT SET Score = 99.00 WHERE Assessment_ID='ASM005' AND Student_ID='USR004' AND Attempt_Order=1; SET @SubFail += N' [UPDATE Score=99]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [UPD ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG222-03', CASE WHEN @SubPass = 2 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 2 THEN N'Chặn ghi đè ATTEMPT.Score trái công thức.' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-TRG16-01: câu trả lời khóa sửa ANSWER_OPTION / chèn thêm ANSWER / gỡ nộp ATTEMPT sau khi đã nộp
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM001','USR001',2,1,2); SET @SubFail += N' [INS Option]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [INS_AO ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; DELETE FROM dbo.ANSWER_OPTION WHERE Assessment_ID='ASM001' AND Student_ID='USR001' AND Attempt_Order=2 AND Question_Order=1 AND Option_Order=1; SET @SubFail += N' [DEL Option]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [DEL_AO ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-10 10:00:00',NULL);
    INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order) VALUES ('ASM003','USR001',1,1);
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003','USR001',1,1,2);
    UPDATE dbo.ATTEMPT SET Submit_Time = '2026-09-10 10:15:00' WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1;
    SET @SetupDone = 1;
    INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order) VALUES ('ASM003','USR001',1,2);
    SET @SubFail += N' [INS Answer sau nộp]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [INS_A setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.ATTEMPT SET Submit_Time = NULL WHERE Assessment_ID='ASM001' AND Student_ID='USR001' AND Attempt_Order=2; SET @SubFail += N' [Gỡ nộp Submit_Time=NULL]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [UNSUB ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG16-01', CASE WHEN @SubPass = 4 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 4 THEN N'Ràng buộc câu trả lời chặn đủ 4 thao tác trên bài thi đã nộp (INS/DEL AO, INS Answer, gỡ Submit_Time).' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-TRG16-02: câu trả lời Single_Choice tối đa 1 phương án (đơn dòng & đa dòng)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM005','USR004',1,1,2); SET @SubFail += N' [Single_Choice +1 opt]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [SC1 ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-10 10:00:00',NULL);
    INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order) VALUES ('ASM003','USR001',1,1);
    SET @SetupDone = 1;
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003','USR001',1,1,1), ('ASM003','USR001',1,1,2); -- chèn 2 dòng cùng lúc
    SET @SubFail += N' [Single_Choice multi-row insert]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [SC2 setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG16-02', CASE WHEN @SubPass = 2 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 2 THEN N'Chặn Single_Choice >1 lựa chọn cả đơn dòng & đa dòng.' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-TRG16-03: Chặn nộp bài khi có ANSWER chưa chọn ANSWER_OPTION nào
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-10 10:00:00',NULL);
    INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order) VALUES ('ASM003','USR001',1,1);
    SET @SetupDone = 1;
    UPDATE dbo.ATTEMPT SET Submit_Time = '2026-09-10 10:15:00' WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1;
    SET @SubFail = N'Cho nộp lượt thi có ANSWER rỗng.';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass=1; ELSE SET @SubFail=CONCAT(N'setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),N': ',ERROR_MESSAGE()); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG16-03', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn nộp bài khi tồn tại ANSWER không có ANSWER_OPTION.' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-TRG11-01: lượt làm quiz: trạng thái ghi danh và giới hạn Max_Attempts
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM001','USR004',1,'2026-09-10 10:00:00',NULL); SET @SubFail += N' [Dropped]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Drop ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM001','USR001',3,'2026-09-10 10:00:00',NULL); SET @SubFail += N' [Completed]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Comp ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM001','USR006',1,'2026-09-10 10:00:00',NULL); SET @SubFail += N' [Unenrolled]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Unenr ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM005','USR004',4,'2026-09-10 10:00:00',NULL); SET @SubFail += N' [Attempt>Max]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [MaxAtt ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG11-01', CASE WHEN @SubPass = 4 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 4 THEN N'Ràng buộc lượt làm quiz chặn đủ 4 ca Dropped/Completed/Chưa ghi danh/Vượt Max_Attempts.' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-TRG11-02: lượt làm quiz: Start_Time
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-03 23:59:59',NULL); SET @SubFail += N' [<EnrollDate]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [EnrDt ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM007','USR001',1,'2026-09-12 07:59:59',NULL); SET @SubFail += N' [<Open_Time]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Open ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY BEGIN TRAN; INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM007','USR001',1,'2026-11-15 23:59:00',NULL); SET @SubFail += N' [=Deadline]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Dead ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG11-02', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Ràng buộc lượt làm quiz chặn Start_Time < Enrollment_Date, < Open_Time, >= Deadline.' ELSE LEFT(@SubFail, 400) END);

-- TC-G04-TRG11-03: lượt làm quiz biên DATEADD Duration (09:40:01 vs 09:40:00), > Deadline, cấm INSERT thẳng đã nộp & khóa PK Attempt_Order
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ATTEMPT SET Submit_Time = '2026-09-10 09:40:01' WHERE Assessment_ID='ASM005' AND Student_ID='USR004' AND Attempt_Order=1;
    SET @SubFail += N' [Lố 1s (09:40:01) không bị chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Dur+1s ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ATTEMPT SET Submit_Time = '2026-09-10 09:40:00' WHERE Assessment_ID='ASM005' AND Student_ID='USR004' AND Attempt_Order=1;
    IF EXISTS (SELECT 1 FROM dbo.ATTEMPT WHERE Assessment_ID='ASM005' AND Student_ID='USR004' AND Attempt_Order=1 AND Submit_Time='2026-09-10 09:40:00')
        SET @SubPass += 1;
    ELSE SET @SubFail += N' [09:40:00 không cập nhật]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; SET @SubFail += CONCAT(N' [DurExact ',ERROR_NUMBER(),N': ',LEFT(ERROR_MESSAGE(),80),']'); END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM003','USR001',1,'2026-10-20 23:40:00',NULL);
    INSERT INTO dbo.ANSWER (Assessment_ID,Student_ID,Attempt_Order,Question_Order) VALUES ('ASM003','USR001',1,1);
    INSERT INTO dbo.ANSWER_OPTION VALUES ('ASM003','USR001',1,1,2);
    SET @SetupDone = 1;
    UPDATE dbo.ATTEMPT SET Submit_Time = '2026-10-20 23:59:01' WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1;
    SET @SubFail += N' [Nộp sau Deadline 1s]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [Dead+1s setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-10 10:00:00',NULL);
    SET @SetupDone = 1;
    UPDATE dbo.ATTEMPT SET Attempt_Order = 2 WHERE Assessment_ID='ASM003' AND Student_ID='USR001' AND Attempt_Order=1;
    SET @SubFail += N' [Đổi PK Attempt_Order]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF @SetupDone=1 AND ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [PK setup=',@SetupDone,N' Msg ',ERROR_NUMBER(),']'); END CATCH;
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ATTEMPT (Assessment_ID,Student_ID,Attempt_Order,Start_Time,Submit_Time) VALUES ('ASM003','USR001',1,'2026-09-10 10:00:00','2026-09-10 10:15:00');
    SET @SubFail += N' [INSERT thẳng Submit_Time<>NULL]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER()>=50000 SET @SubPass+=1; ELSE SET @SubFail+=CONCAT(N' [InsSub ',ERROR_NUMBER(),']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G04-TRG11-03', CASE WHEN @SubPass = 5 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 5 THEN N'Đúng biên DATEADD (09:40:00 qua / 09:40:01 chặn), Deadline, cấm INSERT đã nộp và khóa PK.' ELSE LEFT(@SubFail, 400) END);

-- =====================================================================
-- 4. Kiểm tra Dữ liệu Mẫu Pha 06_1 & 06_6 (TC-G04-DAT-01)
-- =====================================================================
BEGIN TRY
    DECLARE @MissingUserSub INT = (
        SELECT COUNT(*) FROM dbo.[USER] u
        LEFT JOIN dbo.STUDENT s  ON s.User_ID = u.User_ID
        LEFT JOIN dbo.LECTURER l ON l.User_ID = u.User_ID
        LEFT JOIN dbo.[ADMIN] a  ON a.User_ID = u.User_ID
        WHERE (u.Role = N'Student'  AND s.User_ID IS NULL)
           OR (u.Role = N'Lecturer' AND l.User_ID IS NULL)
           OR (u.Role = N'Admin'    AND a.User_ID IS NULL)
    );
    IF (SELECT COUNT(*) FROM dbo.[USER]) = 16
       AND (SELECT COUNT(*) FROM dbo.USER_PHONE) = 6
       AND (SELECT COUNT(*) FROM dbo.STUDENT) = 6
       AND (SELECT COUNT(*) FROM dbo.LECTURER) = 5
       AND (SELECT COUNT(*) FROM dbo.LECTURER_DEGREE) = 7
       AND (SELECT COUNT(*) FROM dbo.[ADMIN]) = 5
       AND (SELECT COUNT(*) FROM dbo.ATTEMPT) = 9
       AND (SELECT COUNT(*) FROM dbo.ANSWER) = 17
       AND (SELECT COUNT(*) FROM dbo.ANSWER_OPTION) = 25
       AND @MissingUserSub = 0
       AND EXISTS (SELECT 1 FROM dbo.ATTEMPT WHERE Assessment_ID='ASM001' AND Student_ID='USR001' AND Attempt_Order=1 AND Score=0.00)
       AND EXISTS (SELECT 1 FROM dbo.ATTEMPT WHERE Assessment_ID='ASM001' AND Student_ID='USR001' AND Attempt_Order=2 AND Score=10.00)
       AND EXISTS (SELECT 1 FROM dbo.ATTEMPT WHERE Assessment_ID='ASM001' AND Student_ID='USR003' AND Attempt_Order=1 AND Score=6.00)
       AND EXISTS (SELECT 1 FROM dbo.ATTEMPT WHERE Assessment_ID='ASM003' AND Student_ID='USR006' AND Attempt_Order=1 AND Score=4.00)
       AND EXISTS (SELECT 1 FROM dbo.ATTEMPT WHERE Assessment_ID='ASM005' AND Student_ID='USR004' AND Attempt_Order=1 AND Score=4.00 AND Submit_Time IS NULL)
        INSERT INTO @Results VALUES ('TC-G04-DAT-01', 'PASS', N'Đủ số dòng Pha 06_1/06_6, 0 thiếu 8A USER, khớp 9 điểm ATTEMPT.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G04-DAT-01', 'FAIL', CONCAT(N'Sai số dòng/điểm hoặc MissingUserSub=', @MissingUserSub));
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES ('TC-G04-DAT-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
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
PRINT CONCAT(N'=== KẾT QUẢ test_g04: ', @Total - @Failed, N'/', @Total, N' PASS ===');
DROP TABLE IF EXISTS #TestSummary;
IF @Failed > 0
    THROW 59999, N'Có testcase thất bại trong test_g04.sql. Xem bảng kết quả ở trên.', 1;
GO
