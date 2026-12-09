// Mục 3.2 (Nguyễn Hữu Duy): Danh sách khóa học & bộ lọc WHERE gọi SP 2.3a (sp_Search_Courses).
// Hợp đồng REST API: docs/SCHEMA_SPEC.md §6. Sắp xếp làm phía trình duyệt, thủ tục chỉ nhận tham số lọc.
import { Router } from 'express';
import { pool, sql } from '../db.js';

const router = Router();

const STATUSES = ['Draft', 'Published'];
const clean = (v) => (v === undefined || v === null || String(v).trim() === '' ? null : String(v).trim());

// GET /api/courses?keyword=&orgId=&status=&lecturerId=
router.get('/courses', async (req, res) => {
  const keyword = clean(req.query.keyword);
  const orgId = clean(req.query.orgId);
  const status = clean(req.query.status);
  const lecturerId = clean(req.query.lecturerId);

  // Tham số dài hơn khai báo của thủ tục sẽ bị cắt ngầm, nên báo lỗi trước khi gọi.
  if (keyword && keyword.length > 100) {
    return res.status(400).json({ error: 'Từ khóa tìm kiếm tối đa 100 ký tự.' });
  }
  if (status && !STATUSES.includes(status)) {
    return res.status(400).json({ error: `Trạng thái '${status}' không hợp lệ, chỉ nhận Draft hoặc Published.` });
  }
  if ((orgId && orgId.length > 20) || (lecturerId && lecturerId.length > 20)) {
    return res.status(400).json({ error: 'Mã tổ chức và mã giảng viên tối đa 20 ký tự.' });
  }

  const { recordset } = await pool.request()
    .input('Keyword', sql.NVarChar(100), keyword)
    .input('Organization_ID', sql.VarChar(20), orgId)
    .input('Publication_Status', sql.NVarChar(20), status)
    .input('Lecturer_ID', sql.VarChar(20), lecturerId)
    .execute('dbo.sp_Search_Courses');
  res.json(recordset);
});

export default router;
