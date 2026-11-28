USE BTL2_LMS;
GO

-- mo 8 luot thi voi submit_time = null truoc de them dap an khong bi rb-16 chan
INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time)
VALUES
    ('ASM001', 'USR001', 1, '2026-09-04 09:00:00', NULL),
    ('ASM001', 'USR001', 2, '2026-09-05 09:00:00', NULL),
    ('ASM001', 'USR002', 1, '2026-09-05 14:00:00', NULL),
    ('ASM001', 'USR003', 1, '2026-09-07 08:35:00', NULL),
    ('ASM003', 'USR003', 1, '2026-09-06 10:00:00', NULL),
    ('ASM003', 'USR005', 1, '2026-09-05 10:00:00', NULL),
    ('ASM003', 'USR006', 1, '2026-09-06 15:00:00', NULL),
    ('ASM005', 'USR005', 1, '2026-09-06 08:00:00', NULL);
GO

-- chon dap an cho 8 luot thi (trigger 2.2.2 tu cap nhat earned_score va score)
INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order)
VALUES
    ('ASM001', 'USR001', 1, 1), ('ASM001', 'USR001', 1, 2),
    ('ASM001', 'USR001', 2, 1), ('ASM001', 'USR001', 2, 2),
    ('ASM001', 'USR002', 1, 1), ('ASM001', 'USR002', 1, 2),
    ('ASM001', 'USR003', 1, 1), ('ASM001', 'USR003', 1, 2),
    ('ASM003', 'USR003', 1, 1), ('ASM003', 'USR003', 1, 2),
    ('ASM003', 'USR005', 1, 1), ('ASM003', 'USR005', 1, 2),
    ('ASM003', 'USR006', 1, 1), ('ASM003', 'USR006', 1, 2),
    ('ASM005', 'USR005', 1, 1), ('ASM005', 'USR005', 1, 2);
GO

INSERT INTO dbo.ANSWER_OPTION (Assessment_ID, Student_ID, Attempt_Order, Question_Order, Option_Order)
VALUES
    ('ASM001', 'USR001', 1, 1, 2),
    ('ASM001', 'USR001', 1, 2, 1),
    ('ASM001', 'USR001', 2, 1, 1),
    ('ASM001', 'USR001', 2, 2, 1), ('ASM001', 'USR001', 2, 2, 3),
    ('ASM001', 'USR002', 1, 1, 1),
    ('ASM001', 'USR002', 1, 2, 1), ('ASM001', 'USR002', 1, 2, 3),
    ('ASM001', 'USR003', 1, 1, 2),
    ('ASM001', 'USR003', 1, 2, 1), ('ASM001', 'USR003', 1, 2, 3),
    ('ASM003', 'USR003', 1, 1, 2),
    ('ASM003', 'USR003', 1, 2, 1), ('ASM003', 'USR003', 1, 2, 2),
    ('ASM003', 'USR005', 1, 1, 2),
    ('ASM003', 'USR005', 1, 2, 1), ('ASM003', 'USR005', 1, 2, 2),
    ('ASM003', 'USR006', 1, 1, 2),
    ('ASM003', 'USR006', 1, 2, 1), ('ASM003', 'USR006', 1, 2, 2), ('ASM003', 'USR006', 1, 2, 3),
    ('ASM005', 'USR005', 1, 1, 1),
    ('ASM005', 'USR005', 1, 2, 2), ('ASM005', 'USR005', 1, 2, 3);
GO

-- chot submit_time cho 8 luot da lam xong
UPDATE att
SET Submit_Time = s.Submit_Time
FROM dbo.ATTEMPT AS att
JOIN (VALUES
    ('ASM001', 'USR001', 1, CAST('2026-09-04 09:20:00' AS DATETIME2(0))),
    ('ASM001', 'USR001', 2, CAST('2026-09-05 09:25:00' AS DATETIME2(0))),
    ('ASM001', 'USR002', 1, CAST('2026-09-05 14:25:00' AS DATETIME2(0))),
    ('ASM001', 'USR003', 1, CAST('2026-09-07 09:00:00' AS DATETIME2(0))),
    ('ASM003', 'USR003', 1, CAST('2026-09-06 10:30:00' AS DATETIME2(0))),
    ('ASM003', 'USR005', 1, CAST('2026-09-05 10:35:00' AS DATETIME2(0))),
    ('ASM003', 'USR006', 1, CAST('2026-09-06 15:40:00' AS DATETIME2(0))),
    ('ASM005', 'USR005', 1, CAST('2026-09-06 08:35:00' AS DATETIME2(0)))
) AS s (Assessment_ID, Student_ID, Attempt_Order, Submit_Time)
  ON s.Assessment_ID = att.Assessment_ID
 AND s.Student_ID = att.Student_ID
 AND s.Attempt_Order = att.Attempt_Order;
GO

-- them 1 luot thi dang lam do chua nop (usr004 o asm005) de test ca bien
INSERT INTO dbo.ATTEMPT (Assessment_ID, Student_ID, Attempt_Order, Start_Time, Submit_Time)
VALUES ('ASM005', 'USR004', 1, '2026-09-10 09:00:00', NULL);

INSERT INTO dbo.ANSWER (Assessment_ID, Student_ID, Attempt_Order, Question_Order)
VALUES ('ASM005', 'USR004', 1, 1);

INSERT INTO dbo.ANSWER_OPTION (Assessment_ID, Student_ID, Attempt_Order, Question_Order, Option_Order)
VALUES ('ASM005', 'USR004', 1, 1, 1);
GO
