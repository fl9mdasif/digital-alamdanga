-- Digital Alamdanga — storage bucket for listing / rental photos.
-- Run AFTER 002_rls.sql.
-- Path convention: <user_id>/<filename>  (first folder = uploader's uid)

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'listing-photos', 'listing-photos', true,
  2097152,                                          -- 2 MB per file (adjust later)
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

create policy "photos public read" on storage.objects for select
  using (bucket_id = 'listing-photos');

create policy "photos upload own folder" on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'listing-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "photos update own" on storage.objects for update
  to authenticated
  using (bucket_id = 'listing-photos' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "photos delete own or admin" on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'listing-photos'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
  );
