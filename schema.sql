create table profiles(id uuid primary key references auth.users on delete cascade, name text not null check(char_length(name)<=40), created_at timestamptz default now());
create table posts(id bigint generated always as identity primary key, user_id uuid not null default auth.uid() references profiles on delete cascade, body text not null default '' check(char_length(body)<=5000), image text, created_at timestamptz not null default now());
create table likes(post_id bigint references posts on delete cascade, user_id uuid default auth.uid() references profiles on delete cascade, primary key(post_id,user_id));
create table comments(id bigint generated always as identity primary key, post_id bigint not null references posts on delete cascade, user_id uuid not null default auth.uid() references profiles on delete cascade, body text not null check(char_length(body) between 1 and 1000), created_at timestamptz default now());

create function new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into profiles(id,name) values(new.id,left(coalesce(nullif(trim(new.raw_user_meta_data->>'name'),''),'User'),40)); return new; end $$;
create trigger on_signup after insert on auth.users for each row execute function new_user();

alter table profiles enable row level security;
alter table posts enable row level security;
alter table likes enable row level security;
alter table comments enable row level security;
grant select on profiles,posts,likes,comments to authenticated;
grant insert,delete on posts,likes,comments to authenticated;

create policy r on profiles for select to authenticated using(true);
create policy r on posts for select to authenticated using(true);
create policy r on likes for select to authenticated using(true);
create policy r on comments for select to authenticated using(true);
create policy i on posts for insert to authenticated with check(user_id=auth.uid());
create policy i on likes for insert to authenticated with check(user_id=auth.uid());
create policy i on comments for insert to authenticated with check(user_id=auth.uid());
create policy d on posts for delete to authenticated using(user_id=auth.uid());
create policy d on likes for delete to authenticated using(user_id=auth.uid());
create policy d on comments for delete to authenticated using(user_id=auth.uid());

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('photos','photos',true,5242880,'{image/*}');
create policy photo_upload on storage.objects for insert to authenticated with check(bucket_id='photos' and (storage.foldername(name))[1]=auth.uid()::text);
