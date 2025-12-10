-- Enable access for Admins and Moderators to Transacciones and Mensajes

-- Helper function to check if user is admin or moderator
create or replace function public.is_admin_or_mod()
returns boolean as $$
begin
  return exists (
    select 1 from public.user_roles
    where user_id = auth.uid()
    and role in ('admin', 'moderador')
  );
end;
$$ language plpgsql security definer;

-- Policy Updates for TRANSACCIONES
create policy "Admins can view all transactions"
on public.transacciones for select
using (public.is_admin_or_mod());

create policy "Admins can update all transactions"
on public.transacciones for update
using (public.is_admin_or_mod());

-- Policy Updates for MENSAJES
create policy "Admins can view all messages"
on public.mensajes for select
using (public.is_admin_or_mod());

create policy "Admins can insert messages"
on public.mensajes for insert
with check (public.is_admin_or_mod());

-- Policy Updates for PRUEBAS_TRANSACCION
create policy "Admins can view proofs"
on public.pruebas_transaccion for select
using (public.is_admin_or_mod());
