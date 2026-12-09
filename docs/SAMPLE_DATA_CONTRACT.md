# SAMPLE_DATA_CONTRACT.md — Hợp đồng Dữ liệu Mẫu 8 Pha Vòng đời (`06_1`..`06_9`) & Ma trận `demo.sql`

> **Mục đích:** Toàn bộ dữ liệu mẫu của 5 thành viên phải khớp bộ mã ID, mốc thời gian và kịch bản nghiệp vụ dưới đây để chuỗi script `06_1`..`06_9` chạy qua toàn bộ trigger `04_*` mà không gãy phụ thuộc vòng đời, đảm bảo mọi bảng có **≥ 5 dòng** có ý nghĩa.

---

## 1. Bảng Danh mục ID & Vai trò Dùng chung

### 1.1 Cụm Người dùng (`06_1_people.sql`)

- **`[USER]` (16 dòng), `STUDENT` (6), `LECTURER` (5), `[ADMIN]` (5):**

| User_ID | UserName | Email | Role | Full_Name | Thông tin lớp con / Kịch bản test |
|---|---|---|---|---|---|
| `USR001` | `an.nguyen` | `an.nguyen@hcmut.edu.vn` | `Student` | `Nguyễn Văn An` | `Đại học năm 3` — Hoàn thành `CRS001` (`CRT001`), học `CRS004` (có tiên quyết) & `CRS002` |
| `USR002` | `binh.tran` | `binh.tran@hcmut.edu.vn` | `Student` | `Trần Thị Bình` | `Cử nhân CNTT` — Xin `AID001` (Approved `80%`) hoàn thành `CRS001` (`CRT002`), nộp muộn trừ phạt, học `CRS004` (`AID002`) |
| `USR003` | `cuong.le` | `cuong.le@hcmut.edu.vn` | `Student` | `Lê Minh Cường` | `Thạc sĩ` — Học `Audit` `CRS001` (đạt `Completed` nhưng **không được cấp chứng chỉ**), học `Paid` `CRS002` (`CRT003`) |
| `USR004` | `dung.pham` | `dung.pham@hcmut.edu.vn` | `Student` | `Phạm Thùy Dung` | `Sinh viên năm 2` — Hủy ghi danh `Dropped` trên `CRS001`, học `CRS003` (có `ATTEMPT` chưa nộp & `SUBMISSION` chưa chấm), `AID004` `Pending` |
| `USR005` | `em.hoang` | `em.hoang@hcmut.edu.vn` | `Student` | `Hoàng Gia Em` | `Kỹ sư phần mềm` — Hoàn thành `CRS002` (`CRT004`) và `CRS003` (`AID003` Approved `100%`, `CRT005`); `AID005` bị `Rejected` ở `CRS001` |
| `USR006` | `phuc.vo` | `phuc.vo@hcmut.edu.vn` | `Student` | `Võ Hồng Phúc` | `Học sinh THPT` — Học `CRS002` nhưng trượt Quiz `ASM003` (4.00 < 6.00) để test ca âm Hàm `2.4b` |
| `USR007` | `hoa.nguyen` | `hoa.nguyen@hcmut.edu.vn` | `Lecturer` | `TS. Nguyễn Thị Hoa` | `Experience = 12` — Coordinator `ORG001`, dạy `CRS001`, `CRS004`, chấm `SUBMISSION` |
| `USR008` | `nam.tran` | `nam.tran@hcmut.edu.vn` | `Lecturer` | `ThS. Trần Văn Nam` | `Experience = 8` — Coordinator `ORG002`, dạy `CRS002`, `CRS006` |
| `USR009` | `mai.le` | `mai.le@hcmut.edu.vn` | `Lecturer` | `PGS.TS Lê Xuân Mai` | `Experience = 15` — Coordinator `ORG003`, dạy `CRS003` |
| `USR010` | `khoa.pham` | `khoa.pham@hcmut.edu.vn` | `Lecturer` | `TS. Phạm Anh Khoa` | `Experience = 6` — Coordinator `ORG004`, dạy `CRS005` |
| `USR011` | `linh.do` | `linh.do@hcmut.edu.vn` | `Lecturer` | `ThS. Đỗ Mỹ Linh` | `Experience = 0` (biên `>= 0`) — Không làm Coordinator, dạy `CRS007` (`Draft`) |
| `USR012` | `admin.tuan` | `admin.tuan@hcmut.edu.vn` | `Admin` | `Nguyễn Quốc Tuấn` | `Level 1` / `Xét duyệt hỗ trợ tài chính` (duyệt `AID001`, `AID003`) |
| `USR013` | `admin.lan` | `admin.lan@hcmut.edu.vn` | `Admin` | `Trần Ngọc Lan` | `Level 1` / `Xét duyệt hỗ trợ tài chính` (duyệt `AID002`) |
| `USR014` | `admin.hung` | `admin.hung@hcmut.edu.vn` | `Admin` | `Lê Mạnh Hùng` | `Level 2` / `Kiểm duyệt hồ sơ` (từ chối `AID005`) |
| `USR015` | `admin.ngoc` | `admin.ngoc@hcmut.edu.vn` | `Admin` | `Phạm Bảo Ngọc` | `Level 2` / `Quản lý đối tác` |
| `USR016` | `admin.duc` | `admin.duc@hcmut.edu.vn` | `Admin` | `Võ Minh Đức` | `Level 3` / `Quản trị hệ thống` |

- **`USER_PHONE` (6 dòng):** `(USR001, '0901111001')`, `(USR001, '0901111002')`, `(USR002, '0902222001')`, `(USR003, '0903333001')`, `(USR007, '0907777001')`, `(USR012, '0912121001')`.
- **`LECTURER_DEGREE` (7 dòng):** `USR007` (2 bằng: Tiến sĩ KHMT, Thạc sĩ Hệ thống TT), `USR008` (2 bằng: Thạc sĩ CNTT, Kỹ sư Phần mềm), `USR009` (Tiến sĩ Toán Tin), `USR010` (Tiến sĩ Kỹ thuật Máy tính), `USR011` (Thạc sĩ Trí tuệ Nhân tạo).

---

### 1.2 Cụm Tổ chức, Khóa học, Tuần học & Học liệu (`06_2_catalog_draft.sql` & `06_4_publish.sql`)

- **`ORGANIZATION` (5 dòng):**
  - Chèn ở `06_2_catalog_draft.sql` với `Coordinator_ID = NULL, Coordinator_Start_Date = NULL`; cập nhật ở `06_4_publish.sql` **sau khi** các khóa học đã tồn tại:
  - `ORG001`: `Đại học Bách Khoa TP.HCM` → Coordinator `USR007`, `Coordinator_Start_Date = 2026-08-05` (`>= 2026-08-01` của `CRS001`)
  - `ORG002`: `Học viện Công nghệ Google Việt Nam` → Coordinator `USR008`, `Coordinator_Start_Date = 2026-08-10` (`>= 2026-08-05` của `CRS002`)
  - `ORG003`: `Viện Nghiên cứu Dữ liệu IBM` → Coordinator `USR009`, `Coordinator_Start_Date = 2026-08-12` (`>= 2026-08-10` của `CRS003`)
  - `ORG004`: `Trung tâm Đào tạo Coursera Partner` → Coordinator `USR010`, `Coordinator_Start_Date = 2026-08-18` (`>= 2026-08-15` của `CRS005`)
  - `ORG005`: `Khởi nghiệp EdTech Miền Nam` → **Giữ `NULL, NULL`** (chỉ có khóa nháp `CRS007`, để test điều kiện xuất bản và điều phối viên)

- **`COURSE` (7 dòng — tất cả tạo ở `06_2_catalog_draft.sql` với `Publication_Status = N'Draft'`):**

| Course_ID | Course_Name | Org | Lecturer | Creation_Date | Passing_Score | Trạng thái cuối (sau `06_4`) | Ghi chú đặc biệt |
|---|---|---|---|---|---|---|---|
| `CRS001` | `Cơ sở dữ liệu SQL Server` | `ORG001` | `USR007` | `2026-08-01` | `0.6000` | `Published` | Khóa nền tảng chính, có chứng chỉ & FA |
| `CRS002` | `Lập trình Python ứng dụng` | `ORG002` | `USR008` | `2026-08-05` | `0.6500` | `Published` | Có cả ca đạt, ca đang học & ca trượt Quiz |
| `CRS003` | `Phân tích dữ liệu lớn` | `ORG003` | `USR009` | `2026-08-10` | `0.7000` | `Published` | Có ca FA 100%, ca đang làm & bài chưa chấm |
| `CRS004` | `Tối ưu truy vấn & Giao dịch nâng cao` | `ORG001` | `USR007` | `2026-08-20` | `0.6500` | `Published` | Yêu cầu tiên quyết `CRS001`; ghi danh ở `06_7` |
| `CRS005` | `Kiến trúc Hệ quản trị CSDL` | `ORG004` | `USR010` | `2026-08-15` | `0.7000` | `Published` | **0 ghi danh** (test `LEFT JOIN` trong 2.3b) |
| `CRS006` | `Thiết kế Web với Node.js` | `ORG002` | `USR008` | `2026-09-01` | `0.6000` | `Draft` *(sẵn sàng)* | Đủ 11 điều kiện xuất bản và xóa được bằng `sp_Delete_Course` |
| `CRS007` | `Nhập môn Trí tuệ Nhân tạo (Nháp)` | `ORG005` | `USR011` | `2026-09-05` | `0.5000` | `Draft` *(thiếu)* | 0 tuần học, 0 học liệu, 0 đánh giá, `ORG005` chưa có Coordinator → trả đúng **4 lỗi** trong `ufn_Course_Publish_Violations` |

- **`PREREQUISITE` (5 dòng, DAG phi chu trình):** `(CRS004, CRS001)`, `(CRS005, CRS001)`, `(CRS005, CRS003)`, `(CRS006, CRS002)`, `(CRS007, CRS004)` *(tạo đường đi 3 tầng `CRS007 -> CRS004 -> CRS001` để test CTE đệ quy chống chu trình khi thử chèn `(CRS001, CRS007)`)*.
- **`SECTION` (9 dòng):** `(CRS001,1)`, `(CRS001,2)`, `(CRS002,1)`, `(CRS002,2)`, `(CRS003,1)`, `(CRS003,2)`, `(CRS004,1)`, `(CRS005,1)`, `(CRS006,1)`.
- **`LECTURE` (9 dòng):** `LEC001` (`CRS001`, sec 1, Video, 25), `LEC002` (`CRS001`, sec 2, Reading, 15), `LEC003` (`CRS002`, sec 1, Video, 30), `LEC004` (`CRS002`, sec 2, Reading, 20), `LEC005` (`CRS003`, sec 1, Video, 35), `LEC006` (`CRS003`, sec 2, Video, 40), `LEC007` (`CRS004`, sec 1, Video, 45), `LEC008` (`CRS005`, sec 1, Reading, 25), `LEC009` (`CRS006`, sec 1, Video, 20).
- **`LECTURE_MATERIAL` (10 dòng):** `LEC001` có 2 đường dẫn `https://...`, `LEC002`..`LEC009` mỗi bài 1 đường dẫn `https://...`.

---

### 1.3 Cụm Bài đánh giá & Câu hỏi (`06_3_assessments.sql` — Duy)

- **`ASSESSMENT` (11 dòng = 6 `Quiz` + 5 `Assignment`), tổng `Weight` mỗi khóa = `1.0000`:**

| ID | Course / Sec | Type | Creation_Date (`DATETIME2(0)`) | Deadline (`DATETIME2(0)`) | Max | Pass | Weight | Thông tin lớp con (`QUIZ` / `ASSIGNMENT`) |
|---|---|---|---|---|---|---|---|---|
| `ASM001` | `CRS001` / 1 | `Quiz` | `2026-08-10 08:00:00` | `2026-10-15 23:59:00` | `10.00` | `6.00` | `0.4000` | `Open = 2026-09-01 08:00:00`, `Dur = 30`, `MaxAtt = 3` |
| `ASM002` | `CRS001` / 2 | `Assignment` | `2026-08-12 09:00:00` | `2026-09-10 23:59:00` | `10.00` | `5.00` | `0.6000` | `Allow_Late = 1`, `Late_Penalty_Percent = 20.00` |
| `ASM003` | `CRS002` / 1 | `Quiz` | `2026-08-12 08:00:00` | `2026-10-20 23:59:00` | `10.00` | `6.00` | `0.5000` | `Open = 2026-09-01 08:00:00`, `Dur = 45`, `MaxAtt = 2` |
| `ASM004` | `CRS002` / 2 | `Assignment` | `2026-08-14 09:00:00` | `2026-10-25 23:59:00` | `10.00` | `6.00` | `0.5000` | `Allow_Late = 0`, `Late_Penalty_Percent = 0.00` |
| `ASM005` | `CRS003` / 1 | `Quiz` | `2026-08-15 08:00:00` | `2026-11-30 23:59:00` | `10.00` | `7.00` | `0.4000` | `Open = 2026-09-01 08:00:00`, `Dur = 40`, `MaxAtt = 3` |
| `ASM006` | `CRS003` / 2 | `Assignment` | `2026-08-16 09:00:00` | `2026-10-30 23:59:00` | `10.00` | `6.00` | `0.6000` | `Allow_Late = 1`, `Late_Penalty_Percent = 10.00` |
| `ASM007` | `CRS004` / 1 | `Quiz` | `2026-08-22 08:00:00` | `2026-11-15 23:59:00` | `10.00` | `6.00` | `0.5000` | `Open = 2026-09-12 08:00:00`, `Dur = 30`, `MaxAtt = 2` |
| `ASM008` | `CRS004` / 1 | `Assignment` | `2026-08-23 09:00:00` | `2026-09-20 12:00:00` | `10.00` | `6.00` | `0.5000` | `Allow_Late = 1`, `Late_Penalty_Percent = 25.00` |
| `ASM009` | `CRS005` / 1 | `Quiz` | `2026-08-18 08:00:00` | `2026-11-20 23:59:00` | `10.00` | `7.00` | `1.0000` | `Open = 2026-09-05 08:00:00`, `Dur = 30`, `MaxAtt = 2` |
| `ASM010` | `CRS006` / 1 | `Assignment` | `2026-09-02 09:00:00` | `2026-11-25 23:59:00` | `10.00` | `5.00` | `0.6000` | `Allow_Late = 0`, `Late_Penalty_Percent = 0.00` |
| `ASM011` | `CRS006` / 1 | `Quiz` | `2026-09-02 08:00:00` | `2026-11-25 23:59:00` | `10.00` | `6.00` | `0.4000` | `Open = 2026-09-10 08:00:00`, `Dur = 20`, `MaxAtt = 2` |

- **`QUESTION` (12 dòng = 2 câu/Quiz) & `QUESTION_OPTION` (38 dòng):**
  - `ASM001`, `ASM003`, `ASM005`, `ASM007`: Câu `1` (`Single_Choice`, `Points = 4.00`), Câu `2` (`Multiple_Choice`, `Points = 6.00`).
  - `ASM009`, `ASM011`: Câu `1` (`5.00`, `Single_Choice`), Câu `2` (`5.00`, `Multiple_Choice` ở `ASM009` / `Single_Choice` ở `ASM011`).
  - Quy ước đáp án đúng (`Is_Correct = 1`):
    - `ASM001`: Q1 (`3` opt: `#1`), Q2 (`4` opt: `#1, #3`)
    - `ASM003`: Q1 (`3` opt: `#2`), Q2 (`4` opt: `#1, #2`)
    - `ASM005`: Q1 (`3` opt: `#1`), Q2 (`3` opt: `#2, #3`)
    - `ASM007`: Q1 (`3` opt: `#3`), Q2 (`3` opt: `#1, #3`)
    - `ASM009`: Q1 (`3` opt: `#1`), Q2 (`3` opt: `#1, #2`)
    - `ASM011`: Q1 (`3` opt: `#2`), Q2 (`3` opt: `#1`)

---

## 2. Thứ tự Chạy 8 Pha Vòng đời (`06_1`..`06_9` — Mỗi File 1 Chủ Sở hữu Duy nhất)

1. **`06_1_people.sql`:** `INSERT` `[USER]` (16) → `USER_PHONE` (6), `STUDENT` (6), `LECTURER` (5), `LECTURER_DEGREE` (7), `[ADMIN]` (5).
2. **`06_2_catalog_draft.sql`:** `INSERT` `ORGANIZATION` (`Coordinator_ID = NULL`, 5) → `COURSE` (`Publication_Status = N'Draft'`, 7) → `PREREQUISITE` (5), `SECTION` (9) → `LECTURE` (9) → `LECTURE_MATERIAL` (10).
3. **`06_3_assessments.sql`:** `INSERT` `ASSESSMENT` (11) → `QUIZ` (6) & `ASSIGNMENT` (5) → `QUESTION` (12) → `QUESTION_OPTION` (38).
4. **`06_4_publish.sql`:** `UPDATE ORGANIZATION` gắn Coordinator cho `ORG001..ORG004` → `UPDATE COURSE SET Publication_Status = N'Published'` cho `CRS001..CRS005` (`ufn_Course_Publish_Violations` trả rỗng cho cả 5 khóa).
5. **`06_5_enroll_and_views.sql`:**
   - `FINANCIAL_AID` (5 dòng): `AID001` (`USR002`, `CRS001`, `Approved`, `80%`, `2026-09-01`/`09-02`, `USR012`), `AID002` (`USR002`, `CRS004`, `Approved`, `50%`, `2026-09-05`/`09-08`, `USR013`), `AID003` (`USR005`, `CRS003`, `Approved`, `100%`, `2026-09-01`/`09-03`, `USR012`), `AID004` (`USR004`, `CRS002`, `Pending`, `NULL`, `2026-09-04`, `NULL`), `AID005` (`USR005`, `CRS001`, `Rejected`, `0%`, `2026-09-01`/`09-02`, `USR014`).
   - `ENROLLMENT` Đợt 1 (10 dòng đều khởi tạo `N'In_Progress'`): `(USR001, CRS001, '2026-09-02', Paid)`, `(USR002, CRS001, '2026-09-03', Financial_Aid)`, `(USR003, CRS001, '2026-09-02', Audit)`, `(USR004, CRS001, '2026-09-02', Paid)`, `(USR001, CRS002, '2026-09-04', Paid)`, `(USR003, CRS002, '2026-09-03', Paid)`, `(USR005, CRS002, '2026-09-03', Paid)`, `(USR006, CRS002, '2026-09-04', Paid)`, `(USR004, CRS003, '2026-09-04', Paid)`, `(USR005, CRS003, '2026-09-04', Financial_Aid)`.
   - `VIEWS_LECTURE` (16 dòng): toàn bộ học liệu hoàn thành `100%` (`Completion_Date` từ `2026-09-03` đến `09-07`) cho `USR001/002/003` ở `CRS001`, `USR003/005/006` ở `CRS002`, `USR005` ở `CRS003`; cộng 2 dòng đang xem dở `(USR004, LEC001, 50, NULL)` và `(USR001, LEC003, 75, NULL)`.
6. **`06_6_quiz_activity.sql`:**
   - **Làm Quiz đợt 1 (bắt buộc đúng thứ tự để thỏa khóa câu trả lời & Trigger 2.2.2):**
     1. `INSERT ATTEMPT` (8 dòng) với **`Submit_Time = NULL`**.
     2. `INSERT ANSWER` (16 dòng, `Earned_Score` dùng `DEFAULT 0`).
     3. `INSERT ANSWER_OPTION` (24 dòng) — trigger 2.2.2 tự tính `Earned_Score` rồi cộng lên `ATTEMPT.Score`.
     4. `UPDATE ATTEMPT SET Submit_Time = ...` cho cả 8 lượt thi *(mọi mốc `Submit_Time` phải `<= CourseCompletionTime` tương ứng ở Bảng 3.2)*.
   - **1 lượt Quiz chưa nộp (ca biên):** `ATTEMPT (ASM005, USR004, 1)` (`Start_Time = 2026-09-10 09:00:00`, `Submit_Time = NULL`) → `ANSWER` Q1 → `ANSWER_OPTION` `#1` (đúng, `Earned_Score = 4.00`, `Score = 4.00` dù chưa nộp). *(Tổng kết file: 9 `ATTEMPT`, 17 `ANSWER`, 25 `ANSWER_OPTION`.)*
7. **`06_7_submissions_and_complete.sql`:**
   - `SUBMISSION` Đợt 1 (8 dòng): 2 lần nộp cho `(ASM002, USR001, 1 & 2)` (lần 1 nếu đã chấm phải có `Grading_Date <= '2026-09-06 16:30:00'`; lần 2 cùng ngày chấm `14:00 -> 16:30`), 1 nộp muộn `(ASM002, USR002, 1)` (`2026-09-11 08:00`, phạt 20%, chấm cùng ngày `17:00`), `(ASM002, USR003, 1)`, `(ASM004, USR003, 1)` (chấm cùng ngày), `(ASM004, USR005, 1)`, `(ASM006, USR005, 1)` và 1 bài chưa chấm `(ASM006, USR004, 1)` (**chốt cứng `Submit_Time = '2026-09-20 10:00:00'`** để `<= '2026-09-25 14:00:00'` dùng trong `TC-G03-TRG13-01/02`, và `Grade/Feedback/Grading_Date/Lecturer_ID = NULL`).
   - `UPDATE ENROLLMENT SET Academic_Status = N'Completed'` cho 6 cặp đạt đủ điều kiện học thuật (`(USR001, CRS001)`, `(USR002, CRS001)`, `(USR003, CRS001)` Audit, `(USR003, CRS002)`, `(USR005, CRS002)`, `(USR005, CRS003)`).
   - `INSERT CERTIFICATE` (5 dòng): `CRT001` (`USR001, CRS001`, `2026-09-06 18:00:00`), `CRT002` (`USR002, CRS001`, `2026-09-11 19:00:00`), `CRT003` (`USR003, CRS002`, `2026-09-09 09:00:00`), `CRT004` (`USR005, CRS002`, `2026-09-08 14:00:00`), `CRT005` (`USR005, CRS003`, `2026-09-10 08:30:00`). *(Loại trừ `(USR003, CRS001)` vì là `Audit`!)*
   - `ENROLLMENT` Đợt 2 (2 dòng trên `CRS004`): `(USR001, CRS004, '2026-09-12', Paid)`, `(USR002, CRS004, '2026-09-12', Financial_Aid)` (đều vượt qua kiểm tra tiên quyết `CRS001 = 'Completed'`).
   - `UPDATE ENROLLMENT SET Academic_Status = N'Dropped'` cho `(USR004, CRS001)`.
   - `SUBMISSION` Đợt 2 (1 bài tự luận nộp muộn vừa sát điểm đạt): `SUBMISSION (ASM008, USR001, 1)` (`Submit_Time = 2026-09-21 09:00:00`, `Grade = 8.00`, `Grading_Date = 2026-09-21 15:30:00`, `Lecturer_ID = USR007` → phạt 25% còn `EffectiveGrade = 6.00 = Passing_Grade`).
8. **`06_9_verify.sql` (Tự kiểm cuối chuỗi `npm run db`):**
   - Khẳng định 25 bảng đều có `COUNT(*) >= 5` (`THROW` nếu thiếu bảng nào).
   - Khẳng định vế toàn phần 8A: 0 `USER` thiếu bảng con đúng `Role`, 0 `ASSESSMENT` thiếu bảng con đúng `Assessment_Type`.
   - Khẳng định 0 sai lệch giữa `ANSWER.Earned_Score` vs `V_ANSWER_EXPECTED`, và `ATTEMPT.Score` vs `V_ATTEMPT_EXPECTED`.
   - In bảng kết quả `dbo.ufn_Calc_Final_Score`, `dbo.ufn_Check_Certificate_Eligible` và `dbo.V_STUDENT_STATS` để đối chiếu trực tiếp với Bảng 3 bên dưới.

---

## 3. Bảng Đối chiếu Tính toán Chuẩn (Cho Nhâm & Bảo Kiểm chứng)

### 3.1 Quiz Attempts (`Earned_Score` & `ATTEMPT.Score`)

| Lượt làm bài | Chọn Q1 | `Earned Q1` | Chọn Q2 | `Earned Q2` | `ATTEMPT.Score` | Mục đích kiểm thử |
|---|---|---|---|---|---|---|
| `(ASM001, USR001, 1)` | `#2` *(sai)* | `0.00` | `#1` *(chọn thiếu)* | `0.00` | `0.00` | Trượt lượt 1; chọn thiếu Multiple_Choice = 0 |
| `(ASM001, USR001, 2)` | `#1` *(đúng)* | `4.00` | `#1, #3` *(khớp đủ)* | `6.00` | `10.00` | Lấy điểm `MAX` giữa các lượt đã nộp (10.00) |
| `(ASM001, USR002, 1)` | `#1` | `4.00` | `#1, #3` | `6.00` | `10.00` | Đạt đủ |
| `(ASM001, USR003, 1)` | `#2` *(sai)* | `0.00` | `#1, #3` | `6.00` | `6.00` | Biên `= Passing_Grade (6.00)` |
| `(ASM003, USR003, 1)` | `#2` | `4.00` | `#1, #2` | `6.00` | `10.00` | Đạt đủ |
| `(ASM003, USR005, 1)` | `#2` | `4.00` | `#1, #2` | `6.00` | `10.00` | Đạt đủ |
| `(ASM003, USR006, 1)` | `#2` | `4.00` | `#1, #2, #3` *(chọn thừa)* | `0.00` | `4.00` | Chọn thừa Multiple_Choice = 0 → trượt `4.00 < 6.00` |
| `(ASM005, USR005, 1)` | `#1` | `4.00` | `#2, #3` | `6.00` | `10.00` | Đạt đủ |
| `(ASM005, USR004, 1)` *(ở `06_6`)* | `#1` | `4.00` | *(chưa làm)* | — | `4.00` | `Submit_Time IS NULL` → Hàm 2.4 không tính lượt này |

### 3.2 Kết quả Khóa học (`Final_Score`, `CourseCompletionTime` & `2.4b`)

| Cặp `(Student, Course)` | Quiz `ScoreResult` | Assignment `ScoreResult` | `Final_Score` (`2.4a`) | `CourseCompletionTime` | Kết quả `2.4b` & Chứng chỉ |
|---|---|---|---|---|---|
| `(USR001, CRS001)` (`Paid`) | `10.00` | `#2`: `9.00` | **`0.9400`** | `2026-09-06 16:30:00` | `ELIGIBLE` → `CRT001` (`18:00:00` cùng ngày) |
| `(USR002, CRS001)` (`Financial_Aid`) | `10.00` | `8.00` *(10.00 phạt 20%)* | **`0.8800`** | `2026-09-11 17:00:00` | `ELIGIBLE` → `CRT002` (`19:00:00` cùng ngày) |
| `(USR003, CRS001)` (`Audit`) | `6.00` | `7.00` | **`0.6600`** | `2026-09-07 09:00:00` | `AUDIT_ONLY: ...` → `Completed`, **0 chứng chỉ** |
| `(USR003, CRS002)` (`Paid`) | `10.00` | `8.00` | **`0.9000`** | `2026-09-08 18:00:00` | `ELIGIBLE` → `CRT003` (`2026-09-09 09:00:00`) |
| `(USR005, CRS002)` (`Paid`) | `10.00` | `9.00` | **`0.9500`** | `2026-09-08 09:00:00` | `ELIGIBLE` → `CRT004` (`14:00:00` cùng ngày) |
| `(USR005, CRS003)` (`Financial_Aid`) | `10.00` | `8.50` | **`0.9100`** | `2026-09-09 10:00:00` | `ELIGIBLE` → `CRT005` (`2026-09-10 08:30:00`) |
| `(USR006, CRS002)` (`Paid`) | `4.00` | `0.00` *(chưa nộp)* | **`0.2000`** | — | Không đạt (`Quiz ASM003 < 6.00`, thiếu bài) |
| `(USR004, CRS003)` (`Paid`) | `0.00` *(chưa nộp)* | `0.00` *(chưa chấm)* | **`0.0000`** | — | Không đạt |
| `(USR001, CRS004)` (`Paid`) | `0.00` *(chưa làm)* | `6.00` *(8.00 phạt 25%)* | **`0.3000`** | — | Không đạt (`In_Progress`) |
| `(USR004, CRS001)` (`Dropped`) | — | — | **`0.0000`** | — | `Dropped` — bị chặn |

> *Ghi chú tổng 12 dòng `ENROLLMENT`:* Ngoài 10 cặp kiểm chứng trên còn 2 cặp đang học `In_Progress` chưa có bài thi/bài nộp nào là `(USR001, CRS002)` và `(USR002, CRS004)` (đều có `Final_Score = 0.0000`), khớp tổng `12` dòng ở mục 3.3 bên dưới.

### 3.3 Thống kê `V_STUDENT_STATS` Sau khi Nạp Đủ `06_7`

- `USR001`: `(Enrolled = 3, Completed = 1)` | `USR002`: `(2, 1)` | `USR003`: `(2, 2)` | `USR004`: `(2, 0)` | `USR005`: `(2, 2)` | `USR006`: `(1, 0)`.

---

## 4. Ma trận Kịch bản Trình diễn `sql/demo.sql` (Nhâm phụ trách)

> **Quy tắc `run-sql.mjs` & Phân công kiểm thử:**
> - `sql/demo.sql` do **Nhâm** tổng hợp làm kịch bản trình diễn vấn đáp tổng thể (`npm run db -- demo`); mỗi thành viên tự sở hữu bộ kiểm thử tự động riêng tại `sql/test_g01.sql`..`sql/test_g05.sql` (chi tiết từng TC xem [`docs/TESTCASES.md`](TESTCASES.md)).
> - Runner thoát ngay ở lỗi SQL đầu tiên (`process.exit(1)`). Do đó trong `demo.sql` cũng như các file `test_g0*.sql`:
>   - Mọi ca test **vi phạm (âm)** BẮT BUỘC bọc trong `BEGIN TRY ... END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; PRINT ERROR_MESSAGE(); END CATCH`.
>   - Mọi ca test **ghi dữ liệu hợp lệ (dương)** BẮT BUỘC bọc trong `BEGIN TRAN ... ROLLBACK;` để giữ nguyên trạng thái dữ liệu mẫu sạch sau khi demo.

| Hạng mục | Ca dương (`BEGIN TRAN ... ROLLBACK` / `SELECT`) | Ca âm (`BEGIN TRY ... BEGIN CATCH`) |
|---|---|---|
| **2.1 (`COURSE` CRUD)** | `sp_Insert_Course` tạo khóa Draft mới; `sp_Update_Course` chuyển `CRS006` sang `Published`; `sp_Delete_Course('CRS006')` xóa trọn chuỗi con | `sp_Delete_Course('CRS001')` (bị chặn vì `Published` & là tiên quyết `CRS004/005`); `sp_Update_Course('CRS007', ..., 'Published')` trả đủ 4 lỗi từ TVF |
| **2.2.1 (`ENROLLMENT`)** | Ghi danh hợp lệ `Paid` hoặc `Financial_Aid` từ hồ sơ `Approved` | Ghi danh `CRS004` khi chưa xong `CRS001`; ghi danh `Financial_Aid` khi dùng `AID004 Pending`/`AID005 Rejected`; ghi danh vào `CRS006 Draft` |
| **2.2.2 (`Earned_Score → Score`)** | Tạo `ATTEMPT` mới trên `ASM001` (`Submit_Time = NULL`), chèn `ANSWER` + `ANSWER_OPTION` xem tự tính `4.00 + 6.00 -> 10.00` | `UPDATE ANSWER SET Earned_Score = 99.00` (bị guard `V_ANSWER_EXPECTED` chặn); sửa `ANSWER_OPTION` sau khi `ATTEMPT` đã nộp |
| **2.3a & 2.3b** | `EXEC dbo.sp_Search_Courses @Keyword = N'SQL', @Publication_Status = N'Published'`; `EXEC dbo.sp_Stats_Courses_By_Org @Min_Enrollments = 0` (hiện cả `ORG004`/`CRS005` có 0 ghi danh) | So sánh kết quả với lọc `@Min_Enrollments = 2` và khoảng ngày `@From_Date`/`@To_Date` |
| **2.4a & 2.4b** | `SELECT dbo.ufn_Calc_Final_Score('USR001', 'CRS001')` (`0.9400`); `SELECT dbo.ufn_Check_Certificate_Eligible('USR001', 'CRS001')` (`ELIGIBLE`) | Tham số sai `'USR999'` trả `-1.0000` / `N'INVALID: ...'`; `('USR003', 'CRS001')` trả `AUDIT_ONLY`; `('USR006', 'CRS002')` nêu rõ lỗi trượt `ASM003` |
| **RB liên bảng tiêu biểu** | — | Chu trình `PREREQUISITE` `(CRS001, CRS007)`; hạ `CRS001` về `Draft`; sửa `Weight` khi đã có `ENROLLMENT` (khóa thang điểm); cấp `CERTIFICATE` cho `USR003` trên `CRS001` (`Audit`); cấp `CRT001` với `Issue_Date` cùng ngày sớm hơn `16:30:00`; xóa `Coordinator` của `ORG001` |
