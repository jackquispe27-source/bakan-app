-- Migration to align with new documentation

-- 1. Update Transaction Status Enum
-- Postgres doesn't easily allow renaming enum values, so we'll create a new type and cast it.

create type transaction_status_new as enum (
  'iniciada',
  'pendiente_pago',
  'pago_en_verificacion',
  'pagada_retenida',
  'enviado',
  'completada',
  'en_disputa',
  'cancelada'
);

alter table public.transactions 
  alter column status drop default,
  alter column status type transaction_status_new using status::text::transaction_status_new,
  alter column status set default 'iniciada';

drop type transaction_status;
alter type transaction_status_new rename to transaction_status;

-- 2. Add Roles Table (Optional based on doc, but good for future)
create type user_role as enum ('usuario', 'admin');

create table public.user_roles (
  id uuid references auth.users not null primary key,
  role user_role default 'usuario'
);

alter table public.user_roles enable row level security;

create policy "Roles viewable by everyone." on user_roles for select using (true);

-- 3. Function to check role
create or replace function public.has_role(_user_id uuid, _role user_role)
returns boolean as $$
begin
  return exists (
    select 1 from public.user_roles
    where id = _user_id and role = _role
  );
end;
$$ language plpgsql security definer;

-- 4. Update Trigger to assign default role
create or replace function public.handle_new_user() 
returns trigger as $$
begin
  insert into public.profiles (id, full_name, avatar_url)
  values (new.id, new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'avatar_url');
  
  insert into public.user_roles (id, role)
  values (new.id, 'usuario');
  
  return new;
end;
$$ language plpgsql security definer;
