-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- 1. PROFILES
-- Automatically created when a user signs up (via Trigger usually, but simple table here first)
create table public.profiles (
  id uuid references auth.users not null primary key,
  full_name text,
  avatar_url text,
  phone text,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- Enable Row Level Security (RLS)
alter table public.profiles enable row level security;

-- Policies for Profiles
create policy "Public profiles are viewable by everyone."
  on profiles for select
  using ( true );

create policy "Users can insert their own profile."
  on profiles for insert
  with check ( auth.uid() = id );

create policy "Users can update own profile."
  on profiles for update
  using ( auth.uid() = id );

-- 2. TRANSACTIONS
create type transaction_status as enum ('created', 'pending_payment', 'custody', 'shipped', 'completed');
create type commission_payer_type as enum ('seller', 'buyer');

create table public.transactions (
  id uuid default uuid_generate_v4() primary key,
  title text not null,
  amount numeric not null,
  commission_payer commission_payer_type default 'seller',
  status transaction_status default 'created',
  seller_id uuid references public.profiles(id) not null,
  buyer_id uuid references public.profiles(id),
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

alter table public.transactions enable row level security;

create policy "Transactions are viewable by participants."
  on transactions for select
  using ( auth.uid() = seller_id or auth.uid() = buyer_id );

create policy "Users can create transactions."
  on transactions for insert
  with check ( auth.uid() = seller_id ); -- Assumes creator is seller for now

create policy "Participants can update transaction."
  on transactions for update
  using ( auth.uid() = seller_id or auth.uid() = buyer_id );

-- 3. MESSAGES (Chat)
create type message_type as enum ('text', 'image', 'system_event');

create table public.messages (
  id uuid default uuid_generate_v4() primary key,
  transaction_id uuid references public.transactions(id) not null,
  sender_id uuid references public.profiles(id) not null,
  content text not null,
  type message_type default 'text',
  created_at timestamp with time zone default timezone('utc'::text, now()) not null
);

alter table public.messages enable row level security;

create policy "Messages viewable by transaction participants."
  on messages for select
  using (
    exists (
      select 1 from transactions
      where id = messages.transaction_id
      and (seller_id = auth.uid() or buyer_id = auth.uid())
    )
  );

create policy "Participants can send messages."
  on messages for insert
  with check (
    exists (
      select 1 from transactions
      where id = messages.transaction_id
      and (seller_id = auth.uid() or buyer_id = auth.uid())
    )
  );

-- Function to handle new user signup (Optional but recommended)
create or replace function public.handle_new_user() 
returns trigger as $$
begin
  insert into public.profiles (id, full_name, avatar_url)
  values (new.id, new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'avatar_url');
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
