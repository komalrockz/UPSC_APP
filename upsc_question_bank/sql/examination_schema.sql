BEGIN;
CREATE TABLE IF NOT EXISTS public.examinations (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 name text NOT NULL CHECK (btrim(name) <> ''),
 exam_year integer NOT NULL CHECK (exam_year BETWEEN 1950 AND 2100),
 is_demo boolean NOT NULL DEFAULT false,
 UNIQUE(name, exam_year, is_demo)
);
CREATE TABLE IF NOT EXISTS public.question_exam_links (
 question_id uuid NOT NULL REFERENCES public.questions(id) ON DELETE CASCADE,
 examination_id uuid NOT NULL REFERENCES public.examinations(id) ON DELETE RESTRICT,
 PRIMARY KEY(question_id, examination_id)
);
CREATE INDEX IF NOT EXISTS question_exam_links_exam_idx ON public.question_exam_links(examination_id);
ALTER TABLE public.examinations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.question_exam_links ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.examinations, public.question_exam_links FROM public, anon, authenticated;
GRANT SELECT ON public.examinations, public.question_exam_links TO anon, authenticated;
DROP POLICY IF EXISTS exam_catalog_read ON public.examinations;
CREATE POLICY exam_catalog_read ON public.examinations FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS exam_link_read ON public.question_exam_links;
CREATE POLICY exam_link_read ON public.question_exam_links FOR SELECT TO anon, authenticated USING (EXISTS (SELECT 1 FROM public.questions q WHERE q.id = question_id));
NOTIFY pgrst, 'reload schema';
COMMIT;
