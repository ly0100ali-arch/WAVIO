-- WAVIO conversation repair: avoid recursive RLS and create direct chats safely.
-- Apply this migration in Supabase SQL Editor.

drop policy if exists "Members view membership" on public.conversation_members;
create policy "Members view membership" on public.conversation_members
for select to authenticated
using (user_id = auth.uid());

drop policy if exists "Creators add conversation members" on public.conversation_members;

create or replace function public.create_direct_conversation(p_other_user uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_me uuid := auth.uid();
  v_conversation_id uuid;
begin
  if v_me is null then
    raise exception 'يجب تسجيل الدخول أولاً';
  end if;

  if p_other_user is null or p_other_user = v_me then
    raise exception 'اختر عضواً آخر لبدء المحادثة';
  end if;

  if not exists (select 1 from public.profiles where id = p_other_user) then
    raise exception 'هذا العضو غير موجود';
  end if;

  insert into public.conversations (title, is_group, created_by)
  values (
    (select coalesce(nullif(display_name, ''), 'محادثة') from public.profiles where id = p_other_user),
    false,
    v_me
  )
  returning id into v_conversation_id;

  insert into public.conversation_members (conversation_id, user_id)
  values (v_conversation_id, v_me), (v_conversation_id, p_other_user);

  return v_conversation_id;
end;
$$;

revoke all on function public.create_direct_conversation(uuid) from public;
grant execute on function public.create_direct_conversation(uuid) to authenticated;
