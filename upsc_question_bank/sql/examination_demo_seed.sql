-- Development only: link existing demo questions, without copying or changing them.
BEGIN;
DO $seed$
DECLARE r record; eid uuid; n integer;
BEGIN
 FOR r IN SELECT * FROM (VALUES
 ('polity', 'Rajyaseva Pre', 2026, 0),
 ('polity', 'Combine Pre', 2026, 2),
 ('polity', 'Group C Pre', 2024, 4),
 ('history', 'Combine Pre', 2025, 0),
 ('geography', 'Group C Pre', 2024, 0)
 ) AS v(slug, exam_name, yr, skip_count) LOOP
 INSERT INTO public.examinations(name,exam_year,is_demo) VALUES(r.exam_name,r.yr,true)
 ON CONFLICT(name,exam_year,is_demo) DO UPDATE SET name=excluded.name RETURNING id INTO eid;
 INSERT INTO public.question_exam_links(question_id,examination_id)
 SELECT q.id,eid FROM public.questions q JOIN public.subjects s ON s.id=q.subject_id
 WHERE s.slug=r.slug AND q.source='DEMO_V0102' AND q.status='published'
 ORDER BY q.id OFFSET r.skip_count LIMIT 2 ON CONFLICT DO NOTHING;
 SELECT count(*) INTO n FROM public.question_exam_links l JOIN public.questions q ON q.id=l.question_id JOIN public.subjects s ON s.id=q.subject_id WHERE l.examination_id=eid AND s.slug=r.slug AND q.source='DEMO_V0102' AND q.status='published';
 IF n <> 2 THEN RAISE EXCEPTION 'Expected two demo questions for % / %',r.slug,r.exam_name; END IF;
 END LOOP;
END $seed$;
COMMIT;
SELECT s.name,e.name,e.exam_year,count(*) FROM public.question_exam_links l JOIN public.questions q ON q.id=l.question_id JOIN public.subjects s ON s.id=q.subject_id JOIN public.examinations e ON e.id=l.examination_id WHERE e.is_demo GROUP BY s.name,e.name,e.exam_year ORDER BY s.name,e.exam_year DESC,e.name;
