-- Bakan Full Database Schema
-- Run this in Supabase SQL Editor to set up the complete database.
-- WARNING: This script drops existing types/tables to ensure a clean state. Back up data if necessary.

-- 1. CLEANUP (To ensure we can re-run)
drop table if exists public.password_resets;
drop table if exists public.registros_admin;
drop table if exists public.calificaciones;
drop table if exists public.pruebas_transaccion;
drop table if exists public.cuentas_bancarias_bakan;
drop table if exists public.perfiles_financieros;
drop table if exists public.disputas;
drop table if exists public.mensajes;
drop table if exists public.transacciones;
drop table if exists public.user_roles;
drop table if exists public.profiles;

drop type if exists tipo_cuenta;
drop type if exists tipo_prueba;
drop type if exists estado_pago_vendedor;
drop type if exists reembolso_estado;
drop type if exists estado_disputa;
drop type if exists tipo_mensaje;
drop type if exists tipo_producto;
drop type if exists estado_verificacion;
drop type if exists estado_cuenta;
drop type if exists estado_transaccion;
drop type if exists app_role;

-- 2. ENUMS
create type app_role as enum ('admin', 'moderador', 'usuario');
create type estado_transaccion as enum ('iniciada', 'pendiente_pago', 'pago_en_verificacion', 'pagada_retenida', 'enviado', 'completada', 'cancelada', 'en_disputa');
create type estado_cuenta as enum ('activo', 'suspendido', 'baneado');
create type estado_verificacion as enum ('no_verificado', 'pendiente', 'verificado', 'rechazado');
create type tipo_producto as enum ('digital', 'fisico');
create type tipo_mensaje as enum ('usuario_normal', 'sistema_automatico', 'admin');
create type estado_disputa as enum ('abierta', 'en_revision', 'resuelta_favor_comprador', 'resuelta_favor_vendedor', 'cerrada');
create type reembolso_estado as enum ('pendiente_devolucion', 'devuelto', 'no_aplica');
create type estado_pago_vendedor as enum ('pendiente_de_pago', 'pagado');
create type tipo_prueba as enum ('voucher_pago', 'prueba_envio', 'prueba_recepcion');
create type tipo_cuenta as enum ('ahorros', 'corriente');

-- 3. TABLES

-- 3.1 profiles
create table public.profiles (
  id uuid references auth.users on delete cascade not null primary key,
  nombre_completo text not null,
  telefono text,
  documento_identidad_url text,
  estado_cuenta estado_cuenta default 'activo',
  estado_verificacion estado_verificacion default 'no_verificado',
  fecha_registro timestamptz default now(),
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
alter table public.profiles enable row level security;
create policy "Public profiles are viewable by everyone." on profiles for select using (true);
create policy "Users can update own profile." on profiles for update using (auth.uid() = id);

-- 3.2 user_roles
create table public.user_roles (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references public.profiles(id) on delete cascade not null,
  role app_role not null,
  created_at timestamptz default now()
);
alter table public.user_roles enable row level security;
create policy "Roles viewable by everyone." on user_roles for select using (true);

-- 3.3 transacciones
create table public.transacciones (
  id uuid default gen_random_uuid() primary key,
  vendedor_id uuid references public.profiles(id),
  comprador_id uuid references public.profiles(id),
  titulo_producto text not null,
  descripcion text,
  tipo_producto tipo_producto not null,
  precio_producto numeric not null,
  comision_bakan numeric not null,
  monto_a_liberar numeric not null,
  estado estado_transaccion default 'iniciada',
  estado_pago_vendedor estado_pago_vendedor default 'pendiente_de_pago',
  codigo_invitacion text not null,
  voucher_pago_vendedor_url text,
  admin_id_verificador uuid references public.profiles(id),
  admin_id_mediador uuid references public.profiles(id),
  fecha_creacion timestamptz default now(),
  fecha_pago timestamptz,
  fecha_envio timestamptz,
  fecha_liberacion timestamptz,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
alter table public.transacciones enable row level security;
-- Policies for transactions
create policy "Users can see involved transactions." on transacciones for select
  using (auth.uid() = vendedor_id or auth.uid() = comprador_id);
create policy "Users can insert transactions (as seller)." on transacciones for insert
  with check (auth.uid() = vendedor_id); 
create policy "Users can update involved transactions." on transacciones for update
  using (auth.uid() = vendedor_id or auth.uid() = comprador_id);

-- 3.4 mensajes
create table public.mensajes (
  id uuid default gen_random_uuid() primary key,
  transaccion_id uuid references public.transacciones(id) not null,
  emisor_id uuid references public.profiles(id) not null,
  contenido text not null,
  url_archivo text,
  tipo_mensaje tipo_mensaje default 'usuario_normal',
  timestamp timestamptz default now()
);
alter table public.mensajes enable row level security;
create policy "See messages in own transactions" on mensajes for select
  using (exists (select 1 from transacciones where id = transaccion_id and (vendedor_id = auth.uid() or comprador_id = auth.uid())));
create policy "Send messages in own transactions" on mensajes for insert
  with check (exists (select 1 from transacciones where id = transaccion_id and (vendedor_id = auth.uid() or comprador_id = auth.uid())));

-- 3.5 disputas
create table public.disputas (
  id uuid default gen_random_uuid() primary key,
  transaccion_id uuid references public.transacciones(id) not null,
  reportante_id uuid references public.profiles(id) not null,
  motivo text not null,
  estado_disputa estado_disputa default 'abierta',
  resolucion_final text,
  reembolso_estado reembolso_estado default 'pendiente_devolucion',
  reembolso_banco_comprador text,
  reembolso_cuenta_comprador text,
  reembolso_voucher_url text,
  fecha_apertura timestamptz default now(),
  fecha_cierre timestamptz,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
alter table public.disputas enable row level security;
create policy "Users see own disputes" on disputas for select
  using (reportante_id = auth.uid());
create policy "Users create disputes" on disputas for insert
  with check (reportante_id = auth.uid());

-- 3.6 perfiles_financieros
create table public.perfiles_financieros (
  id uuid default gen_random_uuid() primary key,
  usuario_id uuid references public.profiles(id) not null,
  banco text not null,
  numero_cuenta text not null,
  tipo_cuenta tipo_cuenta not null,
  esta_activo boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
alter table public.perfiles_financieros enable row level security;
create policy "Users manage own financial profiles" on perfiles_financieros for all
  using (usuario_id = auth.uid());

-- 3.7 cuentas_bancarias_bakan
create table public.cuentas_bancarias_bakan (
  id uuid default gen_random_uuid() primary key,
  banco text not null,
  numero_cuenta_o_celular text not null,
  titular text not null,
  qr_image_url text,
  instrucciones_adicionales text,
  esta_activa boolean default true,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);
alter table public.cuentas_bancarias_bakan enable row level security;
create policy "Everyone can read bakan accounts" on cuentas_bancarias_bakan for select using (true);

-- 3.8 pruebas_transaccion
create table public.pruebas_transaccion (
  id uuid default gen_random_uuid() primary key,
  transaccion_id uuid references public.transacciones(id) not null,
  usuario_id uuid references public.profiles(id) not null,
  tipo_prueba tipo_prueba not null,
  url_archivo text not null,
  descripcion text,
  fecha_carga timestamptz default now()
);
alter table public.pruebas_transaccion enable row level security;
create policy "Uploaded by owner" on pruebas_transaccion for insert with check (usuario_id = auth.uid());
create policy "Viewable by transaction participants" on pruebas_transaccion for select
  using (exists (select 1 from transacciones where id = transaccion_id and (vendedor_id = auth.uid() or comprador_id = auth.uid())));

-- 3.9 calificaciones
create table public.calificaciones (
  id uuid default gen_random_uuid() primary key,
  transaccion_id uuid references public.transacciones(id) not null,
  calificador_id uuid references public.profiles(id) not null,
  calificado_id uuid references public.profiles(id) not null,
  puntuacion integer not null,
  comentario text,
  fecha timestamptz default now()
);
alter table public.calificaciones enable row level security;
create policy "Viewable by everyone" on calificaciones for select using (true);
create policy "Insert by calificador" on calificaciones for insert with check (calificador_id = auth.uid());

-- 3.10 registros_admin (Admin logs)
create table public.registros_admin (
  id uuid default gen_random_uuid() primary key,
  admin_id uuid references public.profiles(id) not null,
  transaccion_id uuid,
  usuario_afectado_id uuid,
  accion_realizada text not null,
  timestamp timestamptz default now()
);
-- No RLS needed for now if only admins will access via dashboard (or add specific policies)
alter table public.registros_admin enable row level security;

-- 3.11 password_resets
create table public.password_resets (
  id uuid default gen_random_uuid() primary key,
  email text not null,
  token text not null,
  fecha_expiracion timestamptz not null,
  created_at timestamptz default now()
);
alter table public.password_resets enable row level security;


-- 4. FUNCTIONS & TRIGGERS

-- Handle new user signup
create or replace function public.handle_new_user() 
returns trigger as $$
begin
  insert into public.profiles (id, nombre_completo, documento_identidad_url)
  values (
    new.id, 
    coalesce(new.raw_user_meta_data->>'full_name', 'Usuario Sin Nombre'), 
    null
  );
  
  -- Assign default role 'usuario'
  insert into public.user_roles (user_id, role)
  values (new.id, 'usuario');
  
  return new;
end;
$$ language plpgsql security definer;

-- Trigger for auth.users
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
