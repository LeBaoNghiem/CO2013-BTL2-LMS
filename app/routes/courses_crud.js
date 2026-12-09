// Mục 3.1 (Lê Bảo Nghiêm): CRUD khóa học gọi SP 2.1 + Checklist Xuất bản (ufn_Course_Publish_Violations).
// Hợp đồng REST API: docs/SCHEMA_SPEC.md §6. Lỗi THROW >= 50000 từ thủ tục/trigger được middleware chung
// trong server.js trả về HTTP 400 { error, code }; code dùng để giao diện gắn lỗi vào đúng trường.
import { Router } from 'express';
import { pool, sql } from '../db.js';

const router = Router();

// Chuỗi rỗng từ form coi như không nhập (NULL) để thủ tục báo "không được để trống".
const isBlank = (v) => v === undefined || v === null || String(v).trim() === '';
const text = (v) => (isBlank(v) ? null : String(v));
const decimal = (v) => (isBlank(v) ? null : Number(v));
const date = (v) => (isBlank(v) ? null : String(v).trim());

// Giá trị không đổi được sang kiểu tham số của thủ tục thì lỗi xảy ra TRƯỚC khi thủ tục chạy: điểm đạt
// 99999999 vượt DECIMAL(10, 4) thành HTTP 500, ngày 2026-02-30 bị đổi ngầm thành 2026-03-02.
// API tự từ chối các giá trị đó; điểm đạt dùng mã 54004 của thủ tục để giao diện gắn lỗi vào đúng ô.
function invalidInput(b) {
  if (!isBlank(b.Passing_Score)) {
    const n = Number(b.Passing_Score);
    if (!Number.isFinite(n) || Math.abs(n) >= 1e6) {   // DECIMAL(10, 4): tối đa 6 chữ số phần nguyên
      return {
        error: `Điểm đạt '${b.Passing_Score}' không hợp lệ, phải là số trong đoạn [0, 1] (ví dụ 0.65 nghĩa là đạt 65 phần trăm).`,
        code: 54004,
      };
    }
  }
  if (!isBlank(b.Creation_Date)) {
    const s = String(b.Creation_Date).trim();
    const d = new Date(`${s}T00:00:00Z`);
    // Đổi ngược ra chuỗi phải được đúng chuỗi ban đầu: bắt ngày không có thật như 2026-02-30
    if (!/^\d{4}-\d{2}-\d{2}$/.test(s) || Number.isNaN(d.getTime()) || d.toISOString().slice(0, 10) !== s) {
      return { error: `Ngày tạo '${s}' không hợp lệ, phải là ngày có thật dạng yyyy-mm-dd.` };
    }
  }
  return null;
}

// Mã khóa học từ URL khai báo VarChar(100) như tham số thủ tục: khai báo hẹp hơn thì mã dài bị cắt
// và có thể trúng một khóa học khác.
async function findCourse(courseId) {
  const { recordset } = await pool.request()
    .input('Course_ID', sql.VarChar(100), courseId)
    .query(`
      SELECT c.Course_ID, c.Course_Name, c.[Description], c.Publication_Status,
             CONVERT(VARCHAR(10), c.Creation_Date, 23) AS Creation_Date, c.Passing_Score,
             c.Organization_ID, o.Organization_Name, c.Lecturer_ID, u.Full_Name AS Lecturer_Name
      FROM dbo.COURSE AS c
      JOIN dbo.ORGANIZATION AS o ON o.Organization_ID = c.Organization_ID
      JOIN dbo.[USER] AS u ON u.User_ID = c.Lecturer_ID
      WHERE c.Course_ID = @Course_ID`);
  return recordset[0] ?? null;
}

// Dữ liệu cho các ô chọn của form: tổ chức, giảng viên, danh sách khóa học để chọn sửa.
router.get('/lookups', async (_req, res) => {
  const { recordsets } = await pool.request().query(`
    SELECT Organization_ID, Organization_Name, Coordinator_ID
    FROM dbo.ORGANIZATION ORDER BY Organization_ID;

    SELECT l.User_ID AS Lecturer_ID, u.Full_Name
    FROM dbo.LECTURER AS l JOIN dbo.[USER] AS u ON u.User_ID = l.User_ID
    ORDER BY l.User_ID;

    SELECT Course_ID, Course_Name, Publication_Status
    FROM dbo.COURSE ORDER BY Course_ID;`);
  res.json({ organizations: recordsets[0], lecturers: recordsets[1], courses: recordsets[2] });
});

router.get('/courses/:id', async (req, res) => {
  const course = await findCourse(req.params.id);
  if (!course) return res.status(404).json({ error: `Khóa học '${req.params.id}' không tồn tại.` });
  res.json(course);
});

// Checklist Xuất bản: trả về các điều kiện còn thiếu, mảng rỗng nghĩa là đủ điều kiện.
router.get('/courses/:id/publish-violations', async (req, res) => {
  const { recordset } = await pool.request()
    .input('Course_ID', sql.VarChar(100), req.params.id)
    .query(`SELECT Rule_Code, Object_Ref, Violation_Message
            FROM dbo.ufn_Course_Publish_Violations(@Course_ID)`);
  res.json(recordset);
});

router.post('/courses', async (req, res) => {
  const b = req.body ?? {};
  const bad = invalidInput(b);
  if (bad) return res.status(400).json(bad);
  // Kiểu tham số khớp khai báo trong sp_Insert_Course (nhận rộng hơn cột để thủ tục tự báo lỗi độ dài).
  await pool.request()
    .input('Course_ID', sql.VarChar(100), text(b.Course_ID))
    .input('Course_Name', sql.NVarChar(400), text(b.Course_Name))
    .input('Description', sql.NVarChar(sql.MAX), text(b.Description))
    .input('Passing_Score', sql.Decimal(10, 4), decimal(b.Passing_Score))
    .input('Organization_ID', sql.VarChar(100), text(b.Organization_ID))
    .input('Lecturer_ID', sql.VarChar(100), text(b.Lecturer_ID))
    .input('Creation_Date', sql.Date, date(b.Creation_Date))
    .execute('dbo.sp_Insert_Course');
  res.status(201).json(await findCourse(String(b.Course_ID).trim()));
});

router.put('/courses/:id', async (req, res) => {
  const b = req.body ?? {};
  const bad = invalidInput(b);
  if (bad) return res.status(400).json(bad);
  await pool.request()
    .input('Course_ID', sql.VarChar(100), req.params.id)
    .input('Course_Name', sql.NVarChar(400), text(b.Course_Name))
    .input('Description', sql.NVarChar(sql.MAX), text(b.Description))
    .input('Publication_Status', sql.NVarChar(100), text(b.Publication_Status))
    .input('Passing_Score', sql.Decimal(10, 4), decimal(b.Passing_Score))
    .input('Organization_ID', sql.VarChar(100), text(b.Organization_ID))
    .input('Lecturer_ID', sql.VarChar(100), text(b.Lecturer_ID))
    .execute('dbo.sp_Update_Course');
  res.json(await findCourse(req.params.id));
});

router.delete('/courses/:id', async (req, res) => {
  await pool.request()
    .input('Course_ID', sql.VarChar(100), req.params.id)
    .execute('dbo.sp_Delete_Course');
  res.json({ deleted: req.params.id });
});

export default router;
