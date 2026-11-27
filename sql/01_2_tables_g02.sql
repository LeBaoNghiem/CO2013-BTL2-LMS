
-- ============================================================
-- BTL2 - HE QUAN TRI CO SO DU LIEU - CO2013
-- CV-02: DDL NHOM 2 - 12 BANG
-- Thanh vien: Nguyen Thanh Nguyen
-- MSSV: 2412359
-- Ma thanh vien: Nguyên
-- File: sql/01_2_tables_g02.sql
--
-- Tham chieu: docs/SCHEMA_SPEC.md - Muc 2.2
-- Database: BTL2_LMS
-- SQL Server 2022
--
-- Dieu kien: 01_1_tables_g04.sql da duoc thuc thi.
-- ============================================================

USE BTL2_LMS;
GO

-- ============================================================
-- 14. LECTURE_MATERIAL
-- Thuoc tinh da tri cua LECTURE
-- Duong dan tai lieu hop le
-- ============================================================

CREATE TABLE dbo.LECTURE_MATERIAL (
    Lecture_ID VARCHAR(20) NOT NULL,
    Material_Link VARCHAR(300) NOT NULL,

    CONSTRAINT PK_LECTURE_MATERIAL
        PRIMARY KEY (Lecture_ID, Material_Link),

    CONSTRAINT FK_LECTURE_MATERIAL_LECTURE
        FOREIGN KEY (Lecture_ID)
        REFERENCES dbo.LECTURE(Lecture_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_LECTURE_MATERIAL_Link
        CHECK (
            (Material_Link LIKE 'http://%'
             OR Material_Link LIKE 'https://%')
            AND Material_Link NOT LIKE '% %'
            AND LEN(Material_Link) > 8
        )
);
GO

-- ============================================================
-- 15. VIEWS_LECTURE
-- Quan he M:N giua STUDENT va LECTURE
-- Tien do va ngay hoan thanh
-- Completion_Status duoc tinh qua V_VIEWS_LECTURE
-- ============================================================

CREATE TABLE dbo.VIEWS_LECTURE (
    Student_ID VARCHAR(20) NOT NULL,
    Lecture_ID VARCHAR(20) NOT NULL,
    Progress INT NOT NULL,
    Completion_Date DATE NULL,

    CONSTRAINT PK_VIEWS_LECTURE
        PRIMARY KEY (Student_ID, Lecture_ID),

    CONSTRAINT FK_VIEWS_LECTURE_STUDENT
        FOREIGN KEY (Student_ID)
        REFERENCES dbo.STUDENT(User_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_VIEWS_LECTURE_LECTURE
        FOREIGN KEY (Lecture_ID)
        REFERENCES dbo.LECTURE(Lecture_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_VIEWS_LECTURE_Progress
        CHECK (Progress BETWEEN 0 AND 100),

    CONSTRAINT CK_VIEWS_LECTURE_Completion
        CHECK (
            (Progress < 100 AND Completion_Date IS NULL)
            OR
            (Progress = 100 AND Completion_Date IS NOT NULL)
        )
);
GO

-- ============================================================
-- 16. ASSESSMENT
-- Thuc the manh, lop cha cua QUIZ va ASSIGNMENT
-- Diem, trong so va thoi han
-- ============================================================

CREATE TABLE dbo.ASSESSMENT (
    Assessment_ID VARCHAR(20) NOT NULL,
    Assessment_Type NVARCHAR(20) NOT NULL,
    Assessment_Name NVARCHAR(200) NOT NULL,
    Creation_Date DATETIME2(0) NOT NULL,
    Deadline DATETIME2(0) NOT NULL,
    Max_Score DECIMAL(6, 2) NOT NULL,
    Passing_Grade DECIMAL(6, 2) NOT NULL,
    Weight DECIMAL(5, 4) NOT NULL,
    Course_ID VARCHAR(20) NOT NULL,
    Section_Order INT NOT NULL,

    CONSTRAINT PK_ASSESSMENT
        PRIMARY KEY (Assessment_ID),

    CONSTRAINT FK_ASSESSMENT_SECTION
        FOREIGN KEY (Course_ID, Section_Order)
        REFERENCES dbo.SECTION(Course_ID, Section_Order)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_ASSESSMENT_ID
        CHECK (
            LEN(LTRIM(RTRIM(Assessment_ID))) > 0
            AND Assessment_ID NOT LIKE '% %'
        ),

    CONSTRAINT CK_ASSESSMENT_Type
        CHECK (
            Assessment_Type IN (N'Quiz', N'Assignment')
        ),

    CONSTRAINT CK_ASSESSMENT_Name
        CHECK (
            LEN(LTRIM(RTRIM(Assessment_Name))) > 0
        ),

    CONSTRAINT CK_ASSESSMENT_MaxScore
        CHECK (Max_Score > 0),

    CONSTRAINT CK_ASSESSMENT_PassingGrade
        CHECK (
            Passing_Grade >= 0
            AND Passing_Grade <= Max_Score
        ),

    CONSTRAINT CK_ASSESSMENT_Weight
        CHECK (Weight > 0 AND Weight <= 1),

    CONSTRAINT CK_ASSESSMENT_Deadline
        CHECK (Deadline > Creation_Date)
);
GO

-- ============================================================
-- 17. QUIZ
-- Lop con cua ASSESSMENT
-- Thoi luong va so lan thi
-- Close_Time duoc tinh qua V_QUIZ
-- ============================================================

CREATE TABLE dbo.QUIZ (
    Assessment_ID VARCHAR(20) NOT NULL,
    Open_Time DATETIME2(0) NOT NULL,
    Duration INT NOT NULL,
    Max_Attempts INT NOT NULL,

    CONSTRAINT PK_QUIZ
        PRIMARY KEY (Assessment_ID),

    CONSTRAINT FK_QUIZ_ASSESSMENT
        FOREIGN KEY (Assessment_ID)
        REFERENCES dbo.ASSESSMENT(Assessment_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_QUIZ_Duration
        CHECK (Duration > 0),

    CONSTRAINT CK_QUIZ_MaxAttempts
        CHECK (Max_Attempts >= 1)
);
GO

-- ============================================================
-- 18. ASSIGNMENT
-- Lop con cua ASSESSMENT
-- Chinh sach phat nop tre
-- Mo ta khong duoc rong
-- ============================================================

CREATE TABLE dbo.ASSIGNMENT (
    Assessment_ID VARCHAR(20) NOT NULL,
    [Description] NVARCHAR(MAX) NOT NULL,
    Late_Penalty_Percent DECIMAL(5, 2) NOT NULL,
    Allow_Late BIT NOT NULL,

    CONSTRAINT PK_ASSIGNMENT
        PRIMARY KEY (Assessment_ID),

    CONSTRAINT FK_ASSIGNMENT_ASSESSMENT
        FOREIGN KEY (Assessment_ID)
        REFERENCES dbo.ASSESSMENT(Assessment_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_ASSIGNMENT_Description
        CHECK (
            LEN(LTRIM(RTRIM([Description]))) > 0
        ),

    CONSTRAINT CK_ASSIGNMENT_LatePenalty
        CHECK (
            (Allow_Late = 0 AND Late_Penalty_Percent = 0)
            OR
            (
                Allow_Late = 1
                AND Late_Penalty_Percent > 0
                AND Late_Penalty_Percent <= 100
            )
        )
);
GO

-- ============================================================
-- 19. ATTEMPT
-- Thuc the yeu: Lan lam bai Quiz
-- Thu tu lan thi va thoi gian
-- Diem khong am
-- Score la cot dan xuat duoc luu vat ly
-- ============================================================

CREATE TABLE dbo.ATTEMPT (
    Assessment_ID VARCHAR(20) NOT NULL,
    Student_ID VARCHAR(20) NOT NULL,
    Attempt_Order INT NOT NULL,
    Start_Time DATETIME2(0) NOT NULL,
    Submit_Time DATETIME2(0) NULL,

    Score DECIMAL(6, 2) NOT NULL
        CONSTRAINT DF_ATTEMPT_Score DEFAULT 0,

    CONSTRAINT PK_ATTEMPT
        PRIMARY KEY (
            Assessment_ID,
            Student_ID,
            Attempt_Order
        ),

    CONSTRAINT FK_ATTEMPT_QUIZ
        FOREIGN KEY (Assessment_ID)
        REFERENCES dbo.QUIZ(Assessment_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_ATTEMPT_STUDENT
        FOREIGN KEY (Student_ID)
        REFERENCES dbo.STUDENT(User_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_ATTEMPT_Order
        CHECK (Attempt_Order >= 1),

    CONSTRAINT CK_ATTEMPT_Score
        CHECK (Score >= 0),

    CONSTRAINT CK_ATTEMPT_SubmitTime
        CHECK (
            Submit_Time IS NULL
            OR Submit_Time > Start_Time
        )
);
GO

-- ============================================================
-- 20. QUESTION
-- Thuc the yeu phu thuoc QUIZ
-- Thu tu va loai cau hoi
-- Diem cau hoi
-- Noi dung khong rong
-- ============================================================

CREATE TABLE dbo.QUESTION (
    Assessment_ID VARCHAR(20) NOT NULL,
    Question_Order INT NOT NULL,
    Content NVARCHAR(1000) NOT NULL,
    Points DECIMAL(6, 2) NOT NULL,
    Question_Type NVARCHAR(20) NOT NULL,

    CONSTRAINT PK_QUESTION
        PRIMARY KEY (Assessment_ID, Question_Order),

    CONSTRAINT FK_QUESTION_QUIZ
        FOREIGN KEY (Assessment_ID)
        REFERENCES dbo.QUIZ(Assessment_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_QUESTION_Order
        CHECK (Question_Order > 0),

    CONSTRAINT CK_QUESTION_Content
        CHECK (
            LEN(LTRIM(RTRIM(Content))) > 0
        ),

    CONSTRAINT CK_QUESTION_Points
        CHECK (Points > 0),

    CONSTRAINT CK_QUESTION_Type
        CHECK (
            Question_Type IN (
                N'Single_Choice',
                N'Multiple_Choice'
            )
        )
);
GO

-- ============================================================
-- 21. QUESTION_OPTION
-- Thuc the yeu phu thuoc QUESTION
-- Thu tu phuong an
-- Noi dung phuong an khong rong
-- ============================================================

CREATE TABLE dbo.QUESTION_OPTION (
    Assessment_ID VARCHAR(20) NOT NULL,
    Question_Order INT NOT NULL,
    Option_Order INT NOT NULL,
    Option_Content NVARCHAR(500) NOT NULL,
    Is_Correct BIT NOT NULL,

    CONSTRAINT PK_QUESTION_OPTION
        PRIMARY KEY (
            Assessment_ID,
            Question_Order,
            Option_Order
        ),

    CONSTRAINT FK_QUESTION_OPTION_QUESTION
        FOREIGN KEY (Assessment_ID, Question_Order)
        REFERENCES dbo.QUESTION(
            Assessment_ID,
            Question_Order
        )
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_QUESTION_OPTION_Order
        CHECK (Option_Order > 0),

    CONSTRAINT CK_QUESTION_OPTION_Content
        CHECK (
            LEN(LTRIM(RTRIM(Option_Content))) > 0
        )
);
GO

-- ============================================================
-- 22. ANSWER
-- Thuc the yeu phu thuoc ATTEMPT va QUESTION
-- Diem dat duoc khong am
-- Earned_Score la cot dan xuat duoc luu vat ly
-- ============================================================

CREATE TABLE dbo.ANSWER (
    Assessment_ID VARCHAR(20) NOT NULL,
    Student_ID VARCHAR(20) NOT NULL,
    Attempt_Order INT NOT NULL,
    Question_Order INT NOT NULL,

    Earned_Score DECIMAL(6, 2) NOT NULL
        CONSTRAINT DF_ANSWER_Earned_Score DEFAULT 0,

    CONSTRAINT PK_ANSWER
        PRIMARY KEY (
            Assessment_ID,
            Student_ID,
            Attempt_Order,
            Question_Order
        ),

    CONSTRAINT FK_ANSWER_ATTEMPT
        FOREIGN KEY (
            Assessment_ID,
            Student_ID,
            Attempt_Order
        )
        REFERENCES dbo.ATTEMPT(
            Assessment_ID,
            Student_ID,
            Attempt_Order
        )
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_ANSWER_QUESTION
        FOREIGN KEY (Assessment_ID, Question_Order)
        REFERENCES dbo.QUESTION(
            Assessment_ID,
            Question_Order
        )
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_ANSWER_EarnedScore
        CHECK (Earned_Score >= 0)
);
GO

-- ============================================================
-- 23. ANSWER_OPTION
-- Quan he M:N giua ANSWER va QUESTION_OPTION
-- Dung chung Assessment_ID va Question_Order
-- ============================================================

CREATE TABLE dbo.ANSWER_OPTION (
    Assessment_ID VARCHAR(20) NOT NULL,
    Student_ID VARCHAR(20) NOT NULL,
    Attempt_Order INT NOT NULL,
    Question_Order INT NOT NULL,
    Option_Order INT NOT NULL,

    CONSTRAINT PK_ANSWER_OPTION
        PRIMARY KEY (
            Assessment_ID,
            Student_ID,
            Attempt_Order,
            Question_Order,
            Option_Order
        ),

    CONSTRAINT FK_ANSWER_OPTION_ANSWER
        FOREIGN KEY (
            Assessment_ID,
            Student_ID,
            Attempt_Order,
            Question_Order
        )
        REFERENCES dbo.ANSWER(
            Assessment_ID,
            Student_ID,
            Attempt_Order,
            Question_Order
        )
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_ANSWER_OPTION_QUESTION_OPTION
        FOREIGN KEY (
            Assessment_ID,
            Question_Order,
            Option_Order
        )
        REFERENCES dbo.QUESTION_OPTION(
            Assessment_ID,
            Question_Order,
            Option_Order
        )
        ON DELETE NO ACTION
        ON UPDATE NO ACTION
);
GO

-- ============================================================
-- 24. SUBMISSION
-- Thuc the yeu: Lan nop bai Assignment
-- Duong dan bai nop
-- Thu tu nop va trang thai cham diem
-- ============================================================

CREATE TABLE dbo.SUBMISSION (
    Assessment_ID VARCHAR(20) NOT NULL,
    Student_ID VARCHAR(20) NOT NULL,
    Submission_Order INT NOT NULL,
    Submit_Time DATETIME2(0) NOT NULL,
    Content_Link VARCHAR(300) NOT NULL,
    Grade DECIMAL(6, 2) NULL,
    Feedback NVARCHAR(1000) NULL,
    Grading_Date DATETIME2(0) NULL,
    Lecturer_ID VARCHAR(20) NULL,

    CONSTRAINT PK_SUBMISSION
        PRIMARY KEY (
            Assessment_ID,
            Student_ID,
            Submission_Order
        ),

    CONSTRAINT FK_SUBMISSION_ASSIGNMENT
        FOREIGN KEY (Assessment_ID)
        REFERENCES dbo.ASSIGNMENT(Assessment_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_SUBMISSION_STUDENT
        FOREIGN KEY (Student_ID)
        REFERENCES dbo.STUDENT(User_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_SUBMISSION_LECTURER
        FOREIGN KEY (Lecturer_ID)
        REFERENCES dbo.LECTURER(User_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT CK_SUBMISSION_Order
        CHECK (Submission_Order > 0),

    CONSTRAINT CK_SUBMISSION_ContentLink
        CHECK (
            (Content_Link LIKE 'http://%'
             OR Content_Link LIKE 'https://%')
            AND Content_Link NOT LIKE '% %'
            AND LEN(Content_Link) > 8
        ),

    CONSTRAINT CK_SUBMISSION_Grading
        CHECK (
            (
                Grade IS NULL
                AND Grading_Date IS NULL
                AND Feedback IS NULL
                AND Lecturer_ID IS NULL
            )
            OR
            (
                Grade IS NOT NULL
                AND Grade >= 0
                AND Grading_Date IS NOT NULL
                AND Grading_Date >= Submit_Time
                AND Lecturer_ID IS NOT NULL
            )
        )
);
GO

-- ============================================================
-- 25. FINANCIAL_AID
-- Thuc the manh: Ho so ho tro tai chinh
-- Trang thai, ty le ho tro va nguoi xet duyet
-- Moi hoc vien chi co mot ho so tren moi khoa hoc
-- ============================================================

CREATE TABLE dbo.FINANCIAL_AID (
    Aid_ID VARCHAR(20) NOT NULL,
    Aid_Percent DECIMAL(5, 2) NULL,
    [Status] NVARCHAR(20) NOT NULL,
    Reason NVARCHAR(500) NOT NULL,
    Request_Date DATE NOT NULL,
    Decision_Date DATE NULL,
    Student_ID VARCHAR(20) NOT NULL,
    Course_ID VARCHAR(20) NOT NULL,
    Reviewer_ID VARCHAR(20) NULL,

    CONSTRAINT PK_FINANCIAL_AID
        PRIMARY KEY (Aid_ID),

    CONSTRAINT FK_FINANCIAL_AID_STUDENT
        FOREIGN KEY (Student_ID)
        REFERENCES dbo.STUDENT(User_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_FINANCIAL_AID_COURSE
        FOREIGN KEY (Course_ID)
        REFERENCES dbo.COURSE(Course_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT FK_FINANCIAL_AID_ADMIN
        FOREIGN KEY (Reviewer_ID)
        REFERENCES dbo.[ADMIN](User_ID)
        ON DELETE NO ACTION
        ON UPDATE NO ACTION,

    CONSTRAINT UQ_FINANCIAL_AID_Student_Course
        UNIQUE (Student_ID, Course_ID),

    CONSTRAINT CK_FINANCIAL_AID_ID
        CHECK (
            LEN(LTRIM(RTRIM(Aid_ID))) > 0
            AND Aid_ID NOT LIKE '% %'
        ),

    CONSTRAINT CK_FINANCIAL_AID_Status
        CHECK (
            [Status] IN (
                N'Pending',
                N'Approved',
                N'Rejected'
            )
        ),

    CONSTRAINT CK_FINANCIAL_AID_Reason
        CHECK (
            LEN(LTRIM(RTRIM(Reason))) > 0
        ),

    -- Kiem tra IS NOT NULL tuong minh de tranh
    -- CHECK tra ve UNKNOWN trong SQL Server.

    CONSTRAINT CK_FINANCIAL_AID_Decision
        CHECK (
            (
                [Status] = N'Pending'
                AND Reviewer_ID IS NULL
                AND Decision_Date IS NULL
                AND Aid_Percent IS NULL
            )
            OR
            (
                [Status] = N'Approved'
                AND Reviewer_ID IS NOT NULL
                AND Decision_Date IS NOT NULL
                AND Decision_Date >= Request_Date
                AND Aid_Percent IS NOT NULL
                AND Aid_Percent > 0
                AND Aid_Percent <= 100
            )
            OR
            (
                [Status] = N'Rejected'
                AND Reviewer_ID IS NOT NULL
                AND Decision_Date IS NOT NULL
                AND Decision_Date >= Request_Date
                AND Aid_Percent IS NOT NULL
                AND Aid_Percent = 0
            )
        )
);
GO

-- ============================================================
-- END OF CV-02 - Nguyên
-- 12 TABLES: LECTURE_MATERIAL -> FINANCIAL_AID
-- ============================================================
