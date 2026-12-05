BEGIN;
DELETE FROM public.question_exam_links l USING public.examinations e, public.questions q WHERE l.examination_id=e.id AND l.question_id=q.id AND e.is_demo AND q.source='DEMO_V0102';
DELETE FROM public.examinations e WHERE e.is_demo AND NOT EXISTS (SELECT 1 FROM public.question_exam_links l WHERE l.examination_id=e.id);
COMMIT;
