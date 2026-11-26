// Mục 3.2 (Nguyễn Hữu Duy): Danh sách khóa học & bộ lọc WHERE gọi SP 2.3a (sp_Search_Courses).
// Hợp đồng REST API: docs/SCHEMA_SPEC.md §6.
import { Router } from 'express';
import { pool, sql } from '../db.js';

const router = Router();

// TODO (CV-15 - Duy):
//   GET /api/courses?keyword=&orgId=&status=&lecturerId= -> EXEC dbo.sp_Search_Courses (...)

void pool;
void sql;

export default router;
