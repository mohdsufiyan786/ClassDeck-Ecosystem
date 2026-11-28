-- NoteVerse: Supabase Storage bucket + documented path layout.
-- Run in Supabase → SQL Editor (bucket id must match app: note-files).

insert into storage.buckets (id, name, public)
values ('note-files', 'note-files', true)
on conflict (id) do update set public = excluded.public;

-- Path layout (folders are virtual; created when you upload):
--   {course}/Semester {1-8}/{subject name}/unit_{unit}_{timestamp}.pdf
--
-- Examples aligned with the app subject lists:
--   BCA/Semester 1/Mathematics/unit_1_....pdf
--   BCA/Semester 1/C Programming/unit_2_....pdf
--
-- Use the exact subject names shown in the app (Firestore `subjects` or
-- lib/data/default_subjects.dart). Upload Center builds this path automatically.
