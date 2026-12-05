BEGIN;
ALTER TABLE public.question_solutions ADD COLUMN IF NOT EXISTS image_paths text[] NOT NULL DEFAULT '{}';
INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types) VALUES ('explanation-images','explanation-images',false,5242880,ARRAY['image/jpeg','image/png','image/webp']) ON CONFLICT(id) DO UPDATE SET public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
CREATE OR REPLACE FUNCTION public.can_read_explanation_image(p_path text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT public.is_admin() OR EXISTS (SELECT 1 FROM public.question_solutions s JOIN public.questions q ON q.id=s.question_id JOIN public.subjects sub ON sub.id=q.subject_id WHERE p_path=ANY(s.image_paths) AND q.status='published' AND sub.is_active AND (q.topic_id IS NULL OR EXISTS(SELECT 1 FROM public.topics t WHERE t.id=q.topic_id AND t.is_active)) AND EXISTS(SELECT 1 FROM public.attempts a WHERE a.question_id=q.id AND a.user_id=auth.uid()) AND (NOT q.is_premium OR EXISTS(SELECT 1 FROM public.subscriptions b WHERE b.user_id=auth.uid() AND b.status='active' AND b.starts_at<=now() AND b.expires_at>now())));
$$;
REVOKE ALL ON FUNCTION public.can_read_explanation_image(text) FROM public,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.can_read_explanation_image(text) TO authenticated;
DROP POLICY IF EXISTS explanation_image_read ON storage.objects;
CREATE POLICY explanation_image_read ON storage.objects FOR SELECT TO authenticated USING(bucket_id='explanation-images' AND public.can_read_explanation_image(name));
DROP POLICY IF EXISTS explanation_image_upload ON storage.objects;
CREATE POLICY explanation_image_upload ON storage.objects FOR INSERT TO authenticated WITH CHECK(bucket_id='explanation-images' AND public.is_admin());
CREATE OR REPLACE FUNCTION public.explanation_images(p_question_id uuid) RETURNS text[] LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $$
 SELECT coalesce(array_agg(x.path ORDER BY x.ord),'{}'::text[]) FROM public.question_solutions s CROSS JOIN LATERAL unnest(s.image_paths) WITH ORDINALITY x(path,ord) WHERE s.question_id=p_question_id AND public.can_read_explanation_image(x.path);
$$;
REVOKE ALL ON FUNCTION public.explanation_images(uuid) FROM public,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.explanation_images(uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.validate_question_publish() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NEW.status='published' THEN
  IF btrim(NEW.question_text)='' OR (SELECT count(*) FROM public.question_options WHERE question_id=NEW.id AND btrim(option_text)<>'')<>4 OR NOT EXISTS(SELECT 1 FROM public.question_solutions WHERE question_id=NEW.id AND (btrim(explanation)<>'' OR cardinality(image_paths)>0)) THEN RAISE EXCEPTION 'Published question needs four options and an explanation'; END IF;
 END IF; RETURN NEW;
END; $$;
REVOKE ALL ON FUNCTION public.validate_question_publish() FROM public,anon,authenticated;
create or replace function public.admin_save_question(p jsonb)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
 q uuid; opt uuid; correct uuid; i integer; target_status text; existing_status text;
begin
 if not public.is_admin() then raise exception 'Admin access required'; end if;
 q := nullif(p->>'id','')::uuid;
 target_status := p->>'status';
 if target_status is null or target_status not in ('draft','published','archived') then raise exception 'Invalid status'; end if;
 if coalesce(btrim(p->>'question_text'),'') = '' or (coalesce(btrim(p->>'explanation'),'') = '' and jsonb_array_length(coalesce(p->'image_paths','[]'::jsonb))=0) then raise exception 'Question and explanation required'; end if;
 if jsonb_typeof(p->'options') is distinct from 'array' then raise exception 'Four options required'; end if;
 if jsonb_array_length(p->'options') <> 4 then raise exception 'Four options required'; end if;
 if coalesce((p->>'correct_order')::integer,0) not between 1 and 4 then raise exception 'Invalid correct answer'; end if;
 if p ? 'image_paths' then
  if jsonb_typeof(p->'image_paths') <> 'array' or jsonb_array_length(p->'image_paths') > 10 then raise exception 'Invalid images'; end if;
  if exists(select 1 from jsonb_array_elements_text(p->'image_paths') as x(path) where not exists(select 1 from storage.objects o where o.bucket_id='explanation-images' and o.name=x.path)) then raise exception 'Image not uploaded'; end if;
 end if;
 if q is null then
  insert into public.questions(subject_id,question_text,status) values ((p->>'subject_id')::uuid,p->>'question_text','draft') returning id into q;
 else
  select status into existing_status from public.questions where id=q for update;
  if not found then raise exception 'Question not found'; end if;
  -- Preserve historical attempts: archive and create a new question instead of changing attempted content.
  if exists(select 1 from public.attempts where question_id=q) then
   if target_status='archived' then update public.questions set status='archived' where id=q; return q; end if;
   raise exception 'Question has attempts; archive it and create a replacement';
  end if;
 end if;
 update public.questions set status='draft', subject_id=(p->>'subject_id')::uuid, topic_id=nullif(p->>'topic_id','')::uuid, question_text=p->>'question_text', exam_type=p->>'exam_type', exam_year=nullif(p->>'exam_year','')::integer, difficulty=p->>'difficulty', source=nullif(p->>'source',''), language=coalesce(nullif(p->>'language',''),'en'), is_premium=coalesce((p->>'is_premium')::boolean,false) where id=q;
 for i in 1..4 loop
  if coalesce(btrim(p->'options'->>(i-1)),'')='' then raise exception 'Empty option'; end if;
  insert into public.question_options(question_id,option_order,option_text) values(q,i,p->'options'->>(i-1)) on conflict(question_id,option_order) do update set option_text=excluded.option_text returning id into opt;
  if i=(p->>'correct_order')::integer then correct:=opt; end if;
 end loop;
 insert into public.question_solutions(question_id,correct_option_id,explanation,reference_url) values(q,correct,coalesce(p->>'explanation',''),nullif(p->>'reference_url','')) on conflict(question_id) do update set correct_option_id=excluded.correct_option_id,explanation=excluded.explanation,reference_url=excluded.reference_url;
 if p ? 'image_paths' then
  update public.question_solutions set image_paths=array(select jsonb_array_elements_text(p->'image_paths')) where question_id=q;
 end if;
 update public.questions set status=target_status where id=q;
 return q;
end; $$;
revoke all on function public.admin_save_question(jsonb) from public, anon, authenticated;
grant execute on function public.admin_save_question(jsonb) to authenticated;

NOTIFY pgrst,'reload schema';
COMMIT;
