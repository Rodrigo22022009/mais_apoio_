-- Allow beneficiaries to create appointments only for their own beneficiary record.
drop policy if exists "beneficiary creates own support" on public.supports;
create policy "beneficiary creates own support" on public.supports for insert
  with check (exists (
    select 1 from public.beneficiaries b
    where b.id = beneficiary_id and b.profile_id = auth.uid()
  ));
