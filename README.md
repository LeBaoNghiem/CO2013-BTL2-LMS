# BTL2 — Cơ sở dữ liệu và ứng dụng quản lý học tập trực tuyến (CO2013 - Nhóm L01_6h50)

Bài tập lớn 2 môn Hệ cơ sở dữ liệu (CO2013), học kỳ HK261, Trường Đại học Bách Khoa - ĐHQG TP.HCM. Đề tài là cơ sở dữ liệu cho hệ thống quản lý học tập trực tuyến mô phỏng Coursera, hiện thực trên SQL Server 2022 cùng một ứng dụng web Node.js/Express gọi trực tiếp các thủ tục, trigger và hàm của cơ sở dữ liệu. Thiết kế khớp với BTL1 của nhóm. Báo cáo nộp kèm là `L01_DBS_261_Assignment2_6h50.pdf`.

**Kết quả chính:** 25 bảng với đầy đủ ràng buộc khóa và `CHECK`, 25 trigger, 5 khung nhìn, 260 dòng dữ liệu mẫu (mỗi bảng ít nhất 5 dòng), 7 thủ tục (5 theo yêu cầu đề bài và 2 thủ tục phụ dùng chung) và 5 hàm. Có 81 ca kiểm thử tự động, tất cả đều đạt.

---

## 1. Chạy thử

Cần Docker Desktop (đang chạy) và Node.js 24.

```powershell
cd BTL2
copy .env.example .env        # rồi đặt mật khẩu sa mạnh trong .env
docker compose up -d --wait   # SQL Server 2022, container btl2-mssql, cổng 1433
npm install                   # lần đầu
npm run db                    # dựng lại BTL2_LMS từ sql/NN_*.sql theo thứ tự tên (00 xóa CSDL cũ)
npm run test:db               # chạy 5 bộ kiểm thử test_g01..test_g05
npm run db -- demo            # chạy sql/demo.sql: câu lệnh minh họa cho từng trigger, thủ tục, hàm
npm run dev                   # ứng dụng tại http://localhost:3000
```

- `npm run db -- 04 05` chỉ chạy các file bắt đầu bằng `04` hoặc `05`. `npm run db -- test_g04` chỉ chạy một bộ kiểm thử.
- `scripts/run-sql.mjs` tách file theo dòng `GO` như SSMS, in kết quả `PRINT` và các tập kết quả, dừng ở lỗi đầu tiên kèm `file:dòng`.
- Container chạy giờ Việt Nam (`TZ=Asia/Ho_Chi_Minh`) nên `GETDATE()` khớp ngày trong dữ liệu mẫu.

---

## 2. Đối chiếu yêu cầu đề bài

| Yêu cầu | Nội dung | File | Phụ trách |
|---|---|---|---|
| 1.1 | 25 bảng, khóa chính, khóa ngoại, `UNIQUE`, `NOT NULL`, `CHECK`, trigger cho ràng buộc liên bảng | `sql/01_*`, `sql/04_*` | Nhâm, Nguyên (bảng), cả nhóm (trigger) |
| 1.2 | Dữ liệu mẫu nạp theo 8 pha của vòng đời nghiệp vụ, đi qua mọi trigger | `sql/06_*` | Cả nhóm |
| 2.1 | `sp_Insert_Course`, `sp_Update_Course`, `sp_Delete_Course` trên bảng `COURSE` | `sql/05_1_procedures_g05.sql` | Nghiêm |
| 2.2.1 | Trigger điều kiện ghi danh (`ENROLLMENT`): tiên quyết, hỗ trợ tài chính, khóa đã xuất bản | `sql/04_3_triggers_g02.sql` | Nguyên |
| 2.2.2 | Dây chuyền trigger tính `ANSWER.Earned_Score` → `ATTEMPT.Score` | `sql/04_2_triggers_g04.sql` | Nhâm |
| 2.3 | `sp_Search_Courses` (2.3a), `sp_Stats_Courses_By_Org` (2.3b) | `sql/05_2_procedures_g01.sql` | Duy |
| 2.4 | `ufn_Calc_Final_Score` (2.4a), `ufn_Check_Certificate_Eligible` (2.4b), đều dùng con trỏ | `sql/02_functions.sql` | Bảo |
| 3.1 | Màn hình thêm, sửa, xóa khóa học gọi thủ tục 2.1, kèm Checklist xuất bản | `app/public/course-form.html`, `app/routes/courses_crud.js` | Nghiêm |
| 3.2 | Danh sách khóa học gọi 2.3a: tìm kiếm, lọc, sắp xếp, sửa, xuất bản, xóa từ danh sách | `app/public/course-list.html`, `app/routes/courses_search.js` | Duy |
| 3.3 | Thống kê theo tổ chức (2.3b), hồ sơ điểm và xét chứng chỉ (2.4a, 2.4b) | `app/public/analytics.html`, `app/routes/analytics.js` | Bảo |

Mọi lỗi nghiệp vụ được báo bằng `THROW` với mã từ 50000 trở lên và thông báo tiếng Việt cụ thể. Ứng dụng trả nguyên văn thông báo đó về giao diện (HTTP 400), nên người dùng thấy đúng lý do do thủ tục hoặc trigger đưa ra.

---

## 3. Cấu trúc thư mục

```
BTL2/
├── sql/                  script SQL Server, chạy theo thứ tự tên (bảng ở Mục 4)
│   ├── demo.sql          câu lệnh minh họa khi báo cáo (không nằm trong npm run db)
│   └── test_g0*.sql      5 bộ kiểm thử tự động
├── app/
│   ├── server.js         Express, xử lý lỗi dùng chung
│   ├── db.js             connection pool (mssql)
│   ├── routes/           courses_crud.js (3.1), courses_search.js (3.2), analytics.js (3.3)
│   └── public/           index.html, course-form.html, course-list.html, analytics.html, css/, js/
├── docs/                 đặc tả kỹ thuật, hợp đồng dữ liệu mẫu, danh sách ca kiểm thử
├── scripts/run-sql.mjs   trình chạy SQL
└── docker-compose.yml    SQL Server 2022
```

---

## 4. Thứ tự file SQL

Dữ liệu mẫu nạp **sau** trigger và thủ tục, nên trigger tự tính 2 cột dẫn xuất và mọi dòng đều đi qua các kiểm tra ràng buộc. Các file `01_tables.sql`, `04_triggers.sql`, `05_procedures.sql` và `06_sample_data.sql` chỉ là mục lục mô tả các file con.

| Thứ tự | File | Phụ trách | Nội dung |
|---|---|---|---|
| 00 | `00_database.sql` | Nghiêm | Tạo lại CSDL `BTL2_LMS` (collation `Vietnamese_100_CI_AS`) |
| 01.1 | `01_1_tables_g04.sql` | Nhâm | 13 bảng `USER`..`LECTURE`, chỉ mục duy nhất có lọc `UQ_ORGANIZATION_Coordinator` |
| 01.2 | `01_2_tables_g02.sql` | Nguyên | 12 bảng `LECTURE_MATERIAL`..`FINANCIAL_AID`, 2 cột dẫn xuất lưu trữ |
| 02.1 | `02_1_publish_violations.sql` | Nghiêm | Hàm bảng `ufn_Course_Publish_Violations`: mọi điều kiện xuất bản khóa học ở một nơi |
| 02.2 | `02_functions.sql` | Bảo | `ufn_Effective_Grade`, hàm 2.4a, hàm 2.4b |
| 03 | `03_views.sql` | Nhâm | `V_QUIZ`, `V_VIEWS_LECTURE`, `V_STUDENT_STATS`, `V_ANSWER_EXPECTED`, `V_ATTEMPT_EXPECTED` |
| 04.1 | `04_1_triggers_g05.sql` | Nghiêm | Trigger `COURSE`, `ORGANIZATION` |
| 04.2 | `04_2_triggers_g04.sql` | Nhâm | Trigger `ATTEMPT`, `ANSWER`, `ANSWER_OPTION` (yêu cầu 2.2.2) |
| 04.3 | `04_3_triggers_g02.sql` | Nguyên | Trigger `ENROLLMENT` (yêu cầu 2.2.1), `FINANCIAL_AID`, `PREREQUISITE`, `VIEWS_LECTURE`, `SECTION`, `LECTURE` |
| 04.4 | `04_4_triggers_g01.sql` | Duy | Trigger chuyên biệt hóa `USER`, `STUDENT`, `LECTURER`, `ADMIN` và 5 bảng bài đánh giá |
| 04.5 | `04_5_triggers_g03.sql` | Bảo | Trigger `CERTIFICATE`, `SUBMISSION` |
| 05.1 | `05_1_procedures_g05.sql` | Nghiêm | Thủ tục 2.1 |
| 05.2 | `05_2_procedures_g01.sql` | Duy | Thủ tục 2.3a, 2.3b |
| 06.1 | `06_1_people.sql` | Nhâm | Pha 1: người dùng, học viên, giảng viên, quản trị viên |
| 06.2 | `06_2_catalog_draft.sql` | Nguyên | Pha 2: tổ chức, khóa học `Draft`, tiên quyết, tuần học, học liệu |
| 06.3 | `06_3_assessments.sql` | Duy | Pha 3: bài đánh giá, quiz, bài tự luận, câu hỏi, phương án |
| 06.4 | `06_4_publish.sql` | Nghiêm | Pha 4: gắn điều phối viên, xuất bản 5 khóa học |
| 06.5 | `06_5_enroll_and_views.sql` | Nguyên | Pha 5: hỗ trợ tài chính, ghi danh đợt 1, tiến độ học liệu |
| 06.6 | `06_6_quiz_activity.sql` | Nhâm | Pha 6: lượt làm quiz, câu trả lời |
| 06.7 | `06_7_submissions_and_complete.sql` | Bảo | Pha 7: bài nộp, hoàn thành hoặc hủy khóa, chứng chỉ, ghi danh đợt 2 |
| 06.9 | `06_9_verify.sql` | Nghiêm | Pha 8: tự kiểm số dòng 25 bảng, tính toàn phần chuyên biệt hóa, đối chiếu điểm với kết quả tính tay |

---

## 5. Kiểm thử

Mỗi thành viên có một bộ kiểm thử tự động cho phần mình viết. Mỗi bộ in bảng `PASS`/`FAIL` cho từng ca. Mô tả từng ca nằm trong [`docs/TESTCASES.md`](docs/TESTCASES.md).

| Bộ | Phụ trách | Phạm vi | Số ca |
|---|---|---|---:|
| `test_g01.sql` | Duy | Trigger chuyên biệt hóa và khóa thang điểm, thủ tục 2.3, pha 3 | 12 |
| `test_g02.sql` | Nguyên | 12 bảng nhóm 2, trigger 2.2.1 và các trigger ghi danh, pha 2 và 5 | 14 |
| `test_g03.sql` | Bảo | Hàm 2.4, trigger chứng chỉ và bài nộp, pha 7 | 11 |
| `test_g04.sql` | Nhâm | 13 bảng nhóm 1, 5 khung nhìn, trigger 2.2.2, pha 1 và 6 | 18 |
| `test_g05.sql` | Nghiêm | Hàm điều kiện xuất bản, trigger khóa học và tổ chức, thủ tục 2.1, pha 4 và 8 | 26 |
| **Tổng** | | | **81** (đạt 81) |

`sql/demo.sql` chạy mỗi ca hợp lệ trong giao dịch rồi hoàn tác, và in mã lỗi cùng thông báo cho mỗi ca vi phạm. Vì vậy tệp chạy lại được nhiều lần trên cùng dữ liệu mẫu.

---

## 6. Quyết định thiết kế chính

1. **Khớp BTL1:** giữ đúng 25 bảng, khóa chính và khóa ngoại của BTL1. Quan hệ 1:1 giữa tổ chức và điều phối viên dùng chỉ mục duy nhất có lọc `UQ_ORGANIZATION_Coordinator`.
2. **Chỉ lưu 2 cột dẫn xuất** (`ANSWER.Earned_Score`, `ATTEMPT.Score`, `NOT NULL DEFAULT 0`) để có dây chuyền trigger hai tầng theo yêu cầu 2.2.2. Trigger đối chiếu với `V_ANSWER_EXPECTED` và `V_ATTEMPT_EXPECTED`, nên ghi tay giá trị sai công thức sẽ bị chặn. Các thuộc tính dẫn xuất còn lại được tính động:
   - `ENROLLMENT.Final_Score`: hàm 2.4a.
   - Số khóa đã ghi danh và đã hoàn thành của học viên: `V_STUDENT_STATS`.
   - `QUIZ.Close_Time`: `V_QUIZ`.
   - Trạng thái xem học liệu: `V_VIEWS_LECTURE`.
3. **Ràng buộc một dòng nằm trong `CREATE TABLE`.** Chỉ ràng buộc liên dòng hoặc liên bảng mới dùng trigger. Thủ tục và giao diện chỉ kiểm tra trước để báo lỗi sớm và rõ hơn.
4. **Mỗi quy tắc chỉ viết ở một nơi:**
   - Điều kiện xuất bản (cận dưới số tuần học, học liệu, bài đánh giá, câu hỏi, phương án, tổng trọng số bằng 1, tổng điểm câu hỏi, điều phối viên) nằm trong `ufn_Course_Publish_Violations`. Trigger và Checklist ở màn hình 3.1 cùng dùng hàm này.
   - Điều kiện cấp chứng chỉ nằm trong hàm 2.4b, được trigger hoàn thành khóa học và trigger cấp chứng chỉ gọi lại.
5. **Ràng buộc chuyển trạng thái và ràng buộc bất biến:**
   - Ràng buộc chuyển trạng thái chỉ được xét đúng lúc trạng thái đổi. Ví dụ: ghi danh mới, `In_Progress → Completed | Dropped`, lúc nộp lượt làm bài.
   - Ràng buộc bất biến được kiểm tra ở cả bảng cha lẫn bảng con.
   - Thang điểm bị khóa khi khóa học đã xuất bản và có học viên ghi danh.
6. **Kiểu dữ liệu:**
   - Ngày thuần lịch dùng `DATE`.
   - Mốc thời gian cần so sánh trong ngày dùng `DATETIME2(0)`.
   - Mọi khóa ngoại dùng `NO ACTION`, việc xóa dây chuyền tập trung trong `sp_Delete_Course` (chỉ xóa khóa học `Draft`).

Chi tiết lệnh tạo bảng, chữ ký thủ tục và hàm, danh sách trigger và mã lỗi: [`docs/SCHEMA_SPEC.md`](docs/SCHEMA_SPEC.md). Nội dung từng pha dữ liệu mẫu: [`docs/SAMPLE_DATA_CONTRACT.md`](docs/SAMPLE_DATA_CONTRACT.md).

---

## 7. Thành viên

| Họ và tên | MSSV | Phần việc chính |
|---|---|---|
| Lê Bảo Nghiêm (nhóm trưởng) | 2412252 | Đặc tả kỹ thuật chung, hàm điều kiện xuất bản, trigger `COURSE` và `ORGANIZATION`, **yêu cầu 2.1**, pha 4 và 8, khung ứng dụng, **màn hình 3.1**, tổng hợp báo cáo |
| Hà Văn Nhâm | 2412398 | 13 bảng nhóm 1, 5 khung nhìn, **yêu cầu 2.2.2**, pha 1 và 6, `demo.sql` |
| Nguyễn Thanh Nguyên | 2412359 | 12 bảng nhóm 2, **yêu cầu 2.2.1** và các trigger ghi danh, tuần học, học liệu, pha 2 và 5 |
| Nguyễn Hữu Duy | 2412520 | **Yêu cầu 2.3**, trigger chuyên biệt hóa và khóa thang điểm, pha 3, **màn hình 3.2** |
| Ngô Gia Bảo | 2410255 | **Yêu cầu 2.4**, trigger chứng chỉ và bài nộp, pha 7, **màn hình 3.3** |
