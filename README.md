# BTL2 — Hệ Quản trị CSDL & Ứng dụng LMS (CO2013 - Nhóm L01_6h50)

> **Nguồn chân lý duy nhất (Single Source of Truth):** Toàn bộ phân công, tiến độ checklist, bản đồ file SQL và quy ước kỹ thuật BTL 2 được kiểm soát tập trung tại file này và thư mục [`docs/`](docs/), thay thế hoàn toàn Google Sheet cũ.

---

## 1. Quyết định Kiến trúc Đã Chốt (21/11)

1. **Khớp 25 bảng của BTL 1 (`DB.pdf`):** Không đổi cấu trúc 25 bảng, khóa chính/khóa ngoại (tách riêng FK `STUDENT`/`COURSE` trên `CERTIFICATE`, không dùng FK kèm discriminator 8A), dùng `UQ_ORGANIZATION_Coordinator` (Filtered Unique Index) cho quan hệ `1:1` `COORDINATES`.
2. **Chốt lưu 2 cột dẫn xuất vật lý (`NOT NULL DEFAULT 0`):**
   - Lưu cột & trigger dây chuyền 2.2.2: `ANSWER.Earned_Score` → `ATTEMPT.Score` (bảo vệ theo giá trị bằng đối chiếu View `V_ANSWER_EXPECTED` và `V_ATTEMPT_EXPECTED`, không bypass theo người gọi).
   - Tính động (không lưu cột): `ENROLLMENT.Final_Score` (`dbo.ufn_Calc_Final_Score` — Hàm 2.4a dùng `CURSOR`), `STUDENT.Enrolled_Courses_Count` & `Completed_Courses_Count` (`dbo.V_STUDENT_STATS`), `QUIZ.Close_Time` (`dbo.V_QUIZ`), `VIEWS_LECTURE.Completion_Status` (`dbo.V_VIEWS_LECTURE`), cùng `dbo.ufn_Effective_Grade` và `dbo.ufn_Check_Certificate_Eligible` (Hàm 2.4b dùng `CURSOR`, trigger gọi lại).
3. **Chuẩn kiểu dữ liệu & Khóa ngoại:**
   - Khóa chính thực thể mạnh: `VARCHAR(20)` (cấm khoảng trắng/rỗng). Khóa riêng phần/thứ tự: `INT`.
   - Ngày thuần lịch (`DATE` — 6 cột): `Coordinator_Start_Date`, `COURSE.Creation_Date`, `Enrollment_Date`, `Completion_Date`, `Request_Date`, `Decision_Date`.
   - Mốc thời gian so sánh cùng ngày (`DATETIME2(0)` — 8 cột): `ASSESSMENT.Creation_Date`, `Deadline`, `QUIZ.Open_Time`, `ATTEMPT.Start_Time/Submit_Time`, `SUBMISSION.Submit_Time/Grading_Date`, `CERTIFICATE.Issue_Date`.
   - Tất cả khóa ngoại đặt `ON DELETE NO ACTION ON UPDATE NO ACTION` để tập trung chính sách xóa khóa `'Draft'` vào `sp_Delete_Course`.
4. **Phân biệt Chuyển trạng thái vs Bất biến trạng thái & TVF dùng chung:**
   - Mọi cận dưới + ràng buộc tổng (`Σ Weight = 1.0`, `Σ Points = Max_Score`, 8A `ASSESSMENT`, ≥1 `SECTION/LECTURE/ASSESSMENT/QUESTION`, ≥2 `QUESTION_OPTION`, đáp án đúng, Coordinator) gom về **1 nguồn duy nhất**: `dbo.ufn_Course_Publish_Violations(@Course_ID)`.
   - Khóa thang điểm (`ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION`) khi khóa `'Published'` đã có `ENROLLMENT`. Chuyển `ENROLLMENT` theo luồng một chiều `In_Progress → Completed | Dropped`.

> Xem chi tiết DDL, signature thủ tục/hàm và danh mục trigger tại [`docs/SCHEMA_SPEC.md`](docs/SCHEMA_SPEC.md); xem kịch bản ID, mốc giờ và bảng đối chiếu điểm số mẫu tại [`docs/SAMPLE_DATA_CONTRACT.md`](docs/SAMPLE_DATA_CONTRACT.md).

---

## 2. Bản đồ File SQL Mô-đun (`scripts/run-sql.mjs` tự chạy theo thứ tự tên)

> Để 5 thành viên làm song song qua PR mà không xung đột ghi đè file, **mỗi người chỉ chỉnh đúng file có hậu tố hoặc pha mình phụ trách** (`01_tables.sql` .. `06_sample_data.sql` giữ vai trò file mục lục đầu mục).

| Thứ tự | File SQL | Phụ trách | Nội dung | Trạng thái |
|---|---|---|---|---|
| 00 | `sql/00_database.sql` | Nghiêm | Tạo lại DB `BTL2_LMS` (`Vietnamese_100_CI_AS`) | `[x]` |
| 01.1 | `sql/01_1_tables_g04.sql` | Nhâm | 13 bảng đầu (`[USER]`..`LECTURE`) + CHECK + `UQ_ORGANIZATION_Coordinator` | `[ ]` |
| 01.2 | `sql/01_2_tables_g02.sql` | Nguyên | 12 bảng sau (`LECTURE_MATERIAL`..`FINANCIAL_AID`) + 2 cột dẫn xuất + CHECK | `[ ]` |
| 02.1 | `sql/02_1_publish_violations.sql` | Nghiêm | Inline TVF `dbo.ufn_Course_Publish_Violations` | `[x]` |
| 02.2 | `sql/02_functions.sql` | Bảo | `ufn_Effective_Grade`, 2.4a `ufn_Calc_Final_Score`, 2.4b `ufn_Check_Certificate_Eligible` | `[ ]` |
| 03 | `sql/03_views.sql` | Duy/Nguyên/Bảo/Nhâm | `V_QUIZ`, `V_VIEWS_LECTURE`, `V_STUDENT_STATS`, `V_ANSWER_EXPECTED`, `V_ATTEMPT_EXPECTED` | `[ ]` |
| 04.1 | `sql/04_1_triggers_g05.sql` | Nghiêm | Trigger `COURSE` (Draft init, Publish via TVF, cấm hạ Published, `Organization_ID`), hai phía | `[ ]` |
| 04.2 | `sql/04_2_triggers_g04.sql` | Nhâm | Trigger 2.2.2 (`Earned_Score → Score` + chặn ghi đè theo View), phía `QUIZ`, | `[ ]` |
| 04.3 | `sql/04_3_triggers_g02.sql` | Nguyên | Trigger 2.2.1 (`ENROLLMENT` ), CTE chu trình `PREREQUISITE`, `SECTION`/`LECTURE` | `[ ]` |
| 04.4 | `sql/04_4_triggers_g01.sql` | Duy | Trigger 8A (`USER`/`ASSESSMENT`), khóa thang điểm | `[ ]` |
| 04.5 | `sql/04_5_triggers_g03.sql` | Bảo | Trigger hai phía (gọi 2.4b, khóa sửa/xóa sau `CERTIFICATE`), `SUBMISSION` | `[ ]` |
| 05.1 | `sql/05_1_procedures_g05.sql` | Nghiêm | Mục 2.1: `sp_Insert_Course`, `sp_Update_Course`, `sp_Delete_Course` | `[ ]` |
| 05.2 | `sql/05_2_procedures_g01.sql` | Duy | Mục 2.3a `sp_Search_Courses` & Mục 2.3b `sp_Stats_Courses_By_Org` | `[ ]` |
| 06.1–06.7 | `sql/06_1_people.sql` .. `06_7_enroll_B.sql` | Cả 5 TV | Nạp dữ liệu mẫu theo 8 pha vòng đời (khớp `SAMPLE_DATA_CONTRACT.md`) | `[ ]` |
| 06.9 | `sql/06_9_verify.sql` | Nghiêm + cả nhóm | Tự kiểm ≥ 5 dòng/bảng, toàn phần 8A, khớp điểm `Earned_Score`/`Score`/`Final_Score` | `[ ]` |
| Demo | `sql/demo.sql` | Cả 5 TV | Kịch bản demo vấn đáp (`TRY...CATCH` cho ca lỗi, `BEGIN TRAN...ROLLBACK` cho ca hợp lệ) | `[ ]` |

---

## 3. Phân công Tổng quan 5 Thành viên (Đủ Mục 1.1–1.2, Toàn bộ Trigger, Phần 2 & Phần 3)

| Mã TV | Họ và tên (MSSV) | Phần 1: DDL + CHECK + Data (3.0đ) | Phần 1.1: Triggers + Views/UDF dùng chung | Phần 2 Bắt buộc (4.0đ) | Phần 3: Ứng dụng (3.0đ) & Báo cáo |
|---|---|---|---|---|---|
| **Nghiêm** | Lê Bảo Nghiêm (`2412252`) — *Trưởng nhóm* | Chốt kiến trúc, hợp đồng dữ liệu mẫu, soạn data Cụm 5 (`CERTIFICATE`, `FINANCIAL_AID`, `PREREQUISITE`, `LECTURE_MATERIAL`, `USER_PHONE`), tổng hợp `06_9_verify` | `ufn_Course_Publish_Violations`, Trigger `COURSE`, hai phía, query kiểm tra vế toàn phần 8A | **Mục 2.1 (1.0đ):** `sp_Insert_Course`, `sp_Update_Course`, `sp_Delete_Course` | Khung app, Mục **3.1** (CRUD `COURSE` + Checklist Xuất bản), điều phối Git/PR, viết mục *Điều chỉnh so với BTL1* & tổng hợp báo cáo |
| **Nhâm** | Hà Văn Nhâm (`2412398`) | DDL Nhóm 1 (**13 bảng** + CHECK của 13 bảng + `UQ_ORGANIZATION_Coordinator`), soạn data Cụm 1 (`USER`, `STUDENT`, `LECTURER`, `ADMIN`, `LECTURER_DEGREE`) | `V_ANSWER_EXPECTED`, `V_ATTEMPT_EXPECTED`, Trigger chặn ghi đè cột dẫn xuất, phía `QUIZ`, | **Mục 2.2.2 (0.5đ):** Bộ Trigger dây chuyền `Earned_Score → Score` | Kịch bản test DB & Trigger 2.2.2 (`demo.sql`), thuyết minh Phần 1 (Nhóm 1) & Mục 2.2.2 trong báo cáo |
| **Nguyên** | Nguyễn Thanh Nguyên (`2412359`) | DDL Nhóm 2 (**12 bảng** + 2 cột dẫn xuất + CHECK của 12 bảng) + rà soát CHECK cả 25 bảng khớp §3.3, soạn data Cụm 2 (`ORGANIZATION`, `COURSE`, `SECTION`, `LECTURE`, `VIEWS_LECTURE`) | `V_VIEWS_LECTURE`, (CTE chống chu trình `PREREQUISITE` & khóa sau enroll), bất biến `SECTION`/`LECTURE` | **Mục 2.2.1 (0.5đ):** Trigger `ENROLLMENT` | Đặc tả phân loại CHECK vs Trigger (1.1 & 2.2.1), rà soát nhất quán dữ liệu với 18 RB |
| **Duy** | Nguyễn Hữu Duy (`2412520`) | Soạn data Cụm 3 (`ASSESSMENT`, `QUIZ`, `ASSIGNMENT`, `QUESTION`, `QUESTION_OPTION`) khớp tổng điểm, `Weight = 1.0`, phương án đúng | `V_QUIZ`, Trigger 8A (`USER`/`ASSESSMENT`), `SUM(Points)`, `SUM(Weight)`, khóa thang điểm | **Mục 2.3 (1.0đ):** `sp_Search_Courses` (2.3a) & `sp_Stats_Courses_By_Org` (2.3b) | Mục **3.2** (Danh sách khóa học gọi 2.3a + tìm/lọc/sắp xếp client + liên kết form 3.1/Checklist) & báo cáo 2.3/3.2 |
| **Bảo** | Ngô Gia Bảo (`2410255`) | Soạn data Cụm 4 (`ENROLLMENT`, `ATTEMPT`, `ANSWER`, `ANSWER_OPTION`, `SUBMISSION`) theo đúng pha vòng đời | `ufn_Effective_Grade`, `V_STUDENT_STATS`, Trigger hai phía (gọi 2.4b), `SUBMISSION` | **Mục 2.4 (1.0đ):** `ufn_Calc_Final_Score` (2.4a, `CURSOR`) & `ufn_Check_Certificate_Eligible` (2.4b, `CURSOR`) | Mục **3.3** (Thống kê 2.3b + Hồ sơ điểm học viên 2.4a/2.4b + nút hoàn thành/cấp chứng chỉ gọi ) & báo cáo 2.4/3.3 |

---

## 4. Lộ trình & Tiến độ Thực hiện (Checklist theo Giai đoạn)

### Giai đoạn 0 — Khóa Kiến trúc & Khung Dự án
- [x] **CV-00a:** Chốt kiến trúc 2 cột dẫn xuất, kiểu `DATE`/`DATETIME2(0)`, `NO ACTION` FK và đồng bộ `BTL1_latex/` + `CLAUDE.md`
- [x] **CV-00b:** Dựng `docker-compose.yml`, `scripts/run-sql.mjs`, `sql/00_database.sql` và khung Express `/api/health`
- [x] **CV-00c:** Viết [`docs/SCHEMA_SPEC.md`](docs/SCHEMA_SPEC.md), [`docs/SAMPLE_DATA_CONTRACT.md`](docs/SAMPLE_DATA_CONTRACT.md) và `sql/02_1_publish_violations.sql`

### Giai đoạn 1 — DDL 25 Bảng, CHECK, UDF & Views (Nền tảng)
- [ ] **CV-01:** Viết `sql/01_1_tables_g04.sql` (13 bảng `[USER]`..`LECTURE`, CHECK từng bảng, `UQ_ORGANIZATION_Coordinator`)
- [ ] **CV-02:** Viết `sql/01_2_tables_g02.sql` (12 bảng `LECTURE_MATERIAL`..`FINANCIAL_AID`, 2 cột dẫn xuất, CHECK từng bảng) & rà soát toàn bộ 25 bảng khớp §3.3
- [ ] **CV-03 (Bảo + Duy/Nguyên/Nhâm):** Hoàn thiện `sql/02_functions.sql` (`ufn_Effective_Grade`, 2.4a, 2.4b) và `sql/03_views.sql` (`V_QUIZ`, `V_VIEWS_LECTURE`, `V_STUDENT_STATS`, `V_ANSWER_EXPECTED`, `V_ATTEMPT_EXPECTED`)

### Giai đoạn 2 — Triggers (Mục 1.1 + 2.2) & Stored Procedures (Mục 2.1 + 2.3)
- [ ] **CV-04:** Viết `sql/04_1_triggers_g05.sql` (bộ trigger `COURSE` + hai phía)
- [ ] **CV-05:** Viết `sql/04_2_triggers_g04.sql` (Mục **2.2.2** `Earned_Score → Score` + value guard + `QUIZ` + )
- [ ] **CV-06:** Viết `sql/04_3_triggers_g02.sql` (Mục **2.2.1** `ENROLLMENT` + `PREREQUISITE` + + `SECTION`/`LECTURE`)
- [ ] **CV-07:** Viết `sql/04_4_triggers_g01.sql` (8A `USER`/`ASSESSMENT` + + + + + khóa thang điểm)
- [ ] **CV-08:** Viết `sql/04_5_triggers_g03.sql` ( hai phía gọi 2.4b + `SUBMISSION` + khóa `COURSE.Lecturer_ID`)
- [ ] **CV-09:** Viết `sql/05_1_procedures_g05.sql` (Mục **2.1**: `sp_Insert_Course`, `sp_Update_Course`, `sp_Delete_Course`)
- [ ] **CV-10:** Viết `sql/05_2_procedures_g01.sql` (Mục **2.3a** `sp_Search_Courses`, Mục **2.3b** `sp_Stats_Courses_By_Org`)

### Giai đoạn 3 — Dữ liệu Mẫu 8 Pha & Kịch bản `demo.sql`
- [ ] **CV-11 (Cả 5 TV):** Xuất 7 file theo pha (`06_1_people` .. `06_7_enroll_B`) đúng ID/mốc giờ trong `SAMPLE_DATA_CONTRACT.md`
- [ ] **CV-12 (Nghiêm + Cả nhóm):** Viết `sql/06_9_verify.sql` và chạy thông toàn chuỗi `npm run db` không lỗi
- [ ] **CV-13 (Cả 5 TV):** Hoàn thiện `sql/demo.sql` đủ ca dương/âm (`TRY...CATCH` + `BEGIN TRAN...ROLLBACK`)

### Giai đoạn 4 — Hiện thực Ứng dụng Web (Thoát trần 70%)
> **Yêu cầu chống rớt mốc 70% "CRUD thuần túy":** Tích hợp **Checklist Xuất bản** gọi `ufn_Course_Publish_Violations` + hiển thị lỗi nghiệp vụ từ trigger cạnh từng trường ở màn 3.1/3.2, và làm **Hồ sơ Học viên & Cấp chứng chỉ** gọi 2.4a/2.4b + kích hoạt trigger ở màn 3.3.

- [ ] **CV-14:** API & giao diện Mục **3.1** (Thêm/Sửa/Xóa khóa học gọi 2.1 + modal xác nhận xóa + Checklist Xuất bản)
- [ ] **CV-15:** API & giao diện Mục **3.2** (Danh sách gọi 2.3a + tìm kiếm, lọc `WHERE`, sắp xếp tương tác phía client, nút Sửa/Xóa/Xuất bản gọi 3.1)
- [ ] **CV-16:** API & giao diện Mục **3.3** (Thống kê gọi 2.3b + Hồ sơ điểm 2.4a & xét chứng chỉ 2.4b + nút Hoàn thành / Cấp chứng chỉ kích hoạt )

### Giai đoạn 5 — Báo cáo BTL2 LaTeX & Chuẩn bị Vấn đáp
- [ ] **CV-17 (Cả nhóm):** Ghép thuyết minh BTL2, thêm mục **"Điều chỉnh so với BTL1"** giải thích lý do chỉ lưu 2 cột dẫn xuất & chuẩn hóa `DATETIME2(0)`, cập nhật bảng khai báo AI
- [ ] **CV-18 (Cả nhóm):** Test chạy sạch từ đầu trên Docker mới (`docker compose down -v && docker compose up -d --wait && npm run db`) và vấn đáp chéo mã SQL

---

## 5. Ma trận 25 Bảng (DDL, Soạn Dữ liệu & Pha Nạp)

| # | Tên bảng | Phân loại BTL1 | DDL (1.1) | Soạn Data | Pha nạp (`06_*`) | Mục tiêu dòng | Trạng thái |
|---:|---|---|---|----|---|---|---|
| 1 | `[USER]` | Thực thể mạnh (cha) | Nhâm | Nhâm | `06_1_people` | 16 (6S/5L/5A) | `[ ]` |
| 2 | `USER_PHONE` | Đa trị | Nhâm | Nghiêm | `06_1_people` | 6 | `[ ]` |
| 3 | `STUDENT` | Lớp con `USER` | Nhâm | Nhâm | `06_1_people` | 6 | `[ ]` |
| 4 | `LECTURER` | Lớp con `USER` | Nhâm | Nhâm | `06_1_people` | 5 | `[ ]` |
| 5 | `LECTURER_DEGREE` | Đa trị | Nhâm | Nhâm | `06_1_people` | 7 | `[ ]` |
| 6 | `ADMIN` | Lớp con `USER` | Nhâm | Nhâm | `06_1_people` | 5 | `[ ]` |
| 7 | `ORGANIZATION` | Thực thể mạnh | Nhâm | Nguyên | `06_2_catalog_draft` (+`06_3`) | 5 | `[ ]` |
| 8 | `COURSE` | Thực thể mạnh (2.1) | Nhâm | Nguyên | `06_2_catalog_draft` (+`06_3`) | 7 | `[ ]` |
| 9 | `PREREQUISITE` | M:N đệ quy | Nhâm | Nghiêm | `06_2_catalog_draft` | 5 | `[ ]` |
| 10 | `ENROLLMENT` | M:N | Nhâm | Bảo | `06_4` (+`06_6`, `06_7`) | 12 | `[ ]` |
| 11 | `CERTIFICATE` | Thực thể mạnh | Nhâm | Nghiêm | `06_6_complete` | 5 | `[ ]` |
| 12 | `SECTION` | Thực thể yếu | Nhâm | Nguyên | `06_2_catalog_draft` | 9 | `[ ]` |
| 13 | `LECTURE` | Thực thể mạnh | Nhâm | Nguyên | `06_2_catalog_draft` | 9 | `[ ]` |
| 14 | `LECTURE_MATERIAL` | Đa trị | Nguyên | Nghiêm | `06_2_catalog_draft` | 10 | `[ ]` |
| 15 | `VIEWS_LECTURE` | M:N | Nguyên | Nguyên | `06_5_activity` | 16 | `[ ]` |
| 16 | `ASSESSMENT` | Thực thể mạnh (cha) | Nguyên | Duy | `06_2_catalog_draft` | 11 (6Q/5A) | `[ ]` |
| 17 | `QUIZ` | Lớp con `ASSESSMENT` | Nguyên | Duy | `06_2_catalog_draft` | 6 | `[ ]` |
| 18 | `ASSIGNMENT` | Lớp con `ASSESSMENT` | Nguyên | Duy | `06_2_catalog_draft` | 5 | `[ ]` |
| 19 | `ATTEMPT` | Thực thể yếu (cột `Score`) | Nguyên | Bảo | `06_5_activity` (+`06_7`) | 9 | `[ ]` |
| 20 | `QUESTION` | Thực thể yếu | Nguyên | Duy | `06_2_catalog_draft` | 12 | `[ ]` |
| 21 | `QUESTION_OPTION` | Thực thể yếu | Nguyên | Duy | `06_2_catalog_draft` | 38 | `[ ]` |
| 22 | `ANSWER` | Thực thể yếu (cột `Earned_Score`) | Nguyên | Bảo | `06_5_activity` (+`06_7`) | 17 | `[ ]` |
| 23 | `ANSWER_OPTION` | M:N | Nguyên | Bảo | `06_5_activity` (+`06_7`) | 25 | `[ ]` |
| 24 | `SUBMISSION` | Thực thể yếu | Nguyên | Bảo | `06_5_activity` (+`06_7`) | 9 | `[ ]` |
| 25 | `FINANCIAL_AID` | Thực thể mạnh | Nguyên | Nghiêm | `06_4_enroll_A` | 5 | `[ ]` |

---

## 6. Hướng dẫn Chạy Nhanh & Quy trình Git

```powershell
cd BTL2
docker compose up -d --wait   # Khởi động SQL Server 2022 (port 1433)
npm install                   # Cài đặt gói lần đầu
npm run db                    # Nạp toàn bộ sql/NN_*.sql theo thứ tự tên
npm run db -- 04 05           # Chỉ chạy lại nhóm file 04* và 05*
npm run db -- demo            # Chạy sql/demo.sql kiểm thử thuyết trình
npm run dev                   # Chạy web app tại http://localhost:3000
```

- **Nhánh & PR:** Mỗi thành viên tạo nhánh theo quy ước `feat/<ten>-<phan>` (ví dụ: `feat/nham-ddl`, `feat/duy-sp23`, `feat/bao-functions`), **chỉ sửa file mang hậu tố/nhóm được phân công**, tích `[x]` vào checklist trong `README.md` ngay trong PR khi phần việc chạy sạch qua `npm run db`.
