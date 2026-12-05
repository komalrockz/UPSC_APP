BEGIN;
CREATE TABLE IF NOT EXISTS public.examination_subjects (
 examination_id uuid REFERENCES public.examinations(id) ON DELETE CASCADE,
 subject_id uuid REFERENCES public.subjects(id) ON DELETE CASCADE,
 PRIMARY KEY(examination_id,subject_id)
);
ALTER TABLE public.examination_subjects ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.examination_subjects FROM public,anon,authenticated;
GRANT SELECT ON public.examination_subjects TO anon,authenticated;
DROP POLICY IF EXISTS exam_subject_read ON public.examination_subjects;
CREATE POLICY exam_subject_read ON public.examination_subjects FOR SELECT USING (EXISTS(SELECT 1 FROM public.subjects s WHERE s.id=subject_id AND s.is_active));
INSERT INTO public.examination_subjects SELECT DISTINCT l.examination_id,q.subject_id FROM public.question_exam_links l JOIN public.questions q ON q.id=l.question_id ON CONFLICT DO NOTHING;
CREATE OR REPLACE FUNCTION public.sync_exam_subject() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ BEGIN INSERT INTO public.examination_subjects SELECT NEW.examination_id,q.subject_id FROM public.questions q WHERE q.id=NEW.question_id ON CONFLICT DO NOTHING; RETURN NEW; END; $$;
REVOKE ALL ON FUNCTION public.sync_exam_subject() FROM public,anon,authenticated;
DROP TRIGGER IF EXISTS sync_exam_subject ON public.question_exam_links;
CREATE TRIGGER sync_exam_subject AFTER INSERT OR UPDATE ON public.question_exam_links FOR EACH ROW EXECUTE FUNCTION public.sync_exam_subject();
CREATE OR REPLACE FUNCTION public.admin_assign_test(p_exam_id uuid,p_subject_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ BEGIN IF NOT public.is_admin() THEN RAISE EXCEPTION 'Admin required'; END IF; INSERT INTO public.examination_subjects VALUES(p_exam_id,p_subject_id) ON CONFLICT DO NOTHING; END; $$;
CREATE OR REPLACE FUNCTION public.admin_create_test(p_name text,p_year integer,p_demo boolean,p_subject_id uuid) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$ DECLARE e uuid; BEGIN IF NOT public.is_admin() THEN RAISE EXCEPTION 'Admin required'; END IF; INSERT INTO public.examinations(name,exam_year,is_demo) VALUES(btrim(p_name),p_year,p_demo) ON CONFLICT(name,exam_year,is_demo) DO UPDATE SET name=excluded.name RETURNING id INTO e; PERFORM public.admin_assign_test(e,p_subject_id); RETURN e; END; $$;
REVOKE ALL ON FUNCTION public.admin_assign_test(uuid,uuid),public.admin_create_test(text,integer,boolean,uuid) FROM public,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_assign_test(uuid,uuid),public.admin_create_test(text,integer,boolean,uuid) TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
