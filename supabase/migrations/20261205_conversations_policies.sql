-- WAVIO: safe conversation creation and membership policies
alter table public.conversations
  add column if not exists created_by uuid references public.profiles(id) on delete set null;

drop policy if exists "Users create conversations" on public.conversations;
create policy "Users create conversations" on public.conversations
for insert to authenticated
with check (auth.uid() = created_by);

drop policy if exists "Creators add conversation members" on public.conversation_members;
create policy "Creators add conversation members" on public.conversation_members
for insert to authenticated
with check (
  user_id = auth.uid()
  or exists (
    select 1 from public.conversations c
    where c.id = conversation_id and c.created_by = auth.uid()
  )
);

drop policy if exists "Members view membership" on public.conversation_members;
create policy "Members view membership" on public.conversation_members
for select to authenticated
using (
  user_id = auth.uid()
  or exists (
    select 1 from public.conversation_members mine
    where mine.conversation_id = conversation_id and mine.user_id = auth.uid()
  )
);
