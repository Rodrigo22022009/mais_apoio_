-- Allow approved administrators and coordinators to create and manage supports.
drop policy if exists "admin manages supports" on public.supports;
create policy "admin manages supports" on public.supports for all
  using (public.is_admin()) with check (public.is_admin());