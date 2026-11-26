// Mục 3.1 (Lê Bảo Nghiêm): CRUD khóa học gọi SP 2.1 + Checklist Xuất bản (ufn_Course_Publish_Violations).
// Hợp đồng REST API: docs/SCHEMA_SPEC.md §6.
import { Router } from 'express';
import { pool, sql } from '../db.js';

const router = Router();

// TODO (CV-14 - Nghiêm):
//   GET    /api/lookups                      -> Danh sách ORGANIZATION & LECTURER cho dropdown Form 3.1
//   GET    /api/courses/:id/publish-violations -> SELECT Rule_Code, Object_Ref, Violation_Message FROM dbo.ufn_Course_Publish_Violations(@id)
//   POST   /api/courses                      -> EXEC dbo.sp_Insert_Course (...)
//   PUT    /api/courses/:id                  -> EXEC dbo.sp_Update_Course (...)
//   DELETE /api/courses/:id                  -> EXEC dbo.sp_Delete_Course (@Course_ID)

void pool;
void sql;

export default router;
