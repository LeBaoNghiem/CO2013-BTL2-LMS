// Mục 3.3 (Ngô Gia Bảo): Thống kê tổ chức (2.3b), Hồ sơ điểm/chứng chỉ (2.4a/2.4b) & kích hoạt trigger hoàn thành, cấp chứng chỉ.
// Hợp đồng REST API: docs/SCHEMA_SPEC.md §6.
import { Router } from 'express';
import { pool, sql } from '../db.js';

const router = Router();

const cleanStr = (v) => {
  if (v === undefined || v === null) return null;
  const s = String(v).trim();
  return s.length > 0 ? s : null;
};

// Helper: Danh sách Học viên & Khóa học để đổ dropdown cho giao diện Hồ sơ 3.3
router.get('/analytics/lookups', async (_req, res) => {
  const [studentsRes, coursesRes, enrollmentsRes] = await Promise.all([
    pool.request().query(`
      SELECT s.User_ID AS Student_ID, u.Full_Name, u.Email
      FROM dbo.STUDENT AS s
      JOIN dbo.[USER] AS u ON u.User_ID = s.User_ID
      ORDER BY s.User_ID ASC
    `),
    pool.request().query(`
      SELECT Course_ID, Course_Name, Publication_Status
      FROM dbo.COURSE
      ORDER BY Course_ID ASC
    `),
    pool.request().query(`
      SELECT Student_ID, Course_ID, Enrollment_Type, Academic_Status
      FROM dbo.ENROLLMENT
      ORDER BY Student_ID ASC, Course_ID ASC
    `),
  ]);

  res.json({
    students: studentsRes.recordset,
    courses: coursesRes.recordset,
    enrollments: enrollmentsRes.recordset,
  });
});

// 1. GET /api/stats/organizations -> EXEC dbo.sp_Stats_Courses_By_Org (Mục 2.3b)
router.get('/stats/organizations', async (req, res) => {
  const orgKeyword = cleanStr(req.query.orgKeyword);
  const fromDate = cleanStr(req.query.fromDate);
  const toDate = cleanStr(req.query.toDate);

  let minEnrollments = 0;
  if (cleanStr(req.query.minEnrollments) !== null) {
    minEnrollments = Number(req.query.minEnrollments);
    if (!Number.isInteger(minEnrollments) || minEnrollments < 0) {
      return res.status(400).json({ error: 'minEnrollments phải là số nguyên không âm.' });
    }
  }

  let minPassRate = null;
  if (cleanStr(req.query.minPassRate) !== null) {
    minPassRate = Number(req.query.minPassRate);
    if (Number.isNaN(minPassRate) || minPassRate < 0 || minPassRate > 100) {
      return res.status(400).json({ error: 'minPassRate phải nằm trong khoảng 0 đến 100.' });
    }
  }

  const request = pool.request();
  request.input('Organization_Keyword', sql.NVarChar(150), orgKeyword);
  request.input('From_Date', sql.Date, fromDate);
  request.input('To_Date', sql.Date, toDate);
  request.input('Min_Enrollments', sql.Int, minEnrollments);
  request.input('Min_Pass_Rate', sql.Decimal(5, 2), minPassRate);

  const result = await request.execute('dbo.sp_Stats_Courses_By_Org');
  res.json(result.recordset);
});

// 2. GET /api/students/:studentId/courses/:courseId/summary
//    Gọi ufn_Calc_Final_Score (2.4a), ufn_Check_Certificate_Eligible (2.4b), V_STUDENT_STATS, ENROLLMENT, CERTIFICATE
router.get('/students/:studentId/courses/:courseId/summary', async (req, res) => {
  const studentId = cleanStr(req.params.studentId);
  const courseId = cleanStr(req.params.courseId);

  if (!studentId || !courseId) {
    return res.status(400).json({ error: 'Thiếu studentId hoặc courseId.' });
  }

  const request = pool.request();
  request.input('Student_ID', sql.VarChar(20), studentId);
  request.input('Course_ID', sql.VarChar(20), courseId);

  const result = await request.query(`
    SELECT
      @Student_ID AS Student_ID,
      u.Full_Name AS Student_Name,
      @Course_ID AS Course_ID,
      c.Course_Name,
      c.Passing_Score,
      e.Enrollment_Date,
      e.Enrollment_Type,
      e.Academic_Status,
      dbo.ufn_Calc_Final_Score(@Student_ID, @Course_ID) AS Final_Score,
      dbo.ufn_Check_Certificate_Eligible(@Student_ID, @Course_ID) AS Eligibility_Message,
      ISNULL(st.Enrolled_Courses_Count, 0) AS Enrolled_Courses_Count,
      ISNULL(st.Completed_Courses_Count, 0) AS Completed_Courses_Count,
      cert.Certificate_ID,
      cert.Issue_Date,
      cert.Verify_URL
    FROM (SELECT 1 AS dummy) AS d
    LEFT JOIN dbo.[USER] AS u ON u.User_ID = @Student_ID
    LEFT JOIN dbo.COURSE AS c ON c.Course_ID = @Course_ID
    LEFT JOIN dbo.ENROLLMENT AS e ON e.Student_ID = @Student_ID AND e.Course_ID = @Course_ID
    LEFT JOIN dbo.V_STUDENT_STATS AS st ON st.Student_ID = @Student_ID
    LEFT JOIN dbo.CERTIFICATE AS cert ON cert.Student_ID = @Student_ID AND cert.Course_ID = @Course_ID
  `);

  res.json(result.recordset[0]);
});

// 3. POST /api/enrollments/complete -> UPDATE dbo.ENROLLMENT SET Academic_Status = N'Completed' (kích hoạt trigger ENROLLMENT)
router.post('/enrollments/complete', async (req, res) => {
  const studentId = cleanStr(req.body?.studentId);
  const courseId = cleanStr(req.body?.courseId);

  if (!studentId || !courseId) {
    return res.status(400).json({ error: 'Vui lòng cung cấp đầy đủ studentId và courseId.' });
  }

  const request = pool.request();
  request.input('Student_ID', sql.VarChar(20), studentId);
  request.input('Course_ID', sql.VarChar(20), courseId);

  const result = await request.query(`
    UPDATE dbo.ENROLLMENT
    SET Academic_Status = N'Completed'
    WHERE Student_ID = @Student_ID
      AND Course_ID  = @Course_ID
  `);

  if (result.rowsAffected[0] === 0) {
    return res.status(400).json({ error: `Không tìm thấy bản ghi ghi danh (${studentId}, ${courseId}).` });
  }

  res.json({
    message: `Đã cập nhật trạng thái hoàn thành khóa học cho (${studentId}, ${courseId}).`,
    studentId,
    courseId,
    academicStatus: 'Completed',
  });
});

// 4. POST /api/certificates -> INSERT INTO dbo.CERTIFICATE (...) (kích hoạt trigger CERTIFICATE)
router.post('/certificates', async (req, res) => {
  const studentId = cleanStr(req.body?.studentId);
  const courseId = cleanStr(req.body?.courseId);
  let certificateId = cleanStr(req.body?.certificateId);
  let verifyUrl = cleanStr(req.body?.verifyUrl);
  const issueDate = cleanStr(req.body?.issueDate); // YYYY-MM-DD HH:mm:ss hoặc ISO, nếu bỏ trống lấy SYSDATETIME()

  if (!studentId || !courseId) {
    return res.status(400).json({ error: 'Vui lòng cung cấp đầy đủ studentId và courseId.' });
  }

  // Tự sinh Certificate_ID / Verify_URL nếu giao diện không nhập tay
  if (!certificateId) {
    certificateId = `CRT${Date.now().toString().slice(-6)}`;
  }
  if (!verifyUrl) {
    verifyUrl = `https://verify.lms.edu.vn/${certificateId}`;
  }

  const request = pool.request();
  request.input('Certificate_ID', sql.VarChar(20), certificateId);
  request.input('Issue_Date', sql.DateTime2(0), issueDate ? new Date(issueDate) : new Date());
  request.input('Verify_URL', sql.VarChar(300), verifyUrl);
  request.input('Student_ID', sql.VarChar(20), studentId);
  request.input('Course_ID', sql.VarChar(20), courseId);

  await request.query(`
    INSERT INTO dbo.CERTIFICATE (Certificate_ID, Issue_Date, Verify_URL, Student_ID, Course_ID)
    VALUES (@Certificate_ID, @Issue_Date, @Verify_URL, @Student_ID, @Course_ID)
  `);

  res.status(201).json({
    message: `Đã cấp chứng chỉ ${certificateId} thành công.`,
    certificateId,
    verifyUrl,
    studentId,
    courseId,
  });
});

export default router;