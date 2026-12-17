-- Meu Foco: dados de exemplo para UMA conta (só para visualizar o app).
-- Como usar: troque o e-mail abaixo, cole no SQL Editor do Supabase e clique em Run.
-- ATENÇÃO: apaga as tarefas, hobbies, blocos de foco, pausas e consumo DESSA conta antes de inserir.
-- As datas são relativas a hoje, então pode rodar de novo quando quiser "renovar" os dados.

do $$
declare
  v_email text := 'SEU_EMAIL_DE_TESTE@exemplo.com';  -- <<< troque aqui
  u uuid;
  t_estat uuid; t_relat uuid; t_ingles uuid; t_tcc uuid;
  h_livro uuid; h_violao uuid; h_corrida uuid;
  d int;
begin
  select id into u from auth.users where email = v_email;
  if u is null then
    raise exception 'Nenhum usuário com o e-mail %. Crie a conta pelo app primeiro.', v_email;
  end if;

  -- Limpa os dados dessa conta
  delete from public.urge_events   where user_id = u;
  delete from public.focus_sessions where user_id = u;
  delete from public.usage_daily    where user_id = u;
  delete from public.tasks          where user_id = u;
  delete from public.hobbies        where user_id = u;

  -- Configurações
  insert into public.settings (user_id, display_name, daily_limit_min, onboarded)
  values (u, 'Clarice', 30, true)
  on conflict (user_id) do update set daily_limit_min = 30, onboarded = true;

  -- Tarefas de hoje (3 por área, como o app sugere)
  insert into public.tasks (user_id, title, area, due_date, due_time, blocks, plan_when, plan_then, is_priority)
  values (u, 'Revisar capítulo 3 de Estatística', 'academico', current_date, '09:00', 2,
          'Quando eu sentar na mesa depois do café', 'abro o PDF e faço os exercícios 1 a 5', true)
  returning id into t_estat;
  insert into public.tasks (user_id, title, area, due_date, due_time, blocks, is_priority)
  values (u, 'Fichamento do artigo para o TCC', 'academico', current_date, '14:00', 1, false)
  returning id into t_tcc;
  insert into public.tasks (user_id, title, area, due_date, blocks, done)
  values (u, 'Lista de exercícios de Cálculo', 'academico', current_date, 1, true);

  insert into public.tasks (user_id, title, area, due_date, due_time, blocks, plan_when, plan_then, is_priority)
  values (u, 'Fechar relatório mensal', 'trabalho', current_date, '10:30', 2,
          'Quando abrir o notebook no trabalho', 'deixo só a planilha aberta por 25 min', true)
  returning id into t_relat;
  insert into public.tasks (user_id, title, area, due_date, due_time, blocks)
  values (u, 'Responder e-mails pendentes', 'trabalho', current_date, '16:00', 1);

  insert into public.tasks (user_id, title, area, due_date, due_time, blocks)
  values (u, 'Estudar inglês (Duolingo + podcast)', 'pessoal', current_date, '19:00', 1)
  returning id into t_ingles;
  insert into public.tasks (user_id, title, area, due_date, blocks, done)
  values (u, 'Ir à academia', 'pessoal', current_date, 2, true);

  -- Resto da semana
  insert into public.tasks (user_id, title, area, due_date, blocks) values
    (u, 'Preparar apresentação do grupo', 'academico', current_date + 1, 2),
    (u, 'Reunião de planejamento',        'trabalho',  current_date + 1, 1),
    (u, 'Mercado da semana',              'pessoal',   current_date + 2, 1),
    (u, 'Simulado de Estatística',        'academico', current_date + 3, 3),
    (u, 'Atualizar currículo',            'pessoal',   current_date + 4, 1),
    (u, 'Entregar relatório ao gestor',   'trabalho',  current_date + 4, 1),
    (u, 'Revisão geral da semana',        'pessoal',   current_date + 5, 1);
  -- Semana passada (concluídas)
  insert into public.tasks (user_id, title, area, due_date, blocks, done) values
    (u, 'Leitura do capítulo 2',  'academico', current_date - 2, 2, true),
    (u, 'Planilha de custos',     'trabalho',  current_date - 1, 1, true),
    (u, 'Organizar o quarto',     'pessoal',   current_date - 3, 1, true);

  -- Hobbies
  insert into public.hobbies (user_id, kind, name, next_step)
  values (u, 'Leitura', 'Carrie, de Stephen King', 'Continuar do capítulo 4')
  returning id into h_livro;
  insert into public.hobbies (user_id, kind, name, next_step)
  values (u, 'Música', 'Violão', 'Treinar a troca de G para C por 10 min')
  returning id into h_violao;
  insert into public.hobbies (user_id, kind, name, next_step)
  values (u, 'Movimento', 'Corrida', 'Volta de 2 km no quarteirão')
  returning id into h_corrida;
  insert into public.hobbies (user_id, kind, name, next_step)
  values (u, 'Criar', 'Desenho', 'Esboçar uma planta da janela');

  -- Blocos de foco: sequência de 9 dias (folhas da planta)
  for d in 0..8 loop
    insert into public.focus_sessions (user_id, task_id, started_at, minutes)
    values (u, case when d = 0 then t_estat else null end,
            (current_date - d) + time '09:00', 25);
    if d % 2 = 0 then
      insert into public.focus_sessions (user_id, task_id, started_at, minutes)
      values (u, case when d = 0 then t_relat else null end,
              (current_date - d) + time '14:00', 25);
    end if;
  end loop;

  -- Pausas conscientes (algumas viraram hobby = folha extra)
  insert into public.urge_events (user_id, app_label, outcome, hobby_id, created_at) values
    (u, 'Instagram', 'back_to_focus', null,      now() - interval '2 hours'),
    (u, 'TikTok',    'hobby',         h_livro,   now() - interval '1 day'),
    (u, 'Instagram', 'hobby',         h_violao,  now() - interval '2 days'),
    (u, 'YouTube',   'opened',        null,      now() - interval '3 days'),
    (u, 'Instagram', 'hobby',         h_corrida, now() - interval '4 days'),
    (u, 'TikTok',    'back_to_focus', null,      now() - interval '5 days');

  -- Consumo de redes nos últimos 7 dias (minutos, aberturas)
  insert into public.usage_daily (user_id, day, app_label, minutes, opens) values
    (u, current_date - 6, 'Instagram', 32, 21), (u, current_date - 6, 'TikTok', 25, 9),  (u, current_date - 6, 'YouTube', 15, 4),
    (u, current_date - 5, 'Instagram', 28, 18), (u, current_date - 5, 'TikTok', 14, 6),  (u, current_date - 5, 'YouTube', 12, 3),
    (u, current_date - 4, 'Instagram', 20, 14), (u, current_date - 4, 'TikTok', 10, 5),  (u, current_date - 4, 'YouTube',  8, 2),
    (u, current_date - 3, 'Instagram', 15, 11), (u, current_date - 3, 'TikTok',  9, 4),  (u, current_date - 3, 'YouTube', 10, 2),
    (u, current_date - 2, 'Instagram', 12, 9),  (u, current_date - 2, 'TikTok',  6, 3),  (u, current_date - 2, 'YouTube',  9, 2),
    (u, current_date - 1, 'Instagram', 14, 10), (u, current_date - 1, 'TikTok',  5, 3),  (u, current_date - 1, 'YouTube',  6, 1),
    (u, current_date,     'Instagram', 10, 7),  (u, current_date,     'TikTok',  4, 2),  (u, current_date,     'YouTube',  4, 1);
end $$;
