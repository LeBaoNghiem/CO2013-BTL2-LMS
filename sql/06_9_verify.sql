-- =====================================================================
-- 06_9 - Pha 8 (Nghiêm): tự kiểm toàn bộ dữ liệu mẫu sau 06_1..06_7
-- Hợp đồng: docs/SAMPLE_DATA_CONTRACT.md §2 bước 8 và §3. Kiểm thử: TC-G05-DAT-01.
-- Mỗi nhóm kiểm tra in một bảng so sánh "thực tế vs kỳ vọng" (cột Ket_qua = OK/SAI) để
-- trình bày, đồng thời ghi lỗi vào @Issues. Cuối file có lỗi thì THROW 59001 để runner dừng.
-- Không sửa dữ liệu: chỉ SELECT.
-- =====================================================================
USE BTL2_LMS;
GO

SET NOCOUNT ON;
DECLARE @Issues TABLE (Nhom NVARCHAR(40), Chi_tiet NVARCHAR(400));

-- ---------------------------------------------------------------------
-- 1. Số dòng: đề yêu cầu >= 5 dòng mỗi bảng; số dòng phải khớp hợp đồng dữ liệu
-- ---------------------------------------------------------------------
DECLARE @Rows TABLE (Bang SYSNAME, Thuc_te INT, Ky_vong INT);
INSERT INTO @Rows (Bang, Thuc_te, Ky_vong)
          SELECT 'USER',             COUNT(*), 16 FROM dbo.[USER]
UNION ALL SELECT 'USER_PHONE',       COUNT(*),  6 FROM dbo.USER_PHONE
UNION ALL SELECT 'STUDENT',          COUNT(*),  6 FROM dbo.STUDENT
UNION ALL SELECT 'LECTURER',         COUNT(*),  5 FROM dbo.LECTURER
UNION ALL SELECT 'LECTURER_DEGREE',  COUNT(*),  7 FROM dbo.LECTURER_DEGREE
UNION ALL SELECT 'ADMIN',            COUNT(*),  5 FROM dbo.[ADMIN]
UNION ALL SELECT 'ORGANIZATION',     COUNT(*),  5 FROM dbo.ORGANIZATION
UNION ALL SELECT 'COURSE',           COUNT(*),  7 FROM dbo.COURSE
UNION ALL SELECT 'PREREQUISITE',     COUNT(*),  5 FROM dbo.PREREQUISITE
UNION ALL SELECT 'ENROLLMENT',       COUNT(*), 12 FROM dbo.ENROLLMENT
UNION ALL SELECT 'CERTIFICATE',      COUNT(*),  5 FROM dbo.CERTIFICATE
UNION ALL SELECT 'SECTION',          COUNT(*),  9 FROM dbo.SECTION
UNION ALL SELECT 'LECTURE',          COUNT(*),  9 FROM dbo.LECTURE
UNION ALL SELECT 'LECTURE_MATERIAL', COUNT(*), 10 FROM dbo.LECTURE_MATERIAL
UNION ALL SELECT 'VIEWS_LECTURE',    COUNT(*), 16 FROM dbo.VIEWS_LECTURE
UNION ALL SELECT 'ASSESSMENT',       COUNT(*), 11 FROM dbo.ASSESSMENT
UNION ALL SELECT 'QUIZ',             COUNT(*),  6 FROM dbo.QUIZ
UNION ALL SELECT 'ASSIGNMENT',       COUNT(*),  5 FROM dbo.ASSIGNMENT
UNION ALL SELECT 'ATTEMPT',          COUNT(*),  9 FROM dbo.ATTEMPT
UNION ALL SELECT 'QUESTION',         COUNT(*), 12 FROM dbo.QUESTION
UNION ALL SELECT 'QUESTION_OPTION',  COUNT(*), 38 FROM dbo.QUESTION_OPTION
UNION ALL SELECT 'ANSWER',           COUNT(*), 17 FROM dbo.ANSWER
UNION ALL SELECT 'ANSWER_OPTION',    COUNT(*), 25 FROM dbo.ANSWER_OPTION
UNION ALL SELECT 'SUBMISSION',       COUNT(*),  9 FROM dbo.SUBMISSION
UNION ALL SELECT 'FINANCIAL_AID',    COUNT(*),  5 FROM dbo.FINANCIAL_AID;

SELECT Bang, Thuc_te, Ky_vong,
       CASE WHEN Thuc_te >= 5 AND Thuc_te = Ky_vong THEN 'OK' ELSE 'SAI' END AS Ket_qua
FROM @Rows
ORDER BY Bang;

INSERT INTO @Issues
SELECT N'Số dòng', CONCAT(Bang, N': ', Thuc_te, N' dòng, kỳ vọng ', Ky_vong,
                          CASE WHEN Thuc_te < 5 THEN N' (dưới 5 dòng đề yêu cầu)' END)
FROM @Rows
WHERE Thuc_te < 5 OR Thuc_te <> Ky_vong;

-- Không có bảng thừa hoặc thiếu ngoài 25 bảng thiết kế
DECLARE @Table_Count INT = (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo'));
IF @Table_Count <> 25
    INSERT INTO @Issues VALUES (N'Số bảng', CONCAT(N'Schema dbo có ', @Table_Count, N' bảng, thiết kế có 25 bảng.'));

-- ---------------------------------------------------------------------
-- 2. Chuyên biệt hóa 8A: mỗi USER/ASSESSMENT có đúng 1 dòng ở đúng bảng con (toàn phần + rời nhau)
-- ---------------------------------------------------------------------
INSERT INTO @Issues
SELECT N'8A USER',
       CONCAT(u.User_ID, N' (Role ', u.[Role], N') có dòng ở STUDENT/LECTURER/ADMIN = ',
              IIF(s.User_ID IS NULL, 0, 1), N'/', IIF(l.User_ID IS NULL, 0, 1), N'/', IIF(a.User_ID IS NULL, 0, 1))
FROM dbo.[USER] AS u
LEFT JOIN dbo.STUDENT  AS s ON s.User_ID = u.User_ID
LEFT JOIN dbo.LECTURER AS l ON l.User_ID = u.User_ID
LEFT JOIN dbo.[ADMIN]  AS a ON a.User_ID = u.User_ID
WHERE NOT (
       (u.[Role] = N'Student'  AND s.User_ID IS NOT NULL AND l.User_ID IS NULL     AND a.User_ID IS NULL)
    OR (u.[Role] = N'Lecturer' AND s.User_ID IS NULL     AND l.User_ID IS NOT NULL AND a.User_ID IS NULL)
    OR (u.[Role] = N'Admin'    AND s.User_ID IS NULL     AND l.User_ID IS NULL     AND a.User_ID IS NOT NULL)
);

INSERT INTO @Issues
SELECT N'8A ASSESSMENT',
       CONCAT(a.Assessment_ID, N' (', a.Assessment_Type, N') có dòng ở QUIZ/ASSIGNMENT = ',
              IIF(q.Assessment_ID IS NULL, 0, 1), N'/', IIF(g.Assessment_ID IS NULL, 0, 1))
FROM dbo.ASSESSMENT AS a
LEFT JOIN dbo.QUIZ       AS q ON q.Assessment_ID = a.Assessment_ID
LEFT JOIN dbo.ASSIGNMENT AS g ON g.Assessment_ID = a.Assessment_ID
WHERE NOT (
       (a.Assessment_Type = N'Quiz'       AND q.Assessment_ID IS NOT NULL AND g.Assessment_ID IS NULL)
    OR (a.Assessment_Type = N'Assignment' AND q.Assessment_ID IS NULL     AND g.Assessment_ID IS NOT NULL)
);

-- ---------------------------------------------------------------------
-- 3. Trạng thái sau Pha 4: CRS001..005 Published, CRS006..007 Draft; ORG001..004 có điều phối viên
-- ---------------------------------------------------------------------
INSERT INTO @Issues
SELECT N'Trạng thái khóa học', CONCAT(c.Course_ID, N' đang ', c.Publication_Status, N', kỳ vọng ', v.Ky_vong)
FROM (VALUES ('CRS001', N'Published'), ('CRS002', N'Published'), ('CRS003', N'Published'),
             ('CRS004', N'Published'), ('CRS005', N'Published'),
             ('CRS006', N'Draft'),     ('CRS007', N'Draft')) AS v (Course_ID, Ky_vong)
JOIN dbo.COURSE AS c ON c.Course_ID = v.Course_ID
WHERE c.Publication_Status <> v.Ky_vong;

INSERT INTO @Issues
SELECT N'Điều phối viên', CONCAT(o.Organization_ID, N' có điều phối viên ', ISNULL(o.Coordinator_ID, N'(trống)'),
                                 N', kỳ vọng ', ISNULL(v.Ky_vong, N'(trống)'))
FROM (VALUES ('ORG001', 'USR007'), ('ORG002', 'USR008'), ('ORG003', 'USR009'),
             ('ORG004', 'USR010'), ('ORG005', NULL)) AS v (Organization_ID, Ky_vong)
JOIN dbo.ORGANIZATION AS o ON o.Organization_ID = v.Organization_ID
WHERE o.Coordinator_ID IS DISTINCT FROM v.Ky_vong;

-- ---------------------------------------------------------------------
-- 4. Hai cột dẫn xuất lưu trữ (2.2.2) khớp công thức trong view
-- ---------------------------------------------------------------------
INSERT INTO @Issues
SELECT N'ANSWER.Earned_Score',
       CONCAT(a.Assessment_ID, N'/', a.Student_ID, N'/', a.Attempt_Order, N'/Q', a.Question_Order,
              N': lưu ', a.Earned_Score, N', công thức ', v.Expected_Earned_Score)
FROM dbo.ANSWER AS a
JOIN dbo.V_ANSWER_EXPECTED AS v
  ON  v.Assessment_ID  = a.Assessment_ID AND v.Student_ID     = a.Student_ID
  AND v.Attempt_Order  = a.Attempt_Order AND v.Question_Order = a.Question_Order
WHERE a.Earned_Score <> v.Expected_Earned_Score;

INSERT INTO @Issues
SELECT N'ATTEMPT.Score',
       CONCAT(t.Assessment_ID, N'/', t.Student_ID, N'/', t.Attempt_Order, N': lưu ', t.Score, N', công thức ', v.Expected_Score)
FROM dbo.ATTEMPT AS t
JOIN dbo.V_ATTEMPT_EXPECTED AS v
  ON v.Assessment_ID = t.Assessment_ID AND v.Student_ID = t.Student_ID AND v.Attempt_Order = t.Attempt_Order
WHERE t.Score <> v.Expected_Score;

-- ---------------------------------------------------------------------
-- 5. Kết quả học tập 12 cặp ghi danh: trạng thái, điểm tổng kết 2.4a, xét chứng chỉ 2.4b (§3.2)
-- ---------------------------------------------------------------------
DECLARE @Expected TABLE (Student_ID VARCHAR(20), Course_ID VARCHAR(20), Trang_thai NVARCHAR(20),
                         Diem DECIMAL(5, 4), Chung_chi VARCHAR(10));
INSERT INTO @Expected VALUES
    ('USR001', 'CRS001', N'Completed',   0.9400, 'ELIGIBLE'),
    ('USR002', 'CRS001', N'Completed',   0.8800, 'ELIGIBLE'),
    ('USR003', 'CRS001', N'Completed',   0.6600, 'AUDIT_ONLY'),
    ('USR003', 'CRS002', N'Completed',   0.9000, 'ELIGIBLE'),
    ('USR005', 'CRS002', N'Completed',   0.9500, 'ELIGIBLE'),
    ('USR005', 'CRS003', N'Completed',   0.9100, 'ELIGIBLE'),
    ('USR006', 'CRS002', N'In_Progress', 0.2000, 'KHONG_DAT'),
    ('USR004', 'CRS003', N'In_Progress', 0.0000, 'KHONG_DAT'),
    ('USR001', 'CRS004', N'In_Progress', 0.3000, 'KHONG_DAT'),
    ('USR001', 'CRS002', N'In_Progress', 0.0000, 'KHONG_DAT'),
    ('USR002', 'CRS004', N'In_Progress', 0.0000, 'KHONG_DAT'),
    ('USR004', 'CRS001', N'Dropped',     0.0000, 'KHONG_DAT');

-- FULL JOIN: bắt cả cặp có trong hợp đồng mà thiếu trong ENROLLMENT, lẫn cặp thừa
SELECT COALESCE(r.Student_ID, x.Student_ID) AS Student_ID,
       COALESCE(r.Course_ID,  x.Course_ID)  AS Course_ID,
       r.Trang_thai_thuc_te, x.Trang_thai AS Trang_thai_ky_vong,
       r.Diem_thuc_te,       x.Diem       AS Diem_ky_vong,
       r.Chung_chi_thuc_te,  x.Chung_chi  AS Chung_chi_ky_vong,
       CASE WHEN r.Trang_thai_thuc_te = x.Trang_thai AND r.Diem_thuc_te = x.Diem
                 AND r.Chung_chi_thuc_te = x.Chung_chi THEN 'OK' ELSE 'SAI' END AS Ket_qua
INTO #Result
FROM (
    SELECT e.Student_ID, e.Course_ID,
           e.Academic_Status AS Trang_thai_thuc_te,
           dbo.ufn_Calc_Final_Score(e.Student_ID, e.Course_ID) AS Diem_thuc_te,
           CASE WHEN c.Ket_qua = N'ELIGIBLE'             THEN 'ELIGIBLE'
                WHEN LEFT(c.Ket_qua, 10) = N'AUDIT_ONLY' THEN 'AUDIT_ONLY'
                ELSE 'KHONG_DAT' END AS Chung_chi_thuc_te
    FROM dbo.ENROLLMENT AS e
    CROSS APPLY (SELECT dbo.ufn_Check_Certificate_Eligible(e.Student_ID, e.Course_ID) AS Ket_qua) AS c
) AS r
FULL JOIN @Expected AS x ON x.Student_ID = r.Student_ID AND x.Course_ID = r.Course_ID;

SELECT * FROM #Result ORDER BY Course_ID, Student_ID;

INSERT INTO @Issues
SELECT N'Kết quả học tập',
       CONCAT(Student_ID, N'/', Course_ID,
              CASE WHEN Trang_thai_thuc_te IS NULL THEN N': thiếu dòng ENROLLMENT'
                   WHEN Trang_thai_ky_vong IS NULL THEN N': dòng ENROLLMENT ngoài hợp đồng'
                   ELSE CONCAT(N': trạng thái ', Trang_thai_thuc_te, N'/', Trang_thai_ky_vong,
                               N', điểm ', Diem_thuc_te, N'/', Diem_ky_vong,
                               N', chứng chỉ ', Chung_chi_thuc_te, N'/', Chung_chi_ky_vong) END)
FROM #Result
WHERE Ket_qua = 'SAI';

DROP TABLE #Result;

-- ---------------------------------------------------------------------
-- 6. Thống kê học viên từ view V_STUDENT_STATS (§3.3)
-- ---------------------------------------------------------------------
DECLARE @Stats TABLE (Student_ID VARCHAR(20), Ghi_danh INT, Hoan_thanh INT);
INSERT INTO @Stats VALUES
    ('USR001', 3, 1), ('USR002', 2, 1), ('USR003', 2, 2),
    ('USR004', 2, 0), ('USR005', 2, 2), ('USR006', 1, 0);

SELECT x.Student_ID,
       v.Enrolled_Courses_Count  AS Ghi_danh_thuc_te,   x.Ghi_danh   AS Ghi_danh_ky_vong,
       v.Completed_Courses_Count AS Hoan_thanh_thuc_te, x.Hoan_thanh AS Hoan_thanh_ky_vong,
       CASE WHEN v.Enrolled_Courses_Count = x.Ghi_danh AND v.Completed_Courses_Count = x.Hoan_thanh
            THEN 'OK' ELSE 'SAI' END AS Ket_qua
FROM @Stats AS x
LEFT JOIN dbo.V_STUDENT_STATS AS v ON v.Student_ID = x.Student_ID
ORDER BY x.Student_ID;

INSERT INTO @Issues
SELECT N'V_STUDENT_STATS',
       CONCAT(x.Student_ID, N': ghi danh ', ISNULL(CAST(v.Enrolled_Courses_Count AS NVARCHAR(10)), N'(thiếu)'), N'/', x.Ghi_danh,
              N', hoàn thành ', ISNULL(CAST(v.Completed_Courses_Count AS NVARCHAR(10)), N'(thiếu)'), N'/', x.Hoan_thanh)
FROM @Stats AS x
LEFT JOIN dbo.V_STUDENT_STATS AS v ON v.Student_ID = x.Student_ID
WHERE v.Student_ID IS NULL
   OR v.Enrolled_Courses_Count  <> x.Ghi_danh
   OR v.Completed_Courses_Count <> x.Hoan_thanh;

-- ---------------------------------------------------------------------
-- Tổng kết
-- ---------------------------------------------------------------------
DECLARE @Issue_Count INT = (SELECT COUNT(*) FROM @Issues);
IF @Issue_Count = 0
    PRINT N'Pha 8: dữ liệu mẫu khớp hợp đồng (25 bảng, 8A, cột dẫn xuất, 2.4a/2.4b, V_STUDENT_STATS).';
ELSE
BEGIN
    SELECT Nhom, Chi_tiet FROM @Issues ORDER BY Nhom;
    DECLARE @First NVARCHAR(500);
    SELECT TOP (1) @First = CONCAT(Nhom, N' - ', Chi_tiet) FROM @Issues ORDER BY Nhom;
    DECLARE @Msg NVARCHAR(2000) = REPLACE(CONCAT(N'06_9: có ', @Issue_Count,
        N' điểm dữ liệu sai hợp đồng, xem bảng Nhom/Chi_tiet ở trên. Đầu tiên: ', @First), N'%', N'%%');
    THROW 59001, @Msg, 1;
END;
GO
