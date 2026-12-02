-- iZamoN: вкладка «Паём» — переписка покупателя и продавца по объявлению, связь с iZamoN, отзывы, жалобы.
-- Выполняется один раз в Supabase: SQL Editor → New query → вставить → Run.
-- Повторный запуск безопасен (ничего не удаляет и не дублирует).

-- Переписка: одна на (объявление, покупатель). ad_id пустой и seller_id = 'support' — переписка с iZamoN.
create table if not exists public.chat_threads (
  id            bigint generated always as identity primary key,
  created_at    timestamptz not null default now(),
  last_at       timestamptz not null default now(),
  ad_id         bigint,
  ad_title      text,
  ad_photo      text,
  seller_id     text        not null,
  buyer_id      text        not null,
  buyer_name    text,
  last_text     text,
  seller_unread integer     not null default 0,
  buyer_unread  integer     not null default 0,
  blocked_by    text
);
create index if not exists chat_threads_seller_idx on public.chat_threads (seller_id, last_at desc);
create index if not exists chat_threads_buyer_idx  on public.chat_threads (buyer_id, last_at desc);
create index if not exists chat_threads_pair_idx   on public.chat_threads (buyer_id, seller_id, ad_id);

-- Сообщения. warn — в тексте просьба о предоплате или номер карты (сайт показывает предупреждение).
create table if not exists public.chat_messages (
  id         bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  thread_id  bigint      not null references public.chat_threads(id) on delete cascade,
  sender_id  text        not null,
  body       text        not null,
  warn       boolean     not null default false
);
create index if not exists chat_messages_thread_idx on public.chat_messages (thread_id, id);

-- Отзывы о продавце: только покупатель, который переписывался с продавцом; один отзыв на переписку.
create table if not exists public.reviews (
  id          bigint generated always as identity primary key,
  created_at  timestamptz not null default now(),
  seller_id   text        not null,
  author_id   text        not null,
  author_name text,
  thread_id   bigint      not null unique,
  stars       smallint    not null check (stars between 1 and 5),
  body        text
);
create index if not exists reviews_seller_idx on public.reviews (seller_id, created_at desc);

-- Жалобы на переписку (смотрит владелец iZamoN).
create table if not exists public.chat_reports (
  id          bigint generated always as identity primary key,
  created_at  timestamptz not null default now(),
  thread_id   bigint      not null,
  reporter_id text        not null,
  reason      text
);

-- Закрываем таблицы от публичного ключа: читать и писать их может только наш сервер (service_role).
alter table public.chat_threads  enable row level security;
alter table public.chat_messages enable row level security;
alter table public.reviews       enable row level security;
alter table public.chat_reports  enable row level security;
