// Mục 3.3 (Ngô Gia Bảo): Thống kê tổ chức (2.3b), Hồ sơ điểm/chứng chỉ (2.4a/2.4b) & kích hoạt.
// Hợp đồng REST API: docs/SCHEMA_SPEC.md §6.
import { Router } from 'express';
import { pool, sql } from '../db.js';

const router = Router();

// TODO (CV-16 - Bảo):
//   GET  /api/stats/organizations?orgKeyword=&fromDate=&toDate=&minEnrollments=&minPassRate= -> EXEC dbo.sp_Stats_Courses_By_Org (...)
//   GET  /api/students/:studentId/courses/:courseId/summary -> ufn_Calc_Final_Score + ufn_Check_Certificate_Eligible + V_STUDENT_STATS
// POST /api/enrollments/complete -> UPDATE dbo.ENROLLMENT SET Academic_Status = N'Completed' (kích hoạt trigger )
// POST /api/certificates -> INSERT INTO dbo.CERTIFICATE (...) (kích hoạt trigger )

void pool;
void sql;

export default router;
