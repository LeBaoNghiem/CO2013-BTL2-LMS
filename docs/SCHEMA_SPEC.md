# SCHEMA_SPEC.md — Đặc tả Kỹ thuật CSDL Vật lý BTL 2 (`BTL2_LMS`, SQL Server 2022)

> Tài liệu chuẩn hóa kiểu dữ liệu, ràng buộc khai báo (`CREATE TABLE`), View, Function, Trigger và Stored Procedure để toàn nhóm hiện thực thống nhất với `DB.pdf`, `BTL1_latex/` (`[21/11 BTL2]`) và `README.md`.

---

## 1. Quy ước Chung & Kiểu Dữ liệu Chuẩn

| Nhóm cột | Kiểu SQL Server | Quy ước bắt buộc |
|---|---|---|
| Mã định danh (`*_ID`) | `VARCHAR(20) NOT NULL` | `CHECK (LEN(LTRIM(RTRIM(col))) > 0 AND col NOT LIKE '% %')` |
| Thứ tự / Khóa riêng phần (`*_Order`) | `INT NOT NULL` | `Section_Order > 0`, `Question_Order > 0`, `Option_Order > 0`, `Submission_Order > 0`, `Attempt_Order >= 1` |
| Tên đăng nhập / Đường dẫn / Email | `VARCHAR(100..300)` | URL dùng `VARCHAR(300)`, Email dùng `VARCHAR(150)` |
| Văn bản tiếng Việt (`Full_Name`, `Course_Name`, `Description`, `Content`, `Feedback`, `Reason`...) | `NVARCHAR(100..1000)` / `NVARCHAR(MAX)` | Mọi literal tiếng Việt viết `N'...'`; cột bắt buộc khác rỗng dùng `LEN(LTRIM(RTRIM(col))) > 0` |
| Điểm số (`Max_Score`, `Passing_Grade`, `Points`, `Earned_Score`, `Score`, `Grade`) | `DECIMAL(6, 2)` | Thang điểm linh hoạt (ví dụ 10.00 hoặc 100.00); cột dẫn xuất lưu trữ đặt `NOT NULL DEFAULT 0` |
| Tỷ lệ trọng số / Ngưỡng đạt khóa (`Weight`, `Passing_Score`, `Final_Score`) | `DECIMAL(5, 4)` | Trong đoạn `[0, 1]` (`Weight` thuộc `(0, 1]`, cộng gộp dùng `CAST(Weight AS DECIMAL(10, 4))`, khi xuất bản yêu cầu trong `[0.9999, 1.0000]` để không bao giờ vượt `1.0000`) |
| Phần trăm phạt / Hỗ trợ (`Late_Penalty_Percent`, `Aid_Percent`) | `DECIMAL(5, 2)` | Khi tính điểm hiệu dụng luôn chia `100.0` |
| Cờ luận lý (`Allow_Late`, `Is_Correct`) | `BIT NOT NULL` | `0` = FALSE, `1` = TRUE |
| **Ngày thuần lịch (`DATE` — 6 cột)** | `DATE` | `ORGANIZATION.Coordinator_Start_Date`, `COURSE.Creation_Date`, `ENROLLMENT.Enrollment_Date`, `VIEWS_LECTURE.Completion_Date`, `FINANCIAL_AID.Request_Date`, `FINANCIAL_AID.Decision_Date` |
| **Mốc thời gian so sánh cùng ngày (`DATETIME2(0)` — 8 cột)** | `DATETIME2(0)` | `ASSESSMENT.Creation_Date`, `ASSESSMENT.Deadline`, `QUIZ.Open_Time`, `ATTEMPT.Start_Time`, `ATTEMPT.Submit_Time`, `SUBMISSION.Submit_Time`, `SUBMISSION.Grading_Date`, `CERTIFICATE.Issue_Date` |
| Tính khoảng thời gian trên `QUIZ` | `DATEADD(MINUTE, Duration, ...)` | Dùng `DATEADD(MINUTE, Duration, Open_Time) <= Deadline` và `Submit_Time <= DATEADD(MINUTE, Duration, Start_Time)` (không dùng `DATEDIFF` vì cắt phần giây) |
| Khóa ngoại (toàn bộ 25 bảng) | `ON DELETE NO ACTION ON UPDATE NO ACTION` | Tránh Msg 1785 Multiple Cascade Paths; chính sách xóa khóa học `'Draft'` tập trung tại `sp_Delete_Course` |

---

## 2. Đặc tả DDL 25 Bảng (`01_1_tables_g04.sql` & `01_2_tables_g02.sql`)

> **Nguyên tắc phân công:** Ai tạo bảng viết đầy đủ `PK`, `FK`, `UNIQUE`, `NOT NULL`, `CHECK` của chính bảng đó theo danh sách dưới đây. Nhâm tự kiểm 13 bảng qua `sql/test_g04.sql`; Nguyên tự kiểm 12 bảng qua `sql/test_g02.sql` (đối chiếu khớp §3.3).

### 2.1 Nhóm 1 — 13 bảng (`sql/01_1_tables_g04.sql` — Nhâm phụ trách)

Đặt theo đúng thứ tự phụ thuộc khóa ngoại:

1. **`dbo.[USER]`** *(chú ý dấu ngoặc vuông vì `USER` là từ khóa)*
   - `User_ID VARCHAR(20) PRIMARY KEY` (CHECK non-blank, no space)
   - `UserName VARCHAR(50) NOT NULL CONSTRAINT UQ_USER_UserName UNIQUE` (CHECK `LEN(LTRIM(RTRIM(UserName))) > 0 AND UserName NOT LIKE '% %'`)
   - `Password VARCHAR(255) NOT NULL` (`CHECK (LEN(LTRIM(RTRIM([Password]))) > 0)`)
   - `Email VARCHAR(150) NOT NULL CONSTRAINT UQ_USER_Email UNIQUE` (`CHECK (Email LIKE '%_@_%._%' AND Email NOT LIKE '% %' AND Email NOT LIKE '%@%@%')`)
   - `Role NVARCHAR(20) NOT NULL CHECK (Role IN (N'Student', N'Lecturer', N'Admin'))`
   - `Full_Name NVARCHAR(120) NOT NULL CHECK (LEN(LTRIM(RTRIM(Full_Name))) > 0)`
   - `Address NVARCHAR(250) NOT NULL CHECK (LEN(LTRIM(RTRIM(Address))) > 0)`

2. **`dbo.USER_PHONE`**
   - `User_ID VARCHAR(20) NOT NULL`, `PhoneNo VARCHAR(20) NOT NULL`
   - `PK (User_ID, PhoneNo)`, `FK (User_ID) -> dbo.[USER](User_ID) NO ACTION`
   - `CHECK (LEN(LTRIM(RTRIM(PhoneNo))) > 0 AND PhoneNo NOT LIKE '% %')`

3. **`dbo.STUDENT`** *(không lưu `Enrolled_Courses_Count`, `Completed_Courses_Count` — tính qua `V_STUDENT_STATS`)*
   - `User_ID VARCHAR(20) PRIMARY KEY`, `FK -> dbo.[USER](User_ID) NO ACTION`
   - `Education_Level NVARCHAR(100) NOT NULL CHECK (LEN(LTRIM(RTRIM(Education_Level))) > 0)`
   - `Learning_Goal NVARCHAR(250) NOT NULL CHECK (LEN(LTRIM(RTRIM(Learning_Goal))) > 0)`

4. **`dbo.LECTURER`**
   - `User_ID VARCHAR(20) PRIMARY KEY`, `FK -> dbo.[USER](User_ID) NO ACTION`
   - `Experience INT NOT NULL CHECK (Experience >= 0)`

5. **`dbo.LECTURER_DEGREE`**
   - `User_ID VARCHAR(20) NOT NULL`, `Degree NVARCHAR(150) NOT NULL`
   - `PK (User_ID, Degree)`, `FK (User_ID) -> dbo.LECTURER(User_ID) NO ACTION`
   - `CHECK (LEN(LTRIM(RTRIM(Degree))) > 0)`

6. **`dbo.[ADMIN]`**
   - `User_ID VARCHAR(20) PRIMARY KEY`, `FK -> dbo.[USER](User_ID) NO ACTION`
   - `Access_Level NVARCHAR(50) NOT NULL CHECK (LEN(LTRIM(RTRIM(Access_Level))) > 0)`
   - `Department_Scope NVARCHAR(100) NOT NULL CHECK (LEN(LTRIM(RTRIM(Department_Scope))) > 0)`

7. **`dbo.ORGANIZATION`**
   - `Organization_ID VARCHAR(20) PRIMARY KEY` (CHECK non-blank, no space)
   - `Organization_Name NVARCHAR(150) NOT NULL CHECK (LEN(LTRIM(RTRIM(Organization_Name))) > 0)`
   - `Contact_Info NVARCHAR(250) NOT NULL CHECK (LEN(LTRIM(RTRIM(Contact_Info))) > 0)`
   - `Coordinator_ID VARCHAR(20) NULL` (`FK -> dbo.LECTURER(User_ID) NO ACTION`)
   - `Coordinator_Start_Date DATE NULL`
   - `CHECK ((Coordinator_ID IS NULL AND Coordinator_Start_Date IS NULL) OR (Coordinator_ID IS NOT NULL AND Coordinator_Start_Date IS NOT NULL))`
   - Chỉ mục duy nhất có lọc:
     ```sql
     CREATE UNIQUE INDEX UQ_ORGANIZATION_Coordinator
         ON dbo.ORGANIZATION(Coordinator_ID)
         WHERE Coordinator_ID IS NOT NULL;
     ```

8. **`dbo.COURSE`**
   - `Course_ID VARCHAR(20) PRIMARY KEY` (CHECK non-blank, no space)
   - `Course_Name NVARCHAR(200) NOT NULL CHECK (LEN(LTRIM(RTRIM(Course_Name))) > 0)`
   - `Description NVARCHAR(MAX) NOT NULL CHECK (LEN(LTRIM(RTRIM([Description]))) > 0)`
   - `Publication_Status NVARCHAR(20) NOT NULL CONSTRAINT DF_COURSE_Status DEFAULT N'Draft' CHECK (Publication_Status IN (N'Draft', N'Published'))`
   - `Creation_Date DATE NOT NULL`
   - `Passing_Score DECIMAL(5, 4) NOT NULL CHECK (Passing_Score >= 0 AND Passing_Score <= 1)`
   - `Organization_ID VARCHAR(20) NOT NULL FK -> dbo.ORGANIZATION(Organization_ID) NO ACTION`
   - `Lecturer_ID VARCHAR(20) NOT NULL FK -> dbo.LECTURER(User_ID) NO ACTION`

9. **`dbo.PREREQUISITE`**
   - `Target_Course_ID VARCHAR(20) NOT NULL`, `Prerequisite_Course_ID VARCHAR(20) NOT NULL`
   - `PK (Target_Course_ID, Prerequisite_Course_ID)`
   - 2 FKs -> `dbo.COURSE(Course_ID) NO ACTION`
   - `CHECK (Target_Course_ID <> Prerequisite_Course_ID)`

10. **`dbo.ENROLLMENT`** *(không lưu `Final_Score` — tính động qua `ufn_Calc_Final_Score`)*
    - `Student_ID VARCHAR(20) NOT NULL`, `Course_ID VARCHAR(20) NOT NULL`
    - `PK (Student_ID, Course_ID)`
    - FKs -> `dbo.STUDENT(User_ID)`, `dbo.COURSE(Course_ID)` (`NO ACTION`)
    - `Enrollment_Date DATE NOT NULL`
    - `Enrollment_Type NVARCHAR(20) NOT NULL CHECK (Enrollment_Type IN (N'Audit', N'Paid', N'Financial_Aid'))`
    - `Academic_Status NVARCHAR(20) NOT NULL CONSTRAINT DF_ENROLLMENT_Status DEFAULT N'In_Progress' CHECK (Academic_Status IN (N'In_Progress', N'Completed', N'Dropped'))`

11. **`dbo.CERTIFICATE`**
    - `Certificate_ID VARCHAR(20) PRIMARY KEY` (CHECK non-blank, no space)
    - `Issue_Date DATETIME2(0) NOT NULL`
    - `Verify_URL VARCHAR(300) NOT NULL CHECK ((Verify_URL LIKE 'http://%' OR Verify_URL LIKE 'https://%') AND Verify_URL NOT LIKE '% %' AND LEN(Verify_URL) > 8)`
    - `Student_ID VARCHAR(20) NOT NULL FK -> dbo.STUDENT(User_ID) NO ACTION`
    - `Course_ID VARCHAR(20) NOT NULL FK -> dbo.COURSE(Course_ID) NO ACTION`
    - `CONSTRAINT UQ_CERTIFICATE_Student_Course UNIQUE (Student_ID, Course_ID)`

12. **`dbo.SECTION`**
    - `Course_ID VARCHAR(20) NOT NULL`, `Section_Order INT NOT NULL CHECK (Section_Order > 0)`
    - `Section_Title NVARCHAR(200) NOT NULL CHECK (LEN(LTRIM(RTRIM(Section_Title))) > 0)`
    - `PK (Course_ID, Section_Order)`, `FK (Course_ID) -> dbo.COURSE(Course_ID) NO ACTION`

13. **`dbo.LECTURE`**
    - `Lecture_ID VARCHAR(20) PRIMARY KEY` (CHECK non-blank, no space)
    - `Title NVARCHAR(200) NOT NULL CHECK (LEN(LTRIM(RTRIM(Title))) > 0)`
    - `Duration INT NOT NULL CHECK (Duration > 0)`
    - `Lecture_Type NVARCHAR(20) NOT NULL CHECK (Lecture_Type IN (N'Video', N'Reading'))`
    - `Course_ID VARCHAR(20) NOT NULL`, `Section_Order INT NOT NULL`
    - `FK (Course_ID, Section_Order) -> dbo.SECTION(Course_ID, Section_Order) NO ACTION`

---

### 2.2 Nhóm 2 — 12 bảng (`sql/01_2_tables_g02.sql` — Nguyên phụ trách)

14. **`dbo.LECTURE_MATERIAL`**
    - `Lecture_ID VARCHAR(20) NOT NULL`, `Material_Link VARCHAR(300) NOT NULL`
    - `PK (Lecture_ID, Material_Link)`, `FK (Lecture_ID) -> dbo.LECTURE(Lecture_ID) NO ACTION`
    - `CHECK ((Material_Link LIKE 'http://%' OR Material_Link LIKE 'https://%') AND Material_Link NOT LIKE '% %' AND LEN(Material_Link) > 8)`

15. **`dbo.VIEWS_LECTURE`**
    - `Student_ID VARCHAR(20) NOT NULL`, `Lecture_ID VARCHAR(20) NOT NULL`
    - `Progress INT NOT NULL CHECK (Progress BETWEEN 0 AND 100)`
    - `Completion_Date DATE NULL`
    - `PK (Student_ID, Lecture_ID)`, FKs -> `dbo.STUDENT(User_ID)`, `dbo.LECTURE(Lecture_ID)` (`NO ACTION`)
    - `CHECK ((Progress < 100 AND Completion_Date IS NULL) OR (Progress = 100 AND Completion_Date IS NOT NULL))`

16. **`dbo.ASSESSMENT`**
    - `Assessment_ID VARCHAR(20) PRIMARY KEY` (CHECK non-blank, no space)
    - `Assessment_Type NVARCHAR(20) NOT NULL CHECK (Assessment_Type IN (N'Quiz', N'Assignment'))`
    - `Assessment_Name NVARCHAR(200) NOT NULL CHECK (LEN(LTRIM(RTRIM(Assessment_Name))) > 0)`
    - `Creation_Date DATETIME2(0) NOT NULL`, `Deadline DATETIME2(0) NOT NULL`
    - `Max_Score DECIMAL(6, 2) NOT NULL CHECK (Max_Score > 0)`
    - `Passing_Grade DECIMAL(6, 2) NOT NULL`
    - `Weight DECIMAL(5, 4) NOT NULL CHECK (Weight > 0 AND Weight <= 1)`
    - `Course_ID VARCHAR(20) NOT NULL`, `Section_Order INT NOT NULL`
    - `FK (Course_ID, Section_Order) -> dbo.SECTION(Course_ID, Section_Order) NO ACTION`
    - `CHECK (Deadline > Creation_Date)` và `CHECK (Passing_Grade >= 0 AND Passing_Grade <= Max_Score)`

17. **`dbo.QUIZ`**
    - `Assessment_ID VARCHAR(20) PRIMARY KEY`, `FK -> dbo.ASSESSMENT(Assessment_ID) NO ACTION`
    - `Open_Time DATETIME2(0) NOT NULL`
    - `Duration INT NOT NULL CHECK (Duration > 0)` (đơn vị phút)
    - `Max_Attempts INT NOT NULL CHECK (Max_Attempts >= 1)`

18. **`dbo.ASSIGNMENT`**
    - `Assessment_ID VARCHAR(20) PRIMARY KEY`, `FK -> dbo.ASSESSMENT(Assessment_ID) NO ACTION`
    - `Description NVARCHAR(MAX) NOT NULL CHECK (LEN(LTRIM(RTRIM([Description]))) > 0)`
    - `Late_Penalty_Percent DECIMAL(5, 2) NOT NULL`
    - `Allow_Late BIT NOT NULL`
    - `CHECK ((Allow_Late = 0 AND Late_Penalty_Percent = 0) OR (Allow_Late = 1 AND Late_Penalty_Percent > 0 AND Late_Penalty_Percent <= 100))`

19. **`dbo.ATTEMPT`** *(chứa 1 trong 2 cột dẫn xuất vật lý: `Score`)*
    - `Assessment_ID VARCHAR(20) NOT NULL`, `Student_ID VARCHAR(20) NOT NULL`, `Attempt_Order INT NOT NULL CHECK (Attempt_Order >= 1)`
    - `Start_Time DATETIME2(0) NOT NULL`, `Submit_Time DATETIME2(0) NULL`
    - `Score DECIMAL(6, 2) NOT NULL CONSTRAINT DF_ATTEMPT_Score DEFAULT 0 CHECK (Score >= 0)`
    - `PK (Assessment_ID, Student_ID, Attempt_Order)`
    - FKs -> `dbo.QUIZ(Assessment_ID)`, `dbo.STUDENT(User_ID)` (`NO ACTION`)
    - `CHECK (Submit_Time IS NULL OR Submit_Time > Start_Time)`

20. **`dbo.QUESTION`**
    - `Assessment_ID VARCHAR(20) NOT NULL`, `Question_Order INT NOT NULL CHECK (Question_Order > 0)`
    - `Content NVARCHAR(1000) NOT NULL CHECK (LEN(LTRIM(RTRIM(Content))) > 0)`
    - `Points DECIMAL(6, 2) NOT NULL CHECK (Points > 0)`
    - `Question_Type NVARCHAR(20) NOT NULL CHECK (Question_Type IN (N'Single_Choice', N'Multiple_Choice'))`
    - `PK (Assessment_ID, Question_Order)`, `FK (Assessment_ID) -> dbo.QUIZ(Assessment_ID) NO ACTION`

21. **`dbo.QUESTION_OPTION`**
    - `Assessment_ID VARCHAR(20) NOT NULL`, `Question_Order INT NOT NULL`, `Option_Order INT NOT NULL CHECK (Option_Order > 0)`
    - `Option_Content NVARCHAR(500) NOT NULL CHECK (LEN(LTRIM(RTRIM(Option_Content))) > 0)`
    - `Is_Correct BIT NOT NULL`
    - `PK (Assessment_ID, Question_Order, Option_Order)`, `FK (Assessment_ID, Question_Order) -> dbo.QUESTION(Assessment_ID, Question_Order) NO ACTION`

22. **`dbo.ANSWER`** *(chứa 1 trong 2 cột dẫn xuất vật lý: `Earned_Score`; dùng chung cột `Assessment_ID`)*
    - `Assessment_ID VARCHAR(20) NOT NULL`, `Student_ID VARCHAR(20) NOT NULL`, `Attempt_Order INT NOT NULL`, `Question_Order INT NOT NULL`
    - `Earned_Score DECIMAL(6, 2) NOT NULL CONSTRAINT DF_ANSWER_Earned_Score DEFAULT 0 CHECK (Earned_Score >= 0)`
    - `PK (Assessment_ID, Student_ID, Attempt_Order, Question_Order)`
    - `FK (Assessment_ID, Student_ID, Attempt_Order) -> dbo.ATTEMPT(Assessment_ID, Student_ID, Attempt_Order) NO ACTION`
    - `FK (Assessment_ID, Question_Order) -> dbo.QUESTION(Assessment_ID, Question_Order) NO ACTION`

23. **`dbo.ANSWER_OPTION`** *(dùng chung `(Assessment_ID, Question_Order)`)*
    - `Assessment_ID VARCHAR(20) NOT NULL`, `Student_ID VARCHAR(20) NOT NULL`, `Attempt_Order INT NOT NULL`, `Question_Order INT NOT NULL`, `Option_Order INT NOT NULL`
    - `PK (Assessment_ID, Student_ID, Attempt_Order, Question_Order, Option_Order)`
    - `FK (Assessment_ID, Student_ID, Attempt_Order, Question_Order) -> dbo.ANSWER(...) NO ACTION`
    - `FK (Assessment_ID, Question_Order, Option_Order) -> dbo.QUESTION_OPTION(...) NO ACTION`

24. **`dbo.SUBMISSION`**
    - `Assessment_ID VARCHAR(20) NOT NULL`, `Student_ID VARCHAR(20) NOT NULL`, `Submission_Order INT NOT NULL CHECK (Submission_Order > 0)`
    - `Submit_Time DATETIME2(0) NOT NULL`
    - `Content_Link VARCHAR(300) NOT NULL CHECK ((Content_Link LIKE 'http://%' OR Content_Link LIKE 'https://%') AND Content_Link NOT LIKE '% %' AND LEN(Content_Link) > 8)`
    - `Grade DECIMAL(6, 2) NULL`, `Feedback NVARCHAR(1000) NULL`, `Grading_Date DATETIME2(0) NULL`, `Lecturer_ID VARCHAR(20) NULL`
    - `PK (Assessment_ID, Student_ID, Submission_Order)`
    - FKs -> `dbo.ASSIGNMENT(Assessment_ID)`, `dbo.STUDENT(User_ID)`, `dbo.LECTURER(User_ID)` (`NO ACTION`)
    - `CHECK ((Grade IS NULL AND Grading_Date IS NULL AND Feedback IS NULL AND Lecturer_ID IS NULL) OR (Grade IS NOT NULL AND Grade >= 0 AND Grading_Date IS NOT NULL AND Grading_Date >= Submit_Time AND Lecturer_ID IS NOT NULL))`

25. **`dbo.FINANCIAL_AID`**
    - `Aid_ID VARCHAR(20) PRIMARY KEY` (CHECK non-blank, no space)
    - `Aid_Percent DECIMAL(5, 2) NULL`
    - `Status NVARCHAR(20) NOT NULL CHECK (Status IN (N'Pending', N'Approved', N'Rejected'))`
    - `Reason NVARCHAR(500) NOT NULL CHECK (LEN(LTRIM(RTRIM(Reason))) > 0)`
    - `Request_Date DATE NOT NULL`, `Decision_Date DATE NULL`
    - `Student_ID VARCHAR(20) NOT NULL FK -> dbo.STUDENT(User_ID) NO ACTION`
    - `Course_ID VARCHAR(20) NOT NULL FK -> dbo.COURSE(Course_ID) NO ACTION`
    - `Reviewer_ID VARCHAR(20) NULL FK -> dbo.[ADMIN](User_ID) NO ACTION`
    - `CONSTRAINT UQ_FINANCIAL_AID_Student_Course UNIQUE (Student_ID, Course_ID)`
    - CHECK 3 nhánh:
      ```sql
      CHECK (
          (Status = N'Pending'  AND Reviewer_ID IS NULL     AND Decision_Date IS NULL             AND Aid_Percent IS NULL)
       OR (Status = N'Approved' AND Reviewer_ID IS NOT NULL AND Decision_Date >= Request_Date     AND Aid_Percent > 0 AND Aid_Percent <= 100)
       OR (Status = N'Rejected' AND Reviewer_ID IS NOT NULL AND Decision_Date >= Request_Date     AND Aid_Percent = 0)
      )
      ```

---

## 3. Hợp đồng Views (`03_views.sql`) & Functions (`02_1_*`, `02_functions.sql`)

### 3.1 Functions

| Tên hàm | Phụ trách | Signature & Giá trị canh (Sentinel) | Quy tắc cài đặt |
|---|---|---|---|
| `dbo.ufn_Course_Publish_Violations` | `02_1_*` | `(@Course_ID VARCHAR(50)) RETURNS TABLE` (`Rule_Code`, `Object_Ref`, `Violation_Message`) | Đã hiện thực. Trả tập rỗng nếu khóa đạt đủ 11 điều kiện xuất bản (gồm tổng `Weight` trong `[0.9999, 1.0000]`, 8A rời nhau/toàn phần và điều phối viên Coordinator) |
| `dbo.ufn_Org_Coordinator_Violations` | `04_1_*` | `(@Organization_ID VARCHAR(20)) RETURNS TABLE` (`Organization_ID`, `Violation_Message`) | Ràng buộc điều phối viên trên trạng thái hiện tại của 1 tổ chức, trả 0 hoặc 1 dòng: có `Coordinator_ID` thì người đó phải dạy ≥1 khóa của tổ chức và `Coordinator_Start_Date >= MIN(Creation_Date)` các khóa đó; không có `Coordinator_ID` thì tổ chức không được có khóa `'Published'`. Dùng chung cho `trg_COURSE_Update`, `trg_COURSE_Delete`, `trg_ORGANIZATION_Upsert` (mã lỗi `55006`) |
| `dbo.ufn_Effective_Grade` | `02_functions.sql` | `(@Assessment_ID VARCHAR(20), @Grade DECIMAL(6,2), @Submit_Time DATETIME2(0)) RETURNS DECIMAL(6,2)` | Trả `-1.00` nếu tham số NULL/không tồn tại `ASSIGNMENT` hoặc `@Grade < 0`. Nếu `@Submit_Time <= Deadline` trả `@Grade`, ngược lại trả `CAST(@Grade * (1.0 - Late_Penalty_Percent / 100.0) AS DECIMAL(6, 2))` |
| `dbo.ufn_Calc_Final_Score` *(Mục 2.4a)* | `02_functions.sql` | `(@Student_ID VARCHAR(20), @Course_ID VARCHAR(20)) RETURNS DECIMAL(5,4)` | Tham số NULL hoặc không có `ENROLLMENT` trả `-1.0000`. Dùng `CURSOR` duyệt từng `ASSESSMENT` của `@Course_ID`, `IF`/`WHILE @@FETCH_STATUS = 0`, cộng `Weight * (ScoreResult / Max_Score)` (chưa có kết quả hợp lệ lấy `0`). Quiz: `MAX(Score)` trong các `ATTEMPT` có `Submit_Time IS NOT NULL`; Assignment: `ufn_Effective_Grade` của bản ghi `SUBMISSION` có `Grade IS NOT NULL` và `Submission_Order` lớn nhất |
| `dbo.ufn_Check_Certificate_Eligible` *(Mục 2.4b)* | `02_functions.sql` | `(@Student_ID VARCHAR(20), @Course_ID VARCHAR(20)) RETURNS NVARCHAR(200)` | Trả `N'INVALID: ...'` nếu tham số NULL hoặc chưa có `ENROLLMENT`. Kiểm theo thứ tự: (1) `Academic_Status <> N'Dropped'`, (2) dùng `CURSOR` + `IF` + `LOOP` đếm `LECTURE` chưa đạt `Progress = 100` và `ASSESSMENT` có `ScoreResult < Passing_Grade`, (3) gọi `ufn_Calc_Final_Score >= Passing_Score` (tránh lặp lại cursor của 2.4a; nếu trượt 1–3 trả lý do cụ thể khác rỗng), (4) kiểm cuối `Enrollment_Type = N'Audit'` -> trả `N'AUDIT_ONLY: Đủ điều kiện học thuật nhưng Audit không được cấp chứng chỉ'` (để trigger `ENROLLMENT -> Completed` vẫn chấp nhận trong khi trigger `CERTIFICATE` chỉ chấp nhận `N'ELIGIBLE'`). Đạt cả 4 trả `N'ELIGIBLE'` |

> **Công thức thống nhất `CourseCompletionTime(@Student_ID, @Course_ID)`:** dùng `SELECT MAX(dt) FROM (... UNION ALL ...)` trên 3 nguồn cùng kiểu `DATETIME2(0)` (**tuyệt đối KHÔNG dùng `GREATEST()`** vì trong SQL Server 2022 nếu 1 nguồn rỗng như `CRS005` không có `ASSIGNMENT`, `GREATEST()` trả về `NULL` làm lọt kiểm tra!): (1) `CAST(vl.Completion_Date AS DATETIME2(0))` của mọi học liệu trong khóa (`Progress = 100` — lưu ý độ mịn theo ngày `00:00:00` do giữ kiểu `DATE` từ BTL 1), (2) `att.Submit_Time` của các `ATTEMPT` hợp lệ đã nộp (`Submit_Time IS NOT NULL`) thuộc khóa, và (3) `sub.Grading_Date` của các lần nộp `SUBMISSION` mới nhất đã chấm thuộc khóa. Trigger hoàn thành/chứng chỉ phải gọi lại `dbo.ufn_Check_Certificate_Eligible` để tránh trùng lặp logic với 2.4b.

### 3.2 Views (`sql/03_views.sql` — Nhâm phụ trách toàn bộ 5 Views)

| View | Phụ trách | Cột đầu ra & Công thức chuẩn |
|---|---|---|
| `dbo.V_QUIZ` | Nhâm | Toàn bộ cột của `ASSESSMENT` + `QUIZ` (`Open_Time`, `Duration`, `Max_Attempts`) + `a.Deadline AS Close_Time` |
| `dbo.V_VIEWS_LECTURE` | Nhâm | Toàn bộ cột của `VIEWS_LECTURE` + `CASE WHEN Progress = 100 THEN N'Completed' ELSE N'In_Progress' END AS Completion_Status` |
| `dbo.V_STUDENT_STATS` | Nhâm | `s.User_ID AS Student_ID`, `COUNT(e.Course_ID) AS Enrolled_Courses_Count`, `COUNT(CASE WHEN e.Academic_Status = N'Completed' THEN 1 END) AS Completed_Courses_Count` (dùng `LEFT JOIN dbo.ENROLLMENT` để học viên 0 ghi danh trả `0, 0`) |
| `dbo.V_ANSWER_EXPECTED` | Nhâm | `ans.Assessment_ID, ans.Student_ID, ans.Attempt_Order, ans.Question_Order`, `Expected_Earned_Score` (`q.Points` khi 0 đáp án đúng bị thiếu, 0 đáp án sai bị chọn thừa và có ≥1 đáp án đúng được chọn; ngược lại `0.00`). **Bắt buộc `LEFT JOIN` `ANSWER_OPTION`** từ `ANSWER` để câu chưa chọn phương án nào (hoặc vừa xóa hết lựa chọn) vẫn trả 1 dòng với `Expected_Earned_Score = 0.00` |
| `dbo.V_ATTEMPT_EXPECTED` | Nhâm | `att.Assessment_ID, att.Student_ID, att.Attempt_Order`, `CAST(COALESCE(SUM(ans.Earned_Score), 0.00) AS DECIMAL(6, 2)) AS Expected_Score` (`LEFT JOIN dbo.ANSWER`) |

---

## 4. Hợp đồng Triggers (`04_1_triggers_g05.sql` .. `04_5_triggers_g03.sql`)

> **Quy tắc bắt buộc với mọi trigger (phân vùng rạch ròi 1 bảng = 1 chủ sở hữu file trigger):**
> 1. **Cơ chế báo lỗi duy nhất (`THROW`, CẤM `ROLLBACK TRANSACTION` trong trigger):** Mọi trigger khi phát hiện vi phạm **chỉ gọi `THROW 5xxxx, @Msg, 1;`** (không gọi `ROLLBACK TRANSACTION` hay `RAISERROR` kèm `ROLLBACK`). Trong SQL Server, `THROW` bên trong trigger tự động đánh dấu hủy giao dịch hiện tại và ném mã `>= 50000` sạch về khối `CATCH` của caller mà không phát sinh `Msg 3609` (cắt ngang batch `TRY...CATCH`) hay `Msg 3903` (mất giao dịch trong SP).
> 2. Xử lý **set-based** trên `inserted`/`deleted` (không dùng biến vô hướng đọc 1 dòng); mọi trigger đều phải chặn đúng ngay cả khi 1 câu `INSERT`/`UPDATE`/`DELETE` chứa hỗn hợp dòng hợp lệ và dòng vi phạm.
> 3. Đặt guard đầu thân `IF NOT (UPDATE(col1) OR ... ) RETURN;` ở các trigger kiểm tra cột cụ thể để tránh kích hoạt nhầm khi cập nhật cột khác (ví dụ khi 2.2.2 cập nhật `Score`).
> 4. **Khóa thang điểm (Rubric Lock) & Quy trình chỉnh sửa khóa `'Published'`:**
>    - Khi khóa học `'Published'` đã có ≥1 dòng `ENROLLMENT`, cấm `INSERT`/`DELETE` trên `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION` thuộc khóa đó và cấm `UPDATE` các cột chấm điểm/hạn (`Weight`, `Max_Score`, `Passing_Grade`, `Deadline`, `Open_Time`, `Duration`, `Max_Attempts`, `Allow_Late`, `Late_Penalty_Percent`, `Points`, `Question_Type`, `Is_Correct`, `Course_ID`, `Assessment_Type`, `Creation_Date`). Vẫn cho phép thêm `SECTION`/`LECTURE` hoặc sửa tiêu đề/mô tả.
>    - Muốn thêm bài đánh giá mới hoặc cân lại `Weight`/`Points` trên khóa `'Published'` chưa có `ENROLLMENT`/`FINANCIAL_AID` (như `CRS005`), quy trình hợp lệ là **hạ `'Published' → 'Draft'` → chỉnh sửa nhiều bước → xuất bản lại** (khóa đã có `ENROLLMENT` hoặc `FINANCIAL_AID` thì khóa vĩnh viễn để bảo toàn lịch sử học thuật & cam kết hỗ trợ tài chính).
>    - Trên khóa **`'Draft'`**, trigger `AFTER DELETE` của `04_4` (`ASSESSMENT`/`QUIZ`/`ASSIGNMENT`/`QUESTION`/`QUESTION_OPTION`) **bỏ qua** kiểm tra toàn phần 8A/câu hỏi/phương án/TVF để không cản trở chuỗi xóa từ lá lên gốc của `sp_Delete_Course`.
> 5. **Phân vùng sở hữu bảng giữa 5 file:** `04_1` (`COURSE`, `ORGANIZATION`), `04_2` (`ATTEMPT`, `ANSWER`, `ANSWER_OPTION`), `04_3` (`ENROLLMENT`, `FINANCIAL_AID`, `PREREQUISITE`, `VIEWS_LECTURE`, `SECTION`, `LECTURE`), `04_4` (`[USER]`, `STUDENT`, `LECTURER`, `[ADMIN]`, `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION`), `04_5` (`CERTIFICATE`, `SUBMISSION`).

| File | Bảng — Sự kiện | Quy tắc & Ghi chú cài đặt |
|---|---|---|
| **`04_1_triggers_g05.sql`** | `COURSE (AFTER INSERT)` | Nếu tồn tại dòng có `Publication_Status <> N'Draft'` thì `THROW` (`>= 50000`) |
| *(2 bảng)* | `COURSE (AFTER UPDATE)` | Cấm đổi PK `Course_ID`. Cấm hạ `Published -> Draft` nếu đã có `ENROLLMENT` hoặc `FINANCIAL_AID`. Khi `Publication_Status = N'Published'` (vừa chuyển sang Published hoặc sửa `Organization_ID`): gọi `CROSS APPLY dbo.ufn_Course_Publish_Violations(Course_ID)`. Nếu sửa `Lecturer_ID` của khóa đã có `SUBMISSION` đã chấm (`Lecturer_ID IS NOT NULL`, nộp/chấm bài tự luận chiều ngược) thì chặn. **điều phối viên áp dụng cho mọi tổ chức có `Coordinator_ID IS NOT NULL` (kể cả tổ chức chỉ có khóa `Draft`):** nếu sửa `Organization_ID`, `Lecturer_ID` hoặc `Creation_Date` làm điều phối viên của tổ chức cũ không còn dạy ≥1 khóa nào của tổ chức đó **hoặc** làm `Coordinator_Start_Date < MIN(Creation_Date)` các khóa điều phối viên dạy trong tổ chức đó thì chặn |
| | `COURSE (AFTER DELETE)` | **Điều phối viên trên mọi tổ chức có `Coordinator_ID IS NOT NULL` (cả `Draft` lẫn `Published`):** chặn nếu xóa làm điều phối viên không còn dạy ≥1 khóa của tổ chức đó **hoặc** đẩy `MIN(Creation_Date)` các khóa còn lại của điều phối viên trong tổ chức lên lớn hơn `Coordinator_Start_Date` |
| | `ORGANIZATION (AFTER INSERT, UPDATE)` | Nếu `Coordinator_ID IS NOT NULL` phải dạy ≥1 khóa của chính `Organization_ID` và `Coordinator_Start_Date >= MIN(COURSE.Creation_Date)` tính trên các khóa mà chính `Coordinator_ID` dạy trong `Organization_ID`; nếu `Coordinator_ID` chuyển `NULL` phải không còn khóa `Published` thuộc tổ chức |
| **`04_2_triggers_g04.sql`** | `ANSWER_OPTION (AFTER INSERT, UPDATE, DELETE)` | **Mục 2.2.2 tầng 1 và khóa câu trả lời:** thu khóa từ `inserted UNION deleted`; chặn mọi DML nếu `ATTEMPT.Submit_Time IS NOT NULL`; chặn `Single_Choice` >1 lựa chọn; cập nhật `ANSWER.Earned_Score = v.Expected_Earned_Score` từ `V_ANSWER_EXPECTED` cho mọi `ANSWER` bị tác động |
| *(3 bảng)* | `ANSWER (AFTER INSERT, UPDATE, DELETE)` | **Khóa câu trả lời, bảo vệ giá trị và Mục 2.2.2 tầng 2:** thu khóa từ `inserted UNION deleted`; chặn mọi `INSERT`/`DELETE` hoặc `UPDATE` có sửa cột khóa (`UPDATE(Assessment_ID) OR UPDATE(Student_ID) OR UPDATE(Attempt_Order) OR UPDATE(Question_Order)`) nếu `ATTEMPT.Submit_Time IS NOT NULL`; đối chiếu `inserted.Earned_Score <> v.Expected_Earned_Score` với `V_ANSWER_EXPECTED` để `THROW` nếu ai ghi đè sai công thức; cập nhật `ATTEMPT.Score = v2.Expected_Score` từ `V_ATTEMPT_EXPECTED` |
| | `ATTEMPT (AFTER INSERT, UPDATE, DELETE)` | **Bảo vệ giá trị `Score`, lượt làm quiz và câu trả lời:** (1) cấm `INSERT` trực tiếp với `Submit_Time IS NOT NULL` (phải khởi tạo `NULL` → trả lời → nộp); (2) cấm mọi `UPDATE`/`DELETE` trên dòng đã nộp (`deleted.Submit_Time IS NOT NULL`, chặn gỡ nộp bài `Submit_Time -> NULL` hoặc sửa `Start_Time`/`Score`); (3) nếu `UPDATE(Score)` (hoặc `INSERT` với `Score <> 0`), đối chiếu `inserted.Score <> v.Expected_Score` theo `V_ATTEMPT_EXPECTED` và `THROW`; (4) kiểm lượt làm quiz khi `INSERT`/sửa `Start_Time`/`Submit_Time`/`Attempt_Order`/`Assessment_ID`/`Student_ID`: khóa PK, bắt `ENROLLMENT.Academic_Status = N'In_Progress'`, `Start_Time >= CAST(Enrollment_Date AS DATETIME2(0))`, `Open_Time <= Start_Time < Deadline`, `Attempt_Order <= Max_Attempts`; (5) khi `Submit_Time` chuyển `NULL -> non-NULL`: kiểm `Submit_Time <= Deadline`, `Submit_Time <= DATEADD(MINUTE, Duration, Start_Time)` và câu trả lời (mọi `ANSWER` thuộc lượt thi phải có ≥1 dòng `ANSWER_OPTION`) |
| **`04_3_triggers_g02.sql`** | `ENROLLMENT (AFTER INSERT, UPDATE, DELETE)` | **Mục 2.2.1 + tiên quyết, hoàn thành/chứng chỉ, hỗ trợ tài chính, xuất bản trên `ENROLLMENT`:** (1) khóa `Student_ID`/`Course_ID`, bắt `INSERT` chỉ mang `Academic_Status = N'In_Progress'`, chỉ cho chuyển trạng thái một chiều `In_Progress -> Completed | Dropped`; (2) khi `INSERT`: khóa phải `'Published'`, đủ `PREREQUISITE` đều `'Completed'`; (3) **hỗ trợ tài chính kiểm trên cả `INSERT` và `UPDATE(Enrollment_Type, Enrollment_Date)`:** nếu `Enrollment_Type = N'Financial_Aid'` phải có `FINANCIAL_AID` `'Approved'` với `Enrollment_Date >= Decision_Date`; nếu sửa `Enrollment_Date` không được đẩy sau mốc hoạt động (`VIEWS_LECTURE.Completion_Date`, `ATTEMPT.Start_Time`, `SUBMISSION.Submit_Time`) đã phát sinh; (4) khi chuyển `Academic_Status -> N'Completed'`: gọi `dbo.ufn_Check_Certificate_Eligible` — chấp nhận `N'ELIGIBLE'` và `N'AUDIT_ONLY:...'`, các giá trị khác `THROW`; (5) cấm `UPDATE` nếu đã có `CERTIFICATE` (hoàn thành/chứng chỉ chiều ngược); cấm `DELETE` nếu đã có `CERTIFICATE`, `VIEWS_LECTURE`, `ATTEMPT`, `SUBMISSION` hoặc đang thỏa mãn `PREREQUISITE` cho `ENROLLMENT` khác |
| *(6 bảng)* | `FINANCIAL_AID (AFTER UPDATE, DELETE)` | Hỗ trợ tài chính chiều ngược: chặn hủy `'Approved'`, lùi `Decision_Date > Enrollment_Date`, hoặc xóa hồ sơ nếu đang được bản ghi `ENROLLMENT` diện `'Financial_Aid'` tham chiếu |
| | `PREREQUISITE (AFTER INSERT, UPDATE)` | Dùng CTE đệ quy phát hiện chu trình có hướng; chặn thêm/sửa nếu `Target_Course_ID` đã có `ENROLLMENT` |
| | `VIEWS_LECTURE (AFTER INSERT, UPDATE)` | Kiểm `ENROLLMENT` tồn tại và `Academic_Status <> N'Dropped'`, nếu `Completion_Date IS NOT NULL` phải `>= Enrollment_Date` |
| | `SECTION (AFTER UPDATE, DELETE)` & `LECTURE (AFTER INSERT, UPDATE, DELETE)` | Cấm sửa PK `SECTION`; cấm đổi `LECTURE.Course_ID`; gọi `ufn_Course_Publish_Violations` trên khóa `'Published'` khi xóa `SECTION`/`LECTURE` hoặc chuyển `LECTURE` giữa hai tuần |
| **`04_4_triggers_g01.sql`** | `[USER] / STUDENT / LECTURER / [ADMIN]` & `ASSESSMENT / QUIZ / ASSIGNMENT` (`AFTER INSERT, UPDATE`) | **8A:** bảng con kiểm `Role` / `Assessment_Type` ở cha; bảng cha cấm đổi `Role` / `Assessment_Type` khi đã có dòng con |
| *(9 bảng)* | `ASSESSMENT / ASSIGNMENT` (`AFTER INSERT, UPDATE, DELETE`) | Thời gian QUIZ (`Creation_Date < Open_Time` & `Deadline` cho `Quiz`), tổng trọng số (`SUM(Weight) <= 1.0000` ở khóa `Draft`, trong `[0.9999, 1.0000]` khi `'Published'`), tổng điểm câu hỏi (`SUM(Points) <= Max_Score` ở `Draft`, `= Max_Score` khi `'Published'`), gọi `ufn_Course_Publish_Violations` khi thao tác trên khóa `'Published'`, **khóa thang điểm** khi khóa `'Published'` đã có `ENROLLMENT`, và bỏ qua kiểm tra TVF/8A khi `DELETE` trên khóa `'Draft'` |
| | `QUIZ (AFTER INSERT, UPDATE, DELETE)` | Kiểm 8A (`Assessment_Type = N'Quiz'`); **thời gian QUIZ** (`Open_Time > Creation_Date` & `DATEADD(MINUTE, Duration, Open_Time) <= Deadline`); **lượt làm quiz** (chặn giảm `Max_Attempts < MAX(ATTEMPT.Attempt_Order)` đã phát sinh); **khóa thang điểm** (`Open_Time`, `Duration`, `Max_Attempts`) và chặn `INSERT`/`DELETE` khi khóa `'Published'` đã có `ENROLLMENT`; chỉ gọi `ufn_Course_Publish_Violations` nếu khóa `'Published'` |
| | `QUESTION / QUESTION_OPTION` (`AFTER INSERT, UPDATE, DELETE`) | Câu hỏi/phương án: bất biến `Question_Order`/`Option_Order`, chặn `Multiple_Choice -> Single_Choice` khi >1 đáp án đúng, chặn `Single_Choice` có >1 `Is_Correct = 1`, **tổng điểm câu hỏi** (`SUM(Points) <= Max_Score` ở `Draft` / `= Max_Score` ở `'Published'`), khóa thang điểm sau `ENROLLMENT`, và chỉ gọi `ufn_Course_Publish_Violations` nếu khóa `'Published'` (bỏ qua trên `DELETE` khóa `'Draft'`) |
| **`04_5_triggers_g03.sql`** | `CERTIFICATE (AFTER INSERT, UPDATE)` | Cấm sửa PK/`Student_ID`/`Course_ID` khi `UPDATE`; phải có `ENROLLMENT` với `Academic_Status = N'Completed'`, `dbo.ufn_Check_Certificate_Eligible(...) = N'ELIGIBLE'` (tức `Enrollment_Type <> N'Audit'`), và `Issue_Date >= CourseCompletionTime(Student_ID, Course_ID)` |
| *(2 bảng)* | `SUBMISSION (AFTER INSERT, UPDATE)` | Khóa PK `SUBMISSION`, kiểm `ENROLLMENT.Academic_Status = N'In_Progress'`, `Submit_Time >= CAST(Enrollment_Date AS DATETIME2(0))` và `Submit_Time > ASSESSMENT.Creation_Date`, nếu `Submit_Time > Deadline` phải `Allow_Late = 1`, nếu đã chấm phải `Lecturer_ID = COURSE.Lecturer_ID` và `Grade <= Max_Score`, không cho sửa nội dung (`Content_Link`/`Submit_Time`) sau khi đã chấm (chiều khóa đổi `COURSE.Lecturer_ID` nằm ở `04_1_triggers_g05.sql`) |

---

## 5. Hợp đồng Stored Procedures (`05_1_procedures_g05.sql` & `05_2_procedures_g01.sql`)

### 5.1 Mục 2.1 — `sql/05_1_procedures_g05.sql`

> **Quy ước an toàn giao dịch lồng nhau cho `sp_Update_Course` & `sp_Delete_Course`:** Không viết `ROLLBACK;` trần (gây `Msg 3903` hoặc phá giao dịch ngoài của test). Luôn dùng savepoint chuẩn:
> ```sql
> DECLARE @OwnTran BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
> IF @OwnTran = 1 BEGIN TRAN; ELSE SAVE TRAN sp_save;
> -- trong CATCH:
> IF @OwnTran = 1 AND @@TRANCOUNT > 0 ROLLBACK TRAN;
> ELSE IF @OwnTran = 0 AND XACT_STATE() = 1 ROLLBACK TRAN sp_save;
> THROW;
> ```
> Khuyến nghị khai báo tham số nhận rộng (`@Passing_Score DECIMAL(10, 4)`, `@Course_ID/@Organization_ID/@Lecturer_ID VARCHAR(100)` ở cả Insert, Update, Delete: tham số hẹp bằng cột thì mã dài bị cắt ngầm và có thể trúng nhầm khóa học khác), `TRIM()` chuỗi trước khi đo độ dài/chèn (tránh `LEN()` bỏ dấu cách cuối gây `Msg 2628`), và dùng `NVARCHAR(2000)` cho biến `@Msg` tổng hợp nhiều dòng từ TVF. Thông báo nào chèn chuỗi (mã, tên, trạng thái) phải `REPLACE(..., N'%', N'%%')` vì `THROW` coi `%` là ký tự định dạng: thông báo chứa `%` bị trả về rỗng.

- `dbo.sp_Insert_Course(@Course_ID, @Course_Name, @Description, @Passing_Score, @Organization_ID, @Lecturer_ID, @Creation_Date = NULL)`: validate từng trường với thông báo tiếng Việt rõ lỗi (mã rỗng/có ký tự ngoài chữ cái không dấu, chữ số, `_`, `-` (chặn cả dấu cách, tab, `%` và chữ có dấu vốn bị cột `VARCHAR` đổi thành `?`)/quá 20 ký tự/trùng, tên rỗng/quá 200 ký tự, mô tả rỗng, `Passing_Score` ngoài `[0,1]`, `Organization_ID` hoặc `Lecturer_ID` không tồn tại/không phải giảng viên), ép `Publication_Status = N'Draft'`, `Creation_Date = COALESCE(@Creation_Date, CAST(GETDATE() AS DATE))`.
- Hai thủ tục phụ dùng chung *(thủ tục, không phải hàm, vì hàm không được `THROW`)*:
  - `dbo.sp_Validate_Course_Fields(@Course_Name, @Description, @Passing_Score, @Organization_ID, @Lecturer_ID)`: kiểm tra trường chung của Insert/Update (tên rỗng/quá 200 ký tự, mô tả rỗng, `Passing_Score` ngoài `[0,1]`, tổ chức không tồn tại, giảng viên không tồn tại/không phải giảng viên).
  - `dbo.sp_Lock_Course(@Course_ID, @Status OUTPUT)`: dùng chung cho Update/Delete, đọc `Publication_Status` kèm `WITH (UPDLOCK, HOLDLOCK)` (phải gọi bên trong giao dịch của thủ tục gọi), `THROW` nếu khóa học không tồn tại.
  - Mã lỗi đánh theo luật bị vi phạm (cùng lỗi = cùng mã): `51xxx` mã khóa học khi thêm, `52xxx` sửa, `53xxx` xóa, `54xxx` kiểm tra dùng chung, `55xxx` trigger `04_1` (`55001` khóa mới phải Draft, `55002` đổi khóa chính, `55003` chưa đủ điều kiện xuất bản, `55004` hạ Draft khi đã có học viên, `55005` đổi giảng viên sau khi chấm, `55006` điều phối viên).
- `dbo.sp_Update_Course(@Course_ID, @Course_Name, @Description, @Publication_Status, @Passing_Score, @Organization_ID, @Lecturer_ID)`: validate khóa tồn tại (`sp_Lock_Course` trong `SET XACT_ABORT ON` + mô hình `@OwnTran`/`SAVE TRAN`), trạng thái chỉ nhận `Draft`/`Published` (`52001`, collation không phân biệt hoa thường nên thủ tục lưu lại đúng dạng chuẩn) và các trường chung, rồi `UPDATE`. **Không gọi TVF trong thủ tục:** điều kiện xuất bản (`55003`), điều phối viên do `trg_COURSE_Update` kiểm tra ngay trong câu `UPDATE` của thủ tục và trả về thông báo tổng hợp nguyên vẹn qua `THROW;`. Gọi TVF trước `UPDATE` sẽ xét nhầm tổ chức cũ khi người dùng vừa đổi tổ chức vừa xuất bản, gọi sau `UPDATE` thì không bao giờ chạy tới vì trigger đã chặn trước. Báo trước cho người dùng do giao diện 3.1 đảm nhận (Checklist Xuất bản gọi TVF).
- `dbo.sp_Delete_Course(@Course_ID)`:
  - Chính sách xóa: **chỉ xóa khóa `'Draft'`** (vì `'Published'` không thể hạ về `'Draft'` khi đã có `ENROLLMENT` hoặc `FINANCIAL_AID`, bảo vệ lịch sử học viên & chứng chỉ); **chặn xóa nếu khóa đang là `Prerequisite_Course_ID` của khóa khác** (liệt kê tên các khóa đích đang phụ thuộc); **chặn nếu xóa làm bất kỳ tổ chức nào có `Coordinator_ID IS NOT NULL` (kể cả chỉ có khóa `'Draft'`) bị mất khóa duy nhất của điều phối viên hoặc vi phạm `Coordinator_Start_Date >= MIN(Creation_Date)`**.
  - Giao dịch: `SET XACT_ABORT ON` + mô hình `@OwnTran`/`SAVE TRAN`, đọc khóa bằng `WITH (UPDLOCK, HOLDLOCK)`, xóa từ lá lên gốc theo thứ tự: `QUESTION_OPTION` → `QUESTION` → `QUIZ`/`ASSIGNMENT` → `ASSESSMENT` → `LECTURE_MATERIAL` → `LECTURE` → `SECTION` → `PREREQUISITE (Target_Course_ID = @Course_ID)` → `COURSE`, `COMMIT` khi `@OwnTran = 1`.

### 5.2 Mục 2.3 — `sql/05_2_procedures_g01.sql`

> **Quy ước đề bài Mục 2.3:** Tham số truyền vào **chỉ phục vụ `WHERE` và/hoặc `HAVING`**, không truyền `@SortBy`. Sắp xếp động nhiều cột trên bảng giao diện 3.2 xử lý phía client. Giữ hạt (grain) khác nhau giữa 2.3a và 2.3b để tránh trừ điểm gần giống nhau.

- **2.3a `dbo.sp_Search_Courses(@Keyword NVARCHAR(100) = NULL, @Organization_ID VARCHAR(20) = NULL, @Publication_Status NVARCHAR(20) = NULL, @Lecturer_ID VARCHAR(20) = NULL)`:**
  - Hạt: 1 dòng = 1 `COURSE`. Kết nối ≥3 bảng (`COURSE`, `ORGANIZATION`, `LECTURER`, `[USER]`, kèm `LEFT JOIN` đếm ghi danh đã gom theo `Course_ID` trong CTE/subquery).
  - `WHERE` lọc theo `@Keyword` (`Course_ID` / `Course_Name`), `@Organization_ID`, `@Publication_Status`, `@Lecturer_ID`; `ORDER BY c.Creation_Date DESC, c.Course_ID ASC`.
  - **Cột đầu ra cố định (11 cột, đúng thứ tự cho App 3.2 & `test_g01.sql`):** `Course_ID`, `Course_Name`, `Description`, `Publication_Status`, `Creation_Date`, `Passing_Score`, `Organization_ID`, `Organization_Name`, `Lecturer_ID`, `Lecturer_Name`, `Enrolled_Count` (`INT`, `0` nếu chưa có ghi danh).
- **2.3b `dbo.sp_Stats_Courses_By_Org(@Organization_Keyword NVARCHAR(150) = NULL, @From_Date DATE = NULL, @To_Date DATE = NULL, @Min_Enrollments INT = 0, @Min_Pass_Rate DECIMAL(5,2) = NULL)`:**
  - Hạt: 1 dòng = 1 `ORGANIZATION` (`GROUP BY o.Organization_ID, o.Organization_Name, coord.Full_Name`).
  - **Chỉ giữ 1 nhánh `1:N` (`ORGANIZATION -> COURSE -> ENROLLMENT -> CERTIFICATE`)**: `CERTIFICATE` ghép `0..1` theo `(Student_ID, Course_ID)`. Không join trực tiếp `ASSESSMENT`/`SECTION`/`LECTURE` vào cùng `GROUP BY` (tránh nhân bản dòng).
  - **Đủ cả `WHERE` + `LEFT JOIN ON` + `GROUP BY` + `HAVING` + `ORDER BY` (khớp tuyệt đối đề bài 2.3b):**
    - Mệnh đề **`WHERE`** lọc theo `@Organization_Keyword` (`@Organization_Keyword IS NULL OR o.Organization_Name LIKE N'%' + @Organization_Keyword + N'%' OR o.Organization_ID LIKE '%' + @Organization_Keyword + '%'`).
    - Bộ lọc ngày `@From_Date`/`@To_Date` đặt trong mệnh đề `ON` của `LEFT JOIN dbo.ENROLLMENT` để vẫn giữ tổ chức/khóa học có 0 ghi danh (`ORG004`/`CRS005`, `ORG005`/`CRS007`).
    - Công thức cố định: `Total_Courses = COUNT(DISTINCT c.Course_ID)` (tính cả khóa `Draft` và `Published` của tổ chức), `Total_Enrollments = COUNT(e.Student_ID)`, `Completed_Enrollments = COUNT(CASE WHEN e.Academic_Status = N'Completed' THEN 1 END)`, `Total_Certificates = COUNT(cert.Certificate_ID)`, `Pass_Rate_Percent = CASE WHEN COUNT(e.Student_ID) = 0 THEN CAST(0.00 AS DECIMAL(5,2)) ELSE CAST(100.0 * COUNT(CASE WHEN e.Academic_Status = N'Completed' THEN 1 END) / COUNT(e.Student_ID) AS DECIMAL(5,2)) END`.
    - Mệnh đề **`HAVING`** lọc `COUNT(e.Student_ID) >= COALESCE(@Min_Enrollments, 0)` và `(@Min_Pass_Rate IS NULL OR Pass_Rate_Percent >= @Min_Pass_Rate)`; `ORDER BY Total_Enrollments DESC, o.Organization_ID ASC`.
  - **Cột đầu ra cố định (8 cột, đúng thứ tự cho App 3.3 & `test_g01.sql`):** `Organization_ID`, `Organization_Name`, `Coordinator_Name`, `Total_Courses`, `Total_Enrollments`, `Completed_Enrollments`, `Total_Certificates`, `Pass_Rate_Percent` (`DECIMAL(5, 2)`).

---

## 6. Hợp đồng REST API & Phân vùng Module `app/routes/` (Tránh Xung đột Merge Phần 3)

| File Router | Chủ sở hữu | Endpoint & Phương thức | Đối tượng SQL gọi xuống | Ghi chú lỗi & dữ liệu trả về |
|---|---|---|---|---|
| `app/db.js`, `app/server.js` | **Nghiêm** | `GET /api/health` + error middleware chung | `SELECT DB_NAME(), @@VERSION` | `THROW >= 50000` & `547/2601/2627` → `HTTP 400 { error, code }`; lỗi JSON → `HTTP 400`; lỗi SQL/server bất thường → `HTTP 500` ẩn chi tiết nội bộ |
| `app/routes/courses_search.js` | **Duy** *(Mục 3.2)* | `GET /api/courses?keyword=&orgId=&status=&lecturerId=` | `EXEC dbo.sp_Search_Courses` | Trả mảng JSON 11 cột; sắp xếp tăng/giảm xử lý phía client |
| `app/routes/courses_crud.js` | **Nghiêm** *(Mục 3.1)* | `GET /api/lookups` | `ORGANIZATION`, `LECTURER JOIN [USER]`, `COURSE` | Trả `{ organizations, lecturers, courses }` đổ dropdown Tổ chức, Giảng viên và ô chọn khóa học cần sửa |
| | | `GET /api/courses/:id` | `COURSE JOIN ORGANIZATION JOIN [USER]` | 1 khóa học cho form sửa (`Creation_Date` dạng `yyyy-mm-dd`); `HTTP 404` nếu không có |
| | | `GET /api/courses/:id/publish-violations` | `SELECT * FROM dbo.ufn_Course_Publish_Violations(@id)` | Trả mảng `{ Rule_Code, Object_Ref, Violation_Message }` cho Checklist Xuất bản |
| | | `POST /api/courses` | `EXEC dbo.sp_Insert_Course` | Trả `HTTP 201` khi thành công, `HTTP 400` kèm lỗi từng trường |
| | | `PUT /api/courses/:id` | `EXEC dbo.sp_Update_Course` | Cho phép cập nhật thông tin & chuyển `Draft ↔ Published` |
| | | `DELETE /api/courses/:id` | `EXEC dbo.sp_Delete_Course` | Modal xác nhận xóa; chỉ xóa được `Draft` không vi phạm tiên quyết/điều phối viên |
| `app/routes/analytics.js` | **Bảo** *(Mục 3.3)* | `GET /api/stats/organizations?orgKeyword=&fromDate=&toDate=&minEnrollments=&minPassRate=` | `EXEC dbo.sp_Stats_Courses_By_Org` | Trả mảng JSON 8 cột; giao diện ghi chú `Total_Courses` gồm cả khóa Nháp |
| | | `GET /api/students/:studentId/courses/:courseId/summary` | `ufn_Calc_Final_Score`, `ufn_Check_Certificate_Eligible`, `V_STUDENT_STATS`, `ENROLLMENT`, `CERTIFICATE` | Hiển thị `Final_Score`, badge `2.4b` và khóa nút *Cấp chứng chỉ* khi chưa `Completed` |
| | | `POST /api/enrollments/complete` | `UPDATE dbo.ENROLLMENT SET Academic_Status = N'Completed'` | Kích hoạt trigger `04_3` gọi 2.4b |
| | | `POST /api/certificates` | `INSERT INTO dbo.CERTIFICATE (...)` | Kích hoạt trigger `04_5` |

### 6.1 Phân vùng file giao diện `app/public/` (mỗi trang 1 chủ sở hữu)

| File | Chủ sở hữu | Nội dung |
|---|---|---|
| `index.html`, `css/app.css`, `js/common.js` | **Nghiêm** | Trang chủ + kiểm tra kết nối; CSS chung; `js/common.js` cung cấp thanh điều hướng (`<header id="nav"></header>`), `api(path, { method, body })` (ném `Error` có `.code` = mã `THROW` và `.status`), `showBanner(message, 'ok' \| 'err', code)` / `hideBanner()` (khung `<div id="banner" class="banner" hidden>`, tự tách các lỗi nối bằng `" \| "` thành danh sách) |
| `course-form.html`, `js/course-form.js` | **Nghiêm** *(Mục 3.1)* | Form thêm/sửa/xóa + Checklist Xuất bản. Mở sẵn một khóa để sửa/xóa: `/course-form.html?id=<Course_ID>` (trang 3.2 dùng liên kết này cho nút Sửa/Xóa/Xuất bản) |
| `course-list.html`, `js/course-list.js` | **Duy** *(Mục 3.2)* | Danh sách gọi `GET /api/courses` |
| `analytics.html`, `js/analytics.js` | **Bảo** *(Mục 3.3)* | Thống kê 2.3b, hồ sơ điểm 2.4a/2.4b |

Mỗi trang nạp `<link rel="stylesheet" href="/css/app.css">`, `<script src="/js/common.js"></script>` rồi mới đến script riêng của trang. Thanh điều hướng đã có sẵn liên kết tới cả 4 trang.
