-- CASHIER multi-tenant foundation (Supabase/PostgreSQL)
create table public.stores (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  currency_code text not null default 'SDG',
  created_at timestamptz not null default now()
);
create table public.store_members (
  store_id uuid not null references public.stores(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','manager','cashier','inventory')),
  primary key (store_id,user_id)
);
create table public.products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  name text not null,
  barcode text,
  category text,
  cost_price numeric(14,2) not null default 0,
  sale_price numeric(14,2) not null default 0,
  quantity numeric(14,3) not null default 0,
  low_stock_threshold numeric(14,3) not null default 0,
  created_at timestamptz not null default now(),
  unique(store_id,barcode)
);
create table public.sales (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  invoice_number text not null,
  cashier_id uuid references auth.users(id),
  subtotal numeric(14,2) not null default 0,
  discount numeric(14,2) not null default 0,
  total numeric(14,2) not null default 0,
  payment_method text not null default 'cash',
  created_at timestamptz not null default now(),
  unique(store_id,invoice_number)
);
create table public.sale_items (
  id uuid primary key default gen_random_uuid(),
  sale_id uuid not null references public.sales(id) on delete cascade,
  product_id uuid not null references public.products(id),
  quantity numeric(14,3) not null,
  unit_price numeric(14,2) not null,
  line_total numeric(14,2) not null
);
-- Enable RLS and add membership-based policies before production deployment.
