USE BTL2_LMS;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- nhom bang user va phan loai role (student, lecturer, admin)
CREATE TABLE dbo.[USER] (
    User_ID    VARCHAR(20)   NOT NULL,
    UserName   VARCHAR(50)   NOT NULL,
    [Password] VARCHAR(255)  NOT NULL,
    Email      VARCHAR(150)  NOT NULL,
    [Role]     NVARCHAR(20)  NOT NULL,
    Full_Name  NVARCHAR(120) NOT NULL,
    [Address]  NVARCHAR(250) NOT NULL,
    CONSTRAINT PK_USER PRIMARY KEY (User_ID),
    CONSTRAINT UQ_USER_UserName UNIQUE (UserName),
    CONSTRAINT UQ_USER_Email UNIQUE (Email),
    CONSTRAINT CK_USER_User_ID CHECK (LEN(LTRIM(RTRIM(User_ID))) > 0 AND User_ID NOT LIKE '% %'),
    CONSTRAINT CK_USER_UserName CHECK (LEN(LTRIM(RTRIM(UserName))) > 0 AND UserName NOT LIKE '% %'),
    CONSTRAINT CK_USER_Password CHECK (LEN(LTRIM(RTRIM([Password]))) > 0),
    CONSTRAINT CK_USER_Email CHECK (Email LIKE '%_@_%._%' AND Email NOT LIKE '% %' AND Email NOT LIKE '%@%@%'),
    CONSTRAINT CK_USER_Role CHECK ([Role] IN (N'Student', N'Lecturer', N'Admin')),
    CONSTRAINT CK_USER_Full_Name CHECK (LEN(LTRIM(RTRIM(Full_Name))) > 0),
    CONSTRAINT CK_USER_Address CHECK (LEN(LTRIM(RTRIM([Address]))) > 0)
);
GO

CREATE TABLE dbo.USER_PHONE (
    User_ID VARCHAR(20) NOT NULL,
    PhoneNo VARCHAR(20) NOT NULL,
    CONSTRAINT PK_USER_PHONE PRIMARY KEY (User_ID, PhoneNo),
    CONSTRAINT FK_USER_PHONE_USER FOREIGN KEY (User_ID)
        REFERENCES dbo.[USER](User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_USER_PHONE_PhoneNo CHECK (LEN(LTRIM(RTRIM(PhoneNo))) > 0 AND PhoneNo NOT LIKE '% %')
);
GO

CREATE TABLE dbo.STUDENT (
    User_ID         VARCHAR(20)   NOT NULL,
    Education_Level NVARCHAR(100) NOT NULL,
    Learning_Goal   NVARCHAR(250) NOT NULL,
    CONSTRAINT PK_STUDENT PRIMARY KEY (User_ID),
    CONSTRAINT FK_STUDENT_USER FOREIGN KEY (User_ID)
        REFERENCES dbo.[USER](User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_STUDENT_Education_Level CHECK (LEN(LTRIM(RTRIM(Education_Level))) > 0),
    CONSTRAINT CK_STUDENT_Learning_Goal CHECK (LEN(LTRIM(RTRIM(Learning_Goal))) > 0)
);
GO

CREATE TABLE dbo.LECTURER (
    User_ID    VARCHAR(20) NOT NULL,
    Experience INT         NOT NULL,
    CONSTRAINT PK_LECTURER PRIMARY KEY (User_ID),
    CONSTRAINT FK_LECTURER_USER FOREIGN KEY (User_ID)
        REFERENCES dbo.[USER](User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_LECTURER_Experience CHECK (Experience >= 0)
);
GO

CREATE TABLE dbo.LECTURER_DEGREE (
    User_ID VARCHAR(20)   NOT NULL,
    Degree  NVARCHAR(150) NOT NULL,
    CONSTRAINT PK_LECTURER_DEGREE PRIMARY KEY (User_ID, Degree),
    CONSTRAINT FK_LECTURER_DEGREE_LECTURER FOREIGN KEY (User_ID)
        REFERENCES dbo.LECTURER(User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_LECTURER_DEGREE_Degree CHECK (LEN(LTRIM(RTRIM(Degree))) > 0)
);
GO

CREATE TABLE dbo.[ADMIN] (
    User_ID          VARCHAR(20)   NOT NULL,
    Access_Level     NVARCHAR(50)  NOT NULL,
    Department_Scope NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_ADMIN PRIMARY KEY (User_ID),
    CONSTRAINT FK_ADMIN_USER FOREIGN KEY (User_ID)
        REFERENCES dbo.[USER](User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_ADMIN_Access_Level CHECK (LEN(LTRIM(RTRIM(Access_Level))) > 0),
    CONSTRAINT CK_ADMIN_Department_Scope CHECK (LEN(LTRIM(RTRIM(Department_Scope))) > 0)
);
GO

-- to chuc dao tao, cho phep nhieu org chua co coordinator nhung 1 gv chi dieu phoi 1 org
CREATE TABLE dbo.ORGANIZATION (
    Organization_ID        VARCHAR(20)   NOT NULL,
    Organization_Name      NVARCHAR(150) NOT NULL,
    Contact_Info           NVARCHAR(250) NOT NULL,
    Coordinator_ID         VARCHAR(20)   NULL,
    Coordinator_Start_Date DATE          NULL,
    CONSTRAINT PK_ORGANIZATION PRIMARY KEY (Organization_ID),
    CONSTRAINT FK_ORGANIZATION_LECTURER FOREIGN KEY (Coordinator_ID)
        REFERENCES dbo.LECTURER(User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_ORGANIZATION_ID CHECK (LEN(LTRIM(RTRIM(Organization_ID))) > 0 AND Organization_ID NOT LIKE '% %'),
    CONSTRAINT CK_ORGANIZATION_Name CHECK (LEN(LTRIM(RTRIM(Organization_Name))) > 0),
    CONSTRAINT CK_ORGANIZATION_Contact CHECK (LEN(LTRIM(RTRIM(Contact_Info))) > 0),
    CONSTRAINT CK_ORGANIZATION_Coordinator CHECK (
        (Coordinator_ID IS NULL AND Coordinator_Start_Date IS NULL)
        OR (Coordinator_ID IS NOT NULL AND Coordinator_Start_Date IS NOT NULL)
    )
);
GO

CREATE UNIQUE INDEX UQ_ORGANIZATION_Coordinator
    ON dbo.ORGANIZATION(Coordinator_ID)
    WHERE Coordinator_ID IS NOT NULL;
GO

-- khoa hoc, dieu kien tien quyet, ghi danh va chung chi
CREATE TABLE dbo.COURSE (
    Course_ID          VARCHAR(20)   NOT NULL,
    Course_Name        NVARCHAR(200) NOT NULL,
    [Description]      NVARCHAR(MAX) NOT NULL,
    Publication_Status NVARCHAR(20)  NOT NULL CONSTRAINT DF_COURSE_Status DEFAULT N'Draft',
    Creation_Date      DATE          NOT NULL,
    Passing_Score      DECIMAL(5, 4) NOT NULL,
    Organization_ID    VARCHAR(20)   NOT NULL,
    Lecturer_ID        VARCHAR(20)   NOT NULL,
    CONSTRAINT PK_COURSE PRIMARY KEY (Course_ID),
    CONSTRAINT FK_COURSE_ORGANIZATION FOREIGN KEY (Organization_ID)
        REFERENCES dbo.ORGANIZATION(Organization_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_COURSE_LECTURER FOREIGN KEY (Lecturer_ID)
        REFERENCES dbo.LECTURER(User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_COURSE_ID CHECK (LEN(LTRIM(RTRIM(Course_ID))) > 0 AND Course_ID NOT LIKE '% %'),
    CONSTRAINT CK_COURSE_Name CHECK (LEN(LTRIM(RTRIM(Course_Name))) > 0),
    CONSTRAINT CK_COURSE_Description CHECK (LEN(LTRIM(RTRIM([Description]))) > 0),
    CONSTRAINT CK_COURSE_Status CHECK (Publication_Status IN (N'Draft', N'Published')),
    CONSTRAINT CK_COURSE_Passing_Score CHECK (Passing_Score >= 0 AND Passing_Score <= 1)
);
GO

CREATE TABLE dbo.PREREQUISITE (
    Target_Course_ID       VARCHAR(20) NOT NULL,
    Prerequisite_Course_ID VARCHAR(20) NOT NULL,
    CONSTRAINT PK_PREREQUISITE PRIMARY KEY (Target_Course_ID, Prerequisite_Course_ID),
    CONSTRAINT FK_PREREQUISITE_Target FOREIGN KEY (Target_Course_ID)
        REFERENCES dbo.COURSE(Course_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_PREREQUISITE_Prereq FOREIGN KEY (Prerequisite_Course_ID)
        REFERENCES dbo.COURSE(Course_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_PREREQUISITE_Self CHECK (Target_Course_ID <> Prerequisite_Course_ID)
);
GO

CREATE TABLE dbo.ENROLLMENT (
    Student_ID      VARCHAR(20)  NOT NULL,
    Course_ID       VARCHAR(20)  NOT NULL,
    Enrollment_Date DATE         NOT NULL,
    Enrollment_Type NVARCHAR(20) NOT NULL,
    Academic_Status NVARCHAR(20) NOT NULL CONSTRAINT DF_ENROLLMENT_Status DEFAULT N'In_Progress',
    CONSTRAINT PK_ENROLLMENT PRIMARY KEY (Student_ID, Course_ID),
    CONSTRAINT FK_ENROLLMENT_STUDENT FOREIGN KEY (Student_ID)
        REFERENCES dbo.STUDENT(User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_ENROLLMENT_COURSE FOREIGN KEY (Course_ID)
        REFERENCES dbo.COURSE(Course_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_ENROLLMENT_Type CHECK (Enrollment_Type IN (N'Audit', N'Paid', N'Financial_Aid')),
    CONSTRAINT CK_ENROLLMENT_Status CHECK (Academic_Status IN (N'In_Progress', N'Completed', N'Dropped'))
);
GO

CREATE TABLE dbo.CERTIFICATE (
    Certificate_ID VARCHAR(20)  NOT NULL,
    Issue_Date     DATETIME2(0) NOT NULL,
    Verify_URL     VARCHAR(300) NOT NULL,
    Student_ID     VARCHAR(20)  NOT NULL,
    Course_ID      VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_CERTIFICATE PRIMARY KEY (Certificate_ID),
    CONSTRAINT FK_CERTIFICATE_STUDENT FOREIGN KEY (Student_ID)
        REFERENCES dbo.STUDENT(User_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_CERTIFICATE_COURSE FOREIGN KEY (Course_ID)
        REFERENCES dbo.COURSE(Course_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT UQ_CERTIFICATE_Student_Course UNIQUE (Student_ID, Course_ID),
    CONSTRAINT CK_CERTIFICATE_ID CHECK (LEN(LTRIM(RTRIM(Certificate_ID))) > 0 AND Certificate_ID NOT LIKE '% %'),
    CONSTRAINT CK_CERTIFICATE_Verify_URL CHECK (
        (Verify_URL LIKE 'http://%' OR Verify_URL LIKE 'https://%')
        AND Verify_URL NOT LIKE '% %' AND LEN(Verify_URL) > 8
    )
);
GO

-- tuan hoc va bai giang
CREATE TABLE dbo.SECTION (
    Course_ID     VARCHAR(20)   NOT NULL,
    Section_Order INT           NOT NULL,
    Section_Title NVARCHAR(200) NOT NULL,
    CONSTRAINT PK_SECTION PRIMARY KEY (Course_ID, Section_Order),
    CONSTRAINT FK_SECTION_COURSE FOREIGN KEY (Course_ID)
        REFERENCES dbo.COURSE(Course_ID) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_SECTION_Order CHECK (Section_Order > 0),
    CONSTRAINT CK_SECTION_Title CHECK (LEN(LTRIM(RTRIM(Section_Title))) > 0)
);
GO

CREATE TABLE dbo.LECTURE (
    Lecture_ID    VARCHAR(20)   NOT NULL,
    Title         NVARCHAR(200) NOT NULL,
    Duration      INT           NOT NULL,
    Lecture_Type  NVARCHAR(20)  NOT NULL,
    Course_ID     VARCHAR(20)   NOT NULL,
    Section_Order INT           NOT NULL,
    CONSTRAINT PK_LECTURE PRIMARY KEY (Lecture_ID),
    CONSTRAINT FK_LECTURE_SECTION FOREIGN KEY (Course_ID, Section_Order)
        REFERENCES dbo.SECTION(Course_ID, Section_Order) ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_LECTURE_ID CHECK (LEN(LTRIM(RTRIM(Lecture_ID))) > 0 AND Lecture_ID NOT LIKE '% %'),
    CONSTRAINT CK_LECTURE_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
    CONSTRAINT CK_LECTURE_Duration CHECK (Duration > 0),
    CONSTRAINT CK_LECTURE_Type CHECK (Lecture_Type IN (N'Video', N'Reading'))
);
GO
