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
| Tỷ lệ trọng số / Ngưỡng đạt khóa (`Weight`, `Passing_Score`, `Final_Score`) | `DECIMAL(5, 4)` | Trong đoạn `[0, 1]` (`Weight` thuộc `(0, 1]`, cộng gộp dùng `CAST(Weight AS DECIMAL(10, 4))` với dung sai `0.0001`) |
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
    - 3-branch CHECK:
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
| `dbo.ufn_Course_Publish_Violations` | `02_1_*` | `(@Course_ID VARCHAR(20)) RETURNS TABLE` (`Rule_Code`, `Object_Ref`, `Violation_Message`) | Đã hiện thực. Trả tập rỗng nếu khóa đạt đủ 11 điều kiện xuất bản |
| `dbo.ufn_Effective_Grade` | `02_functions.sql` | `(@Assessment_ID VARCHAR(20), @Grade DECIMAL(6,2), @Submit_Time DATETIME2(0)) RETURNS DECIMAL(6,2)` | Trả `-1.00` nếu tham số NULL/không tồn tại `ASSIGNMENT` hoặc `@Grade < 0`. Nếu `@Submit_Time <= Deadline` trả `@Grade`, ngược lại trả `CAST(@Grade * (1.0 - Late_Penalty_Percent / 100.0) AS DECIMAL(6, 2))` |
| `dbo.ufn_Calc_Final_Score` *(Mục 2.4a)* | `02_functions.sql` | `(@Student_ID VARCHAR(20), @Course_ID VARCHAR(20)) RETURNS DECIMAL(5,4)` | Tham số NULL hoặc không có `ENROLLMENT` trả `-1.0000`. Dùng `CURSOR` duyệt từng `ASSESSMENT` của `@Course_ID`, `IF`/`WHILE @@FETCH_STATUS = 0`, cộng `Weight * (ScoreResult / Max_Score)` (chưa có kết quả hợp lệ lấy `0`). Quiz: `MAX(Score)` trong các `ATTEMPT` có `Submit_Time IS NOT NULL`; Assignment: `ufn_Effective_Grade` của bản ghi `SUBMISSION` có `Grade IS NOT NULL` và `Submission_Order` lớn nhất |
| `dbo.ufn_Check_Certificate_Eligible` *(Mục 2.4b)* | `02_functions.sql` | `(@Student_ID VARCHAR(20), @Course_ID VARCHAR(20)) RETURNS NVARCHAR(200)` | Trả `N'INVALID: ...'` nếu tham số NULL hoặc chưa có `ENROLLMENT`. Kiểm theo thứ tự: (1) `Academic_Status <> N'Dropped'`, (2) dùng `CURSOR` + `IF` + `LOOP` đếm `LECTURE` chưa đạt `Progress = 100` và `ASSESSMENT` có `ScoreResult < Passing_Grade`, (3) `ufn_Calc_Final_Score >= Passing_Score` (nếu trượt 1–3 trả lý do cụ thể), (4) kiểm cuối `Enrollment_Type = N'Audit'` -> trả `N'AUDIT_ONLY: Đủ điều kiện học thuật nhưng Audit không được cấp chứng chỉ'` (để trigger `ENROLLMENT -> Completed` vẫn chấp nhận trong khi trigger `CERTIFICATE` chỉ chấp nhận `N'ELIGIBLE'`). Đạt cả 4 trả `N'ELIGIBLE'` |

> **Công thức thống nhất `CourseCompletionTime(@Student_ID, @Course_ID)`:** là giá trị `MAX` trên 3 nguồn cùng kiểu `DATETIME2(0)`: (1) `CAST(vl.Completion_Date AS DATETIME2(0))` của mọi học liệu trong khóa (`Progress = 100`), (2) `att.Submit_Time` của các `ATTEMPT` hợp lệ đã nộp (`Submit_Time IS NOT NULL`) thuộc khóa, và (3) `sub.Grading_Date` của các lần nộp `SUBMISSION` mới nhất đã chấm thuộc khóa. Trigger phải gọi lại `dbo.ufn_Check_Certificate_Eligible` để tránh trùng lặp logic với 2.4b.

### 3.2 Views (`sql/03_views.sql` — Nhâm phụ trách toàn bộ 5 Views)

| View | Phụ trách | Cột đầu ra & Công thức chuẩn |
|---|---|---|
| `dbo.V_QUIZ` | Nhâm | Toàn bộ cột của `ASSESSMENT` + `QUIZ` (`Open_Time`, `Duration`, `Max_Attempts`) + `a.Deadline AS Close_Time` |
| `dbo.V_VIEWS_LECTURE` | Nhâm | Toàn bộ cột của `VIEWS_LECTURE` + `CASE WHEN Progress = 100 THEN N'Completed' ELSE N'In_Progress' END AS Completion_Status` |
| `dbo.V_STUDENT_STATS` | Nhâm | `s.User_ID AS Student_ID`, `COUNT(e.Course_ID) AS Enrolled_Courses_Count`, `COUNT(CASE WHEN e.Academic_Status = N'Completed' THEN 1 END) AS Completed_Courses_Count` (dùng `LEFT JOIN dbo.ENROLLMENT` để học viên 0 ghi danh trả `0, 0`) |
| `dbo.V_ANSWER_EXPECTED` | Nhâm | `ans.Assessment_ID, ans.Student_ID, ans.Attempt_Order, ans.Question_Order`, `Expected_Earned_Score` (`q.Points` khi 0 đáp án đúng bị thiếu, 0 đáp án sai bị chọn thừa và có ≥1 đáp án đúng được chọn; ngược lại `0.00`) |
| `dbo.V_ATTEMPT_EXPECTED` | Nhâm | `att.Assessment_ID, att.Student_ID, att.Attempt_Order`, `CAST(COALESCE(SUM(ans.Earned_Score), 0.00) AS DECIMAL(6, 2)) AS Expected_Score` (`LEFT JOIN dbo.ANSWER`) |

---

## 4. Hợp đồng Triggers (`04_1_triggers_g05.sql` .. `04_5_triggers_g03.sql`)

> **Quy tắc bắt buộc với mọi trigger (phân vùng rạch ròi 1 bảng = 1 chủ sở hữu file trigger):**
> 1. Xử lý set-based trên `inserted`/`deleted` (không dùng biến vô hướng đọc 1 dòng).
> 2. Đặt guard đầu thân `IF NOT (UPDATE(col1) OR ... ) RETURN;` ở các trigger kiểm tra cột cụ thể để tránh kích hoạt nhầm khi cập nhật cột khác (ví dụ khi 2.2.2 cập nhật `Score`).
> 3. **Khóa thang điểm (Rubric Lock):** Khi khóa học `'Published'` đã có ≥1 dòng `ENROLLMENT`, cấm `INSERT`/`DELETE` trên `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION` thuộc khóa đó và cấm `UPDATE` các cột chấm điểm/hạn (`Weight`, `Max_Score`, `Passing_Grade`, `Deadline`, `Open_Time`, `Duration`, `Max_Attempts`, `Allow_Late`, `Late_Penalty_Percent`, `Points`, `Question_Type`, `Is_Correct`). Vẫn cho phép thêm `SECTION`/`LECTURE` hoặc sửa tiêu đề/mô tả.
> 4. **Phân vùng sở hữu bảng giữa 5 file:** `04_1` (`COURSE`, `ORGANIZATION`), `04_2` (`ATTEMPT`, `ANSWER`, `ANSWER_OPTION`), `04_3` (`ENROLLMENT`, `FINANCIAL_AID`, `PREREQUISITE`, `VIEWS_LECTURE`, `SECTION`, `LECTURE`), `04_4` (`[USER]`, `STUDENT`, `LECTURER`, `[ADMIN]`, `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION`), `04_5` (`CERTIFICATE`, `SUBMISSION`).

| File | Bảng — Sự kiện | Quy tắc & Ghi chú cài đặt |
|---|---|---|
| **`04_1_triggers_g05.sql`** | `COURSE (AFTER INSERT)` | Bắt buộc khởi tạo `Publication_Status = N'Draft'`, chặn đổi PK `Course_ID` ở trigger `UPDATE` |
| *(2 bảng)* | `COURSE (AFTER UPDATE)` | Cấm hạ `Published -> Draft` nếu đã có `ENROLLMENT` hoặc `FINANCIAL_AID`. Khi `Publication_Status = N'Published'` (vừa chuyển sang Published hoặc sửa `Organization_ID`): gọi `CROSS APPLY dbo.ufn_Course_Publish_Violations(Course_ID)`. Nếu sửa `Lecturer_ID` của khóa đã có `SUBMISSION` đã chấm (`Lecturer_ID IS NOT NULL`, chiều ngược) thì chặn; nếu sửa `Organization_ID` hoặc `Lecturer_ID` làm tổ chức có khóa `Published` mất giảng viên điều phối dạy khóa thuộc tổ chức thì chặn |
| | `COURSE (AFTER DELETE)` | Chặn nếu xóa làm tổ chức có khóa `Published` bị mất điều phối viên của khóa duy nhất |
| | `ORGANIZATION (AFTER INSERT, UPDATE)` | Nếu `Coordinator_ID IS NOT NULL` phải dạy ≥1 khóa của chính `Organization_ID` và `Coordinator_Start_Date >= MIN(COURSE.Creation_Date)`; nếu `Coordinator_ID` chuyển `NULL` phải không còn khóa `Published` thuộc tổ chức |
| **`04_2_triggers_g04.sql`** | `ANSWER_OPTION (AFTER INSERT, UPDATE, DELETE)` | **Mục 2.2.2 tầng 1 + ** chặn mọi DML nếu `ATTEMPT.Submit_Time IS NOT NULL`; chặn `Single_Choice` >1 lựa chọn; cập nhật `ANSWER.Earned_Score = v.Expected_Earned_Score` từ `V_ANSWER_EXPECTED` cho mọi `ANSWER` bị tác động |
| *(3 bảng)* | `ANSWER (AFTER INSERT, UPDATE, DELETE)` | ** + Bảo vệ giá trị + Mục 2.2.2 tầng 2:** chặn nếu `ATTEMPT.Submit_Time IS NOT NULL` trên thao tác không thuần `UPDATE(Earned_Score)` hoặc bất kỳ `INSERT`/`DELETE`; đối chiếu `inserted.Earned_Score <> v.Expected_Earned_Score` với `V_ANSWER_EXPECTED` để `THROW` nếu ai ghi đè sai công thức; cập nhật `ATTEMPT.Score = v2.Expected_Score` từ `V_ATTEMPT_EXPECTED` |
| | `ATTEMPT (AFTER INSERT, UPDATE)` | **Bảo vệ giá trị `Score` + ** nếu `UPDATE(Score)` (hoặc `INSERT` với `Score <> 0`), đối chiếu `inserted.Score <> v.Expected_Score` theo `V_ATTEMPT_EXPECTED` và `THROW`. Kiểm khi `INSERT`/sửa `Start_Time`/`Submit_Time`/`Attempt_Order`/`Quiz`/`Student`: khóa `PK`, bắt `ENROLLMENT.Academic_Status = N'In_Progress'`, `Start_Time >= CAST(Enrollment_Date AS DATETIME2(0))`, `Open_Time <= Start_Time < Deadline`, `Attempt_Order <= Max_Attempts`. Khi `Submit_Time` chuyển `NULL -> non-NULL`: kiểm `Submit_Time <= Deadline`, `Submit_Time <= DATEADD(MINUTE, Duration, Start_Time)` và (mọi `ANSWER` thuộc lượt thi phải có ≥1 dòng `ANSWER_OPTION`) |
| **`04_3_triggers_g02.sql`** | `ENROLLMENT (AFTER INSERT, UPDATE, DELETE)` | **Mục 2.2.1 + trên `ENROLLMENT`:** (1) khóa `Student_ID`/`Course_ID`, bắt `INSERT` chỉ được mang `Academic_Status = N'In_Progress'`, chỉ cho chuyển trạng thái một chiều `In_Progress -> Completed` hoặc `In_Progress -> Dropped` (cấm quay ngược từ `Completed`/`Dropped`); (2) khi `INSERT`: khóa học phải `'Published'`, đủ `PREREQUISITE` đều `'Completed'`, nếu `Enrollment_Type = N'Financial_Aid'` phải có `FINANCIAL_AID` `'Approved'` với `Enrollment_Date >= Decision_Date`; (3) khi chuyển `Academic_Status -> N'Completed'`: gọi `dbo.ufn_Check_Certificate_Eligible` — chấp nhận `N'ELIGIBLE'` và `N'AUDIT_ONLY:...'`, các giá trị khác thì `THROW`; (4) cấm `UPDATE`/`DELETE` trên `ENROLLMENT` nếu đã tồn tại `CERTIFICATE` cho `(Student_ID, Course_ID)` ( chiều ngược) |
| *(6 bảng)* | `FINANCIAL_AID (AFTER UPDATE, DELETE)` | chiều ngược: chặn hủy `'Approved'`, lùi `Decision_Date > Enrollment_Date`, hoặc xóa hồ sơ nếu đang được bản ghi `ENROLLMENT` diện `'Financial_Aid'` tham chiếu |
| | `PREREQUISITE (AFTER INSERT, UPDATE)` | Dùng CTE đệ quy phát hiện chu trình có hướng; chặn thêm/sửa nếu `Target_Course_ID` đã có `ENROLLMENT` |
| | `VIEWS_LECTURE (AFTER INSERT, UPDATE)` | Kiểm `ENROLLMENT` tồn tại và `Academic_Status <> N'Dropped'`, nếu `Completion_Date IS NOT NULL` phải `>= Enrollment_Date` |
| | `SECTION (AFTER UPDATE, DELETE)` & `LECTURE (AFTER INSERT, UPDATE, DELETE)` | (cấm sửa PK `SECTION`); cấm đổi `LECTURE.Course_ID`; gọi `ufn_Course_Publish_Violations` trên khóa `'Published'` khi xóa `SECTION`/`LECTURE` hoặc chuyển `LECTURE` giữa hai tuần |
| **`04_4_triggers_g01.sql`** | `[USER] / STUDENT / LECTURER / [ADMIN]` & `ASSESSMENT / QUIZ / ASSIGNMENT` (`AFTER INSERT, UPDATE`) | **8A:** bảng con kiểm `Role` / `Assessment_Type` ở cha; bảng cha cấm đổi `Role` / `Assessment_Type` khi đã có dòng con |
| *(9 bảng)* | `ASSESSMENT / ASSIGNMENT` (`AFTER INSERT, UPDATE, DELETE`) | (`Creation_Date < Open_Time` & `Deadline` cho `Quiz`), (`SUM(Weight) <= 1` ở mọi khóa `Draft`, bắt `= 1.0` khi `'Published'`), (`SUM(Points) <= Max_Score` ở `Draft`, bắt `= Max_Score` khi `'Published'`), gọi `ufn_Course_Publish_Violations` khi thao tác trên khóa `'Published'`, và **khóa thang điểm** khi khóa `'Published'` đã có `ENROLLMENT` |
| | `QUIZ (AFTER INSERT, UPDATE, DELETE)` | Kiểm 8A (`Assessment_Type = N'Quiz'`); **** (`Open_Time > Creation_Date` & `DATEADD(MINUTE, Duration, Open_Time) <= Deadline`); **** (chặn giảm `Max_Attempts < MAX(ATTEMPT.Attempt_Order)` đã phát sinh); **khóa thang điểm** (`Open_Time`, `Duration`, `Max_Attempts`) và chặn `INSERT`/`DELETE` khi khóa `'Published'` đã có `ENROLLMENT`; gọi `ufn_Course_Publish_Violations` nếu khóa `'Published'` |
| | `QUESTION / QUESTION_OPTION` (`AFTER INSERT, UPDATE, DELETE`) | bất biến `Question_Order`/`Option_Order`, chặn `Multiple_Choice -> Single_Choice` khi >1 đáp án đúng, chặn `Single_Choice` có >1 `Is_Correct = 1`, **** (`SUM(Points) <= Max_Score` ở `Draft` / `= Max_Score` ở `'Published'`), khóa thang điểm sau `ENROLLMENT`, và gọi `ufn_Course_Publish_Violations` nếu khóa `'Published'` |
| **`04_5_triggers_g03.sql`** | `CERTIFICATE (AFTER INSERT, UPDATE)` | Cấm sửa PK/`Student_ID`/`Course_ID` khi `UPDATE`; phải có `ENROLLMENT` với `Academic_Status = N'Completed'`, `dbo.ufn_Check_Certificate_Eligible(...) = N'ELIGIBLE'` (tức `Enrollment_Type <> N'Audit'`), và `Issue_Date >= CourseCompletionTime(Student_ID, Course_ID)` |
| *(2 bảng)* | `SUBMISSION (AFTER INSERT, UPDATE)` | Khóa PK `SUBMISSION`, kiểm `ENROLLMENT.Academic_Status = N'In_Progress'`, `Submit_Time >= CAST(Enrollment_Date AS DATETIME2(0))` và `Submit_Time > ASSESSMENT.Creation_Date`, nếu `Submit_Time > Deadline` phải `Allow_Late = 1`, nếu đã chấm phải `Lecturer_ID = COURSE.Lecturer_ID` và `Grade <= Max_Score`, không cho sửa nội dung (`Content_Link`/`Submit_Time`) sau khi đã chấm (chiều khóa đổi `COURSE.Lecturer_ID` nằm ở `04_1_triggers_g05.sql`) |

---

## 5. Hợp đồng Stored Procedures (`05_1_procedures_g05.sql` & `05_2_procedures_g01.sql`)

### 5.1 Mục 2.1 — `sql/05_1_procedures_g05.sql`

- `dbo.sp_Insert_Course(@Course_ID, @Course_Name, @Description, @Passing_Score, @Organization_ID, @Lecturer_ID, @Creation_Date = NULL)`: validate từng trường với thông báo tiếng Việt rõ lỗi (mã trùng/rỗng/có dấu cách, tên rỗng, `Passing_Score` ngoài `[0,1]`, `Organization_ID` hoặc `Lecturer_ID` không tồn tại), ép `Publication_Status = N'Draft'`, `Creation_Date = COALESCE(@Creation_Date, CAST(GETDATE() AS DATE))`.
- `dbo.sp_Update_Course(@Course_ID, @Course_Name, @Description, @Publication_Status, @Passing_Score, @Organization_ID, @Lecturer_ID)`: validate khóa tồn tại (`UPDLOCK, HOLDLOCK` trong `SET XACT_ABORT ON; BEGIN TRY BEGIN TRAN`); nếu có thay đổi `Publication_Status -> N'Published'` hoặc đổi `Organization_ID` trên khóa `'Published'`, đọc toàn bộ dòng từ `dbo.ufn_Course_Publish_Violations(@Course_ID)` để trả thông báo tổng hợp thân thiện trước khi `UPDATE` (vẫn có trigger chặn sau cùng).
- `dbo.sp_Delete_Course(@Course_ID)`:
  - Chính sách xóa: **chỉ xóa khóa `'Draft'`** (vì `'Published'` không thể hạ về `'Draft'` khi đã có `ENROLLMENT` hoặc `FINANCIAL_AID`, bảo vệ lịch sử học viên & chứng chỉ); **chặn xóa nếu khóa đang là `Prerequisite_Course_ID` của khóa khác** (liệt kê tên các khóa đích đang phụ thuộc); **chặn nếu xóa làm mất khóa duy nhất giảng viên điều phối dạy cho tổ chức đang có khóa `'Published'`**.
  - Giao dịch: `SET XACT_ABORT ON; BEGIN TRY BEGIN TRAN`, đọc khóa bằng `WITH (UPDLOCK, HOLDLOCK)`, xóa từ lá lên gốc theo thứ tự: `QUESTION_OPTION` → `QUESTION` → `QUIZ`/`ASSIGNMENT` → `ASSESSMENT` → `LECTURE_MATERIAL` → `LECTURE` → `SECTION` → `PREREQUISITE (Target_Course_ID = @Course_ID)` → `COURSE`, `COMMIT`, và trong `CATCH` thực hiện `ROLLBACK; THROW;`.

### 5.2 Mục 2.3 — `sql/05_2_procedures_g01.sql`

> **Quy ước đề bài Mục 2.3:** Tham số truyền vào **chỉ phục vụ `WHERE` và/hoặc `HAVING`**, không truyền `@SortBy`. Sắp xếp động nhiều cột trên bảng giao diện 3.2 xử lý phía client. Giữ hạt (grain) khác nhau giữa 2.3a và 2.3b để tránh trừ điểm gần giống nhau.

- **2.3a `dbo.sp_Search_Courses(@Keyword NVARCHAR(100) = NULL, @Organization_ID VARCHAR(20) = NULL, @Publication_Status NVARCHAR(20) = NULL, @Lecturer_ID VARCHAR(20) = NULL)`:**
  - Hạt: 1 dòng = 1 `COURSE`. Kết nối ≥3 bảng (`COURSE`, `ORGANIZATION`, `LECTURER`, `[USER]`, có thể kèm `LEFT JOIN` đếm ghi danh đã gom theo `Course_ID` trong CTE/subquery).
  - `WHERE` lọc theo `@Keyword` (`Course_ID` / `Course_Name`), `@Organization_ID`, `@Publication_Status`, `@Lecturer_ID`; `ORDER BY c.Creation_Date DESC, c.Course_ID ASC`.
  - **Cột đầu ra cố định (11 cột, đúng thứ tự cho App 3.2 & `test_g01.sql`):** `Course_ID`, `Course_Name`, `Description`, `Publication_Status`, `Creation_Date`, `Passing_Score`, `Organization_ID`, `Organization_Name`, `Lecturer_ID`, `Lecturer_Name`, `Enrolled_Count` (`INT`, `0` nếu chưa có ghi danh).
- **2.3b `dbo.sp_Stats_Courses_By_Org(@From_Date DATE = NULL, @To_Date DATE = NULL, @Min_Enrollments INT = 0, @Min_Avg_Pass_Rate DECIMAL(5,2) = NULL)`:**
  - Hạt: 1 dòng = 1 `ORGANIZATION` (`GROUP BY o.Organization_ID, o.Organization_Name, coord.Full_Name`).
  - **Chỉ giữ 1 nhánh `1:N` (`ORGANIZATION -> COURSE -> ENROLLMENT -> CERTIFICATE`)**: `CERTIFICATE` ghép `0..1` theo `(Student_ID, Course_ID)`. Không join trực tiếp `ASSESSMENT`/`SECTION`/`LECTURE` vào cùng `GROUP BY` (tránh nhân bản dòng).
  - Bộ lọc ngày `@From_Date`/`@To_Date` đặt trong mệnh đề `ON` của `LEFT JOIN dbo.ENROLLMENT` để giữ nguyên tổ chức/khóa học có 0 ghi danh (`ORG004`/`CRS005`, `ORG005`/`CRS007`). Dùng `COUNT(DISTINCT c.Course_ID)`, `COUNT(e.Student_ID)`, `COUNT(cert.Certificate_ID)`, `100.0 *` tránh chia nguyên (`0.00` khi `Total_Enrollments = 0`).
  - Lọc `HAVING COUNT(e.Student_ID) >= COALESCE(@Min_Enrollments, 0)` (và `@Min_Avg_Pass_Rate` nếu khác `NULL`), `ORDER BY Total_Enrollments DESC, o.Organization_ID ASC`.
  - **Cột đầu ra cố định (8 cột, đúng thứ tự cho App 3.3 & `test_g01.sql`):** `Organization_ID`, `Organization_Name`, `Coordinator_Name`, `Total_Courses`, `Total_Enrollments`, `Completed_Enrollments`, `Total_Certificates`, `Pass_Rate_Percent` (`DECIMAL(5, 2)`).
