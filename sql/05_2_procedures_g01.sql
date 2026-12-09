-- =====================================================================
-- 05_2_procedures_g01.sql — Stored Procedures Mục 2.3 (Nguyễn Hữu Duy):
--   2.3a: dbo.sp_Search_Courses
--   2.3b: dbo.sp_Stats_Courses_By_Org
-- =====================================================================
USE BTL2_LMS;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- =====================================================================
-- Mục 2.3a: Tìm kiếm & lọc danh sách khóa học (hạt: 1 dòng = 1 COURSE)
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_Search_Courses
    @Keyword            NVARCHAR(100) = NULL,
    @Organization_ID    VARCHAR(20)   = NULL,
    @Publication_Status NVARCHAR(20)  = NULL,
    @Lecturer_ID        VARCHAR(20)   = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Keyword            = NULLIF(LTRIM(RTRIM(@Keyword)), N'');
    SET @Organization_ID    = NULLIF(LTRIM(RTRIM(@Organization_ID)), '');
    SET @Publication_Status = NULLIF(LTRIM(RTRIM(@Publication_Status)), N'');
    SET @Lecturer_ID        = NULLIF(LTRIM(RTRIM(@Lecturer_ID)), '');

    SELECT
        c.Course_ID,
        c.Course_Name,
        c.[Description],
        c.Publication_Status,
        c.Creation_Date,
        c.Passing_Score,
        c.Organization_ID,
        o.Organization_Name,
        c.Lecturer_ID,
        u.Full_Name AS Lecturer_Name,
        ISNULL(ec.Enrolled_Count, 0) AS Enrolled_Count
    FROM dbo.COURSE AS c
    JOIN dbo.ORGANIZATION AS o
      ON o.Organization_ID = c.Organization_ID
    JOIN dbo.LECTURER AS l
      ON l.User_ID = c.Lecturer_ID
    JOIN dbo.[USER] AS u
      ON u.User_ID = l.User_ID
    LEFT JOIN (
        SELECT
            e.Course_ID,
            COUNT(*) AS Enrolled_Count
        FROM dbo.ENROLLMENT AS e
        GROUP BY e.Course_ID
    ) AS ec
      ON ec.Course_ID = c.Course_ID
    WHERE (@Keyword IS NULL
           OR c.Course_ID   LIKE N'%' + @Keyword + N'%'
           OR c.Course_Name LIKE N'%' + @Keyword + N'%')
      AND (@Organization_ID IS NULL OR c.Organization_ID = @Organization_ID)
      AND (@Publication_Status IS NULL OR c.Publication_Status = @Publication_Status)
      AND (@Lecturer_ID IS NULL OR c.Lecturer_ID = @Lecturer_ID)
    ORDER BY c.Creation_Date DESC, c.Course_ID ASC;
END;
GO

-- =====================================================================
-- Mục 2.3b: Thống kê khóa học & kết quả ghi danh theo Tổ chức (1:N)
-- =====================================================================
CREATE OR ALTER PROCEDURE dbo.sp_Stats_Courses_By_Org
    @Organization_Keyword NVARCHAR(150) = NULL,
    @From_Date            DATE          = NULL,
    @To_Date              DATE          = NULL,
    @Min_Enrollments      INT           = 0,
    @Min_Pass_Rate        DECIMAL(5, 2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @Organization_Keyword = NULLIF(LTRIM(RTRIM(@Organization_Keyword)), N'');
    DECLARE @MinEnroll INT = COALESCE(@Min_Enrollments, 0);

    SELECT
        o.Organization_ID,
        o.Organization_Name,
        coord.Full_Name AS Coordinator_Name,
        COUNT(DISTINCT c.Course_ID) AS Total_Courses,
        COUNT(e.Student_ID) AS Total_Enrollments,
        COUNT(CASE WHEN e.Academic_Status = N'Completed' THEN 1 END) AS Completed_Enrollments,
        COUNT(cert.Certificate_ID) AS Total_Certificates,
        CAST(
            CASE
                WHEN COUNT(e.Student_ID) = 0 THEN 0.00
                ELSE 100.0 * COUNT(CASE WHEN e.Academic_Status = N'Completed' THEN 1 END) / COUNT(e.Student_ID)
            END AS DECIMAL(5, 2)
        ) AS Pass_Rate_Percent
    FROM dbo.ORGANIZATION AS o
    LEFT JOIN dbo.LECTURER AS l
      ON l.User_ID = o.Coordinator_ID
    LEFT JOIN dbo.[USER] AS coord
      ON coord.User_ID = l.User_ID
    LEFT JOIN dbo.COURSE AS c
      ON c.Organization_ID = o.Organization_ID
    LEFT JOIN dbo.ENROLLMENT AS e
      ON e.Course_ID = c.Course_ID
     AND (@From_Date IS NULL OR e.Enrollment_Date >= @From_Date)
     AND (@To_Date   IS NULL OR e.Enrollment_Date <= @To_Date)
    LEFT JOIN dbo.CERTIFICATE AS cert
      ON cert.Student_ID = e.Student_ID
     AND cert.Course_ID  = e.Course_ID
    -- loc tren tung to chuc truoc khi gom nhom: tu khoa khop ten hoac ma to chuc
    WHERE @Organization_Keyword IS NULL
       OR o.Organization_Name LIKE N'%' + @Organization_Keyword + N'%'
       OR o.Organization_ID   LIKE N'%' + @Organization_Keyword + N'%'
    GROUP BY o.Organization_ID, o.Organization_Name, coord.Full_Name
    HAVING COUNT(e.Student_ID) >= @MinEnroll
       AND (
           @Min_Pass_Rate IS NULL
           OR CAST(
               CASE
                   WHEN COUNT(e.Student_ID) = 0 THEN 0.00
                   ELSE 100.0 * COUNT(CASE WHEN e.Academic_Status = N'Completed' THEN 1 END) / COUNT(e.Student_ID)
               END AS DECIMAL(5, 2)
           ) >= @Min_Pass_Rate
       )
    ORDER BY Total_Enrollments DESC, o.Organization_ID ASC;
END;
GO

PRINT N'Đã tạo sp_Search_Courses và sp_Stats_Courses_By_Org (05_2_procedures_g01.sql).';
GO
