# TESTCASES.md — Bộ Kịch bản Kiểm thử Độc lập Từng Thành viên (BTL 2 — `BTL2_LMS`)

> **Nguyên tắc nghiệm thu 1-1:** Mỗi phần việc đã chốt đơn chủ sở hữu trong [`README.md`](../README.md) có bộ testcase riêng để mỗi thành viên tự kiểm chứng phần việc của mình sau khi dựng đủ CSDL chuẩn (`npm run db`, gồm toàn bộ `01..06_7`). Toàn bộ **81 SQL Testcase** dưới đây được ánh xạ **1-1** với 5 script tự kiểm trong `sql/test_g01.sql`..`sql/test_g05.sql`; **19 Testcase còn lại** kiểm thử trực tiếp giao diện Web (Mục 3.1/3.2/3.3) và kịch bản trình diễn (`demo.sql`).

---

## 1. Tổng quan Phân vùng Kiểm thử & Quy ước Thực thi

| Thành viên | Phần việc sở hữu (Không chồng chéo) | File test SQL | Lệnh chạy CLI | SQL TC | UI / Demo TC |
|---|---|---|---|---:|---:|
| **Nghiêm** | `02_1_publish_violations`, `04_1_triggers_g05` (`COURSE`, `ORGANIZATION`), `05_1` (Mục 2.1), `06_4`, `06_9`, Web App **3.1** | `sql/test_g05.sql` | `npm run db -- test_g05` | 26 | 6 (`UI31`) |
| **Nhâm** | `01_1` (13 bảng), `03_views` (5 Views), `04_2_triggers_g04` (2.2.2 + `ATTEMPT`/`ANSWER`/`ANSWER_OPTION`), `06_1`, `06_6`, `demo.sql` | `sql/test_g04.sql` | `npm run db -- test_g04` | 18 | 1 (`DEMO`) |
| **Nguyên** | `01_2` (12 bảng), `04_3_triggers_g02` (2.2.1 + `ENROLLMENT`/`FINANCIAL_AID`/`PREREQUISITE`/`VIEWS_LECTURE`/`SECTION`/`LECTURE`), `06_2`, `06_5` | `sql/test_g02.sql` | `npm run db -- test_g02` | 14 | 0 |
| **Duy** | `04_4_triggers_g01` (8A + `ASSESSMENT`/`QUIZ`/`ASSIGNMENT`/`QUESTION`/`QUESTION_OPTION`), `05_2` (2.3a/2.3b), `06_3`, Web App **3.2** | `sql/test_g01.sql` | `npm run db -- test_g01` | 12 | 6 (`UI32`) |
| **Bảo** | `02_functions` (`ufn_Effective_Grade`, 2.4a, 2.4b), `04_5_triggers_g03` (`CERTIFICATE`, `SUBMISSION`), `06_7`, Web App **3.3** | `sql/test_g03.sql` | `npm run db -- test_g03` | 11 | 6 (`UI33`) |
| **Tổng cộng** | **Toàn bộ hệ thống BTL 2 (25 bảng, 5 Views, 4 Functions, 5 Trigger files, 5 SPs, 3 Màn hình Web)** | `test_g01..05` | `npm run test:db` | **81** | **19** |

### Quy ước Chạy & Đọc Kết quả SQL Test (`sql/test_g01.sql`..`sql/test_g05.sql`)
1. **Điều kiện tiên quyết:** Đã chạy thành công `npm run db` (dựng đủ 25 bảng, hàm, view, trigger, thủ tục và 8 pha dữ liệu mẫu `06_1..06_9`, vì nhiều ca test kiểm tra tương tác liên bảng trên cùng bộ dữ liệu mẫu chuẩn).
2. **Không làm bẩn dữ liệu mẫu (Zero Side-Effect) & chống PASS giả lúc setup:** Mọi testcase ca **Dương** chạy trong `BEGIN TRAN ... ROLLBACK TRAN`; mỗi ca **Âm** chạy trong khối `BEGIN TRY ... BEGIN TRAN ... ROLLBACK TRAN; END TRY BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK TRAN; ... END CATCH` riêng biệt (những ca âm có lệnh chuẩn bị dữ liệu tạm dùng cờ `@SetupDone = 1` ngay trước câu lệnh đích để lỗi setup không bao giờ báo PASS giả).
3. **Kiểm đúng lớp mã lỗi SQL Server (không pass nhầm do lỗi cú pháp/tên bảng):**
   - Lỗi `CHECK` (1.1): `ERROR_NUMBER() = 547` và `ERROR_MESSAGE() LIKE N'%CHECK%'` (tách biệt hẳn với lỗi khóa ngoại).
   - Lỗi `UNIQUE` / `Filtered Index` / `PK`: `ERROR_NUMBER() IN (2601, 2627)`.
   - Lỗi nghiệp vụ từ `TRIGGER` / `Stored Procedure`: `ERROR_NUMBER() >= 50000` *(mọi trigger bắt buộc chỉ dùng `THROW 5xxxx`, tuyệt đối không gọi `ROLLBACK TRANSACTION` trong trigger để tránh `Msg 3609`)*.
4. **Cơ chế in bảng kết quả & thoát lỗi cho CI/runner:** Cuối batch 1, `@Results` (biến bảng không bị ảnh hưởng bởi `ROLLBACK`) được sao sang `#TestSummary` và `SELECT` in đủ bảng `PASS`/`FAIL` trước dấu `GO`; batch 2 sau `GO` mới đếm `@Failed`, dọn `#TestSummary` và `THROW 59999` nếu có ca trượt. Lệnh `npm run test:db` chạy với cờ `--continue` để chạy trọn 5 suite và in đủ bảng kết quả từng file trước khi trả mã thoát khác 0.

---

## 2. Bộ Kiểm thử của Lê Bảo Nghiêm (`sql/test_g05.sql` + Web App 3.1)

### 2.1 TVF Dùng chung `dbo.ufn_Course_Publish_Violations` (`G05-TVF`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G05-TVF-01` | `02_1_publish_violations` | Dương | Gọi `ufn_Course_Publish_Violations` cho `CRS001..CRS005` (`Published`) và `CRS006` (`Draft` đủ điều kiện). | Trả về **0 dòng** vi phạm cho cả 6 khóa học. |
| `TC-G05-TVF-02` | `02_1_publish_violations` | Dương | Gọi `ufn_Course_Publish_Violations('CRS007')`. | Trả đúng **4 dòng** với `Rule_Code`: `COORDINATOR`, `MIN-SECTION`, `MIN-LECTURE`, `MIN-ASSESSMENT`. |
| `TC-G05-TVF-03` | `02_1_publish_violations` | Biên | Gọi `ufn_Course_Publish_Violations(NULL)` và `ufn_Course_Publish_Violations('CRS999')`. | Cả 2 đều trả về dòng `Rule_Code = 'COURSE_NOT_FOUND'`. |
| `TC-G05-TVF-04` | `02_1_publish_violations` | Dương | Trong `BEGIN TRAN`: tạo khóa nháp `CRST99` vi phạm đồng thời các luật còn lại (`Weight` tổng `0.95`, 1 `ASSESSMENT` thiếu `QUIZ`, 1 `QUIZ` 0 câu hỏi, 1 `QUIZ` có tổng `Points <> Max_Score`, câu hỏi <2 phương án, `Single_Choice` 0 đáp án đúng, `Multiple_Choice` 0 đáp án đúng). | Trả đủ cả 6 nhóm lỗi: `WEIGHT-SUM`, `ASSESSMENT-SUBCLASS`, `QUIZ-MIN-QUESTION`, `QUIZ-POINTS`, `MIN-OPTIONS`, `CORRECT-OPTION`; cuối khối `ROLLBACK TRAN`. |

### 2.2 Triggers `COURSE` & `ORGANIZATION` (`G05-TRG` — `04_1_triggers_g05.sql`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G05-TRG-01` | `04_1` (`COURSE INSERT`) | Âm & Dương | Âm: (1) `INSERT dbo.COURSE` 1 dòng `Publication_Status = N'Published'`; (2) `INSERT` đa dòng trộn 1 `'Draft'` + 1 `'Published'` (kiểm set-based). Dương: `INSERT` không truyền trạng thái (mặc định `Draft`). | Cả 2 ca âm bị trigger `THROW` (`>= 50000`); ca dương chèn thành công với `Publication_Status = N'Draft'`. |
| `TC-G05-TRG-02` | `04_1` (`COURSE UPDATE`) | Âm | `UPDATE dbo.COURSE SET Course_ID = 'CRST99' WHERE Course_ID = 'CRS006'`. | Bị chặn đổi khóa chính (`>= 50000`). |
| `TC-G05-TRG-03` | `04_1` (`COURSE Publish`) | Dương | Trong `BEGIN TRAN`: `UPDATE dbo.COURSE SET Publication_Status = N'Published' WHERE Course_ID = 'CRS006'`. | Chuyển sang `'Published'` thành công vì `CRS006` qua sạch TVF. |
| `TC-G05-TRG-04` | `04_1` (`COURSE Publish`) | Âm | `UPDATE dbo.COURSE SET Publication_Status = N'Published' WHERE Course_ID = 'CRS007'`. | Bị trigger gọi TVF chặn (`>= 50000`). |
| `TC-G05-TRG-05` | `04_1` (`xuất bản` Hạ trạng thái) | Âm | Thử hạ `Publication_Status = N'Draft'` trên `CRS001` (có `ENROLLMENT`) và `CRS002` (có `ENROLLMENT` + `AID004 Pending`). | Cả 2 đều bị chặn (`>= 50000`). |
| `TC-G05-TRG-06` | `04_1` (`xuất bản` Hạ trạng thái) | Dương | Trong `BEGIN TRAN`: hạ `CRS005` (`Published` có 0 `ENROLLMENT`, 0 `FINANCIAL_AID`, và `USR010` vẫn dạy `CRS005` cho `ORG004`) về `N'Draft'`. | Thành công (`Publication_Status = N'Draft'`). |
| `TC-G05-TRG-07` | `04_1` (`COURSE Org`) | Âm | `UPDATE dbo.COURSE SET Organization_ID = 'ORG005' WHERE Course_ID = 'CRS001'` (`ORG005` chưa có Coordinator). | Bị trigger kiểm tra TVF chặn (`>= 50000`). |
| `TC-G05-TRG-08` | `04_1` (`Lecturer Lock`) | Âm | `UPDATE dbo.COURSE SET Lecturer_ID = 'USR008' WHERE Course_ID = 'CRS001'` (`CRS001` đã có `SUBMISSION` chấm bởi `USR007`; `ORG001` vẫn còn `CRS004` do `USR007` dạy). | Bị chặn do đã có bài tự luận đã chấm thuộc giảng viên cũ (`>= 50000`). |
| `TC-G05-TRG-09` | `04_1` (`COURSE điều phối viên`) | Âm | (1) `UPDATE dbo.COURSE SET Lecturer_ID = 'USR011' WHERE Course_ID = 'CRS005'` (`ORG004` chỉ có `CRS005` do Coordinator `USR010` dạy); (2) tạo tổ chức tạm `ORGT01` + khóa nháp duy nhất `CRST02` dạy bởi `USR011`, gắn Coordinator `USR011`, rồi `DELETE CRST02`; (3) tạo `ORGT03` có 2 khóa nháp của `USR011` (`2026-09-01` và `2026-09-05`), gắn Coordinator `Start_Date = 2026-09-02`, rồi xóa khóa sớm `2026-09-01` làm `MIN(Creation_Date) > Coordinator_Start_Date`. | Cả 3 thao tác đều bị chặn bởi `điều phối viên` (`>= 50000`). |
| `TC-G05-TRG-10` | `04_1` (`ORGANIZATION điều phối viên`) | Dương | Trong `BEGIN TRAN`: thêm khóa nháp `CRST03` (`ORG005`, `USR011`, `'2026-09-01'`) rồi gắn `ORG005` Coordinator `USR011` với `Coordinator_Start_Date = '2026-09-01'` (biên `= MIN(Creation_Date)`). | Thành công (`Coordinator_ID = 'USR011'`). |
| `TC-G05-TRG-11` | `04_1` (`ORGANIZATION điều phối viên`) | Âm | Gắn `ORG001` Coordinator `USR011` (chưa làm Coordinator ở đâu và không dạy khóa nào của `ORG001`, tránh đụng `UQ_ORGANIZATION_Coordinator` 2601), và thử `INSERT` thẳng `ORGANIZATION` mới có `Coordinator_ID` khác `NULL`. | Cả 2 đều bị `điều phối viên` chặn (`>= 50000`). |
| `TC-G05-TRG-12` | `04_1` (`ORGANIZATION điều phối viên`) | Âm | Gắn `ORG005` Coordinator `USR011` (`CRS007` tạo ngày `2026-09-05`) với `Coordinator_Start_Date = '2026-09-04'` (`< MIN(Creation_Date)`). | Bị `điều phối viên` chặn (`>= 50000`). |
| `TC-G05-TRG-13` | `04_1` (`ORGANIZATION điều phối viên`) | Âm | `UPDATE dbo.ORGANIZATION SET Coordinator_ID = NULL, Coordinator_Start_Date = NULL WHERE Organization_ID = 'ORG001'` (`ORG001` đang có khóa `Published`). | Bị `điều phối viên` chặn (`>= 50000`). |

### 2.3 Stored Procedures Mục 2.1 (`G05-SP21` — `05_1_procedures_g05.sql`) & Dữ liệu Mẫu (`G05-DAT`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G05-SP21-01` | `05_1` (`sp_Insert_Course`) | Dương | Gọi `EXEC dbo.sp_Insert_Course 'CRST10', N'Khóa test 2.1', N'Mô tả hợp lệ', 0.6500, 'ORG005', 'USR011', NULL`. | Chèn được `CRST10` với `Publication_Status = N'Draft'` và `Creation_Date = CAST(GETDATE() AS DATE)`. |
| `TC-G05-SP21-02` | `05_1` (`sp_Insert_Course`) | Âm | Lần lượt gọi với: mã trùng `'CRS001'`, mã chứa khoảng trắng `'CRS 99'`, tên rỗng `N'   '`, `Passing_Score = 1.5000`, `Organization_ID = 'ORG999'`, `Lecturer_ID = 'USR999'`. | Cả 6 lần gọi đều ném lỗi validation cụ thể (`>= 50000`). |
| `TC-G05-SP21-03` | `05_1` (`sp_Update_Course`) | Dương | Gọi `sp_Update_Course` cập nhật tên + chuyển `CRS006` từ `'Draft'` sang `'Published'`. | `CRS006` cập nhật đủ tên mới và `Publication_Status = N'Published'`. |
| `TC-G05-SP21-04` | `05_1` (`sp_Update_Course`) | Âm | (1) Xuất bản `'CRS007'` qua `sp_Update_Course`; (2) gọi với `'CRS999'`; (3) hạ `'CRS001'` về `'Draft'`. | Cả 3 đều bị chặn (`>= 50000`); ca `'CRS007'` báo chi tiết thiếu từ TVF. |
| `TC-G05-SP21-05` | `05_1` (`sp_Delete_Course`) | Dương | Trong `BEGIN TRAN`: gọi `EXEC dbo.sp_Delete_Course 'CRS006'` (khóa `'Draft'` đủ hết 9 bảng con/đích: `PREREQUISITE`, `SECTION`, `LECTURE`, `LECTURE_MATERIAL`, `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION`). | Xóa trọn chuỗi từ lá lên gốc không lỗi; 0 dòng còn lại mang `Course_ID = 'CRS006'`. |
| `TC-G05-SP21-06` | `05_1` (`sp_Delete_Course`) | Âm | Gọi `EXEC dbo.sp_Delete_Course 'CRS001'` (`Published` + tiên quyết + có ghi danh). | Bị chặn theo chính sách chỉ xóa `'Draft'` (`>= 50000`). |
| `TC-G05-SP21-07` | `05_1` (`sp_Delete_Course`) | Âm | (1) Gọi `sp_Delete_Course 'CRS999'`; (2) tạo Draft `'CRST20'` và `PREREQUISITE ('CRS007', 'CRST20')` rồi gọi `sp_Delete_Course 'CRST20'`. | Cả 2 đều bị chặn (`>= 50000`); ca `'CRST20'` báo khóa đích `'CRS007'` đang phụ thuộc. |
| `TC-G05-SP21-08` | `05_1` (`sp_Delete_Course`) | Âm | Tạo tổ chức tạm `ORGT21` + khóa Draft `'CRST22'` (`USR011`), gắn Coordinator `USR011` cho `ORGT21`, rồi gọi `sp_Delete_Course 'CRST22'`. | Bị chặn bởi chính sách bảo vệ `điều phối viên` (`>= 50000`). |
| `TC-G05-DAT-01` | `06_4` & `06_9` | Dương | Kiểm trạng thái cuối `ORGANIZATION`/`COURSE` và quét số dòng trên toàn bộ **25 bảng** thuộc `dbo`. | Mọi bảng trong 25 bảng đều có `>= 5` dòng (`CRS001..005` `Published`, `CRS006..007` `Draft`, `ORG001..004` có Coordinator, `ORG005` `NULL`). |

### 2.4 Giao diện Web Mục 3.1 (`G05-UI31` — Thao tác Trình duyệt / API)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G05-UI31-01` | `app/` (Mục 3.1) | Dương | Mở màn hình Tạo khóa học, nhập hợp lệ `CRSU01`, `Passing_Score = 0.7`, chọn `ORG005`, `USR011` → nhấn Lưu. | Gọi `POST /api/courses` → `sp_Insert_Course`; tạo xong xuất hiện dòng mới ở danh sách với trạng thái `Draft`. |
| `TC-G05-UI31-02` | `app/` (Mục 3.1) | Âm | Nhập mã có dấu cách `'CRS U1'`, `Passing_Score = 1.5`, hoặc để trống mô tả → nhấn Lưu. | API trả HTTP 400 với thông báo lỗi cụ thể từ `sp_Insert_Course` hiển thị ngay cạnh trường/banner (không báo chung chung). |
| `TC-G05-UI31-03` | `app/` (Mục 3.1) | Dương | Mở chỉnh sửa `CRS006`, đổi trạng thái sang `Published` → nhấn Lưu; xem Checklist Xuất bản của `CRS007`. | `CRS006` xuất bản thành công; `CRS007` hiển thị Checklist 4 lỗi từ `ufn_Course_Publish_Violations`. |
| `TC-G05-UI31-04` | `app/` (Mục 3.1) | Âm | Mở `CRS007` hoặc khóa `CRSU01` chưa đủ điều kiện, chọn `Published` → nhấn Lưu. | Trả HTTP 400 liệt kê từng điều kiện thiếu từ `sp_Update_Course`/TVF; dữ liệu DB giữ nguyên `Draft`. |
| `TC-G05-UI31-05` | `app/` (Mục 3.1) | Dương | Chọn `CRSU01` (vừa tạo ở UI31-01) → nhấn Xóa → xác nhận trên modal. | Gọi `DELETE /api/courses/CRSU01` → `sp_Delete_Course`; khóa học biến mất khỏi bảng. |
| `TC-G05-UI31-06` | `app/` (Mục 3.1) | Âm | Thử nhấn Xóa trên `CRS001` (`Published`) → xác nhận trên modal. | API trả HTTP 400 nêu lý do không được xóa khóa đã xuất bản/đang là tiên quyết; bản ghi giữ nguyên. |

---

## 3. Bộ Kiểm thử của Hà Văn Nhâm (`sql/test_g04.sql` + `sql/demo.sql`)

### 3.1 DDL Nhóm 1 (13 Bảng — `G04-DDL` — `01_1_tables_g04.sql`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G04-DDL-01` | `01_1_tables_g04` | Dương | Truy vấn `sys.tables`, `sys.foreign_keys` (kiểm `delete_referential_action = 0` và `update_referential_action = 0`) và `sys.indexes` (`UQ_ORGANIZATION_Coordinator`). | Đủ 13 bảng `[USER]`..`LECTURE`; toàn bộ FK đặt `NO ACTION`; `UQ_ORGANIZATION_Coordinator` là Filtered Unique Index (`has_filter = 1`, `is_unique = 1`). |
| `TC-G04-DDL-02` | `01_1` (`UQ_ORGANIZATION`) | Dương & Âm | (1) Chèn 2 tổ chức tạm đều có `Coordinator_ID = NULL, Coordinator_Start_Date = NULL`; (2) chèn tổ chức cặp lệch `(Coordinator_ID <> NULL, Coordinator_Start_Date = NULL)`; (3) gắn `Coordinator_ID = 'USR007'` cho `ORG005` đã có khóa tạm dạy bởi `USR007`. | (1) Thành công (cho phép nhiều `NULL`); (2) lỗi `CHECK` `Msg 547`; (3) lỗi Filtered Unique Index `Msg 2601`. |
| `TC-G04-DDL-03` | `01_1` (`CHECK` 13 bảng) | Âm | Kiểm từng `CHECK` của Nhóm 1: `User_ID` rỗng / có khoảng trắng, `Email` sai (`'bad@@a.b'`), `Role = N'Guest'`, `Full_Name` rỗng, `PhoneNo` có dấu cách, `LECTURER.Experience = -1`, `COURSE.Passing_Score = 1.2`, `PREREQUISITE` tự nối `('CRS006','CRS006')`, `ENROLLMENT.Enrollment_Type` & `Academic_Status` sai enum, `CERTIFICATE.Verify_URL = 'ftp://bad.url'`, `SECTION.Section_Order = 0`, `LECTURE.Duration = 0`. | Tất cả 14 phép thử đều ném `ERROR_NUMBER() = 547` kèm thông báo `CHECK constraint` (`LIKE N'%CHECK%'`). |
| `TC-G04-DDL-04` | `01_1` (`UNIQUE`) | Âm | Chèn trùng `UserName = 'an.nguyen'`, trùng `Email = 'an.nguyen@hcmut.edu.vn'`, và trùng `CERTIFICATE (USR001, CRS001)`. | Cả 3 đều bị `UNIQUE constraint` chặn với `ERROR_NUMBER() = 2627`. |

### 3.2 Toàn bộ 5 Views (`G04-VW` — `03_views.sql`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G04-VW-01` | `03_views` (`V_QUIZ`) | Dương | Truy vấn `dbo.V_QUIZ`. | Trả đúng 6 dòng quiz; mọi dòng thỏa `Close_Time = Deadline` (`ASM001` là `2026-10-15 23:59:00`). |
| `TC-G04-VW-02` | `03_views` (`V_VIEWS_LECTURE`) | Dương | Truy vấn `dbo.V_VIEWS_LECTURE`. | Trả 16 dòng: 14 dòng mang `N'Completed'` (`Progress = 100`) và đúng 2 dòng mang `N'In_Progress'` (`(USR004, LEC001)` và `(USR001, LEC003)`). |
| `TC-G04-VW-03` | `03_views` (`V_STUDENT_STATS`) | Dương | (1) Kiểm 6 học viên mẫu trong `V_STUDENT_STATS`; (2) thêm tạm học viên `'USRT01'` (0 ghi danh) trong `BEGIN TRAN`. | Khớp tuyệt đối `(3,1), (2,1), (2,2), (2,0), (2,2), (1,0)`; học viên `'USRT01'` trả `(0, 0)` nhờ `LEFT JOIN`. |
| `TC-G04-VW-04` | `03_views` (`V_ANSWER/ATTEMPT_EXPECTED`) | Dương | Đối chiếu `ANSWER.Earned_Score <> V_ANSWER_EXPECTED.Expected_Earned_Score` và `ATTEMPT.Score <> V_ATTEMPT_EXPECTED.Expected_Score`. | Số dòng sai lệch = `0` trên cả 17 `ANSWER` và 9 `ATTEMPT`. |

### 3.3 Triggers Mục 2.2.2, câu trả lời, lượt làm quiz (`04_2_triggers_g04.sql`) & Dữ liệu Pha `06_1`/`06_6`

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G04-TRG222-01` | `04_2` (Dây chuyền 2.2.2) | Dương | Trong `BEGIN TRAN`: tạo lượt mới `('ASM003', 'USR001', 1, '2026-09-10 10:00:00', NULL)`, chèn 2 `ANSWER`, rồi lần lượt chọn Q1 `#2` → Q2 `#1` (thiếu) → thêm `#2` (đủ `#1,#2`) → thêm `#3` (thừa) → xóa `#3` → **`UPDATE ANSWER_OPTION` Q1 `#2 -> #3` (sai) rồi `#3 -> #2` (đúng)** → xóa `ANSWER` Q1. | Điểm tự động biến thiên chuẩn xác qua 2 tầng trên cả `INSERT`/`UPDATE`/`DELETE`: `0.00 → 4.00 → 4.00 → 10.00 → 4.00 → 10.00 → 6.00 → 10.00 → 6.00`; không tự đổi `Academic_Status`. |
| `TC-G04-TRG222-02` | `04_2` (Value Guard `Earned_Score`) | Âm | Thử `INSERT ANSWER` chèn trực tiếp `Earned_Score = 9.00` và `UPDATE dbo.ANSWER SET Earned_Score = 99.00` trên lượt chưa nộp `(ASM005, USR004, 1)`. | Cả 2 bị guard đối chiếu `V_ANSWER_EXPECTED` chặn (`>= 50000`). |
| `TC-G04-TRG222-03` | `04_2` (Value Guard `Score`) | Âm | Thử `INSERT ATTEMPT` mang sẵn `Score = 10.00` (chưa có câu trả lời) và `UPDATE dbo.ATTEMPT SET Score = 99.00` trên `(ASM005, USR004, 1)`. | Cả 2 bị guard đối chiếu `V_ATTEMPT_EXPECTED` chặn (`>= 50000`). |
| `TC-G04-TRG16-01` | `04_2` (`câu trả lời` Khóa sau nộp) | Âm | (1–2) Trên lượt đã nộp `(ASM001, USR001, 2)`: thử `INSERT`/`DELETE` `ANSWER_OPTION`; (3) tạo lượt tạm `('ASM003','USR001',1)` chỉ làm Q1 rồi nộp, sau đó thử `INSERT ANSWER` Q2; (4) thử gỡ nộp `UPDATE ATTEMPT SET Submit_Time = NULL` trên `(ASM001, USR001, 2)` *(các thao tác `DELETE`/`UPDATE PK` trên `ANSWER` đã có `ANSWER_OPTION` được chặn ở tầng FK `NO ACTION`)*. | Toàn bộ 4 thao tác vi phạm câu trả lời đều bị trigger chặn (`>= 50000`). |
| `TC-G04-TRG16-02` | `04_2` (`Single_Choice`) | Âm | (1) Chèn thêm lựa chọn `#2` vào Q1 (`Single_Choice`) của `(ASM005, USR004, 1)` vốn đã có `#1`; (2) chèn gộp 2 lựa chọn cùng lúc (`#1`, `#2`) vào Q1 (`Single_Choice`) của lượt mới `('ASM003', 'USR001', 1)` để kiểm xử lý set-based. | Cả 2 trường hợp (đơn dòng & đa dòng) đều bị chặn (`>= 50000`). |
| `TC-G04-TRG16-03` | `04_2` (`câu trả lời` Rỗng khi nộp) | Âm | Tạo lượt `('ASM003', 'USR001', 1)` và 1 dòng `ANSWER` Q1 **không có `ANSWER_OPTION`**, rồi thử `UPDATE ATTEMPT SET Submit_Time = '2026-09-10 10:15:00'`. | Bị chặn khi nộp bài (`>= 50000`). |
| `TC-G04-TRG11-01` | `04_2` (`lượt làm quiz` Điều kiện & Lượt) | Âm | Thử `INSERT ATTEMPT` cho: `USR004` ở `CRS001` (`Dropped`), `USR001` ở `CRS001` (`Completed`), `USR006` ở `ASM001` (chưa ghi danh), và `('ASM005', 'USR004', 4)` (vượt `Max_Attempts = 3`). | Cả 4 đều bị chặn (`>= 50000`). |
| `TC-G04-TRG11-02` | `04_2` (`Start_Time`) | Âm | Thử `Start_Time < Enrollment_Date` (`'2026-09-03 23:59:59'` cho `USR001/ASM003`), `Start_Time < Open_Time` (`'2026-09-12 07:59:59'` cho `USR001/ASM007` dù `>= Enrollment_Date`), và `Start_Time = Deadline` (`'2026-11-15 23:59:00'`). | Cả 3 đều bị chặn (`>= 50000`). |
| `TC-G04-TRG11-03` | `04_2` (`DATEADD`, Direct-Submit & PK) | Âm & Dương | Trên `(ASM005, USR004, 1)` (`Start_Time = 09:00:00`, `Duration = 40`): thử nộp `09:40:01` (lố 1 giây → âm), nộp `09:40:00` (đúng biên → dương); tạo lượt sát `Deadline` `ASM003` thử nộp `> Deadline` (lố 1 giây → âm); thử đổi `Attempt_Order` (khóa PK → âm); và thử `INSERT ATTEMPT` thẳng với `Submit_Time IS NOT NULL` (âm). | 4 ca âm bị chặn (`>= 50000`), ca biên `09:40:00` nộp thành công (chứng minh dùng `DATEADD`, không dùng `DATEDIFF`). |
| `TC-G04-DAT-01` | `06_1` & `06_6` | Dương | Kiểm số dòng `[USER]` (16), `USER_PHONE` (6), `STUDENT` (6), `LECTURER` (5), `LECTURER_DEGREE` (7), `[ADMIN]` (5), `ATTEMPT` (9), `ANSWER` (17), `ANSWER_OPTION` (25); 0 `USER` thiếu lớp con `8A`; khớp điểm cả 9 `ATTEMPT` với Bảng 3.1. | Khớp 100% số dòng, toàn phần `8A` và điểm `ATTEMPT.Score`. |
| `TC-G04-DEMO-01` | `sql/demo.sql` | Dương | Chạy `npm run db -- demo`, sau đó chạy lại `npm run test:db`. | `demo.sql` kết thúc `Done.` không dừng lỗi giữa chừng; cả 81 SQL TC vẫn giữ nguyên `81/81 PASS` (không sót dữ liệu rác). |

---

## 4. Bộ Kiểm thử của Nguyễn Thanh Nguyên (`sql/test_g02.sql`)

### 4.1 DDL Nhóm 2 (12 Bảng — `G02-DDL` — `01_2_tables_g02.sql`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G02-DDL-01` | `01_2_tables_g02` | Dương | Kiểm 12 bảng từ `LECTURE_MATERIAL`..`FINANCIAL_AID` tồn tại, mọi FK đặt `NO ACTION`, `ANSWER.Earned_Score` và `ATTEMPT.Score` là `DECIMAL(6,2) NOT NULL DEFAULT 0`, và tồn tại `UQ_FINANCIAL_AID_Student_Course`. | Đủ 12 bảng, thuộc tính 2 cột dẫn xuất & toàn bộ FK khớp đặc tả. |
| `TC-G02-DDL-02` | `01_2` (`CHECK` 12 bảng) | Âm | Kiểm từng nhánh `CHECK`: `LECTURE_MATERIAL` link sai; `VIEWS_LECTURE` (`Progress = 101`, lệch `100/NULL`, lệch `50/Date`); `ASSESSMENT` (`Deadline <= Creation_Date`, `Passing_Grade > Max_Score`, `Weight = 0`); `QUIZ` (`Duration = 0`, `Max_Attempts = 0`); `ASSIGNMENT` (`Allow_Late = 0` có phạt, `Allow_Late = 1` phạt `0`); `ATTEMPT` (`Attempt_Order = 0`, `Score < 0`); `QUESTION` (`Question_Order = 0`, `Points = 0`, sai enum); `QUESTION_OPTION` (`Option_Order = 0`); `SUBMISSION` (`Submission_Order = 0`, link sai, `Grading_Date < Submit_Time`, chấm thiếu `Lecturer_ID`); `FINANCIAL_AID` cả 4 kiểu vi phạm 3 nhánh. | Toàn bộ 25 phép thử đều ném `ERROR_NUMBER() = 547` kèm thông báo `CHECK constraint` (`LIKE N'%CHECK%'`). |
| `TC-G02-DDL-03` | `01_2` (`UNIQUE FA`) | Âm | Chèn `FINANCIAL_AID` thứ hai cho cùng cặp `('USR002', 'CRS001')`. | Bị `UQ_FINANCIAL_AID_Student_Course` chặn (`Msg 2627`). |

### 4.2 Triggers Mục 2.2.1 & RB Liên Bảng (`G02-TRG*` — `04_3_triggers_g02.sql` + Data `06_2`/`06_5`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G02-TRG221-01` | `04_3` (`ENROLLMENT` Hợp lệ) | Dương | Trong `BEGIN TRAN`: (1) ghi danh `('USR006', 'CRS001', '2026-09-15', N'Paid')`; (2) ghi danh `('USR003', 'CRS004', '2026-09-15', N'Paid')` (đã xong `CRS001` diện `Audit`). | Cả 2 chèn thành công với `Academic_Status = N'In_Progress'` (học viên `Audit` hoàn thành `CRS001` vẫn thỏa điều kiện tiên quyết tiên quyết). |
| `TC-G02-TRG221-02` | `04_3` (`Draft`) | Âm | Ghi danh `USR003` (đã hoàn thành tiên quyết `CRS002`) vào khóa `'CRS006'` (`Draft`) để tách biệt tuyệt đối xuất bản với tiên quyết. | Bị trigger 2.2.1 chặn (`>= 50000`). |
| `TC-G02-TRG221-03` | `04_3` (Tiên quyết & Set-based) | Âm | (1–3) Ghi danh `CRS004` cho `USR006` (chưa học `CRS001`), cho `USR004` (`CRS001` đang `Dropped`), và ghi danh `CRS005` cho `USR001` (xong `CRS001` nhưng thiếu `CRS003`); (4) `INSERT` đa dòng trộn 1 dòng hợp lệ `('USR006','CRS001')` + 1 dòng thiếu tiên quyết `('USR006','CRS004')` (kiểm set-based). | Cả 4 đều bị `tiên quyết` chặn (`>= 50000`). |
| `TC-G02-TRG221-04` | `04_3` (`Financial_Aid`) | Âm & Dương | Âm: ghi danh `Financial_Aid` khi dùng `AID004 Pending` (`USR004/CRS002`), `AID005 Rejected` (`USR005/CRS001`), không có hồ sơ (`USR006/CRS001`), `Enrollment_Date < Decision_Date` (`'2026-09-09' < '2026-09-10'`), và **lách hỗ trợ tài chính qua `UPDATE`**: chèn `Paid` cho `('USR004','CRS002')` rồi `UPDATE Enrollment_Type = N'Financial_Aid'`. Dương: biên `Enrollment_Date = Decision_Date` (`'2026-09-10'`). | 5 ca âm bị chặn (`>= 50000`), ca biên `=` thành công. |
| `TC-G02-TRG221-05` | `04_3` (`ENROLLMENT`) | Âm | (1) `INSERT` thẳng `Academic_Status = N'Completed'`; (2) chuyển `('USR006', 'CRS002')` sang `Completed` khi rớt `ASM003`; (3) đảo ngược `Completed -> In_Progress` trên `('USR003', 'CRS001')` (`Audit`, không có chứng chỉ — tách biệt với `TRG221-06`); (4) đảo `Dropped -> In_Progress` trên `('USR004', 'CRS001')`; (5) đổi `Student_ID` (`UPDATE` PK). | Toàn bộ 5 ca âm bị chặn (`>= 50000`), riêng ca (2) gọi hàm 2.4b và nêu lỗi học thuật. |
| `TC-G02-TRG221-06` | `04_3` (`hoàn thành/chứng chỉ` Khóa chứng chỉ) | Âm | Trên `('USR001', 'CRS001')` đã có `CRT001`: thử `UPDATE` (`Enrollment_Type = N'Audit'`, `Academic_Status = N'Dropped'`) và `DELETE FROM dbo.ENROLLMENT`. | Toàn bộ `UPDATE` và `DELETE` đều bị khóa (`>= 50000`). |
| `TC-G02-TRG14-01` | `04_3` (`FINANCIAL_AID` Chiều ngược) | Âm & Dương | Trên `AID001` (`USR002/CRS001`, đã gắn `ENROLLMENT Financial_Aid`): thử chuyển `Rejected`, lùi `Decision_Date = '2026-09-04'`, hoặc `DELETE`. Dương: `DELETE AID005` (`Rejected`, không có ghi danh tham chiếu). | 3 ca trên `AID001` bị chặn (`>= 50000`); xóa `AID005` thành công. |
| `TC-G02-TRG08-01` | `04_3` (`PREREQUISITE` CTE) | Âm | (1) Trên 3 khóa chưa có ghi danh (`CRS006`, `CRS005`, `CRS007`), tạo chuỗi `CRS006 -> CRS005 -> CRS007`, sau đó chèn `('CRS007', 'CRS006')` khép chu trình 3 tầng; (2) chèn `('CRS004', 'CRS002')` khi `CRS004` đã có ghi danh. | Cả 2 đều bị chặn (`>= 50000`). |
| `TC-G02-TRG09-01` | `04_3` (`VIEWS_LECTURE tiến độ học liệu`) | Âm & Dương | Âm: `('USR006', 'LEC001')` (chưa ghi danh), `('USR004', 'LEC002')` (`Dropped`), `('USR001', 'LEC007', 100, '2026-09-11')` (`< Enrollment_Date '2026-09-12'`). Dương: `Completion_Date = '2026-09-12'`. | 3 ca âm bị chặn (`>= 50000`), ca biên `=` thành công. |
| `TC-G02-TRG02-01` | `04_3` (`SECTION` & `LECTURE`) | Âm & Dương | Âm: (1) thêm tuần tạm không con trên `CRS006` rồi sửa `Section_Order`; (2) đổi `Course_ID` của `LEC009`; (3) xóa `LECTURE_MATERIAL` rồi xóa bài giảng duy nhất `'LEC008'` của khóa `Published` `'CRS005'`. Dương: thêm tuần mới `(CRS001, 3)` + bài giảng `'LECT01'` trên `CRS001` (`Published`). | 3 ca âm bị chặn (`>= 50000`), ca dương thêm học liệu vào khóa `Published` thành công. |
| `TC-G02-DAT-01` | `06_2` & `06_5` | Dương | Kiểm số dòng các bảng do Nguyên tạo dữ liệu: `ORGANIZATION` (5), `COURSE` (7), `PREREQUISITE` (5), `SECTION` (9), `LECTURE` (9), `LECTURE_MATERIAL` (10), `FINANCIAL_AID` (5), `VIEWS_LECTURE` (16), và 10 dòng `ENROLLMENT` Đợt 1 đều có mặt. | Khớp 100% số dòng theo `SAMPLE_DATA_CONTRACT.md`. |

---

## 5. Bộ Kiểm thử của Nguyễn Hữu Duy (`sql/test_g01.sql` + Web App 3.2)

### 5.1 Triggers 9 Bảng `04_4_triggers_g01.sql` (`8A`, `câu hỏi/phương án, thời gian QUIZ, lượt làm quiz phía QUIZ, tổng điểm câu hỏi, tổng trọng số`, Rubric Lock)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G01-TRG8A-01` | `04_4` (`8A USER`) | Âm | Chèn `STUDENT` cho `USR007` (`Lecturer`), `LECTURER` cho `USR001` (`Student`), `[ADMIN]` cho `USR001` (`Student`), và đổi `Role` của `USR001` sang `Lecturer` khi đã có dòng `STUDENT`. | Cả 4 đều bị `8A` chặn (`>= 50000`). |
| `TC-G01-TRG8A-02` | `04_4` (`8A ASSESSMENT`) | Âm | Trên khóa `Draft` `CRS006` (không bị Rubric Lock): chèn `QUIZ` cho `ASM010` (`Assignment`), chèn `ASSIGNMENT` cho `ASM011` (`Quiz`), và đổi `Assessment_Type` của `ASM011` sang `Assignment` khi đã có dòng `QUIZ`. | Cả 3 đều bị `8A` chặn (`>= 50000`). |
| `TC-G01-TRG05-01` | `04_4` (`Quiz Time`) | Âm & Dương | Trên Draft `ASM011` (`Creation 2026-09-02 08:00`, `Deadline 2026-11-25 23:59`, `Dur = 20`): Âm: (1) `Open_Time = 2026-09-02 08:00:00` (`<= Creation`), (2) `Open_Time = 2026-11-25 23:40:00` (`+20m > Deadline`), (3) thu `ASM011.Deadline = 2026-09-10 08:19:59` (`< Open_Time + 20m`). Dương: biên `Open_Time = 2026-11-25 23:39:00` (`+20m = Deadline`). | 3 ca âm bị chặn (`>= 50000`), ca biên `DATEADD = Deadline` thành công. |
| `TC-G01-TRG17-01` | `04_4` (`Weight`) | Âm & Dương | Âm: (1) chèn thêm `ASMT01` (`Weight = 0.05`) vào `CRS006` (`Draft`, tổng đã `= 1.0`) vượt `1.0`; (2) hạ `ASM009.Weight = 0.80` trên `CRS005` (`Published`, 0 ghi danh). Dương: chèn `ASMT02` (`Weight = 0.40 < 1`) vào `CRS007` (`Draft`). | 2 ca âm bị chặn (`>= 50000`), ca dương trên `Draft` thành công. |
| `TC-G01-TRG12-01` | `04_4` (`Points`) | Âm | (1) Chèn thêm `QUESTION` #3 (`Points = 1.00`) vào `ASM011` (`CRS006` Draft, tổng đã `= Max_Score = 10`); (2) hạ `ASM011.Max_Score = 9.00` (nhỏ hơn tổng 10); (3) hạ `QUESTION` #1 của `ASM009` (`CRS005 Published`) từ `5.00` xuống `4.00`. | Cả 3 đều bị chặn (`>= 50000`). |
| `TC-G01-TRG04-01` | `04_4` (`Question/Opt`) | Âm | Trên `CRS006` Draft: (1) sửa `Question_Order` của câu tạm; (2) sửa `Option_Order` của phương án `#3` trên `ASM011` Q1; (3) đặt thêm `Is_Correct = 1` ở `Single_Choice`; (4) tạo Q3 `Multiple_Choice` có 2 đáp án đúng rồi hạ về `Single_Choice`; (5) trên `CRS005` `ASM009` Q1 (`Published`) xóa phương án đúng duy nhất `#1`. | Toàn bộ 5 phép thử đều bị chặn (`>= 50000`). |
| `TC-G01-TRGLK-01` | `04_4` (Rubric Lock & `Max_Attempts QUIZ`) | Âm & Dương | Âm (tách bạch khỏi câu hỏi/phương án, lượt làm quiz, tổng điểm câu hỏi, tổng trọng số): (1) cân lại `Weight` `ASM001`/`ASM002` thành `0.50/0.50` trong 1 lệnh (giữ `SUM = 1.0`), (2) sửa `Deadline` `ASM001`, (3) sửa `Max_Attempts = 3` trên `ASM007` (`CRS004` có ghi danh, 0 attempt — thuần Rubric Lock), (4) giảm `Max_Attempts = 1` trên `ASM001` (lượt làm quiz đã có 2 lượt thi), (5) sửa `Late_Penalty_Percent` `ASM002`, (6) cân lại `Points` `Q1/Q2` `ASM001` thành `5.00/5.00` trong 1 lệnh (giữ `SUM = 10.00`), (7) hoán đổi `Is_Correct` `#1↔#2` trên `ASM001` Q1 trong 1 lệnh (giữ đúng 1 đáp án đúng), (8) chèn `ASSESSMENT` mới vào `CRS001`. Dương: sửa `Assessment_Name` của `ASM001` và giảm `ASM009.Max_Attempts = 1` trên `CRS005` (0 ghi danh, 0 lượt thi). | Toàn bộ 8 ca khóa thang điểm/`lượt làm quiz` bị chặn (`>= 50000`), 2 ca dương thành công. |

### 5.2 Stored Procedures Mục 2.3 (`G01-SP23A/B` — `05_2_procedures_g01.sql`) & Dữ liệu `06_3`

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G01-SP23A-01` | `05_2` (`sp_Search_Courses`) | Dương | Gọi `EXEC dbo.sp_Search_Courses` với toàn bộ tham số mặc định (`NULL`), hứng vào bảng kết quả đúng 11 cột. | Trả đúng **7 dòng** theo thứ tự `Creation_Date DESC, Course_ID ASC` (`CRS007` đầu bảng, `CRS001` cuối bảng) với `Enrolled_Count` khớp: `CRS001=4, CRS002=4, CRS003=2, CRS004=2, CRS005..007=0`. |
| `TC-G01-SP23A-02` | `05_2` (`sp_Search_Courses`) | Dương & Biên | (1) Lọc kết hợp `@Keyword = N'SQL', @Organization_ID = 'ORG001', @Publication_Status = N'Published', @Lecturer_ID = 'USR007'`; (2) lọc `@Keyword = N'Không tồn tại XYZ'`. | Ca (1) trả đúng 1 dòng `'CRS001'`; ca (2) trả 0 dòng, không lỗi. |
| `TC-G01-SP23B-01` | `05_2` (`sp_Stats_Courses_By_Org`) | Dương | Gọi `EXEC dbo.sp_Stats_Courses_By_Org` mặc định, hứng vào bảng 8 cột (`Organization_ID` .. `Pass_Rate_Percent`). | Trả đủ **5 tổ chức** (không bị nhân bản do `SECTION`/`ASSESSMENT`): `ORG001 (2,6,3,2,50.00)`, `ORG002 (2,4,2,2,50.00)`, `ORG003 (1,2,1,1,50.00)`, `ORG004 (1,0,0,0,0.00)`, `ORG005 (1,0,0,0,0.00)`. |
| `TC-G01-SP23B-02` | `05_2` (`sp_Stats_Courses_By_Org`) | Dương & Biên | (1) Gọi `@From_Date = '2026-09-12', @To_Date = '2026-09-30', @Min_Enrollments = 0`; (2) gọi `@Min_Enrollments = 3, @Min_Pass_Rate = 40.00`; (3) gọi lọc `WHERE` `@Organization_Keyword = N'Bách Khoa'`. | Ca (1) vẫn giữ đủ **5 tổ chức** (`LEFT JOIN` có điều kiện ngày trong `ON`), trong đó `ORG001` còn `2` ghi danh Đợt 2 (`CRS004`) và `ORG002..005` bằng `0`; ca (2) trả đúng `ORG001` và `ORG002`; ca (3) trả đúng 1 dòng `ORG001`. |
| `TC-G01-DAT-01` | `06_3_assessments` | Dương | Kiểm số dòng `ASSESSMENT (11 = 6Q/5A)`, `QUIZ (6)`, `ASSIGNMENT (5)`, `QUESTION (12)`, `QUESTION_OPTION (38)`, 0 thiếu lớp con `8A`, tổng `Weight = 1.0000` (`CRS001..006`) và `SUM(Points) = Max_Score` (6 Quiz). | Khớp 100% số dòng, toàn phần `8A` và tổng điểm/trọng số. |

### 5.3 Giao diện Web Mục 3.2 (`G01-UI32` — Thao tác Trình duyệt / API)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G01-UI32-01` | `app/` (Mục 3.2) | Dương | Mở trang Danh sách khóa học mặc định. | Gọi `GET /api/courses` → `sp_Search_Courses`; hiển thị đủ 7 khóa học cùng tên tổ chức, tên giảng viên, số ghi danh. |
| `TC-G01-UI32-02` | `app/` (Mục 3.2) | Dương | Nhập ô tìm kiếm `N'Python'` + lọc trạng thái `Published` + chọn tổ chức `ORG002`. | Truyền tham số xuống `sp_Search_Courses`; bảng cập nhật còn đúng `CRS002`. |
| `TC-G01-UI32-03` | `app/` (Mục 3.2) | Dương | Nhấn tiêu đề cột `Enrolled_Count` / `Passing_Score` nhiều lần để sắp xếp tăng/giảm. | Sắp xếp thực hiện tức thì phía **client** (không gửi tham số `@SortBy` vào SP 2.3a). |
| `TC-G01-UI32-04` | `app/` (Mục 3.2) | Dương | Nhấn nút Tạo mới / Sửa / Xuất bản từ bảng danh sách. | Mở đúng màn/form Mục 3.1 + Checklist Xuất bản (nếu là `Draft` như `CRS007` thì hiển thị đủ 4 mục còn thiếu). |
| `TC-G01-UI32-05` | `app/` (Mục 3.2) | Dương & Âm | Nhấn Xóa trên dòng `CRS006` (sau khi thử trên bản sao/môi trường test) và trên `CRS001`. | Gọi `sp_Delete_Course`; ca lỗi trả thông báo tiếng Việt rõ lý do ngay trên bảng. |
| `TC-G01-UI32-06` | `app/` (Mục 3.2) | Biên | Nhập từ khóa không khớp (`"XYZ999"`) rồi nhấn Đặt lại bộ lọc. | Hiển thị trạng thái rỗng rõ ràng; nhấn Đặt lại khôi phục đủ 7 khóa học. |

---

## 6. Bộ Kiểm thử của Ngô Gia Bảo (`sql/test_g03.sql` + Web App 3.3)

### 6.1 Functions & Triggers `CERTIFICATE` / `SUBMISSION` (`02_functions`, `04_5_triggers_g03`, `06_7`)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G03-FN-01` | `02_functions` (`ufn_Effective_Grade`) | Dương & Biên | Gọi với `ASM002` đúng hạn (`8.00`, `'2026-09-10 23:59:00'`), `ASM002` muộn 20% (`10.00`, `'2026-09-11 08:00:00'`), `ASM008` muộn 25% (`8.00`, `'2026-09-21 09:00:00'`), `ASM004` phạt 0%, và các tham số sai (`NULL`, `'ASM999'`, `-0.01`). | Lần lượt trả `8.00`, `8.00`, `6.00`, `9.00`; tham số sai trả giá trị canh `-1.00`. |
| `TC-G03-FN24A-01` | `02_functions` (`2.4a ufn_Calc_Final_Score`) | Dương | Gọi `dbo.ufn_Calc_Final_Score` cho toàn bộ **10 cặp ghi danh** trong `SAMPLE_DATA_CONTRACT.md` §3.2 (`USR001..USR006`). | Khớp tuyệt đối 10/10 kết quả (`0.9400, 0.8800, 0.6600, 0.9000, 0.9500, 0.9100, 0.2000, 0.0000, 0.3000, 0.0000`). |
| `TC-G03-FN24A-02` | `02_functions` (`2.4a` Sentinel) | Biên | Gọi với `(NULL, 'CRS001')`, `('USR001', NULL)`, `('USR999', 'CRS001')`, `('USR001', 'CRS005')` (chưa ghi danh). | Cả 4 đều trả `-1.0000`. |
| `TC-G03-FN24B-01` | `02_functions` (`2.4b`) | Dương & Biên | Gọi `ufn_Check_Certificate_Eligible` cho: `('USR001', 'CRS001')`, `('USR003', 'CRS001')` (`Audit`), `('USR004', 'CRS001')` (`Dropped`), `('USR006', 'CRS002')` (trượt Quiz), `('USR004', 'CRS003')` (chưa hoàn tất), và `(NULL/'USR999'/'CRS005')`. | Trả đúng: `N'ELIGIBLE'`, `N'AUDIT_ONLY:...'`, lý do `Dropped`/trượt/chưa đạt cụ thể, và `N'INVALID:...'` cho đầu vào sai. |
| `TC-G03-TRG10-01` | `04_5` (`CERTIFICATE Audit`) | Âm | Thử chèn `CERTIFICATE` `'CRTT01'` cho `('USR003', 'CRS001')` (đã `Completed`, điểm `0.6600`, nhưng là `Audit`). | Bị chặn bởi `hoàn thành/chứng chỉ` (chỉ chấp nhận `2.4b = N'ELIGIBLE'`, `>= 50000`). |
| `TC-G03-TRG10-02` | `04_5` (`CERTIFICATE` Trạng thái) | Âm | Thử chèn `CERTIFICATE` cho `('USR006', 'CRS002')` (`In_Progress`), `('USR004', 'CRS001')` (`Dropped`), và `('USR001', 'CRS005')` (chưa ghi danh). | Cả 3 đều bị chặn (`>= 50000`). |
| `TC-G03-TRG10-03` | `04_5` (`CERTIFICATE` Biên giờ cùng ngày) | Âm & Dương | (1) Thử hạ `CRT001.Issue_Date` xuống `2026-09-06 16:29:59` (`< 16:30:00`); (2) hoàn thành đủ điều kiện cho `('USR001', 'CRS002')` với `CourseCompletionTime = 2026-09-21 16:30:00` trong 2 giao dịch độc lập: ca A thử cấp lúc `16:29:59` (sớm 1 giây), ca B cấp lúc `16:30:00` (đúng biên). | Cả 2 ca `16:29:59` (`UPDATE` & `INSERT`) bị chặn (`>= 50000`); ca `16:30:00` cấp chứng chỉ thành công. |
| `TC-G03-TRG10-04` | `04_5` (`CERTIFICATE UPDATE` Lock) | Âm | Thử `UPDATE dbo.CERTIFICATE` đổi `Certificate_ID`, `Student_ID`, hoặc `Course_ID` trên `'CRT001'`. | Cả 3 đều bị chặn (`>= 50000`). |
| `TC-G03-TRG13-01` | `04_5` (`SUBMISSION nộp/chấm bài tự luận`) | Âm | Thử 9 ca lỗi: nộp khi `Dropped` (`USR004/ASM002`), nộp khi `Completed` (`USR001/ASM002`), `Submit_Time < Enrollment_Date` (`USR001/ASM008` lúc `2026-09-11`), nộp muộn khi `Allow_Late = 0` (`ASM004` lố 1 giây), sai giảng viên chấm (`USR007` chấm `ASM006`), `Grade = 10.50 > Max_Score`, sửa `Content_Link` bài đã chấm `(ASM002, USR001, 2)`, sửa `Submit_Time` bài đã chấm `(ASM002, USR001, 2)`, và đổi `Submission_Order`. | Toàn bộ 9 ca âm đều bị trigger `nộp/chấm bài tự luận` chặn (`>= 50000`). |
| `TC-G03-TRG13-02` | `04_5` (`SUBMISSION` Chấm bài) | Dương | Trong `BEGIN TRAN`: giảng viên `USR009` chấm bài chưa chấm `(ASM006, USR004, 1)` với `Grade = 8.50, Feedback = N'Đạt', Grading_Date = '2026-09-25 14:00:00'`. | Cập nhật điểm thành công. |
| `TC-G03-DAT-01` | `06_7` | Dương | Kiểm số dòng `SUBMISSION` (9), `CERTIFICATE` (5), `ENROLLMENT` (12 gồm `6 Completed / 5 In_Progress / 1 Dropped`), và cặp `Audit` `('USR003', 'CRS001')` có `0 CERTIFICATE`. | Khớp 100% số dòng và vòng đời cuối Pha `06_7`. |

### 6.2 Giao diện Web Mục 3.3 (`G03-UI33` — Thống kê 2.3b, Hồ sơ 2.4a/2.4b & Chứng chỉ)

| Mã TC | Phần việc / File | Loại | Thao tác & Dữ liệu đầu vào | Kết quả kỳ vọng |
|---|---|---|---|---|
| `TC-G03-UI33-01` | `app/` (Mục 3.3) | Dương | Mở tab Thống kê tổ chức (mặc định). | Gọi `sp_Stats_Courses_By_Org`; hiện đủ 5 tổ chức kèm `ORG004`, `ORG005` (`0` ghi danh, `0.00%`). |
| `TC-G03-UI33-02` | `app/` (Mục 3.3) | Dương | Nhập `@From_Date = 2026-09-12`, `@To_Date = 2026-09-30`, `@Min_Enrollments = 2`. | Gọi `sp_Stats_Courses_By_Org` có tham số; lọc còn đúng `ORG001` (`2` ghi danh `CRS004`). |
| `TC-G03-UI33-03` | `app/` (Mục 3.3) | Dương | Chọn Hồ sơ học viên `USR001` trên `CRS001`, `USR003` trên `CRS001`, và `USR006` trên `CRS002`. | Hiển thị `Final_Score` (`2.4a`: `0.9400`, `0.6600`, `0.2000`) và badge `2.4b` (`ELIGIBLE`, `AUDIT_ONLY`, lý do trượt `ASM003`). |
| `TC-G03-UI33-04` | `app/` (Mục 3.3) | Âm | Trên hồ sơ `('USR006', 'CRS002')` nhấn nút **Hoàn thành khóa học**; trên `('USR003', 'CRS001')` nhấn **Cấp chứng chỉ**. | Trả HTTP 400 hiển thị thông báo cụ thể từ `hoàn thành/chứng chỉ` / `2.4b`; dữ liệu DB không đổi. |
| `TC-G03-UI33-05` | `app/` (Mục 3.3) | Dương | (Trên môi trường test hoặc cặp đủ điều kiện chưa cấp chứng chỉ) nhấn **Hoàn thành khóa học** rồi **Cấp chứng chỉ**. | Trigger `hoàn thành/chứng chỉ` chạy sạch; `Academic_Status = Completed`, `V_STUDENT_STATS` tăng và sinh mã `CERTIFICATE`. |
| `TC-G03-UI33-06` | `app/` (Mục 3.3) | Biên | Nhập `Min_Pass_Rate = 95.00` ở bộ lọc Thống kê 2.3b. | Hiển thị trạng thái không có tổ chức thỏa `HAVING` mà không crash giao diện. |
