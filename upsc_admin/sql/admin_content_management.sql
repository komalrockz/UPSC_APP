BEGIN;
GRANT INSERT, UPDATE ON public.examinations TO authenticated;
GRANT INSERT, UPDATE ON public.question_exam_links TO authenticated;
DROP POLICY IF EXISTS admin_exam_write ON public.examinations;
CREATE POLICY admin_exam_write ON public.examinations FOR ALL TO authenticated USING ((SELECT public.is_admin())) WITH CHECK ((SELECT public.is_admin()));
DROP POLICY IF EXISTS admin_link_write ON public.question_exam_links;
CREATE POLICY admin_link_write ON public.question_exam_links FOR ALL TO authenticated USING ((SELECT public.is_admin())) WITH CHECK ((SELECT public.is_admin()));
CREATE OR REPLACE FUNCTION public.admin_save_mapped_question(p jsonb,p_exam_id uuid DEFAULT NULL) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE q uuid;
BEGIN
 IF NOT public.is_admin() THEN RAISE EXCEPTION 'Admin access required'; END IF;
 q:=public.admin_save_question(p);
 IF p_exam_id IS NOT NULL THEN INSERT INTO public.question_exam_links(question_id,examination_id) VALUES(q,p_exam_id) ON CONFLICT DO NOTHING; END IF;
 RETURN q;
END; $$;
REVOKE ALL ON FUNCTION public.admin_save_mapped_question(jsonb,uuid) FROM public,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_save_mapped_question(jsonb,uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.admin_archive_question(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NOT public.is_admin() THEN RAISE EXCEPTION 'Admin access required'; END IF;
 UPDATE public.questions SET status='archived' WHERE id=p_id;
END; $$;
REVOKE ALL ON FUNCTION public.admin_archive_question(uuid) FROM public,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.admin_archive_question(uuid) TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
