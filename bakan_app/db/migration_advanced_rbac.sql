-- Advanced RBAC: Hierarchy and Team Management

-- 1. Helper Functions
create or replace function public.is_admin()
returns boolean as $$
begin
  return exists (
    select 1 from public.user_roles
    where user_id = auth.uid()
    and role = 'admin'
  );
end;
$$ language plpgsql security definer;

create or replace function public.is_staff()
returns boolean as $$
begin
  return exists (
    select 1 from public.user_roles
    where user_id = auth.uid()
    and role in ('admin', 'moderador')
  );
end;
$$ language plpgsql security definer;

-- 2. Policy Updates for USER_ROLES (Team Management)
-- Only Admins can view/edit roles. Normal users can read their own role (handled by existing policy? let's refine).
drop policy if exists "Roles viewable by everyone." on public.user_roles;

create policy "Admins can manage all roles"
on public.user_roles for all
using (public.is_admin());

create policy "Users can read own role"
on public.user_roles for select
using (auth.uid() = user_id);

-- 3. Policy Updates for TRANSACCIONES (Staff Access)
-- Existing policy "Admins can view all transactions" covered by is_admin_or_mod() which is basically is_staff()
-- We can keep the previous migration policies if is_admin_or_mod() is present.
-- Let's ensure is_admin_or_mod uses the new hierarchy concept if needed, but 'admin' and 'moderador' are the strings.

-- 4. Bootstrapping: Claim Owner
-- Function to allow the VERY FIRST admin to be created if none exist.
create or replace function public.claim_owner_role()
returns void as $$
declare
  admin_count integer;
begin
  select count(*) into admin_count from public.user_roles where role = 'admin';
  
  if admin_count = 0 then
    insert into public.user_roles (user_id, role)
    values (auth.uid(), 'admin');
  else
    raise exception 'Admin role already claimed.';
  end if;
end;
$$ language plpgsql security definer;
