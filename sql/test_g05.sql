-- =====================================================================
-- test_g05.sql — Bộ kiểm thử tự động cho Lê Bảo Nghiêm
-- Phạm vi: 02_1_publish_violations, 04_1_triggers_g05, 05_1_procedures_g05 (2.1),
--          06_4_publish, 06_9_verify (đủ >= 5 dòng/25 bảng).
-- Chạy sau khi đã nạp sạch CSDL (npm run db):
--   npm run db -- test_g05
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
-- 1. TVF dbo.ufn_Course_Publish_Violations (TC-G05-TVF-01..04)
-- =====================================================================

-- TC-G05-TVF-01: CRS001..CRS006 trả về 0 dòng vi phạm
BEGIN TRY
    DECLARE @ViolCntReady INT = (
        SELECT COUNT(*)
        FROM (VALUES ('CRS001'),('CRS002'),('CRS003'),('CRS004'),('CRS005'),('CRS006')) AS t(Course_ID)
        CROSS APPLY dbo.ufn_Course_Publish_Violations(t.Course_ID)
    );
    IF @ViolCntReady = 0
        INSERT INTO @Results VALUES ('TC-G05-TVF-01', 'PASS', N'CRS001..CRS006 đều đạt 0 lỗi xuất bản.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-TVF-01', 'FAIL', CONCAT(N'Kỳ vọng 0 lỗi nhưng có ', @ViolCntReady, N' dòng.'));
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-TVF-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-TVF-02: CRS007 trả về đúng 4 mã lỗi
BEGIN TRY
    DECLARE @C7Codes TABLE (Rule_Code VARCHAR(30));
    INSERT INTO @C7Codes (Rule_Code)
    SELECT Rule_Code FROM dbo.ufn_Course_Publish_Violations('CRS007');

    IF (SELECT COUNT(*) FROM @C7Codes) = 4
       AND EXISTS (SELECT 1 FROM @C7Codes WHERE Rule_Code = 'COORDINATOR')
       AND EXISTS (SELECT 1 FROM @C7Codes WHERE Rule_Code = 'MIN-SECTION')
       AND EXISTS (SELECT 1 FROM @C7Codes WHERE Rule_Code = 'MIN-LECTURE')
       AND EXISTS (SELECT 1 FROM @C7Codes WHERE Rule_Code = 'MIN-ASSESSMENT')
        INSERT INTO @Results VALUES ('TC-G05-TVF-02', 'PASS', N'CRS007 trả đúng 4 lỗi Coordinator/Section/Lecture/Assessment.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-TVF-02', 'FAIL', N'CRS007 không khớp đủ 4 mã lỗi kỳ vọng.');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-TVF-02', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-TVF-03: NULL và CRS999 trả COURSE_NOT_FOUND
BEGIN TRY
    IF EXISTS (SELECT 1 FROM dbo.ufn_Course_Publish_Violations(NULL) WHERE Rule_Code = 'COURSE_NOT_FOUND')
       AND EXISTS (SELECT 1 FROM dbo.ufn_Course_Publish_Violations('CRS999') WHERE Rule_Code = 'COURSE_NOT_FOUND')
        INSERT INTO @Results VALUES ('TC-G05-TVF-03', 'PASS', N'NULL và CRS999 đều trả COURSE_NOT_FOUND.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-TVF-03', 'FAIL', N'Thiếu dòng COURSE_NOT_FOUND cho NULL hoặc CRS999.');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-TVF-03', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-TVF-04: Phủ đủ các luật còn lại trên khóa nháp CRST99
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST99', N'Khóa test TVF', N'Kiểm 11 luật', N'Draft', '2026-09-01', 0.6000, 'ORG001', 'USR007');
    INSERT INTO dbo.SECTION (Course_ID, Section_Order, Section_Title) VALUES ('CRST99', 1, N'Tuần 1');
    INSERT INTO dbo.LECTURE (Lecture_ID, Title, Duration, Lecture_Type, Course_ID, Section_Order)
    VALUES ('LECT99', N'Bài 1', 15, N'Video', 'CRST99', 1);

    -- ASMT91: Quiz thiếu QUESTION; ASMT92: thiếu QUIZ 8A; ASMT93: Points <> Max_Score + <2 opt + 0 đáp án đúng
    INSERT INTO dbo.ASSESSMENT (Assessment_ID, Assessment_Type, Assessment_Name, Creation_Date, Deadline, Max_Score, Passing_Grade, Weight, Course_ID, Section_Order)
    VALUES
        ('ASMT91', N'Quiz', N'Quiz rỗng',  '2026-09-02 08:00:00', '2026-11-20 23:59:00', 10.00, 5.00, 0.5000, 'CRST99', 1),
        ('ASMT92', N'Quiz', N'Thiếu 8A',   '2026-09-02 08:00:00', '2026-11-20 23:59:00', 10.00, 5.00, 0.4000, 'CRST99', 1),
        ('ASMT93', N'Quiz', N'Sai điểm',   '2026-09-02 08:00:00', '2026-11-20 23:59:00', 10.00, 5.00, 0.0500, 'CRST99', 1);
    INSERT INTO dbo.QUIZ (Assessment_ID, Open_Time, Duration, Max_Attempts)
    VALUES
        ('ASMT91', '2026-09-03 08:00:00', 30, 1),
        ('ASMT93', '2026-09-03 08:00:00', 30, 1);
    INSERT INTO dbo.QUESTION (Assessment_ID, Question_Order, Content, Points, Question_Type)
    VALUES
        ('ASMT93', 1, N'Câu Single 0 đúng',   4.00, N'Single_Choice'),
        ('ASMT93', 2, N'Câu Multiple 0 đúng', 3.00, N'Multiple_Choice');
    INSERT INTO dbo.QUESTION_OPTION (Assessment_ID, Question_Order, Option_Order, Option_Content, Is_Correct)
    VALUES
        ('ASMT93', 1, 1, N'Opt A', 0),
        ('ASMT93', 2, 1, N'Opt B', 0),
        ('ASMT93', 2, 2, N'Opt C', 0);

    DECLARE @Tv99 TABLE (Rule_Code VARCHAR(30), Object_Ref VARCHAR(50));
    INSERT INTO @Tv99 (Rule_Code, Object_Ref)
    SELECT Rule_Code, Object_Ref FROM dbo.ufn_Course_Publish_Violations('CRST99');

    IF EXISTS (SELECT 1 FROM @Tv99 WHERE Rule_Code = 'WEIGHT-SUM')
       AND EXISTS (SELECT 1 FROM @Tv99 WHERE Rule_Code = 'ASSESSMENT-SUBCLASS' AND Object_Ref = 'ASMT92')
       AND EXISTS (SELECT 1 FROM @Tv99 WHERE Rule_Code = 'QUIZ-MIN-QUESTION'   AND Object_Ref = 'ASMT91')
       AND EXISTS (SELECT 1 FROM @Tv99 WHERE Rule_Code = 'QUIZ-POINTS'  AND Object_Ref = 'ASMT93')
       AND EXISTS (SELECT 1 FROM @Tv99 WHERE Rule_Code = 'MIN-OPTIONS'  AND Object_Ref = 'ASMT93#Q1')
       AND EXISTS (SELECT 1 FROM @Tv99 WHERE Rule_Code = 'CORRECT-OPTION'  AND Object_Ref = 'ASMT93#Q1')
       AND EXISTS (SELECT 1 FROM @Tv99 WHERE Rule_Code = 'CORRECT-OPTION'  AND Object_Ref = 'ASMT93#Q2')
        INSERT INTO @Results VALUES ('TC-G05-TVF-04', 'PASS', N'Phát hiện đủ 6 nhóm luật còn lại (Weight, 8A, Min-Q, Points, Min-Opt, Correct-Opt).');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-TVF-04', 'FAIL', N'Thiếu mã lỗi kỳ vọng trên CRST99.');

    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-TVF-04', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- =====================================================================
-- 2. Triggers 04_1_triggers_g05.sql (TC-G05-TRG-01..13)
-- =====================================================================

-- TC-G05-TRG-01: COURSE INSERT bắt buộc Draft (đơn dòng, đa dòng trộn & mặc định)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST01', N'Chèn Published trực tiếp', N'Mô tả', N'Published', '2026-09-01', 0.6000, 'ORG001', 'USR007');
    SET @SubFail += N' [INSERT Published không bị chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [INSERT Published Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES
        ('CRST01A', N'Chèn nháp trong batch trộn', N'Mô tả', N'Draft',     '2026-09-01', 0.6000, 'ORG001', 'USR007'),
        ('CRST01B', N'Chèn Published trong batch trộn', N'Mô tả', N'Published', '2026-09-01', 0.6000, 'ORG001', 'USR007');
    SET @SubFail += N' [Multi-row mixed INSERT Published không bị chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [Multi-row Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST01', N'Chèn mặc định Draft', N'Mô tả', '2026-09-01', 0.6000, 'ORG001', 'USR007');
    IF EXISTS (SELECT 1 FROM dbo.COURSE WHERE Course_ID = 'CRST01' AND Publication_Status = N'Draft')
        SET @SubPass += 1;
    ELSE
        SET @SubFail += N' [Default không phải Draft]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    SET @SubFail += CONCAT(N' [INSERT Draft lỗi: ', ERROR_MESSAGE(), N']');
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-01', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Chặn INSERT Published (đơn dòng & đa dòng trộn) và nhận mặc định Draft.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-02: Chặn đổi PK COURSE.Course_ID. Dùng khóa mới chưa có bảng con: khóa đã có tuần học
-- thì khóa ngoại chặn trước trigger (lỗi 547) nên không kiểm tra được trigger.
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST98', N'Khóa thử đổi mã', N'Khóa tạm cho ca kiểm thử.', N'Draft', '2026-08-01', 0.5000, 'ORG001', 'USR007');
    UPDATE dbo.COURSE SET Course_ID = 'CRST99' WHERE Course_ID = 'CRST98';
    SET @SubFail = N'Cho phép đổi Course_ID mà không chặn.';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-02', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn đổi Course_ID.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-03: Publish khóa CRS006 (đủ điều kiện)
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Publication_Status = N'Published' WHERE Course_ID = 'CRS006';
    IF EXISTS (SELECT 1 FROM dbo.COURSE WHERE Course_ID = 'CRS006' AND Publication_Status = N'Published')
        INSERT INTO @Results VALUES ('TC-G05-TRG-03', 'PASS', N'CRS006 xuất bản thành công.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-TRG-03', 'FAIL', N'CRS006 không chuyển sang Published.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-TRG-03', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-TRG-04: Chặn Publish khóa CRS007 (thiếu điều kiện)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Publication_Status = N'Published' WHERE Course_ID = 'CRS007';
    SET @SubFail = N'Cho phép xuất bản CRS007 dù thiếu điều kiện.';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-04', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn xuất bản CRS007.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-05: Cấm hạ Published -> Draft khi đã có ENROLLMENT hoặc FINANCIAL_AID
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Publication_Status = N'Draft' WHERE Course_ID = 'CRS001';
    SET @SubFail += N' [Hạ CRS001 không bị chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [CRS001 Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Publication_Status = N'Draft' WHERE Course_ID = 'CRS002';
    SET @SubFail += N' [Hạ CRS002 không bị chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [CRS002 Msg ', ERROR_NUMBER(), N']');
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-05', CASE WHEN @SubPass = 2 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 2 THEN N'Chặn hạ Published -> Draft khi đã có ENROLLMENT/FA.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-06: Cho phép hạ CRS005 Published -> Draft (0 ENROLLMENT, 0 FINANCIAL_AID)
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Publication_Status = N'Draft' WHERE Course_ID = 'CRS005';
    IF EXISTS (SELECT 1 FROM dbo.COURSE WHERE Course_ID = 'CRS005' AND Publication_Status = N'Draft')
        INSERT INTO @Results VALUES ('TC-G05-TRG-06', 'PASS', N'Hạ CRS005 (0 ghi danh/FA) về Draft thành công.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-TRG-06', 'FAIL', N'CRS005 không đổi được về Draft.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-TRG-06', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-TRG-07: Đổi Organization_ID của khóa Published sang tổ chức chưa có Coordinator
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Organization_ID = 'ORG005' WHERE Course_ID = 'CRS001';
    SET @SubFail = N'Cho đổi CRS001 sang ORG005 chưa có Coordinator.';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-07', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn đổi CRS001 sang ORG005 qua TVF.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-08: Chặn đổi Lecturer_ID trên CRS001 (đã có SUBMISSION chấm bởi USR007)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Lecturer_ID = 'USR008' WHERE Course_ID = 'CRS001';
    SET @SubFail = N'Cho phép đổi Lecturer_ID dù đã chấm SUBMISSION.';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-08', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn đổi Lecturer_ID sau khi đã có bài tự luận được chấm.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-09: điều phối viên phía COURSE (UPDATE Lecturer_ID, DELETE khóa duy nhất & DELETE đẩy MIN(Creation_Date) > Start_Date)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.COURSE SET Lecturer_ID = 'USR011' WHERE Course_ID = 'CRS005';
    SET @SubFail += N' [Đổi Lecturer CRS005 không bị ràng buộc điều phối viên chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [CRS005 Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ORGANIZATION (Organization_ID, Organization_Name, Contact_Info, Coordinator_ID, Coordinator_Start_Date)
    VALUES ('ORGT01', N'Tổ chức tạm RB18', N'contact@tmp.edu.vn', NULL, NULL);
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST02', N'Khóa duy nhất tạm', N'Mô tả', N'Draft', '2026-09-01', 0.6000, 'ORGT01', 'USR011');
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = 'USR011', Coordinator_Start_Date = '2026-09-02' WHERE Organization_ID = 'ORGT01';
    SET @SetupDone = 1;
    DELETE FROM dbo.COURSE WHERE Course_ID = 'CRST02';
    SET @SubFail += N' [DELETE CRST02 không bị ràng buộc điều phối viên chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF @SetupDone = 1 AND ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [DEL CRST02 setup=', @SetupDone, N' Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ORGANIZATION (Organization_ID, Organization_Name, Contact_Info, Coordinator_ID, Coordinator_Start_Date)
    VALUES ('ORGT03', N'Tổ chức tạm MIN Date', N'min@tmp.edu.vn', NULL, NULL);
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES
        ('CRST03A', N'Khóa sớm',  N'Mô tả', N'Draft', '2026-09-01', 0.6000, 'ORGT03', 'USR011'),
        ('CRST03B', N'Khóa muộn', N'Mô tả', N'Draft', '2026-09-05', 0.6000, 'ORGT03', 'USR011');
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = 'USR011', Coordinator_Start_Date = '2026-09-02' WHERE Organization_ID = 'ORGT03';
    SET @SetupDone = 1;
    DELETE FROM dbo.COURSE WHERE Course_ID = 'CRST03A'; -- MIN còn lại = 2026-09-05 > 2026-09-02
    SET @SubFail += N' [DELETE CRST03A đẩy MIN>Start_Date không bị ràng buộc điều phối viên chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF @SetupDone = 1 AND ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [MIN_DATE setup=', @SetupDone, N' Msg ', ERROR_NUMBER(), N']');
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-09', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'Ràng buộc điều phối viên chặn đủ 3 ca: đổi GV, xóa khóa duy nhất và xóa làm MIN(Creation_Date) > Start_Date.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-10: điều phối viên, gắn Coordinator hợp lệ (biên Start_Date = MIN Creation_Date)
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST03', N'Khóa tạo 01/09', N'Mô tả', N'Draft', '2026-09-01', 0.6000, 'ORG005', 'USR011');
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = 'USR011', Coordinator_Start_Date = '2026-09-01' WHERE Organization_ID = 'ORG005';
    IF EXISTS (SELECT 1 FROM dbo.ORGANIZATION WHERE Organization_ID = 'ORG005' AND Coordinator_ID = 'USR011')
        INSERT INTO @Results VALUES ('TC-G05-TRG-10', 'PASS', N'Gắn Coordinator hợp lệ ngay tại biên MIN(Creation_Date).');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-TRG-10', 'FAIL', N'ORG005 chưa cập nhật Coordinator_ID.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-TRG-10', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-TRG-11: điều phối viên, Coordinator không dạy khóa nào của tổ chức / INSERT Org có Coordinator ngay
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = 'USR011', Coordinator_Start_Date = '2026-09-10' WHERE Organization_ID = 'ORG001'; -- USR011 không dạy ORG001
    SET @SubFail += N' [Gắn USR011 cho ORG001 không bị chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [UPDATE ORG Msg ', ERROR_NUMBER(), N']');
END CATCH;
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.ORGANIZATION (Organization_ID, Organization_Name, Contact_Info, Coordinator_ID, Coordinator_Start_Date)
    VALUES ('ORGT02', N'Org có sẵn Coord', N'a@b.vn', 'USR011', '2026-09-01');
    SET @SubFail += N' [INSERT Org kèm Coord không bị chặn]';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [INSERT ORG Msg ', ERROR_NUMBER(), N']');
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-11', CASE WHEN @SubPass = 2 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 2 THEN N'Chặn gắn điều phối viên chưa dạy khóa của tổ chức.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-12: điều phối viên, Coordinator_Start_Date < MIN(Creation_Date)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = 'USR011', Coordinator_Start_Date = '2026-09-04' WHERE Organization_ID = 'ORG005';
    SET @SubFail = N'Cho phép Coordinator_Start_Date trước ngày tạo khóa đầu (2026-09-05).';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-12', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn Coordinator_Start_Date < MIN(Creation_Date).' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-TRG-13: điều phối viên, gỡ Coordinator khi tổ chức còn khóa Published
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = NULL, Coordinator_Start_Date = NULL WHERE Organization_ID = 'ORG001';
    SET @SubFail = N'Cho phép gỡ Coordinator của ORG001 đang có khóa Published.';
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-TRG-13', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn gỡ Coordinator khi tổ chức còn khóa Published.' ELSE LEFT(@SubFail, 400) END);

-- =====================================================================
-- 3. Stored Procedures Mục 2.1 (05_1_procedures_g05.sql: TC-G05-SP21-01..08)
-- =====================================================================

-- TC-G05-SP21-01: sp_Insert_Course hợp lệ (mặc định Draft + ngày hôm nay)
BEGIN TRY
    BEGIN TRAN;
    EXEC dbo.sp_Insert_Course 'CRST10', N'Khóa test 2.1', N'Mô tả hợp lệ', 0.6500, 'ORG005', 'USR011', NULL;
    IF EXISTS (
        SELECT 1 FROM dbo.COURSE
        WHERE Course_ID = 'CRST10'
          AND Publication_Status = N'Draft'
          AND Creation_Date = CAST(GETDATE() AS DATE)
    )
        INSERT INTO @Results VALUES ('TC-G05-SP21-01', 'PASS', N'sp_Insert_Course chèn Draft và tự điền ngày hiện tại.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-SP21-01', 'FAIL', N'Không thấy CRST10 đúng Draft/Creation_Date.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-SP21-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-SP21-02: sp_Insert_Course kiểm tra tham số không hợp lệ (6 trường hợp)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Insert_Course 'CRS001', N'Trùng mã', N'Mô tả', 0.6, 'ORG005', 'USR011', NULL; SET @SubFail += N' [Trùng mã]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [Trùng Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Insert_Course 'CRS 99', N'Có dấu cách', N'Mô tả', 0.6, 'ORG005', 'USR011', NULL; SET @SubFail += N' [Dấu cách]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [Space Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Insert_Course 'CRST11', N'   ', N'Mô tả', 0.6, 'ORG005', 'USR011', NULL; SET @SubFail += N' [Tên rỗng]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [EmptyName Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Insert_Course 'CRST11', N'Sai điểm', N'Mô tả', 1.5, 'ORG005', 'USR011', NULL; SET @SubFail += N' [Passing_Score>1]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [Score Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Insert_Course 'CRST11', N'Sai Org', N'Mô tả', 0.6, 'ORG999', 'USR011', NULL; SET @SubFail += N' [ORG999]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [Org Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Insert_Course 'CRST11', N'Sai Lect', N'Mô tả', 0.6, 'ORG005', 'USR999', NULL; SET @SubFail += N' [USR999]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [Lect Msg ', ERROR_NUMBER(), N']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G05-SP21-02', CASE WHEN @SubPass = 6 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 6 THEN N'Đủ 6 validate đầu vào của sp_Insert_Course.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-SP21-03: sp_Update_Course cập nhật và xuất bản CRS006
BEGIN TRY
    BEGIN TRAN;
    EXEC dbo.sp_Update_Course 'CRS006', N'Thiết kế Web Node.js (Đã xuất bản)', N'Mô tả cập nhật', N'Published', 0.6500, 'ORG002', 'USR008';
    IF EXISTS (SELECT 1 FROM dbo.COURSE WHERE Course_ID = 'CRS006' AND Publication_Status = N'Published' AND Passing_Score = 0.6500)
        INSERT INTO @Results VALUES ('TC-G05-SP21-03', 'PASS', N'sp_Update_Course sửa và xuất bản CRS006 thành công.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-SP21-03', 'FAIL', N'CRS006 không cập nhật đúng trạng thái/Passing_Score.');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-SP21-03', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-SP21-04: sp_Update_Course các ca âm (CRS007 thiếu TVF, CRS999 không tồn tại, hạ CRS001)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Update_Course 'CRS007', N'AI', N'Mô tả', N'Published', 0.5000, 'ORG005', 'USR011'; SET @SubFail += N' [Publish CRS007]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [CRS007 Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Update_Course 'CRS999', N'Không tồn tại', N'Mô tả', N'Draft', 0.5000, 'ORG005', 'USR011'; SET @SubFail += N' [CRS999]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [CRS999 Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Update_Course 'CRS001', N'Cơ sở dữ liệu SQL Server', N'Mô tả', N'Draft', 0.6000, 'ORG001', 'USR007'; SET @SubFail += N' [Hạ CRS001]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [CRS001 Msg ', ERROR_NUMBER(), N']'); END CATCH;
INSERT INTO @Results VALUES ('TC-G05-SP21-04', CASE WHEN @SubPass = 3 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 3 THEN N'sp_Update_Course chặn đủ 3 ca lỗi.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-SP21-05: sp_Delete_Course('CRS006') xóa từ lá lên gốc sạch 10 bảng
BEGIN TRY
    BEGIN TRAN;
    EXEC dbo.sp_Delete_Course 'CRS006';
    IF NOT EXISTS (SELECT 1 FROM dbo.COURSE WHERE Course_ID = 'CRS006')
       AND NOT EXISTS (SELECT 1 FROM dbo.PREREQUISITE WHERE Target_Course_ID = 'CRS006')
       AND NOT EXISTS (SELECT 1 FROM dbo.SECTION WHERE Course_ID = 'CRS006')
       AND NOT EXISTS (SELECT 1 FROM dbo.LECTURE WHERE Course_ID = 'CRS006')
       AND NOT EXISTS (SELECT 1 FROM dbo.ASSESSMENT WHERE Course_ID = 'CRS006')
       AND NOT EXISTS (SELECT 1 FROM dbo.QUESTION WHERE Assessment_ID IN ('ASM010', 'ASM011'))
       AND NOT EXISTS (SELECT 1 FROM dbo.QUESTION_OPTION WHERE Assessment_ID IN ('ASM010', 'ASM011'))
        INSERT INTO @Results VALUES ('TC-G05-SP21-05', 'PASS', N'sp_Delete_Course xóa trọn CRS006 và chuỗi 9 bảng con.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-SP21-05', 'FAIL', N'Còn sót bản ghi con sau khi gọi sp_Delete_Course(CRS006).');
    ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-SP21-05', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
END CATCH;

-- TC-G05-SP21-06: sp_Delete_Course('CRS001') bị chặn (bọc BEGIN TRAN để không bao giờ xóa hỏng DB nếu SP có bug)
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Delete_Course 'CRS001'; SET @SubFail = N'Cho phép xóa CRS001 Published.'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH;
INSERT INTO @Results VALUES ('TC-G05-SP21-06', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'Chặn xóa CRS001 Published.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-SP21-07: sp_Delete_Course chặn mã không tồn tại & khóa Draft đang là tiên quyết
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY BEGIN TRAN; EXEC dbo.sp_Delete_Course 'CRS999'; SET @SubFail += N' [CRS999]'; ROLLBACK TRAN; END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; IF ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [CRS999 Msg ', ERROR_NUMBER(), N']'); END CATCH;
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST20', N'Khóa tiên quyết tạm', N'Mô tả', N'Draft', '2026-09-01', 0.6000, 'ORG005', 'USR011');
    INSERT INTO dbo.PREREQUISITE (Target_Course_ID, Prerequisite_Course_ID) VALUES ('CRS007', 'CRST20');
    SET @SetupDone = 1;
    EXEC dbo.sp_Delete_Course 'CRST20';
    SET @SubFail += N' [Xóa CRST20 dù làm tiên quyết cho CRS007]';
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF @SetupDone = 1 AND ERROR_NUMBER() >= 50000 SET @SubPass += 1; ELSE SET @SubFail += CONCAT(N' [Prereq setup=', @SetupDone, N' Msg ', ERROR_NUMBER(), N']');
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-SP21-07', CASE WHEN @SubPass = 2 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 2 THEN N'Chặn xóa CRS999 và khóa Draft đang làm tiên quyết.' ELSE LEFT(@SubFail, 400) END);

-- TC-G05-SP21-08: sp_Delete_Course chặn xóa khóa Draft làm mất điều phối viên hợp lệ
SET @SubPass = 0; SET @SubFail = N'';
BEGIN TRY
    SET @SetupDone = 0;
    BEGIN TRAN;
    INSERT INTO dbo.ORGANIZATION (Organization_ID, Organization_Name, Contact_Info, Coordinator_ID, Coordinator_Start_Date)
    VALUES ('ORGT21', N'Org test SP Delete RB18', N'info@tmp.vn', NULL, NULL);
    INSERT INTO dbo.COURSE (Course_ID, Course_Name, [Description], Publication_Status, Creation_Date, Passing_Score, Organization_ID, Lecturer_ID)
    VALUES ('CRST22', N'Khóa duy nhất RB18', N'Mô tả', N'Draft', '2026-09-01', 0.6000, 'ORGT21', 'USR011');
    UPDATE dbo.ORGANIZATION SET Coordinator_ID = 'USR011', Coordinator_Start_Date = '2026-09-02' WHERE Organization_ID = 'ORGT21';
    SET @SetupDone = 1;
    EXEC dbo.sp_Delete_Course 'CRST22';
    SET @SubFail = N'Cho xóa CRST22 làm mất điều phối viên của ORGT21.';
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    IF @SetupDone = 1 AND ERROR_NUMBER() >= 50000 SET @SubPass = 1; ELSE SET @SubFail = CONCAT(N'setup=', @SetupDone, N' Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
END CATCH;
INSERT INTO @Results VALUES ('TC-G05-SP21-08', CASE WHEN @SubPass = 1 THEN 'PASS' ELSE 'FAIL' END,
    CASE WHEN @SubPass = 1 THEN N'sp_Delete_Course chặn xóa khóa vi phạm ràng buộc điều phối viên.' ELSE LEFT(@SubFail, 400) END);

-- =====================================================================
-- 4. Kiểm tra Pha 06_4 & 06_9 (>= 5 dòng/25 bảng) (TC-G05-DAT-01)
-- =====================================================================
BEGIN TRY
    DECLARE @Under5 TABLE (TableName SYSNAME, RowCnt INT);
    INSERT INTO @Under5 (TableName, RowCnt)
    SELECT t.name, SUM(p.[rows])
    FROM sys.tables AS t
    JOIN sys.partitions AS p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
    WHERE t.schema_id = SCHEMA_ID('dbo')
    GROUP BY t.name
    HAVING SUM(p.[rows]) < 5;

    DECLARE @TblCnt INT = (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo'));
    IF @TblCnt = 25
       AND NOT EXISTS (SELECT 1 FROM @Under5)
       AND (SELECT COUNT(*) FROM dbo.COURSE WHERE Publication_Status = N'Published') = 5
       AND (SELECT COUNT(*) FROM dbo.COURSE WHERE Publication_Status = N'Draft') = 2
       AND (SELECT COUNT(*) FROM dbo.ORGANIZATION WHERE Coordinator_ID IS NOT NULL) = 4
       AND EXISTS (SELECT 1 FROM dbo.ORGANIZATION WHERE Organization_ID = 'ORG005' AND Coordinator_ID IS NULL)
        INSERT INTO @Results VALUES ('TC-G05-DAT-01', 'PASS', N'Đủ 25 bảng >= 5 dòng; 5 Published/2 Draft; 4 Coord/ORG005 NULL.');
    ELSE
        INSERT INTO @Results VALUES ('TC-G05-DAT-01', 'FAIL', N'Chưa đủ 25 bảng >= 5 dòng hoặc sai trạng thái Publish/Coordinator.');
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT INTO @Results VALUES ('TC-G05-DAT-01', 'FAIL', LEFT(CONCAT(N'Msg ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), 400));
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
PRINT CONCAT(N'=== KẾT QUẢ test_g05: ', @Total - @Failed, N'/', @Total, N' PASS ===');
DROP TABLE IF EXISTS #TestSummary;
IF @Failed > 0
    THROW 59999, N'Có testcase thất bại trong test_g05.sql. Xem bảng kết quả ở trên.', 1;
GO
