-- Fix Storage upload 403: "new row violates row-level security policy"
-- Run once in Supabase Dashboard → SQL → New query → Run.
-- Bucket id must match your app (default: note-files, see AppSecrets.supabasePdfBucket).

-- Optional: remove old test policies you created with the same names.
drop policy if exists "note_files_select_public" on storage.objects;
drop policy if exists "note_files_insert_public" on storage.objects;
drop policy if exists "note_files_update_public" on storage.objects;
drop policy if exists "note_files_delete_public" on storage.objects;

create policy "note_files_select_public"
on storage.objects for select
to public
using (bucket_id = 'note-files');

create policy "note_files_insert_public"
on storage.objects for insert
to public
with check (bucket_id = 'note-files');

create policy "note_files_update_public"
on storage.objects for update
to public
using (bucket_id = 'note-files')
with check (bucket_id = 'note-files');

create policy "note_files_delete_public"
on storage.objects for delete
to public
using (bucket_id = 'note-files');
