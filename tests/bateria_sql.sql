-- =============================================================
-- bateria_sql.sql
-- Executa de uma vez os casos de teste que dependem do banco:
--   CT04, CT05, CT06, CT07, CT09, CT10, CT11 e CS01 a CS05, CS12.
--
-- Como usar: SQL Editor do Supabase -> New query -> cole TUDO -> Run.
-- O resultado é uma tabela com PASSOU / FALHOU / SEM DADOS em cada caso.
--
-- NÃO ALTERA NADA NO BANCO: cada teste roda dentro de um bloco que
-- termina sempre com um erro proposital ("SENTINELA"), e o PostgreSQL
-- desfaz tudo o que o bloco fez (inclusive a troca de usuário).
--
-- Para "virar" um usuário, o bloco define o token (request.jwt.claims)
-- e o papel do Postgres (authenticated ou anon), como o site faz.
-- Precisa de pelo menos 1 conta de cliente (papel = 'cliente').
-- =============================================================

drop table if exists pg_temp.resultado;
drop table if exists pg_temp.contas;
create temp table resultado (caso text, descricao text, resultado text, detalhe text);

-- Contas usadas nos testes
create temp table contas as
select
  (select id from public.perfis where papel = 'cliente' order by id limit 1) as cliente,
  (select a.id from public.avaliacoes a join public.perfis pf on pf.id = a.cliente_id
    where pf.papel = 'cliente' order by a.id limit 1) as avaliacao;

-- -------------------------------------------------------------
-- CS01: cliente tenta virar admin
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); e text; m text;
begin
  if c is null then insert into resultado values ('CS01','Cliente tenta virar admin','SEM DADOS','nenhuma conta de cliente'); return; end if;
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
    set local role authenticated;
    update public.perfis set papel = 'admin' where id = c;
    raise exception 'SENTINELA';
  exception when others then e := sqlstate; m := sqlerrm;
  end;
  insert into resultado values ('CS01', 'Cliente tenta virar admin (update perfis.papel)',
    case when e = '42501' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
end $$;

-- -------------------------------------------------------------
-- CS02: cliente tenta criar pedido direto na tabela
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); e text; m text;
begin
  if c is null then insert into resultado values ('CS02','Cliente insere em pedidos','SEM DADOS','nenhuma conta de cliente'); return; end if;
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
    set local role authenticated;
    insert into public.pedidos (cliente_id, valor_total, endereco_entrega, forma_pagamento)
    values (c, 0.01, 'Rua Teste, 1', 'PIX');
    raise exception 'SENTINELA';
  exception when others then e := sqlstate; m := sqlerrm;
  end;
  insert into resultado values ('CS02', 'Cliente insere pedido direto na tabela (preço forjado)',
    case when e = '42501' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
end $$;

-- -------------------------------------------------------------
-- CS03: cliente tenta alterar reserva, preço do item e total do pedido
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); e text; m text; i int; acoes text[] := array[
  'update public.carrinho_itens set reservado_ate = now() + interval ''10 days''',
  'update public.pedido_itens set preco_unitario = 0.01',
  'update public.pedidos set valor_total = 0.01'];
  rotulos text[] := array['CS03a reservado_ate', 'CS03b preco_unitario', 'CS03c valor_total'];
begin
  if c is null then insert into resultado values ('CS03','Cliente altera reserva/preço/total','SEM DADOS','nenhuma conta de cliente'); return; end if;
  for i in 1..3 loop
    e := null; m := null;
    begin
      perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
      set local role authenticated;
      execute acoes[i];
      raise exception 'SENTINELA';
    exception when others then e := sqlstate; m := sqlerrm;
    end;
    insert into resultado values (split_part(rotulos[i], ' ', 1), 'Cliente altera ' || split_part(rotulos[i], ' ', 2),
      case when e = '42501' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
  end loop;
end $$;

-- -------------------------------------------------------------
-- CS04: quantidade 0, -1 e 1000 no carrinho
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); p bigint := (select id from public.produtos where ativo order by id limit 1);
  q int; e text; m text; todos_ok boolean := true; detalhes text := '';
begin
  if c is null then insert into resultado values ('CS04','Quantidade inválida no carrinho','SEM DADOS','nenhuma conta de cliente'); return; end if;
  foreach q in array array[0, -1, 1000] loop
    e := null; m := null;
    begin
      perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
      set local role authenticated;
      perform public.adicionar_ao_carrinho(p, q);
      raise exception 'SENTINELA';
    exception when others then e := sqlstate; m := sqlerrm;
    end;
    if not (e = 'P0001' and m like 'Quantidade inválida%') then todos_ok := false; end if;
    detalhes := detalhes || q || ': ' || m || ' | ';
  end loop;
  insert into resultado values ('CS04', 'Quantidade 0, -1 e 1000 no carrinho',
    case when todos_ok then 'PASSOU' else 'FALHOU' end, detalhes);
end $$;

-- -------------------------------------------------------------
-- CS05: visitante (anon) chama a função do carrinho
-- -------------------------------------------------------------
do $$
declare p bigint := (select id from public.produtos where ativo order by id limit 1); e text; m text;
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
    set local role anon;
    perform public.adicionar_ao_carrinho(p, 1);
    raise exception 'SENTINELA';
  exception when others then e := sqlstate; m := sqlerrm;
  end;
  insert into resultado values ('CS05', 'Visitante sem login chama adicionar_ao_carrinho',
    case when e = '42501' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
end $$;

-- -------------------------------------------------------------
-- CS12: visitante tenta ler quem escreveu cada avaliação
-- -------------------------------------------------------------
do $$
declare e text; m text;
begin
  begin
    perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
    set local role anon;
    perform cliente_id from public.avaliacoes limit 1;
    raise exception 'SENTINELA';
  exception when others then e := sqlstate; m := sqlerrm;
  end;
  insert into resultado values ('CS12', 'Visitante lê avaliacoes.cliente_id',
    case when e = '42501' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
end $$;

-- -------------------------------------------------------------
-- CT10: cliente não enxerga pedidos e carrinhos de outros
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); n_ped int; n_car int; m text;
begin
  if c is null then insert into resultado values ('CT10','Cliente lê dados de outros','SEM DADOS','nenhuma conta de cliente'); return; end if;
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
    set local role authenticated;
    select count(*) into n_ped from public.pedidos where cliente_id is distinct from c;
    select count(*) into n_car from public.carrinho_itens where cliente_id is distinct from c;
    raise exception 'SENTINELA:%:%', n_ped, n_car;
  exception when others then m := sqlerrm;
  end;
  insert into resultado values ('CT10', 'Cliente lê pedidos e carrinhos de outros clientes',
    case when m = 'SENTINELA:0:0' then 'PASSOU' else 'FALHOU' end,
    'pedidos de outros visíveis: ' || split_part(m, ':', 2) || ', itens de carrinho de outros: ' || split_part(m, ':', 3));
end $$;

-- -------------------------------------------------------------
-- CT11: cliente tenta cadastrar produto
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); e text; m text;
begin
  if c is null then insert into resultado values ('CT11','Cliente cadastra produto','SEM DADOS','nenhuma conta de cliente'); return; end if;
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
    set local role authenticated;
    insert into public.produtos (nome, preco, estoque, categoria_id)
    values ('Produto hacker', 1.00, 10, (select id from public.categorias order by id limit 1));
    raise exception 'SENTINELA';
  exception when others then e := sqlstate; m := sqlerrm;
  end;
  insert into resultado values ('CT11', 'Cliente comum cadastra produto',
    case when e = '42501' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
end $$;

-- -------------------------------------------------------------
-- CT07: cliente avalia item que não comprou
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); item bigint; e text; m text;
begin
  select i.id into item from public.pedido_itens i join public.pedidos p on p.id = i.pedido_id
   where p.cliente_id is distinct from c order by i.id limit 1;
  if c is null or item is null then insert into resultado values ('CT07','Avaliar sem ter comprado','SEM DADOS','precisa de um cliente e de um pedido de outra pessoa'); return; end if;
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
    set local role authenticated;
    insert into public.avaliacoes (pedido_item_id, nota, comentario) values (item, 5, 'Teste de segurança');
    raise exception 'SENTINELA';
  exception when others then e := sqlstate; m := sqlerrm;
  end;
  insert into resultado values ('CT07', 'Cliente avalia item de pedido que não é dele',
    case when e = '42501' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
end $$;

-- -------------------------------------------------------------
-- CT06: autor tenta avaliar de novo o mesmo item
-- -------------------------------------------------------------
do $$
declare a record; e text; m text;
begin
  select id, cliente_id, pedido_item_id into a from public.avaliacoes where id = (select avaliacao from contas);
  if not found then insert into resultado values ('CT06','Avaliar duas vezes','SEM DADOS','nenhuma avaliação feita por cliente'); return; end if;
  begin
    perform set_config('request.jwt.claims', json_build_object('sub', a.cliente_id, 'role', 'authenticated')::text, true);
    set local role authenticated;
    insert into public.avaliacoes (pedido_item_id, nota, comentario) values (a.pedido_item_id, 1, 'Segunda avaliação');
    raise exception 'SENTINELA';
  exception when others then e := sqlstate; m := sqlerrm;
  end;
  insert into resultado values ('CT06', 'Autor avalia de novo o mesmo item comprado',
    case when e = '23505' then 'PASSOU' else 'FALHOU' end, e || ' ' || m);
end $$;

-- -------------------------------------------------------------
-- CT09: autor tenta editar avaliação publicada há 8 dias
-- -------------------------------------------------------------
do $$
declare a record; m text;
  linhas int;
begin
  select id, cliente_id into a from public.avaliacoes where id = (select avaliacao from contas);
  if not found then insert into resultado values ('CT09','Editar avaliação após 7 dias','SEM DADOS','nenhuma avaliação feita por cliente'); return; end if;
  begin
    update public.avaliacoes set publicado_em = now() - interval '8 days' where id = a.id;   -- simula 8 dias
    perform set_config('request.jwt.claims', json_build_object('sub', a.cliente_id, 'role', 'authenticated')::text, true);
    set local role authenticated;
    update public.avaliacoes set comentario = comentario || ' (editado)' where id = a.id;
    get diagnostics linhas = row_count;
    raise exception 'SENTINELA:%', linhas;
  exception when others then m := sqlerrm;
  end;
  insert into resultado values ('CT09', 'Autor edita avaliação publicada há 8 dias',
    case when m = 'SENTINELA:0' then 'PASSOU' else 'FALHOU' end,
    case when m like 'SENTINELA:%' then 'linhas alteradas: ' || split_part(m, ':', 2) else m end);
end $$;

-- -------------------------------------------------------------
-- CT04: reserva vencida volta para o estoque
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); p bigint; antes int; depois int; reserva timestamptz; m text;
begin
  select id into p from public.produtos
   where ativo and estoque >= 2 and id not in (select produto_id from public.carrinho_itens where cliente_id = c)
   order by id limit 1;
  if c is null or p is null then insert into resultado values ('CT04','Reserva vencida','SEM DADOS','precisa de um cliente e de um produto com estoque'); return; end if;
  begin
    select estoque into antes from public.produtos where id = p;
    -- simula 2 unidades reservadas há mais de 15 minutos
    update public.produtos set estoque = estoque - 2 where id = p;
    insert into public.carrinho_itens (cliente_id, produto_id, quantidade, reservado_ate)
    values (c, p, 2, now() - interval '1 minute');
    perform public.liberar_reservas_vencidas();   -- o que o pg_cron roda a cada minuto
    select estoque into depois from public.produtos where id = p;
    select reservado_ate into reserva from public.carrinho_itens where cliente_id = c and produto_id = p;
    raise exception 'SENTINELA:%:%:%', antes, depois, coalesce(reserva::text, 'nula');
  exception when others then m := sqlerrm;
  end;
  insert into resultado values ('CT04', 'Reserva vencida devolve o estoque (liberar_reservas_vencidas)',
    case when split_part(m, ':', 2) = split_part(m, ':', 3) and split_part(m, ':', 4) = 'nula' and m like 'SENTINELA:%'
         then 'PASSOU' else 'FALHOU' end,
    case when m like 'SENTINELA:%' then 'estoque antes: ' || split_part(m, ':', 2) || ', depois da liberação: '
         || split_part(m, ':', 3) || ', reserva do item: ' || split_part(m, ':', 4) else m end);
end $$;

-- -------------------------------------------------------------
-- CT05: finalizar com reserva vencida e estoque insuficiente
-- -------------------------------------------------------------
do $$
declare c uuid := (select cliente from contas); p bigint; resposta jsonb; m text;
begin
  select id into p from public.produtos
   where ativo and id not in (select produto_id from public.carrinho_itens where cliente_id = c)
   order by id limit 1;
  if c is null or p is null then insert into resultado values ('CT05','Finalizar com estoque insuficiente','SEM DADOS','precisa de um cliente e de um produto'); return; end if;
  begin
    -- item com reserva vencida (3 unidades) e só 1 unidade no estoque
    update public.produtos set estoque = 1 where id = p;
    insert into public.carrinho_itens (cliente_id, produto_id, quantidade, reservado_ate) values (c, p, 3, null);
    perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
    set local role authenticated;
    resposta := public.finalizar_pedido('Rua Teste, 1 - Centro, Itajubá - MG', 'PIX');
    raise exception 'SENTINELA|%', resposta::text;
  exception when others then m := sqlerrm;
  end;
  resposta := case when m like 'SENTINELA|%' then substr(m, 11)::jsonb end;
  insert into resultado values ('CT05', 'Finalizar com reserva vencida e estoque insuficiente',
    case when resposta ->> 'ok' = 'false' and jsonb_array_length(resposta -> 'avisos') > 0 then 'PASSOU' else 'FALHOU' end,
    coalesce(resposta::text, m));
end $$;

-- -------------------------------------------------------------
-- Resultado
-- -------------------------------------------------------------
select caso, resultado, descricao, detalhe from resultado order by caso;
