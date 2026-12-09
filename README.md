# BTL2 — Hệ Quản trị CSDL & Ứng dụng LMS (CO2013 - Nhóm L01_6h50)

> **Nguồn chân lý duy nhất (Single Source of Truth):** Toàn bộ phân công, tiến độ checklist, bản đồ file SQL và quy ước kỹ thuật BTL 2 được kiểm soát tập trung tại file này và thư mục [`docs/`](docs/), thay thế hoàn toàn Google Sheet cũ.

---

## 1. Quyết định Kiến trúc Đã Chốt (21/11)

1. **Khớp 25 bảng của BTL 1 (`DB.pdf`):** Giữ nguyên đúng 25 bảng, khóa chính/khóa ngoại (tách riêng FK `STUDENT`/`COURSE` trên `CERTIFICATE`, không dùng FK kèm discriminator 8A), dùng `UQ_ORGANIZATION_Coordinator` (Filtered Unique Index) cho quan hệ `1:1` `COORDINATES`, và **chỉ vật lý hóa tối thiểu 2 cột dẫn xuất** (`ANSWER.Earned_Score`, `ATTEMPT.Score`) để đáp ứng yêu cầu trigger dây chuyền 2 tầng của Mục 2.2.2 (giải thích rõ trong mục *Điều chỉnh so với BTL 1* của báo cáo).
2. **Chốt lưu 2 cột dẫn xuất vật lý (`NOT NULL DEFAULT 0`):**
   - Lưu cột & trigger dây chuyền 2.2.2: `ANSWER.Earned_Score` → `ATTEMPT.Score` (bảo vệ theo giá trị bằng đối chiếu View `V_ANSWER_EXPECTED` và `V_ATTEMPT_EXPECTED`, không bypass theo người gọi).
   - Tính động (không lưu cột): `ENROLLMENT.Final_Score` (`dbo.ufn_Calc_Final_Score` — Hàm 2.4a dùng `CURSOR`), `STUDENT.Enrolled_Courses_Count` & `Completed_Courses_Count` (`dbo.V_STUDENT_STATS`), `QUIZ.Close_Time` (`dbo.V_QUIZ`), `VIEWS_LECTURE.Completion_Status` (`dbo.V_VIEWS_LECTURE`), cùng `dbo.ufn_Effective_Grade` và `dbo.ufn_Check_Certificate_Eligible` (Hàm 2.4b dùng `CURSOR`, trigger hoàn thành/chứng chỉ gọi lại).
3. **Chuẩn kiểu dữ liệu & Khóa ngoại:**
   - Khóa chính thực thể mạnh: `VARCHAR(20)` (cấm khoảng trắng/rỗng). Khóa riêng phần/thứ tự: `INT`.
   - Ngày thuần lịch (`DATE` — 6 cột): `Coordinator_Start_Date`, `COURSE.Creation_Date`, `Enrollment_Date`, `Completion_Date`, `Request_Date`, `Decision_Date`.
   - Mốc thời gian so sánh cùng ngày (`DATETIME2(0)` — 8 cột): `ASSESSMENT.Creation_Date`, `Deadline`, `QUIZ.Open_Time`, `ATTEMPT.Start_Time/Submit_Time`, `SUBMISSION.Submit_Time/Grading_Date`, `CERTIFICATE.Issue_Date`.
   - Tất cả khóa ngoại đặt `ON DELETE NO ACTION ON UPDATE NO ACTION` để tập trung chính sách xóa khóa `'Draft'` vào `sp_Delete_Course`.
4. **Phân biệt Chuyển trạng thái vs Bất biến trạng thái & TVF dùng chung:**
   - Mọi cận dưới + ràng buộc tổng (`Σ Weight = 1.0`, `Σ Points = Max_Score`, 8A `ASSESSMENT`, ≥1 `SECTION/LECTURE/ASSESSMENT/QUESTION`, ≥2 `QUESTION_OPTION`, đáp án đúng, Coordinator) gom về **1 nguồn duy nhất**: `dbo.ufn_Course_Publish_Violations(@Course_ID)`.
   - Khóa thang điểm (`ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION`) khi khóa `'Published'` đã có `ENROLLMENT`. Chuyển `ENROLLMENT` theo luồng một chiều `In_Progress → Completed | Dropped`.
5. **Nguyên tắc phân công đơn chủ sở hữu (`1 Phần việc được test = 1 File = 1 Chủ sở hữu`):**
   - Không dùng file SQL ghép nhiều người, không để 2 thành viên cùng viết trigger trên cùng một bảng, và tách dữ liệu mẫu `06_*` theo pha độc lập từng người.
   - Mỗi thành viên tự nghiệm thu toàn bộ phần việc của mình bằng bộ testcase tự động riêng (`sql/test_g01.sql` .. `sql/test_g05.sql`) khớp [`docs/TESTCASES.md`](docs/TESTCASES.md).

> Xem chi tiết DDL, signature thủ tục/hàm và danh mục trigger tại [`docs/SCHEMA_SPEC.md`](docs/SCHEMA_SPEC.md); dữ liệu mẫu tại [`docs/SAMPLE_DATA_CONTRACT.md`](docs/SAMPLE_DATA_CONTRACT.md); kịch bản kiểm thử từng thành viên tại [`docs/TESTCASES.md`](docs/TESTCASES.md).

---

## 2. Bản đồ File SQL Mô-đun (`scripts/run-sql.mjs` tự chạy theo thứ tự tên)

> Để 5 thành viên làm song song qua PR mà không xung đột ghi đè file, **mỗi file SQL có đúng 1 chủ sở hữu duy nhất** (`01_tables.sql` .. `06_sample_data.sql` giữ vai trò file mục lục đầu mục). Các file `test_g0*.sql` và `demo.sql` không bắt đầu bằng `NN_` nên `npm run db` bỏ qua khi dựng DB chuẩn.

| Thứ tự | File SQL | Chủ sở hữu | Nội dung | Trạng thái |
|---|---|---|---|---|
| 00 | `sql/00_database.sql` | Nghiêm | Tạo lại DB `BTL2_LMS` (`Vietnamese_100_CI_AS`) | `[x]` |
| 01.1 | `sql/01_1_tables_g04.sql` | Nhâm | 13 bảng đầu (`[USER]`..`LECTURE`) + CHECK + `UQ_ORGANIZATION_Coordinator` | `[ ]` |
| 01.2 | `sql/01_2_tables_g02.sql` | Nguyên | 12 bảng sau (`LECTURE_MATERIAL`..`FINANCIAL_AID`) + 2 cột dẫn xuất + CHECK | `[ ]` |
| 02.1 | `sql/02_1_publish_violations.sql` | Nghiêm | Inline TVF `dbo.ufn_Course_Publish_Violations` | `[x]` |
| 02.2 | `sql/02_functions.sql` | Bảo | `ufn_Effective_Grade`, 2.4a `ufn_Calc_Final_Score`, 2.4b `ufn_Check_Certificate_Eligible` | `[ ]` |
| 03 | `sql/03_views.sql` | Nhâm | Toàn bộ 5 Views: `V_QUIZ`, `V_VIEWS_LECTURE`, `V_STUDENT_STATS`, `V_ANSWER_EXPECTED`, `V_ATTEMPT_EXPECTED` | `[ ]` |
| 04.1 | `sql/04_1_triggers_g05.sql` | Nghiêm | Trigger 2 bảng: `COURSE`, `ORGANIZATION` (Draft/Publish TVF, khóa đổi `COURSE.Lecturer_ID` sau khi đã chấm bài tự luận) | `[ ]` |
| 04.2 | `sql/04_2_triggers_g04.sql` | Nhâm | Trigger 3 bảng: `ATTEMPT`, `ANSWER`, `ANSWER_OPTION` (Mục 2.2.2 `Earned_Score → Score`, value guard, lượt làm quiz phía `ATTEMPT`) | `[ ]` |
| 04.3 | `sql/04_3_triggers_g02.sql` | Nguyên | Trigger 6 bảng: `ENROLLMENT` (Mục 2.2.1 + tiên quyết, hoàn thành/chứng chỉ, hỗ trợ tài chính, xuất bản), `FINANCIAL_AID`, `PREREQUISITE`, `VIEWS_LECTURE`, `SECTION`, `LECTURE` | `[ ]` |
| 04.4 | `sql/04_4_triggers_g01.sql` | Duy | Trigger 9 bảng: `[USER]`, `STUDENT`, `LECTURER`, `[ADMIN]`, `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION` (8A, câu hỏi/phương án, thời gian QUIZ, lượt làm quiz phía QUIZ, tổng điểm câu hỏi, tổng trọng số, khóa thang điểm) | `[ ]` |
| 04.5 | `sql/04_5_triggers_g03.sql` | Bảo | Trigger 2 bảng: `CERTIFICATE`, `SUBMISSION` | `[ ]` |
| 05.1 | `sql/05_1_procedures_g05.sql` | Nghiêm | Mục 2.1: `sp_Insert_Course`, `sp_Update_Course`, `sp_Delete_Course` | `[ ]` |
| 05.2 | `sql/05_2_procedures_g01.sql` | Duy | Mục 2.3a `sp_Search_Courses` & Mục 2.3b `sp_Stats_Courses_By_Org` | `[ ]` |
| 06.1 | `sql/06_1_people.sql` | Nhâm | Pha 1: `[USER]`, `USER_PHONE`, `STUDENT`, `LECTURER`, `LECTURER_DEGREE`, `[ADMIN]` | `[ ]` |
| 06.2 | `sql/06_2_catalog_draft.sql` | Nguyên | Pha 2: `ORGANIZATION` (NULL Coord), `COURSE` (Draft), `PREREQUISITE`, `SECTION`, `LECTURE`, `LECTURE_MATERIAL` | `[ ]` |
| 06.3 | `sql/06_3_assessments.sql` | Duy | Pha 3: `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION` | `[ ]` |
| 06.4 | `sql/06_4_publish.sql` | Nghiêm | Pha 4: Gắn Coordinator `ORG001..ORG004`, Publish `CRS001..CRS005` | `[ ]` |
| 06.5 | `sql/06_5_enroll_and_views.sql` | Nguyên | Pha 5: `FINANCIAL_AID`, `ENROLLMENT` Đợt 1 (10 dòng), `VIEWS_LECTURE` | `[ ]` |
| 06.6 | `sql/06_6_quiz_activity.sql` | Nhâm | Pha 6: `ATTEMPT` (9 dòng), `ANSWER` (17), `ANSWER_OPTION` (25) | `[ ]` |
| 06.7 | `sql/06_7_submissions_and_complete.sql` | Bảo | Pha 7: `SUBMISSION`, chốt `Completed`/`Dropped`, `CERTIFICATE`, `ENROLLMENT` Đợt 2 | `[ ]` |
| 06.9 | `sql/06_9_verify.sql` | Nghiêm | Pha 8: Tự kiểm ≥ 5 dòng/25 bảng, toàn phần 8A, đối chiếu điểm & `V_STUDENT_STATS` | `[ ]` |
| Demo | `sql/demo.sql` | Nhâm | Kịch bản trình diễn vấn đáp (`TRY...CATCH` cho ca âm, `BEGIN TRAN...ROLLBACK` cho ca dương) | `[ ]` |
| Test Nghiêm | `sql/test_g05.sql` | Nghiêm | Bộ 26 SQL TC kiểm thử TVF, Trigger `COURSE`/`ORGANIZATION`, SP 2.1, Pha `06_4`/`06_9` | `[x]` |
| Test Nhâm | `sql/test_g04.sql` | Nhâm | Bộ 18 SQL TC kiểm thử DDL 13 bảng, 5 Views, Trigger 2.2.2/lượt làm quiz, câu trả lời, Pha `06_1`/`06_6` | `[x]` |
| Test Nguyên | `sql/test_g02.sql` | Nguyên | Bộ 14 SQL TC kiểm thử DDL 12 bảng, Trigger 2.2.1/tuần học, tiên quyết, tiến độ học liệu, hoàn thành/chứng chỉ phía ENROLLMENT, hỗ trợ tài chính, xuất bản, Pha `06_2`/`06_5` | `[x]` |
| Test Duy | `sql/test_g01.sql` | Duy | Bộ 12 SQL TC kiểm thử Trigger 8A/câu hỏi/phương án, thời gian QUIZ, lượt làm quiz phía QUIZ, tổng điểm câu hỏi, tổng trọng số/Rubric Lock, SP 2.3a/2.3b, Pha `06_3` | `[x]` |
| Test Bảo | `sql/test_g03.sql` | Bảo | Bộ 11 SQL TC kiểm thử `ufn_Effective_Grade`, 2.4a, 2.4b, Trigger `CERTIFICATE`/`SUBMISSION`, Pha `06_7` | `[x]` |

---

## 3. Phân công Tổng quan 5 Thành viên (Đơn chủ sở hữu — Không Chồng chéo)

| Mã TV | Họ và tên (MSSV) | Phần 1: DDL + Data | Phần 1.1 & 2.2: Views/UDF/Triggers | Phần 2: SP/UDF Bắt buộc | Phần 3: Ứng dụng & Báo cáo | Bộ Testcase & Demo |
|---|---|---|---|---|---|---|
| **Nghiêm** | Lê Bảo Nghiêm (`2412252`) — *Trưởng nhóm* | Hợp đồng kiến trúc & data; nạp Pha 4 (`06_4_publish`) & Pha 8 (`06_9_verify`) | `ufn_Course_Publish_Violations`, Trigger 2 bảng: `COURSE`, `ORGANIZATION` (`04_1`) | **Mục 2.1 (1.0đ):** `sp_Insert_Course`, `sp_Update_Course`, `sp_Delete_Course` (`05_1`) | Khung app, Mục **3.1** (CRUD `COURSE` + Checklist Xuất bản), điều phối Git/PR, *Điều chỉnh so với BTL1* & ghép báo cáo | `sql/test_g05.sql` (26 SQL TC + 6 UI 3.1 TC) |
| **Nhâm** | Hà Văn Nhâm (`2412398`) | DDL Nhóm 1 (**13 bảng** + CHECK + `UQ_ORGANIZATION_Coordinator`, `01_1`); Data Pha 1 (`06_1_people`) & Pha 6 (`06_6_quiz_activity`) | Toàn bộ **5 Views** (`03_views.sql`); Trigger 3 bảng: `ATTEMPT`, `ANSWER`, `ANSWER_OPTION` (`04_2`: lượt làm quiz) | **Mục 2.2.2 (0.5đ):** Dây chuyền `Earned_Score → Score` + value guard (`04_2`) | Kịch bản demo DB (`sql/demo.sql`), thuyết minh Phần 1 (13 bảng), Views & Mục 2.2.2 trong báo cáo | `sql/test_g04.sql` (18 SQL TC) + `sql/demo.sql` (1 Demo TC) |
| **Nguyên** | Nguyễn Thanh Nguyên (`2412359`) | DDL Nhóm 2 (**12 bảng** + 2 cột dẫn xuất + CHECK, `01_2`); Data Pha 2 (`06_2_catalog_draft`) & Pha 5 (`06_5_enroll_and_views`) | Trigger 6 bảng (`04_3`): `ENROLLMENT` (hoàn thành/chứng chỉ chuyển/khóa), `FINANCIAL_AID`, `PREREQUISITE` (CTE tiên quyết), `VIEWS_LECTURE`, `SECTION`, `LECTURE` | **Mục 2.2.1 (0.5đ):** Điều kiện ghi danh `ENROLLMENT` tiên quyết, hỗ trợ tài chính, xuất bản (`04_3`) | Đặc tả phân loại CHECK vs Trigger (1.1 & 2.2.1), thuyết minh Phần 1 (12 bảng) & RB trên `04_3` trong báo cáo | `sql/test_g02.sql` (14 SQL TC) |
| **Duy** | Nguyễn Hữu Duy (`2412520`) | Data Pha 3 (`06_3_assessments`: `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION`) | Trigger 9 bảng (`04_4`): `[USER]`, `STUDENT`, `LECTURER`, `[ADMIN]` (8A); `ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION` (8A, câu hỏi/phương án, thời gian QUIZ, lượt làm quiz phía QUIZ, tổng điểm câu hỏi, tổng trọng số, Rubric Lock) | **Mục 2.3 (1.0đ):** `sp_Search_Courses` (2.3a) & `sp_Stats_Courses_By_Org` (2.3b) (`05_2`) | Mục **3.2** (Danh sách khóa học gọi 2.3a + tìm/lọc/sắp xếp client + liên kết form 3.1/Checklist) & báo cáo 2.3/3.2 | `sql/test_g01.sql` (12 SQL TC + 6 UI 3.2 TC) |
| **Bảo** | Ngô Gia Bảo (`2410255`) | Data Pha 7 (`06_7_submissions_and_complete`: `SUBMISSION`, chốt `Completed`/`Dropped`, `CERTIFICATE`, `ENROLLMENT` Đợt 2) | `ufn_Effective_Grade` (`02_functions`); Trigger 2 bảng (`04_5`): `CERTIFICATE`, `SUBMISSION` | **Mục 2.4 (1.0đ):** `ufn_Calc_Final_Score` (2.4a, `CURSOR`) & `ufn_Check_Certificate_Eligible` (2.4b, `CURSOR`) (`02_functions`) | Mục **3.3** (Thống kê 2.3b + Hồ sơ điểm 2.4a/2.4b + nút Hoàn thành/Cấp chứng chỉ) & báo cáo 2.4/3.3 | `sql/test_g03.sql` (11 SQL TC + 6 UI 3.3 TC) |

---

## 4. Lộ trình & Tiến độ Thực hiện (Checklist Theo Đơn vị Test Độc lập)

> Chỉ tích `[x]` khi file hoàn thiện **VÀ** chạy thông `npm run db -- test_g0X` (hoặc kiểm UI tương ứng).

### Giai đoạn 0 — Khóa Kiến trúc, Hợp đồng & Testcase
- [x] **CV-00a:** Chốt kiến trúc 2 cột dẫn xuất, kiểu `DATE`/`DATETIME2(0)`, `NO ACTION` FK và đồng bộ `BTL1_latex/` + `CLAUDE.md`
- [x] **CV-00b:** Dựng `docker-compose.yml`, `scripts/run-sql.mjs`, `sql/00_database.sql` và khung Express `/api/health`
- [x] **CV-00c:** Viết [`docs/SCHEMA_SPEC.md`](docs/SCHEMA_SPEC.md), [`docs/SAMPLE_DATA_CONTRACT.md`](docs/SAMPLE_DATA_CONTRACT.md) và `sql/02_1_publish_violations.sql`
- [x] **CV-00d:** Chuẩn hóa phân công đơn chủ sở hữu, viết [`docs/TESTCASES.md`](docs/TESTCASES.md) và 5 suite `sql/test_g01.sql`..`sql/test_g05.sql`

### Giai đoạn 1 — DDL 25 Bảng, CHECK, UDF & Views
- [ ] **CV-01:** Viết `sql/01_1_tables_g04.sql` (13 bảng `[USER]`..`LECTURE`, CHECK, `UQ_ORGANIZATION_Coordinator`) → pass nhóm `TC-G04-DDL`
- [ ] **CV-02:** Viết `sql/01_2_tables_g02.sql` (12 bảng `LECTURE_MATERIAL`..`FINANCIAL_AID`, 2 cột dẫn xuất, CHECK) → pass nhóm `TC-G02-DDL`
- [ ] **CV-03a:** Viết `sql/02_functions.sql` (`ufn_Effective_Grade`, 2.4a `ufn_Calc_Final_Score`, 2.4b `ufn_Check_Certificate_Eligible`) → pass nhóm `TC-G03-FN`
- [ ] **CV-03b:** Viết `sql/03_views.sql` (cả 5 Views `V_QUIZ`, `V_VIEWS_LECTURE`, `V_STUDENT_STATS`, `V_ANSWER_EXPECTED`, `V_ATTEMPT_EXPECTED`) → pass nhóm `TC-G04-VW`

### Giai đoạn 2 — Triggers (Mục 1.1 + 2.2) & Stored Procedures (Mục 2.1 + 2.3)
- [ ] **CV-04:** Viết `sql/04_1_triggers_g05.sql` (`COURSE`, `ORGANIZATION`) → pass `TC-G05-TVF` & `TC-G05-TRG`
- [ ] **CV-05:** Viết `sql/04_2_triggers_g04.sql` (Mục **2.2.2** + `ATTEMPT`/`ANSWER`/`ANSWER_OPTION`) → pass `TC-G04-TRG222/16/11`
- [ ] **CV-06:** Viết `sql/04_3_triggers_g02.sql` (Mục **2.2.1** + `ENROLLMENT`/`FINANCIAL_AID`/`PREREQUISITE`/`VIEWS_LECTURE`/`SECTION`/`LECTURE`) → pass `TC-G02-TRG*`
- [ ] **CV-07:** Viết `sql/04_4_triggers_g01.sql` (8A + `ASSESSMENT`/`QUIZ`/`ASSIGNMENT`/`QUESTION`/`QUESTION_OPTION`) → pass `TC-G01-TRG*`
- [ ] **CV-08:** Viết `sql/04_5_triggers_g03.sql` (`CERTIFICATE`, `SUBMISSION`) → pass `TC-G03-TRG10/13`
- [ ] **CV-09:** Viết `sql/05_1_procedures_g05.sql` (Mục **2.1**: `sp_Insert_Course`, `sp_Update_Course`, `sp_Delete_Course`) → pass `TC-G05-SP21`
- [ ] **CV-10:** Viết `sql/05_2_procedures_g01.sql` (Mục **2.3a** `sp_Search_Courses`, Mục **2.3b** `sp_Stats_Courses_By_Org`) → pass `TC-G01-SP23A/B`

### Giai đoạn 3 — Dữ liệu Mẫu 8 Pha (Đơn Chủ sở hữu) & Kịch bản Demo
- [ ] **CV-11a:** Viết `sql/06_1_people.sql` & `sql/06_6_quiz_activity.sql` → pass `TC-G04-DAT-01`
- [ ] **CV-11b:** Viết `sql/06_2_catalog_draft.sql` & `sql/06_5_enroll_and_views.sql` → pass `TC-G02-DAT-01`
- [ ] **CV-11c:** Viết `sql/06_3_assessments.sql` → pass `TC-G01-DAT-01`
- [ ] **CV-11d:** Viết `sql/06_4_publish.sql` & `sql/06_9_verify.sql` → pass `TC-G05-DAT-01`
- [ ] **CV-11e:** Viết `sql/06_7_submissions_and_complete.sql` → pass `TC-G03-DAT-01`
- [ ] **CV-12:** Chạy thông toàn chuỗi tích hợp `npm run db` và `npm run test:db` (81 SQL TC đều `PASS`)
- [ ] **CV-13:** Hoàn thiện `sql/demo.sql` (`npm run db -- demo` chạy sạch, không làm biến đổi dữ liệu mẫu) → pass `TC-G04-DEMO-01`

### Giai đoạn 4 — Hiện thực Ứng dụng Web (Thoát trần 70% — Tách Router Đơn Chủ sở hữu)
> **Yêu cầu chống rớt mốc 70% "CRUD thuần túy":** Tích hợp **Checklist Xuất bản** gọi `ufn_Course_Publish_Violations` + hiển thị lỗi nghiệp vụ từ trigger cạnh từng trường ở màn 3.1/3.2, và làm **Hồ sơ Học viên & Cấp chứng chỉ** gọi 2.4a/2.4b + kích hoạt trigger hoàn thành/chứng chỉ ở màn 3.3. Khung backend đã tách sẵn 3 router riêng (`app/routes/courses_crud.js` cho Nghiêm, `courses_search.js` cho Duy, `analytics.js` cho Bảo) theo hợp đồng `docs/SCHEMA_SPEC.md` §6 để 3 thành viên làm song song không xung đột.

- [ ] **CV-14:** API (`app/routes/courses_crud.js`) & giao diện Mục **3.1** (Thêm/Sửa/Xóa khóa học gọi 2.1 + modal xác nhận xóa + Checklist Xuất bản) → pass `TC-G05-UI31`
- [ ] **CV-15:** API (`app/routes/courses_search.js`) & giao diện Mục **3.2** (Danh sách gọi 2.3a + tìm kiếm, lọc `WHERE`, sắp xếp tương tác phía client, nút Sửa/Xóa/Xuất bản gọi 3.1) → pass `TC-G01-UI32`
- [ ] **CV-16:** API (`app/routes/analytics.js`) & giao diện Mục **3.3** (Thống kê gọi 2.3b + Hồ sơ điểm 2.4a & xét chứng chỉ 2.4b + nút Hoàn thành / Cấp chứng chỉ kích hoạt trigger hoàn thành và cấp chứng chỉ) → pass `TC-G03-UI33`

### Giai đoạn 5 — Báo cáo BTL2 LaTeX & Chuẩn bị Vấn đáp
- [ ] **CV-17 (Nghiêm tổng hợp — mỗi TV viết phần mình):** Ghép thuyết minh BTL2, thêm mục **"Điều chỉnh so với BTL1"** giải thích lý do chỉ lưu 2 cột dẫn xuất & chuẩn hóa `DATETIME2(0)`, cập nhật bảng khai báo AI
- [ ] **CV-18 (5 thành viên đối chiếu chéo):** Test chạy sạch từ đầu trên Docker mới (`docker compose down -v && docker compose up -d --wait && npm run db && npm run test:db`) và vấn đáp chéo mã SQL

---

## 5. Ma trận 25 Bảng (DDL, Trigger, Soạn Data & Pha Nạp Đơn Chủ sở hữu)

| # | Tên bảng | Phân loại BTL1 | DDL (`01_*`) | Trigger (`04_*`) | Soạn Data (`06_*`) | Mục tiêu dòng | Trạng thái |
|---:|---|---|---|---|---|---:|---|
| 1 | `[USER]` | Thực thể mạnh (cha) | `01_1` | `04_4` | `06_1_people` | 16 (6S/5L/5A) | `[ ]` |
| 2 | `USER_PHONE` | Đa trị | `01_1` | *(CHECK only)* | `06_1_people` | 6 | `[ ]` |
| 3 | `STUDENT` | Lớp con `USER` | `01_1` | `04_4` | `06_1_people` | 6 | `[ ]` |
| 4 | `LECTURER` | Lớp con `USER` | `01_1` | `04_4` | `06_1_people` | 5 | `[ ]` |
| 5 | `LECTURER_DEGREE` | Đa trị | `01_1` | *(CHECK only)* | `06_1_people` | 7 | `[ ]` |
| 6 | `[ADMIN]` | Lớp con `USER` | `01_1` | `04_4` | `06_1_people` | 5 | `[ ]` |
| 7 | `ORGANIZATION` | Thực thể mạnh | `01_1` | `04_1` | `06_2` + `06_4` Coord | 5 | `[ ]` |
| 8 | `COURSE` | Thực thể mạnh (2.1) | `01_1` | `04_1` | `06_2` + `06_4` Publish | 7 | `[ ]` |
| 9 | `PREREQUISITE` | M:N đệ quy | `01_1` | `04_3` | `06_2_catalog_draft` | 5 | `[ ]` |
| 10 | `ENROLLMENT` | M:N | `01_1` | `04_3` | `06_5` Đợt 1 → `06_7` Chốt & Đợt 2 | 12 | `[ ]` |
| 11 | `CERTIFICATE` | Thực thể mạnh | `01_1` | `04_5` | `06_7_submissions_and_complete` | 5 | `[ ]` |
| 12 | `SECTION` | Thực thể yếu | `01_1` | `04_3` | `06_2_catalog_draft` | 9 | `[ ]` |
| 13 | `LECTURE` | Thực thể mạnh | `01_1` | `04_3` | `06_2_catalog_draft` | 9 | `[ ]` |
| 14 | `LECTURE_MATERIAL` | Đa trị | `01_2` | *(CHECK only)* | `06_2_catalog_draft` | 10 | `[ ]` |
| 15 | `VIEWS_LECTURE` | M:N | `01_2` | `04_3` | `06_5_enroll_and_views` | 16 | `[ ]` |
| 16 | `ASSESSMENT` | Thực thể mạnh (cha) | `01_2` | `04_4` | `06_3_assessments` | 11 (6Q/5A) | `[ ]` |
| 17 | `QUIZ` | Lớp con `ASSESSMENT` | `01_2` | `04_4` | `06_3_assessments` | 6 | `[ ]` |
| 18 | `ASSIGNMENT` | Lớp con `ASSESSMENT` | `01_2` | `04_4` | `06_3_assessments` | 5 | `[ ]` |
| 19 | `ATTEMPT` | Thực thể yếu (cột `Score`) | `01_2` | `04_2` | `06_6_quiz_activity` | 9 | `[ ]` |
| 20 | `QUESTION` | Thực thể yếu | `01_2` | `04_4` | `06_3_assessments` | 12 | `[ ]` |
| 21 | `QUESTION_OPTION` | Thực thể yếu | `01_2` | `04_4` | `06_3_assessments` | 38 | `[ ]` |
| 22 | `ANSWER` | Thực thể yếu (cột `Earned_Score`) | `01_2` | `04_2` | `06_6_quiz_activity` | 17 | `[ ]` |
| 23 | `ANSWER_OPTION` | M:N | `01_2` | `04_2` | `06_6_quiz_activity` | 25 | `[ ]` |
| 24 | `SUBMISSION` | Thực thể yếu | `01_2` | `04_5` | `06_7_submissions_and_complete` | 9 | `[ ]` |
| 25 | `FINANCIAL_AID` | Thực thể mạnh | `01_2` | `04_3` | `06_5_enroll_and_views` | 5 | `[ ]` |

---

## 6. Hướng dẫn Chạy Nhanh, Kiểm thử & Quy trình Git

```powershell
cd BTL2
docker compose up -d --wait   # Khởi động SQL Server 2022 (port 1433)
npm install                   # Cài đặt gói lần đầu
npm run db                    # Nạp toàn bộ sql/NN_*.sql theo thứ tự tên
npm run db -- 04 05           # Chỉ chạy lại nhóm file 04* và 05*
npm run db -- test_g04        # Chạy bộ testcase tự động của riêng TV (test_g01..test_g05)
npm run test:db               # Chạy toàn bộ 5 bộ testcase (test_g01..test_g05)
npm run db -- demo            # Chạy sql/demo.sql kiểm thử thuyết trình
npm run dev                   # Chạy web app tại http://localhost:3000
```

- **Tài liệu testcase chi tiết:** [`docs/TESTCASES.md`](docs/TESTCASES.md) (ánh xạ 1-1 với `sql/test_g01.sql`..`sql/test_g05.sql`).
- **Nhánh & PR:** Mỗi thành viên tạo nhánh theo quy ước `feat/<ten>-<phan>` (ví dụ: `feat/nham-ddl`, `feat/duy-sp23`, `feat/bao-functions`), **chỉ sửa file mang hậu tố/chủ sở hữu được phân công**, chạy pass `npm run db -- test_g0X` rồi tích `[x]` vào checklist trong `README.md` ngay trong PR.
