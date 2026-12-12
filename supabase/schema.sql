-- ════════════════════════════════════════════════════════════════════════
-- Fazenda Carvalho Cruz — estrutura do banco (Supabase / Postgres)
-- GERADO por scripts/gerar-schema.mjs a partir de src/lib/esquema.js.
-- Não edite à mão: mude o esquema e rode `npm run schema`.
--
-- Pode rodar quantas vezes quiser (SQL Editor → cole tudo → Run): cria o que
-- falta, acrescenta colunas novas e não apaga nada.
-- ════════════════════════════════════════════════════════════════════════

-- Conta do Modo Campo (o celular dos tratoristas): só vê os cadastros e só
-- lança abastecimento, horímetro, as saídas/entradas do depósito de químicos e
-- o ticket da balança (só quem está marcado em Usuários → "Lança ticket da
-- balança"; e só vê os tickets que ainda faltam completar, sem preço).
-- Perfil "Lançador de ticket": login só do ticket da balança e da chuva do
-- pluviômetro (não lança abastecimento nem depósito).
-- Marca-se pelo sistema, em Usuários → Perfil "Tratorista (Modo Campo)", ou
-- aqui (troque o e-mail):
--   update auth.users set raw_app_meta_data = raw_app_meta_data || '{"perfil":"campo"}'
--   where email = 'campo@fazenda.com';
-- security definer: lê a tabela de usuários sem passar pelas regras dela.
create or replace function public.eh_campo() returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  if coalesce(auth.jwt() -> 'app_metadata' ->> 'perfil', '') in ('campo', 'ticket') then return true; end if;
  if to_regclass('public.usuarios') is null then return false; end if;
  return exists (
    select 1 from public.usuarios u
    where lower(trim(u.email)) = lower(trim(auth.jwt() ->> 'email')) and u.perfil in ('campo', 'ticket') and coalesce(u.ativo, true)
  );
end $$;

-- O que o login de campo pode fazer no celular:
--   'ticket'        → login só do ticket da balança (perfil Lançador de ticket);
--   'campo_ticket'  → tratorista marcado em "Lança ticket da balança no celular";
--   'campo'         → tratorista (abastecimento e depósito);
--   null            → não é login de campo.
create or replace function public.acesso_campo() returns text
language plpgsql stable security definer set search_path = public as $$
declare
  meta text := coalesce(auth.jwt() -> 'app_metadata' ->> 'perfil', '');
  cad text;
  marcado boolean;
begin
  if meta = 'ticket' then return 'ticket'; end if;
  if to_regclass('public.usuarios') is not null then
    select u.perfil, coalesce(u.ticket_campo, false) into cad, marcado from public.usuarios u
    where lower(trim(u.email)) = lower(trim(auth.jwt() ->> 'email')) and u.perfil in ('campo', 'ticket') and coalesce(u.ativo, true)
    order by (u.perfil = 'ticket') desc limit 1;
  end if;
  if cad = 'ticket' then return 'ticket'; end if;
  if cad = 'campo' and marcado then return 'campo_ticket'; end if;
  if cad = 'campo' or meta = 'campo' then return 'campo'; end if;
  return null;
end $$;

-- Pode lançar o ticket da balança (regras da tabela de vendas)?
create or replace function public.campo_ticket() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(public.acesso_campo() in ('ticket', 'campo_ticket'), false);
$$;

-- Culturas
create table if not exists public.culturas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.culturas add column if not exists nome text;
alter table public.culturas add column if not exists grupo text;
alter table public.culturas add column if not exists tipo text;
alter table public.culturas add column if not exists unidade text;
alter table public.culturas add column if not exists peso_saca numeric;
alter table public.culturas add column if not exists produtividade text;
alter table public.culturas add column if not exists turma_colheita boolean;
alter table public.culturas add column if not exists custo_turma_ton numeric;
alter table public.culturas add column if not exists turmas text;
alter table public.culturas add column if not exists ncm text;
alter table public.culturas add column if not exists codigo_nf text;
alter table public.culturas add column if not exists ativo boolean;
alter table public.culturas add column if not exists observacao text;
alter table public.culturas enable row level security;
drop policy if exists "equipe acessa culturas" on public.culturas;
create policy "equipe acessa culturas" on public.culturas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le culturas" on public.culturas;
drop policy if exists "campo lanca culturas" on public.culturas;
drop policy if exists "campo corrige culturas" on public.culturas;
create policy "campo le culturas" on public.culturas
  for select to authenticated using ((select public.eh_campo()));

-- Fazendas
create table if not exists public.fazendas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.fazendas add column if not exists nome text;
alter table public.fazendas add column if not exists municipio text;
alter table public.fazendas add column if not exists area_ha numeric;
alter table public.fazendas add column if not exists posse text;
alter table public.fazendas add column if not exists socio text;
alter table public.fazendas add column if not exists ativo boolean;
alter table public.fazendas add column if not exists observacao text;
alter table public.fazendas enable row level security;
drop policy if exists "equipe acessa fazendas" on public.fazendas;
create policy "equipe acessa fazendas" on public.fazendas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le fazendas" on public.fazendas;
drop policy if exists "campo lanca fazendas" on public.fazendas;
drop policy if exists "campo corrige fazendas" on public.fazendas;
create policy "campo le fazendas" on public.fazendas
  for select to authenticated using ((select public.eh_campo()));

-- Talhões / sítios
create table if not exists public.talhoes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.talhoes add column if not exists nome text;
alter table public.talhoes add column if not exists foto text;
alter table public.talhoes add column if not exists fazenda_id uuid;
alter table public.talhoes add column if not exists area_ha numeric;
alter table public.talhoes add column if not exists cultura_id uuid;
alter table public.talhoes add column if not exists pes numeric;
alter table public.talhoes add column if not exists ativo boolean;
alter table public.talhoes add column if not exists observacao text;
alter table public.talhoes enable row level security;
drop policy if exists "equipe acessa talhoes" on public.talhoes;
create policy "equipe acessa talhoes" on public.talhoes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le talhoes" on public.talhoes;
drop policy if exists "campo lanca talhoes" on public.talhoes;
drop policy if exists "campo corrige talhoes" on public.talhoes;
create policy "campo le talhoes" on public.talhoes
  for select to authenticated using ((select public.eh_campo()));

-- Safras
create table if not exists public.safras (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.safras add column if not exists safra text;
alter table public.safras add column if not exists talhao_id uuid;
alter table public.safras add column if not exists fazenda_id uuid;
alter table public.safras add column if not exists cultura_id uuid;
alter table public.safras add column if not exists variedade text;
alter table public.safras add column if not exists area_ha numeric;
alter table public.safras add column if not exists data_plantio date;
alter table public.safras add column if not exists previsao_colheita date;
alter table public.safras add column if not exists observacao text;
alter table public.safras enable row level security;
drop policy if exists "equipe acessa safras" on public.safras;
create policy "equipe acessa safras" on public.safras
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le safras" on public.safras;
drop policy if exists "campo lanca safras" on public.safras;
drop policy if exists "campo corrige safras" on public.safras;

-- Funcionários
create table if not exists public.funcionarios (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.funcionarios add column if not exists nome text;
alter table public.funcionarios add column if not exists foto text;
alter table public.funcionarios add column if not exists funcao text;
alter table public.funcionarios add column if not exists lanca_ticket boolean;
alter table public.funcionarios add column if not exists telefone text;
alter table public.funcionarios add column if not exists cpf text;
alter table public.funcionarios add column if not exists vinculo text;
alter table public.funcionarios add column if not exists salario numeric;
alter table public.funcionarios add column if not exists admissao date;
alter table public.funcionarios add column if not exists ativo boolean;
alter table public.funcionarios add column if not exists observacao text;
alter table public.funcionarios enable row level security;
drop policy if exists "equipe acessa funcionarios" on public.funcionarios;
create policy "equipe acessa funcionarios" on public.funcionarios
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le funcionarios" on public.funcionarios;
drop policy if exists "campo lanca funcionarios" on public.funcionarios;
drop policy if exists "campo corrige funcionarios" on public.funcionarios;
create policy "campo le funcionarios" on public.funcionarios
  for select to authenticated using ((select public.eh_campo()));

-- Turmas de colheita
create table if not exists public.turmas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.turmas add column if not exists nome text;
alter table public.turmas add column if not exists encarregado text;
alter table public.turmas add column if not exists telefone text;
alter table public.turmas add column if not exists pix text;
alter table public.turmas add column if not exists cpf text;
alter table public.turmas add column if not exists culturas jsonb;
alter table public.turmas add column if not exists cultura_id uuid;
alter table public.turmas add column if not exists foto text;
alter table public.turmas add column if not exists ativo boolean;
alter table public.turmas add column if not exists observacao text;
alter table public.turmas enable row level security;
drop policy if exists "equipe acessa turmas" on public.turmas;
create policy "equipe acessa turmas" on public.turmas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le turmas" on public.turmas;
drop policy if exists "campo lanca turmas" on public.turmas;
drop policy if exists "campo corrige turmas" on public.turmas;
create policy "campo le turmas" on public.turmas
  for select to authenticated using ((select public.eh_campo()));

-- Usuários
create table if not exists public.usuarios (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.usuarios add column if not exists funcionario_id uuid;
alter table public.usuarios add column if not exists nome text;
alter table public.usuarios add column if not exists email text;
alter table public.usuarios add column if not exists perfil text;
alter table public.usuarios add column if not exists ticket_campo boolean;
alter table public.usuarios add column if not exists telefone text;
alter table public.usuarios add column if not exists ativo boolean;
alter table public.usuarios add column if not exists observacao text;
alter table public.usuarios enable row level security;
drop policy if exists "equipe acessa usuarios" on public.usuarios;
create policy "equipe acessa usuarios" on public.usuarios
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le usuarios" on public.usuarios;
drop policy if exists "campo lanca usuarios" on public.usuarios;
drop policy if exists "campo corrige usuarios" on public.usuarios;

-- Máquinas e veículos
create table if not exists public.maquinas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.maquinas add column if not exists nome text;
alter table public.maquinas add column if not exists foto text;
alter table public.maquinas add column if not exists categoria text;
alter table public.maquinas add column if not exists medidor text;
alter table public.maquinas add column if not exists marca text;
alter table public.maquinas add column if not exists modelo text;
alter table public.maquinas add column if not exists ano numeric;
alter table public.maquinas add column if not exists placa text;
alter table public.maquinas add column if not exists leitura_inicial numeric;
alter table public.maquinas add column if not exists intervalo_revisao numeric;
alter table public.maquinas add column if not exists estado_conservacao text;
alter table public.maquinas add column if not exists valor_aquisicao numeric;
alter table public.maquinas add column if not exists valor_quitacao numeric;
alter table public.maquinas add column if not exists valor numeric;
alter table public.maquinas add column if not exists ativo boolean;
alter table public.maquinas add column if not exists observacao text;
alter table public.maquinas enable row level security;
drop policy if exists "equipe acessa maquinas" on public.maquinas;
create policy "equipe acessa maquinas" on public.maquinas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le maquinas" on public.maquinas;
drop policy if exists "campo lanca maquinas" on public.maquinas;
drop policy if exists "campo corrige maquinas" on public.maquinas;
create policy "campo le maquinas" on public.maquinas
  for select to authenticated using ((select public.eh_campo()));

-- Serviços / operações
create table if not exists public.servicos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.servicos add column if not exists nome text;
alter table public.servicos add column if not exists figura text;
alter table public.servicos add column if not exists foto text;
alter table public.servicos add column if not exists ativo boolean;
alter table public.servicos add column if not exists observacao text;
alter table public.servicos enable row level security;
drop policy if exists "equipe acessa servicos" on public.servicos;
create policy "equipe acessa servicos" on public.servicos
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le servicos" on public.servicos;
drop policy if exists "campo lanca servicos" on public.servicos;
drop policy if exists "campo corrige servicos" on public.servicos;
create policy "campo le servicos" on public.servicos
  for select to authenticated using ((select public.eh_campo()));

-- Produtos químicos e insumos
create table if not exists public.insumos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.insumos add column if not exists nome text;
alter table public.insumos add column if not exists fabricante text;
alter table public.insumos add column if not exists tipo text;
alter table public.insumos add column if not exists principio_ativo text;
alter table public.insumos add column if not exists unidade text;
alter table public.insumos add column if not exists tamanho_embalagem numeric;
alter table public.insumos add column if not exists embalagem_tipo text;
alter table public.insumos add column if not exists qtd_embalagens numeric;
alter table public.insumos add column if not exists estoque_inicial numeric;
alter table public.insumos add column if not exists validade date;
alter table public.insumos add column if not exists custo_inicial numeric;
alter table public.insumos add column if not exists estoque_minimo numeric;
alter table public.insumos add column if not exists ativo boolean;
alter table public.insumos add column if not exists fotos_rotulo jsonb;
alter table public.insumos add column if not exists observacao text;
alter table public.insumos enable row level security;
drop policy if exists "equipe acessa insumos" on public.insumos;
create policy "equipe acessa insumos" on public.insumos
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le insumos" on public.insumos;
drop policy if exists "campo lanca insumos" on public.insumos;
drop policy if exists "campo corrige insumos" on public.insumos;
create policy "campo le insumos" on public.insumos
  for select to authenticated using ((select public.eh_campo()));

-- Links do agrônomo
create table if not exists public.links_agronomo (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.links_agronomo add column if not exists nome text;
alter table public.links_agronomo add column if not exists token text;
alter table public.links_agronomo add column if not exists ativo boolean;
alter table public.links_agronomo enable row level security;
drop policy if exists "equipe acessa links_agronomo" on public.links_agronomo;
create policy "equipe acessa links_agronomo" on public.links_agronomo
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le links_agronomo" on public.links_agronomo;
drop policy if exists "campo lanca links_agronomo" on public.links_agronomo;
drop policy if exists "campo corrige links_agronomo" on public.links_agronomo;

-- Aplicações do agrônomo
create table if not exists public.recomendacoes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.recomendacoes add column if not exists nome text;
alter table public.recomendacoes add column if not exists data date;
alter table public.recomendacoes add column if not exists agronomo text;
alter table public.recomendacoes add column if not exists grupo_id text;
alter table public.recomendacoes add column if not exists cultura_id uuid;
alter table public.recomendacoes add column if not exists talhao_id uuid;
alter table public.recomendacoes add column if not exists area_ha numeric;
alter table public.recomendacoes add column if not exists alvo text;
alter table public.recomendacoes add column if not exists calda_l_ha numeric;
alter table public.recomendacoes add column if not exists dose_por text;
alter table public.recomendacoes add column if not exists ha_por_pipa numeric;
alter table public.recomendacoes add column if not exists itens jsonb;
alter table public.recomendacoes add column if not exists observacao text;
alter table public.recomendacoes add column if not exists situacao text;
alter table public.recomendacoes add column if not exists link_id uuid;
alter table public.recomendacoes add column if not exists pulverizacao_id uuid;
create index if not exists recomendacoes_data_idx on public.recomendacoes (data);
alter table public.recomendacoes enable row level security;
drop policy if exists "equipe acessa recomendacoes" on public.recomendacoes;
create policy "equipe acessa recomendacoes" on public.recomendacoes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le recomendacoes" on public.recomendacoes;
drop policy if exists "campo lanca recomendacoes" on public.recomendacoes;
drop policy if exists "campo corrige recomendacoes" on public.recomendacoes;

-- Horímetro / operações
create table if not exists public.operacoes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.operacoes add column if not exists data date;
alter table public.operacoes add column if not exists maquina_id uuid;
alter table public.operacoes add column if not exists implemento_id uuid;
alter table public.operacoes add column if not exists operador_id uuid;
alter table public.operacoes add column if not exists operacao text;
alter table public.operacoes add column if not exists cultura_id uuid;
alter table public.operacoes add column if not exists talhao_id uuid;
alter table public.operacoes add column if not exists leitura_inicial numeric;
alter table public.operacoes add column if not exists leitura_final numeric;
alter table public.operacoes add column if not exists trabalhado numeric;
alter table public.operacoes add column if not exists destino text;
alter table public.operacoes add column if not exists observacao text;
create index if not exists operacoes_data_idx on public.operacoes (data);
alter table public.operacoes enable row level security;
drop policy if exists "equipe acessa operacoes" on public.operacoes;
create policy "equipe acessa operacoes" on public.operacoes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le operacoes" on public.operacoes;
drop policy if exists "campo lanca operacoes" on public.operacoes;
drop policy if exists "campo corrige operacoes" on public.operacoes;
create policy "campo le operacoes" on public.operacoes
  for select to authenticated using ((select public.eh_campo()));
create policy "campo lanca operacoes" on public.operacoes
  for insert to authenticated with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');
create policy "campo corrige operacoes" on public.operacoes
  for update to authenticated using ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket') with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');

-- Revisões e manutenções
create table if not exists public.revisoes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.revisoes add column if not exists data date;
alter table public.revisoes add column if not exists maquina_id uuid;
alter table public.revisoes add column if not exists tipo text;
alter table public.revisoes add column if not exists leitura numeric;
alter table public.revisoes add column if not exists descricao text;
alter table public.revisoes add column if not exists oficina text;
alter table public.revisoes add column if not exists valor numeric;
create index if not exists revisoes_data_idx on public.revisoes (data);
alter table public.revisoes enable row level security;
drop policy if exists "equipe acessa revisoes" on public.revisoes;
create policy "equipe acessa revisoes" on public.revisoes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le revisoes" on public.revisoes;
drop policy if exists "campo lanca revisoes" on public.revisoes;
drop policy if exists "campo corrige revisoes" on public.revisoes;
create policy "campo le revisoes" on public.revisoes
  for select to authenticated using ((select public.eh_campo()));

-- Compras de diesel
create table if not exists public.diesel_entradas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.diesel_entradas add column if not exists data date;
alter table public.diesel_entradas add column if not exists litros numeric;
alter table public.diesel_entradas add column if not exists preco_litro numeric;
alter table public.diesel_entradas add column if not exists valor numeric;
alter table public.diesel_entradas add column if not exists fornecedor text;
alter table public.diesel_entradas add column if not exists nota text;
create index if not exists diesel_entradas_data_idx on public.diesel_entradas (data);
alter table public.diesel_entradas enable row level security;
drop policy if exists "equipe acessa diesel_entradas" on public.diesel_entradas;
create policy "equipe acessa diesel_entradas" on public.diesel_entradas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le diesel_entradas" on public.diesel_entradas;
drop policy if exists "campo lanca diesel_entradas" on public.diesel_entradas;
drop policy if exists "campo corrige diesel_entradas" on public.diesel_entradas;

-- Abastecimentos
create table if not exists public.abastecimentos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.abastecimentos add column if not exists data date;
alter table public.abastecimentos add column if not exists origem text;
alter table public.abastecimentos add column if not exists maquina_id uuid;
alter table public.abastecimentos add column if not exists operador_id uuid;
alter table public.abastecimentos add column if not exists litros numeric;
alter table public.abastecimentos add column if not exists leitura numeric;
alter table public.abastecimentos add column if not exists cultura_id uuid;
alter table public.abastecimentos add column if not exists talhao_id uuid;
alter table public.abastecimentos add column if not exists posto text;
alter table public.abastecimentos add column if not exists preco_litro numeric;
alter table public.abastecimentos add column if not exists valor numeric;
alter table public.abastecimentos add column if not exists foto_leitura text;
alter table public.abastecimentos add column if not exists foto_bomba text;
alter table public.abastecimentos add column if not exists observacao text;
create index if not exists abastecimentos_data_idx on public.abastecimentos (data);
alter table public.abastecimentos enable row level security;
drop policy if exists "equipe acessa abastecimentos" on public.abastecimentos;
create policy "equipe acessa abastecimentos" on public.abastecimentos
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le abastecimentos" on public.abastecimentos;
drop policy if exists "campo lanca abastecimentos" on public.abastecimentos;
drop policy if exists "campo corrige abastecimentos" on public.abastecimentos;
create policy "campo le abastecimentos" on public.abastecimentos
  for select to authenticated using ((select public.eh_campo()));
create policy "campo lanca abastecimentos" on public.abastecimentos
  for insert to authenticated with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');
create policy "campo corrige abastecimentos" on public.abastecimentos
  for update to authenticated using ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket') with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');

-- Entradas de químicos/insumos
create table if not exists public.insumo_entradas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.insumo_entradas add column if not exists data date;
alter table public.insumo_entradas add column if not exists insumo_id uuid;
alter table public.insumo_entradas add column if not exists produto_novo text;
alter table public.insumo_entradas add column if not exists unidade_nova text;
alter table public.insumo_entradas add column if not exists quantidade numeric;
alter table public.insumo_entradas add column if not exists valor numeric;
alter table public.insumo_entradas add column if not exists a_conferir boolean;
alter table public.insumo_entradas add column if not exists foto text;
alter table public.insumo_entradas add column if not exists foto_nota text;
alter table public.insumo_entradas add column if not exists foto_boleto text;
alter table public.insumo_entradas add column if not exists linha_digitavel text;
alter table public.insumo_entradas add column if not exists boleto_id text;
alter table public.insumo_entradas add column if not exists responsavel_id uuid;
alter table public.insumo_entradas add column if not exists cultura_id uuid;
alter table public.insumo_entradas add column if not exists fornecedor text;
alter table public.insumo_entradas add column if not exists nota text;
alter table public.insumo_entradas add column if not exists lote text;
alter table public.insumo_entradas add column if not exists validade date;
create index if not exists insumo_entradas_data_idx on public.insumo_entradas (data);
alter table public.insumo_entradas enable row level security;
drop policy if exists "equipe acessa insumo_entradas" on public.insumo_entradas;
create policy "equipe acessa insumo_entradas" on public.insumo_entradas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le insumo_entradas" on public.insumo_entradas;
drop policy if exists "campo lanca insumo_entradas" on public.insumo_entradas;
drop policy if exists "campo corrige insumo_entradas" on public.insumo_entradas;
create policy "campo le insumo_entradas" on public.insumo_entradas
  for select to authenticated using ((select public.eh_campo()) and a_conferir = true);
create policy "campo lanca insumo_entradas" on public.insumo_entradas
  for insert to authenticated with check ((select public.eh_campo()) and a_conferir = true and (select public.acesso_campo()) is distinct from 'ticket');
create policy "campo corrige insumo_entradas" on public.insumo_entradas
  for update to authenticated using ((select public.eh_campo()) and a_conferir = true and (select public.acesso_campo()) is distinct from 'ticket') with check ((select public.eh_campo()) and a_conferir = true and (select public.acesso_campo()) is distinct from 'ticket');

-- Balanço / conferência de estoque
create table if not exists public.insumo_ajustes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.insumo_ajustes add column if not exists data date;
alter table public.insumo_ajustes add column if not exists insumo_id uuid;
alter table public.insumo_ajustes add column if not exists contado numeric;
alter table public.insumo_ajustes add column if not exists quantidade numeric;
alter table public.insumo_ajustes add column if not exists custo_unitario numeric;
alter table public.insumo_ajustes add column if not exists observacao text;
create index if not exists insumo_ajustes_data_idx on public.insumo_ajustes (data);
alter table public.insumo_ajustes enable row level security;
drop policy if exists "equipe acessa insumo_ajustes" on public.insumo_ajustes;
create policy "equipe acessa insumo_ajustes" on public.insumo_ajustes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le insumo_ajustes" on public.insumo_ajustes;
drop policy if exists "campo lanca insumo_ajustes" on public.insumo_ajustes;
drop policy if exists "campo corrige insumo_ajustes" on public.insumo_ajustes;

-- Aplicações / saídas
create table if not exists public.aplicacoes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.aplicacoes add column if not exists data date;
alter table public.aplicacoes add column if not exists insumo_id uuid;
alter table public.aplicacoes add column if not exists quantidade numeric;
alter table public.aplicacoes add column if not exists pulverizacao_id uuid;
alter table public.aplicacoes add column if not exists cultura_id uuid;
alter table public.aplicacoes add column if not exists talhao_id uuid;
alter table public.aplicacoes add column if not exists dose_ha numeric;
alter table public.aplicacoes add column if not exists area_aplicada numeric;
alter table public.aplicacoes add column if not exists responsavel_id uuid;
alter table public.aplicacoes add column if not exists maquina_id uuid;
alter table public.aplicacoes add column if not exists observacao text;
create index if not exists aplicacoes_data_idx on public.aplicacoes (data);
alter table public.aplicacoes enable row level security;
drop policy if exists "equipe acessa aplicacoes" on public.aplicacoes;
create policy "equipe acessa aplicacoes" on public.aplicacoes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le aplicacoes" on public.aplicacoes;
drop policy if exists "campo lanca aplicacoes" on public.aplicacoes;
drop policy if exists "campo corrige aplicacoes" on public.aplicacoes;
create policy "campo le aplicacoes" on public.aplicacoes
  for select to authenticated using ((select public.eh_campo()));
create policy "campo lanca aplicacoes" on public.aplicacoes
  for insert to authenticated with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');
create policy "campo corrige aplicacoes" on public.aplicacoes
  for update to authenticated using ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket') with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');

-- Ordens de pulverização
create table if not exists public.pulverizacoes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.pulverizacoes add column if not exists titulo text;
alter table public.pulverizacoes add column if not exists data date;
alter table public.pulverizacoes add column if not exists cultura_id uuid;
alter table public.pulverizacoes add column if not exists talhao_id uuid;
alter table public.pulverizacoes add column if not exists talhoes jsonb;
alter table public.pulverizacoes add column if not exists area_ha numeric;
alter table public.pulverizacoes add column if not exists maquina_id uuid;
alter table public.pulverizacoes add column if not exists operador_id uuid;
alter table public.pulverizacoes add column if not exists dose_por text;
alter table public.pulverizacoes add column if not exists ha_por_pipa numeric;
alter table public.pulverizacoes add column if not exists situacao text;
alter table public.pulverizacoes add column if not exists observacao text;
create index if not exists pulverizacoes_data_idx on public.pulverizacoes (data);
alter table public.pulverizacoes enable row level security;
drop policy if exists "equipe acessa pulverizacoes" on public.pulverizacoes;
create policy "equipe acessa pulverizacoes" on public.pulverizacoes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le pulverizacoes" on public.pulverizacoes;
drop policy if exists "campo lanca pulverizacoes" on public.pulverizacoes;
drop policy if exists "campo corrige pulverizacoes" on public.pulverizacoes;
create policy "campo le pulverizacoes" on public.pulverizacoes
  for select to authenticated using ((select public.eh_campo()));
create policy "campo lanca pulverizacoes" on public.pulverizacoes
  for insert to authenticated with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');
create policy "campo corrige pulverizacoes" on public.pulverizacoes
  for update to authenticated using ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket') with check ((select public.eh_campo()) and (select public.acesso_campo()) is distinct from 'ticket');

-- Produtos da ordem de pulverização
create table if not exists public.pulverizacao_itens (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.pulverizacao_itens add column if not exists pulverizacao_id uuid;
alter table public.pulverizacao_itens add column if not exists insumo_id uuid;
alter table public.pulverizacao_itens add column if not exists dose_ha numeric;
alter table public.pulverizacao_itens add column if not exists dose_pipa numeric;
alter table public.pulverizacao_itens add column if not exists quantidade numeric;
alter table public.pulverizacao_itens enable row level security;
drop policy if exists "equipe acessa pulverizacao_itens" on public.pulverizacao_itens;
create policy "equipe acessa pulverizacao_itens" on public.pulverizacao_itens
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le pulverizacao_itens" on public.pulverizacao_itens;
drop policy if exists "campo lanca pulverizacao_itens" on public.pulverizacao_itens;
drop policy if exists "campo corrige pulverizacao_itens" on public.pulverizacao_itens;
create policy "campo le pulverizacao_itens" on public.pulverizacao_itens
  for select to authenticated using ((select public.eh_campo()));

-- Despesas
create table if not exists public.despesas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.despesas add column if not exists data date;
alter table public.despesas add column if not exists categoria text;
alter table public.despesas add column if not exists tipo text;
alter table public.despesas add column if not exists descricao text;
alter table public.despesas add column if not exists valor numeric;
alter table public.despesas add column if not exists forma_pagamento text;
alter table public.despesas add column if not exists favorecido text;
alter table public.despesas add column if not exists fazenda_id uuid;
alter table public.despesas add column if not exists centro text;
alter table public.despesas add column if not exists cultura_id uuid;
alter table public.despesas add column if not exists talhao_id uuid;
alter table public.despesas add column if not exists maquina_id uuid;
alter table public.despesas add column if not exists funcionario_id uuid;
alter table public.despesas add column if not exists litros numeric;
alter table public.despesas add column if not exists vencimento date;
alter table public.despesas add column if not exists pago boolean;
alter table public.despesas add column if not exists nota text;
alter table public.despesas add column if not exists comprovante text;
alter table public.despesas add column if not exists lancado_por text;
create index if not exists despesas_data_idx on public.despesas (data);
alter table public.despesas enable row level security;
drop policy if exists "equipe acessa despesas" on public.despesas;
create policy "equipe acessa despesas" on public.despesas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le despesas" on public.despesas;
drop policy if exists "campo lanca despesas" on public.despesas;
drop policy if exists "campo corrige despesas" on public.despesas;

-- Programação de pagamentos
create table if not exists public.boletos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.boletos add column if not exists empresa text;
alter table public.boletos add column if not exists descricao text;
alter table public.boletos add column if not exists valor numeric;
alter table public.boletos add column if not exists vencimento date;
alter table public.boletos add column if not exists forma_pagamento text;
alter table public.boletos add column if not exists categoria text;
alter table public.boletos add column if not exists linha_digitavel text;
alter table public.boletos add column if not exists banco text;
alter table public.boletos add column if not exists chave_pix text;
alter table public.boletos add column if not exists pago boolean;
alter table public.boletos add column if not exists data_pagamento date;
alter table public.boletos add column if not exists arquivo text;
alter table public.boletos add column if not exists fotos jsonb;
alter table public.boletos add column if not exists foto text;
alter table public.boletos add column if not exists observacao text;
alter table public.boletos add column if not exists a_conferir boolean;
alter table public.boletos add column if not exists despesa_id text;
alter table public.boletos add column if not exists nao_repetido boolean;
alter table public.boletos enable row level security;
drop policy if exists "equipe acessa boletos" on public.boletos;
create policy "equipe acessa boletos" on public.boletos
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le boletos" on public.boletos;
drop policy if exists "campo lanca boletos" on public.boletos;
drop policy if exists "campo corrige boletos" on public.boletos;
create policy "campo le boletos" on public.boletos
  for select to authenticated using ((select public.eh_campo()) and a_conferir = true);
create policy "campo lanca boletos" on public.boletos
  for insert to authenticated with check ((select public.eh_campo()) and a_conferir = true and (select public.acesso_campo()) is distinct from 'ticket');
create policy "campo corrige boletos" on public.boletos
  for update to authenticated using ((select public.eh_campo()) and a_conferir = true and (select public.acesso_campo()) is distinct from 'ticket') with check ((select public.eh_campo()) and a_conferir = true and (select public.acesso_campo()) is distinct from 'ticket');

-- Boletos enviados por fornecedores
create table if not exists public.boletos_fornecedor (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.boletos_fornecedor add column if not exists data date;
alter table public.boletos_fornecedor add column if not exists envio text;
alter table public.boletos_fornecedor add column if not exists fornecedor text;
alter table public.boletos_fornecedor add column if not exists documento text;
alter table public.boletos_fornecedor add column if not exists contato text;
alter table public.boletos_fornecedor add column if not exists nota text;
alter table public.boletos_fornecedor add column if not exists descricao text;
alter table public.boletos_fornecedor add column if not exists valor numeric;
alter table public.boletos_fornecedor add column if not exists vencimento date;
alter table public.boletos_fornecedor add column if not exists linha_digitavel text;
alter table public.boletos_fornecedor add column if not exists arquivos jsonb;
alter table public.boletos_fornecedor add column if not exists observacao text;
alter table public.boletos_fornecedor add column if not exists situacao text;
alter table public.boletos_fornecedor add column if not exists resposta text;
alter table public.boletos_fornecedor add column if not exists boleto_id text;
create index if not exists boletos_fornecedor_data_idx on public.boletos_fornecedor (data);
alter table public.boletos_fornecedor enable row level security;
drop policy if exists "equipe acessa boletos_fornecedor" on public.boletos_fornecedor;
create policy "equipe acessa boletos_fornecedor" on public.boletos_fornecedor
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le boletos_fornecedor" on public.boletos_fornecedor;
drop policy if exists "campo lanca boletos_fornecedor" on public.boletos_fornecedor;
drop policy if exists "campo corrige boletos_fornecedor" on public.boletos_fornecedor;
drop policy if exists "publico envia boletos_fornecedor" on public.boletos_fornecedor;
create policy "publico envia boletos_fornecedor" on public.boletos_fornecedor
  for insert to anon with check (situacao = 'pendente' and boleto_id is null and coalesce(pg_column_size(arquivos), 0) < 8000000);
grant insert on public.boletos_fornecedor to anon;

-- Outras entradas
create table if not exists public.entradas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.entradas add column if not exists data date;
alter table public.entradas add column if not exists tipo text;
alter table public.entradas add column if not exists origem text;
alter table public.entradas add column if not exists valor numeric;
alter table public.entradas add column if not exists descricao text;
create index if not exists entradas_data_idx on public.entradas (data);
alter table public.entradas enable row level security;
drop policy if exists "equipe acessa entradas" on public.entradas;
create policy "equipe acessa entradas" on public.entradas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le entradas" on public.entradas;
drop policy if exists "campo lanca entradas" on public.entradas;
drop policy if exists "campo corrige entradas" on public.entradas;

-- Colheitas
create table if not exists public.colheitas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.colheitas add column if not exists data date;
alter table public.colheitas add column if not exists cultura_id uuid;
alter table public.colheitas add column if not exists talhao_id uuid;
alter table public.colheitas add column if not exists quantidade numeric;
alter table public.colheitas add column if not exists unidade text;
alter table public.colheitas add column if not exists responsavel_id uuid;
alter table public.colheitas add column if not exists observacao text;
create index if not exists colheitas_data_idx on public.colheitas (data);
alter table public.colheitas enable row level security;
drop policy if exists "equipe acessa colheitas" on public.colheitas;
create policy "equipe acessa colheitas" on public.colheitas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le colheitas" on public.colheitas;
drop policy if exists "campo lanca colheitas" on public.colheitas;
drop policy if exists "campo corrige colheitas" on public.colheitas;

-- Compradores (dados da nota)
create table if not exists public.compradores (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.compradores add column if not exists nome text;
alter table public.compradores add column if not exists razao_social text;
alter table public.compradores add column if not exists tipo_pessoa text;
alter table public.compradores add column if not exists documento text;
alter table public.compradores add column if not exists contribuinte text;
alter table public.compradores add column if not exists ie text;
alter table public.compradores add column if not exists email text;
alter table public.compradores add column if not exists telefone text;
alter table public.compradores add column if not exists cep text;
alter table public.compradores add column if not exists endereco text;
alter table public.compradores add column if not exists numero text;
alter table public.compradores add column if not exists complemento text;
alter table public.compradores add column if not exists bairro text;
alter table public.compradores add column if not exists municipio text;
alter table public.compradores add column if not exists uf text;
alter table public.compradores add column if not exists ativo boolean;
alter table public.compradores add column if not exists observacao text;
alter table public.compradores enable row level security;
drop policy if exists "equipe acessa compradores" on public.compradores;
create policy "equipe acessa compradores" on public.compradores
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le compradores" on public.compradores;
drop policy if exists "campo lanca compradores" on public.compradores;
drop policy if exists "campo corrige compradores" on public.compradores;

-- Vendas da produção
create table if not exists public.vendas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.vendas add column if not exists data date;
alter table public.vendas add column if not exists comprador text;
alter table public.vendas add column if not exists cultura_id uuid;
alter table public.vendas add column if not exists safra text;
alter table public.vendas add column if not exists talhao_id uuid;
alter table public.vendas add column if not exists proprietario text;
alter table public.vendas add column if not exists preco_compra_ton numeric;
alter table public.vendas add column if not exists valor_compra numeric;
alter table public.vendas add column if not exists classificacao text;
alter table public.vendas add column if not exists placa text;
alter table public.vendas add column if not exists tipo_carro text;
alter table public.vendas add column if not exists peso_entrada numeric;
alter table public.vendas add column if not exists peso_saida numeric;
alter table public.vendas add column if not exists peso_liquido numeric;
alter table public.vendas add column if not exists volumes numeric;
alter table public.vendas add column if not exists desconto_kg numeric;
alter table public.vendas add column if not exists unidade text;
alter table public.vendas add column if not exists quantidade numeric;
alter table public.vendas add column if not exists preco_unitario numeric;
alter table public.vendas add column if not exists valor_bruto numeric;
alter table public.vendas add column if not exists valor_desconto numeric;
alter table public.vendas add column if not exists turma text;
alter table public.vendas add column if not exists custo_ton numeric;
alter table public.vendas add column if not exists beneficiamento_ton numeric;
alter table public.vendas add column if not exists valor_beneficiamento numeric;
alter table public.vendas add column if not exists frete_cobrado numeric;
alter table public.vendas add column if not exists frete numeric;
alter table public.vendas add column if not exists comissao numeric;
alter table public.vendas add column if not exists juros_pct numeric;
alter table public.vendas add column if not exists juros numeric;
alter table public.vendas add column if not exists valor numeric;
alter table public.vendas add column if not exists motorista_id uuid;
alter table public.vendas add column if not exists caminhao_id uuid;
alter table public.vendas add column if not exists frete_caminhao numeric;
alter table public.vendas add column if not exists km_caminhao numeric;
alter table public.vendas add column if not exists vencimento date;
alter table public.vendas add column if not exists nota_fiscal text;
alter table public.vendas add column if not exists a_conferir boolean;
alter table public.vendas add column if not exists foto_ticket text;
alter table public.vendas add column if not exists observacao text;
create index if not exists vendas_data_idx on public.vendas (data);
alter table public.vendas enable row level security;
drop policy if exists "equipe acessa vendas" on public.vendas;
create policy "equipe acessa vendas" on public.vendas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le vendas" on public.vendas;
drop policy if exists "campo lanca vendas" on public.vendas;
drop policy if exists "campo corrige vendas" on public.vendas;
create policy "campo le vendas" on public.vendas
  for select to authenticated using ((select public.eh_campo()) and a_conferir = true and (select public.campo_ticket()));
create policy "campo lanca vendas" on public.vendas
  for insert to authenticated with check ((select public.eh_campo()) and a_conferir = true and (select public.campo_ticket()));
create policy "campo corrige vendas" on public.vendas
  for update to authenticated using ((select public.eh_campo()) and a_conferir = true and (select public.campo_ticket())) with check ((select public.eh_campo()) and a_conferir = true and (select public.campo_ticket()));

-- Pagamentos das turmas
create table if not exists public.pagamentos_turmas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.pagamentos_turmas add column if not exists data date;
alter table public.pagamentos_turmas add column if not exists turma_id uuid;
alter table public.pagamentos_turmas add column if not exists semana date;
alter table public.pagamentos_turmas add column if not exists valor numeric;
alter table public.pagamentos_turmas add column if not exists forma text;
alter table public.pagamentos_turmas add column if not exists observacao text;
create index if not exists pagamentos_turmas_data_idx on public.pagamentos_turmas (data);
alter table public.pagamentos_turmas enable row level security;
drop policy if exists "equipe acessa pagamentos_turmas" on public.pagamentos_turmas;
create policy "equipe acessa pagamentos_turmas" on public.pagamentos_turmas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le pagamentos_turmas" on public.pagamentos_turmas;
drop policy if exists "campo lanca pagamentos_turmas" on public.pagamentos_turmas;
drop policy if exists "campo corrige pagamentos_turmas" on public.pagamentos_turmas;

-- Recebimentos
create table if not exists public.recebimentos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.recebimentos add column if not exists data date;
alter table public.recebimentos add column if not exists comprador text;
alter table public.recebimentos add column if not exists cultura_id uuid;
alter table public.recebimentos add column if not exists valor numeric;
alter table public.recebimentos add column if not exists forma_pagamento text;
alter table public.recebimentos add column if not exists observacao text;
create index if not exists recebimentos_data_idx on public.recebimentos (data);
alter table public.recebimentos enable row level security;
drop policy if exists "equipe acessa recebimentos" on public.recebimentos;
create policy "equipe acessa recebimentos" on public.recebimentos
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le recebimentos" on public.recebimentos;
drop policy if exists "campo lanca recebimentos" on public.recebimentos;
drop policy if exists "campo corrige recebimentos" on public.recebimentos;

-- Notas fiscais (Bling)
create table if not exists public.notas_fiscais (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.notas_fiscais add column if not exists venda_id uuid;
alter table public.notas_fiscais add column if not exists data date;
alter table public.notas_fiscais add column if not exists comprador text;
alter table public.notas_fiscais add column if not exists bling_id numeric;
alter table public.notas_fiscais add column if not exists numero text;
alter table public.notas_fiscais add column if not exists serie text;
alter table public.notas_fiscais add column if not exists situacao numeric;
alter table public.notas_fiscais add column if not exists chave_acesso text;
alter table public.notas_fiscais add column if not exists link_danfe text;
alter table public.notas_fiscais add column if not exists valor numeric;
alter table public.notas_fiscais add column if not exists mensagem text;
alter table public.notas_fiscais add column if not exists pedido jsonb;
create index if not exists notas_fiscais_data_idx on public.notas_fiscais (data);
alter table public.notas_fiscais enable row level security;
drop policy if exists "equipe acessa notas_fiscais" on public.notas_fiscais;
create policy "equipe acessa notas_fiscais" on public.notas_fiscais
  for select to authenticated using (not (select public.eh_campo()));
drop policy if exists "campo le notas_fiscais" on public.notas_fiscais;
drop policy if exists "campo lanca notas_fiscais" on public.notas_fiscais;
drop policy if exists "campo corrige notas_fiscais" on public.notas_fiscais;

-- Fretes do caminhão
create table if not exists public.fretes (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.fretes add column if not exists data date;
alter table public.fretes add column if not exists caminhao_id uuid;
alter table public.fretes add column if not exists motorista_id uuid;
alter table public.fretes add column if not exists contratante text;
alter table public.fretes add column if not exists produto text;
alter table public.fretes add column if not exists origem text;
alter table public.fretes add column if not exists destino text;
alter table public.fretes add column if not exists peso_kg numeric;
alter table public.fretes add column if not exists preco_ton numeric;
alter table public.fretes add column if not exists valor numeric;
alter table public.fretes add column if not exists km numeric;
alter table public.fretes add column if not exists observacao text;
create index if not exists fretes_data_idx on public.fretes (data);
alter table public.fretes enable row level security;
drop policy if exists "equipe acessa fretes" on public.fretes;
create policy "equipe acessa fretes" on public.fretes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le fretes" on public.fretes;
drop policy if exists "campo lanca fretes" on public.fretes;
drop policy if exists "campo corrige fretes" on public.fretes;

-- Análises de solo
create table if not exists public.analises_solo (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.analises_solo add column if not exists data date;
alter table public.analises_solo add column if not exists talhao_id uuid;
alter table public.analises_solo add column if not exists cultura_id uuid;
alter table public.analises_solo add column if not exists profundidade text;
alter table public.analises_solo add column if not exists laboratorio text;
alter table public.analises_solo add column if not exists numero_laudo text;
alter table public.analises_solo add column if not exists fotos_laudo jsonb;
alter table public.analises_solo add column if not exists ph_cacl2 numeric;
alter table public.analises_solo add column if not exists ph_agua numeric;
alter table public.analises_solo add column if not exists mo numeric;
alter table public.analises_solo add column if not exists p numeric;
alter table public.analises_solo add column if not exists p_rem numeric;
alter table public.analises_solo add column if not exists k numeric;
alter table public.analises_solo add column if not exists ca numeric;
alter table public.analises_solo add column if not exists mg numeric;
alter table public.analises_solo add column if not exists al numeric;
alter table public.analises_solo add column if not exists h_al numeric;
alter table public.analises_solo add column if not exists sb numeric;
alter table public.analises_solo add column if not exists ctc numeric;
alter table public.analises_solo add column if not exists v numeric;
alter table public.analises_solo add column if not exists m numeric;
alter table public.analises_solo add column if not exists s numeric;
alter table public.analises_solo add column if not exists b numeric;
alter table public.analises_solo add column if not exists cu numeric;
alter table public.analises_solo add column if not exists fe numeric;
alter table public.analises_solo add column if not exists mn numeric;
alter table public.analises_solo add column if not exists zn numeric;
alter table public.analises_solo add column if not exists argila numeric;
alter table public.analises_solo add column if not exists silte numeric;
alter table public.analises_solo add column if not exists areia numeric;
alter table public.analises_solo add column if not exists v_meta numeric;
alter table public.analises_solo add column if not exists prnt numeric;
alter table public.analises_solo add column if not exists necessidade_calcario numeric;
alter table public.analises_solo add column if not exists recomendacao text;
alter table public.analises_solo add column if not exists observacao text;
create index if not exists analises_solo_data_idx on public.analises_solo (data);
alter table public.analises_solo enable row level security;
drop policy if exists "equipe acessa analises_solo" on public.analises_solo;
create policy "equipe acessa analises_solo" on public.analises_solo
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le analises_solo" on public.analises_solo;
drop policy if exists "campo lanca analises_solo" on public.analises_solo;
drop policy if exists "campo corrige analises_solo" on public.analises_solo;

-- Planejamento da safra
create table if not exists public.planejamento (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.planejamento add column if not exists safra text;
alter table public.planejamento add column if not exists cultura_id uuid;
alter table public.planejamento add column if not exists fazenda_id uuid;
alter table public.planejamento add column if not exists talhao_id uuid;
alter table public.planejamento add column if not exists fase text;
alter table public.planejamento add column if not exists descricao text;
alter table public.planejamento add column if not exists insumo_id uuid;
alter table public.planejamento add column if not exists dose_ha numeric;
alter table public.planejamento add column if not exists hectares numeric;
alter table public.planejamento add column if not exists quantidade_total numeric;
alter table public.planejamento add column if not exists preco_unitario numeric;
alter table public.planejamento add column if not exists total numeric;
alter table public.planejamento enable row level security;
drop policy if exists "equipe acessa planejamento" on public.planejamento;
create policy "equipe acessa planejamento" on public.planejamento
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le planejamento" on public.planejamento;
drop policy if exists "campo lanca planejamento" on public.planejamento;
drop policy if exists "campo corrige planejamento" on public.planejamento;

-- Pluviômetro
create table if not exists public.chuvas (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.chuvas add column if not exists data date;
alter table public.chuvas add column if not exists milimetros numeric;
alter table public.chuvas add column if not exists pluviometro text;
alter table public.chuvas add column if not exists responsavel_id uuid;
alter table public.chuvas add column if not exists foto text;
alter table public.chuvas add column if not exists observacao text;
create index if not exists chuvas_data_idx on public.chuvas (data);
alter table public.chuvas enable row level security;
drop policy if exists "equipe acessa chuvas" on public.chuvas;
create policy "equipe acessa chuvas" on public.chuvas
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le chuvas" on public.chuvas;
drop policy if exists "campo lanca chuvas" on public.chuvas;
drop policy if exists "campo corrige chuvas" on public.chuvas;
create policy "campo le chuvas" on public.chuvas
  for select to authenticated using ((select public.eh_campo()));
create policy "campo lanca chuvas" on public.chuvas
  for insert to authenticated with check ((select public.eh_campo()));
create policy "campo corrige chuvas" on public.chuvas
  for update to authenticated using ((select public.eh_campo())) with check ((select public.eh_campo()));

-- Avisos do campo
create table if not exists public.avisos (
  id uuid primary key default gen_random_uuid(),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz
);
alter table public.avisos add column if not exists momento text;
alter table public.avisos add column if not exists pessoa text;
alter table public.avisos add column if not exists email text;
alter table public.avisos add column if not exists colecao text;
alter table public.avisos add column if not exists registro_id text;
alter table public.avisos add column if not exists acao text;
alter table public.avisos add column if not exists ticket boolean;
alter table public.avisos add column if not exists resumo text;
alter table public.avisos add column if not exists lido boolean;
alter table public.avisos enable row level security;
drop policy if exists "equipe acessa avisos" on public.avisos;
create policy "equipe acessa avisos" on public.avisos
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));
drop policy if exists "campo le avisos" on public.avisos;
drop policy if exists "campo lanca avisos" on public.avisos;
drop policy if exists "campo corrige avisos" on public.avisos;
create policy "campo le avisos" on public.avisos
  for select to authenticated using ((select public.eh_campo()) and lower(email) = lower(auth.jwt() ->> 'email'));
create policy "campo lanca avisos" on public.avisos
  for insert to authenticated with check ((select public.eh_campo()) and lower(email) = lower(auth.jwt() ->> 'email'));
create policy "campo corrige avisos" on public.avisos
  for update to authenticated using ((select public.eh_campo()) and lower(email) = lower(auth.jwt() ->> 'email')) with check ((select public.eh_campo()) and lower(email) = lower(auth.jwt() ->> 'email'));

-- Conexão com o Bling (emissão de NF-e). Guarda as chaves de acesso: fica
-- trancada (RLS sem nenhuma regra), só a função "bling" do Supabase lê e grava.
create table if not exists public.bling_conexao (
  id int primary key default 1 check (id = 1),
  access_token text,
  refresh_token text,
  expira_em timestamptz,
  estado text,
  natureza_id bigint,
  natureza_nome text,
  atualizado_em timestamptz default now()
);
alter table public.bling_conexao enable row level security;

-- Senhas criadas pela tela Usuários (para o administrador ver depois). Fica
-- trancada (RLS sem nenhuma regra): só a função "usuarios-senha" lê e grava,
-- e ela só mostra para quem é Administrador em Usuários.
create table if not exists public.senhas_usuarios (
  email text primary key,
  senha text not null,
  definida_por text,
  atualizado_em timestamptz default now()
);
alter table public.senhas_usuarios enable row level security;

-- Assessor pelo WhatsApp (só a função whatsapp-comprovantes usa; RLS sem regras).
-- Conversa: as últimas mensagens de cada número, para ele lembrar do assunto.
create table if not exists public.whatsapp_conversa (
  id bigint generated always as identity primary key,
  numero text not null,
  papel text not null,
  texto text not null,
  criado_em timestamptz not null default now()
);
create index if not exists whatsapp_conversa_numero_idx on public.whatsapp_conversa (numero, criado_em);
alter table public.whatsapp_conversa enable row level security;
-- Legenda mandada antes do comprovante ("almoço 1620"), usada no próximo que chegar.
create table if not exists public.whatsapp_recados (
  id bigint generated always as identity primary key,
  numero text not null,
  texto text not null,
  criado_em timestamptz not null default now()
);
alter table public.whatsapp_recados enable row level security;
-- Lançamento ou correção que espera a pessoa responder SIM (um por número).
create table if not exists public.whatsapp_pendentes (
  numero text primary key,
  acao text not null,
  tabela text not null,
  registro jsonb not null,
  resumo text,
  criado_em timestamptz not null default now()
);
alter table public.whatsapp_pendentes enable row level security;
create unique index if not exists notas_fiscais_venda_idx on public.notas_fiscais (venda_id);

-- ─── Notificações de contas vencendo ───────────────────────────────────────
-- Aparelhos que pediram para receber os avisos (um por linha).
create table if not exists public.push_inscricoes (
  endpoint text primary key,
  chaves jsonb not null,
  usuario_id uuid default auth.uid(),
  aparelho text,
  criado_em timestamptz not null default now()
);
alter table public.push_inscricoes enable row level security;
drop policy if exists "equipe acessa push_inscricoes" on public.push_inscricoes;
create policy "equipe acessa push_inscricoes" on public.push_inscricoes
  for all to authenticated using (not (select public.eh_campo())) with check (not (select public.eh_campo()));

-- Chaves do envio e o último dia avisado. Sem regra de acesso de propósito:
-- só o servidor (chave de serviço) lê e grava aqui.
create table if not exists public.push_config (
  id int primary key default 1 check (id = 1),
  chave_publica text,
  chave_privada text,
  ultimo_dia date,
  ultima_semana date
);
alter table public.push_config enable row level security;

-- ─── Avisos pelo ntfy (app gratuito ntfy, Android e iPhone) ───────────────
-- Quem se inscreve no tópico (no app ntfy: "+" e digita o tópico) recebe:
--   • "Novo pagamento" toda vez que entra conta na Programação de pagamentos
--     (pelo escritório, pelo Modo Campo ou pelo assessor do WhatsApp);
--   • às 7h (Brasília), as contas que vencem no dia e ainda não foram pagas.
-- Quem manda é o próprio banco (extensões pg_net e pg_cron), então funciona
-- mesmo com o app fechado e com o pagamento lançado offline (avisa quando subir).
-- O que é rodado aqui no SQL Editor (importações) não avisa.
--
-- Trocar o tópico:  update privado.ntfy_config set topico = 'OUTRO-TOPICO' where id = 1;
-- Desligar:         update privado.ntfy_config set ativo = false where id = 1;
-- Testar agora:     select privado.ntfy_enviar('Teste', 'Se chegou, o ntfy está funcionando.');
-- Testar o do dia:  select privado.ntfy_avisar_vencimentos(true);
create extension if not exists pg_net;
create schema if not exists privado;
revoke all on schema privado from public, anon, authenticated;

create table if not exists privado.ntfy_config (
  id int primary key default 1 check (id = 1),
  ativo boolean not null default true,
  servidor text not null default 'https://ntfy.sh',
  topico text,
  url_app text,
  ultimo_dia date
);
insert into privado.ntfy_config (id, topico) values (1, 'FAZENDA-CC') on conflict (id) do nothing;
alter table privado.ntfy_config enable row level security;
revoke all on privado.ntfy_config from public, anon, authenticated;

-- 1234.5 → "R$ 1.234,50"
create or replace function privado.ntfy_brl(v numeric) returns text
language sql immutable set search_path = '' as $$
  select 'R$ ' || translate(to_char(coalesce(v, 0), 'FM999,999,999,990.00'), ',.', '.,');
$$;

-- 2026-11-19 → "qui 19/11"
create or replace function privado.ntfy_dia(d date) returns text
language sql immutable set search_path = '' as $$
  select (array['dom','seg','ter','qua','qui','sex','sáb'])[extract(dow from d)::int + 1] || ' ' || to_char(d, 'DD/MM');
$$;

create or replace function privado.ntfy_enviar(titulo text, mensagem text, etiqueta text default 'money_with_wings')
returns void language plpgsql security definer set search_path = '' as $$
declare
  cfg privado.ntfy_config;
  corpo jsonb;
begin
  select * into cfg from privado.ntfy_config where id = 1;
  if cfg is null or not cfg.ativo or coalesce(trim(cfg.topico), '') = '' then return; end if;
  corpo := jsonb_build_object('topic', trim(cfg.topico), 'title', titulo, 'message', mensagem, 'tags', jsonb_build_array(etiqueta));
  if nullif(trim(cfg.url_app), '') is not null then
    corpo := corpo || jsonb_build_object('click', rtrim(trim(cfg.url_app), '/') || '/boletos');
  end if;
  perform net.http_post(
    url := rtrim(coalesce(nullif(trim(cfg.servidor), ''), 'https://ntfy.sh'), '/') || '/',
    body := corpo,
    headers := '{"Content-Type": "application/json"}'::jsonb
  );
end $$;
revoke all on function privado.ntfy_enviar(text, text, text) from public, anon, authenticated;

-- Pagamento novo. Um aviso por envio: vários pagamentos que sobem juntos
-- (pagamento recorrente, fila do offline) viram um aviso só.
create or replace function privado.ntfy_boleto_novo()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  qtd int;
  soma numeric;
  b record;
  quem text;
  lista text;
begin
  -- Só o que vem pelo app / funções do Supabase; o SQL Editor não tem login.
  if coalesce(current_setting('request.jwt.claims', true), '') = '' then return null; end if;
  begin
    select count(*), sum(valor) into qtd, soma from novos;
    if qtd = 0 then return null; end if;

    select nullif(trim(u.nome), '') into quem from public.usuarios u
     where lower(trim(u.email)) = lower(trim(auth.jwt() ->> 'email')) limit 1;
    quem := coalesce(quem, nullif(auth.jwt() ->> 'email', ''));

    if qtd = 1 then
      select * into b from novos;
      perform privado.ntfy_enviar(
        'Novo pagamento: ' || coalesce(nullif(trim(b.empresa), ''), 'empresa não informada') || ' — ' || privado.ntfy_brl(b.valor),
        concat_ws(E'\n',
          'Vence ' || coalesce(privado.ntfy_dia(b.vencimento), 'sem data') || ' · ' || coalesce(nullif(trim(b.forma_pagamento), ''), 'Boleto'),
          nullif(trim(b.descricao), ''),
          case when b.a_conferir then 'Lido no depósito — falta conferir' end,
          case when b.pago then 'Já lançado como pago' end,
          'Lançado por ' || quem),
        'new');
    else
      select string_agg(coalesce(privado.ntfy_dia(x.vencimento), 'sem data') || ' · ' || coalesce(nullif(trim(x.empresa), ''), 'Pagamento') || ' — ' || privado.ntfy_brl(x.valor), E'\n' order by x.vencimento nulls last)
        into lista from (select * from novos order by vencimento nulls last limit 8) x;
      perform privado.ntfy_enviar(
        qtd || ' pagamentos novos — ' || privado.ntfy_brl(soma),
        concat_ws(E'\n', lista, case when qtd > 8 then '+ ' || (qtd - 8) || ' outros' end, 'Lançado por ' || quem),
        'new');
    end if;
  exception when others then
    -- O aviso nunca pode impedir o pagamento de ser gravado.
    raise warning 'aviso ntfy de pagamento novo falhou: %', sqlerrm;
  end;
  return null;
end $$;
revoke all on function privado.ntfy_boleto_novo() from public, anon, authenticated;

drop trigger if exists boletos_ntfy_novo on public.boletos;
create trigger boletos_ntfy_novo after insert on public.boletos
  referencing new table as novos
  for each statement execute function privado.ntfy_boleto_novo();

-- Contas que vencem hoje (Programação de pagamentos + despesas com vencimento
-- ainda não pagas — a mesma regra da notificação do aparelho). Uma vez por dia;
-- forcar = true manda de novo (para testar).
create or replace function privado.ntfy_avisar_vencimentos(forcar boolean default false)
returns text language plpgsql security definer set search_path = '' as $$
declare
  hoje date := (now() at time zone 'America/Sao_Paulo')::date;
  qtd int;
  soma numeric;
  lista text;
  atras int;
  atras_soma numeric;
begin
  if not forcar then
    update privado.ntfy_config set ultimo_dia = hoje where id = 1 and (ultimo_dia is null or ultimo_dia < hoje);
    if not found then return 'já avisado hoje'; end if;
  end if;

  create temp table if not exists ntfy_contas (vencimento date, valor numeric, texto text) on commit drop;
  truncate pg_temp.ntfy_contas;
  insert into pg_temp.ntfy_contas
    select b.vencimento, coalesce(b.valor, 0),
           coalesce(nullif(trim(b.empresa), ''), nullif(trim(b.descricao), ''), 'Pagamento') || ' (' || coalesce(nullif(trim(b.forma_pagamento), ''), 'Boleto') || ')'
      from public.boletos b where not coalesce(b.pago, false) and b.vencimento <= hoje
    union all
    select d.vencimento, coalesce(d.valor, 0),
           coalesce(nullif(trim(d.descricao), ''), nullif(trim(d.tipo), ''), nullif(trim(d.categoria), ''), 'Despesa') || coalesce(' (' || nullif(trim(d.favorecido), '') || ')', '')
      from public.despesas d where not coalesce(d.pago, false) and d.vencimento <= hoje;

  select count(*), sum(valor) into qtd, soma from pg_temp.ntfy_contas where vencimento = hoje;
  if qtd = 0 then return 'nada vence hoje'; end if;
  select string_agg(texto || ' — ' || privado.ntfy_brl(valor), E'\n' order by valor desc) into lista
    from (select * from pg_temp.ntfy_contas where vencimento = hoje order by valor desc limit 10) x;
  select count(*), sum(valor) into atras, atras_soma from pg_temp.ntfy_contas where vencimento < hoje;

  perform privado.ntfy_enviar(
    'Vence hoje: ' || qtd || case when qtd = 1 then ' conta — ' else ' contas — ' end || privado.ntfy_brl(soma),
    concat_ws(E'\n', lista,
      case when qtd > 10 then '+ ' || (qtd - 10) || ' outras' end,
      case when atras > 0 then 'Já vencidas e não pagas: ' || atras || ' — ' || privado.ntfy_brl(atras_soma) end),
    'alarm_clock');
  return 'avisado: ' || qtd;
end $$;
revoke all on function privado.ntfy_avisar_vencimentos(boolean) from public, anon, authenticated;

-- Agenda o aviso do dia: '0 10 * * *' em UTC = todo dia às 7h em Brasília.
do $ntfy$
begin
  begin
    create extension if not exists pg_cron with schema pg_catalog;
  exception when others then
    raise warning 'pg_cron indisponível (%): ligue em Database → Extensions → pg_cron e rode de novo.', sqlerrm;
    return;
  end;
  perform cron.unschedule(jobid) from cron.job where jobname = 'ntfy-vencimentos-dia';
  perform cron.schedule('ntfy-vencimentos-dia', '0 10 * * *', 'select privado.ntfy_avisar_vencimentos();');
end $ntfy$;

-- ─── Fotos (Storage) ──────────────────────────────────────────────────────
-- Bucket privado: só quem tem login vê. O Modo Campo tira e vê fotos, mas não apaga.
insert into storage.buckets (id, name, public) values ('fotos', 'fotos', false) on conflict (id) do nothing;
drop policy if exists "equipe ve fotos" on storage.objects;
create policy "equipe ve fotos" on storage.objects
  for select to authenticated using (bucket_id = 'fotos');
drop policy if exists "equipe envia fotos" on storage.objects;
create policy "equipe envia fotos" on storage.objects
  for insert to authenticated with check (bucket_id = 'fotos');
drop policy if exists "equipe troca fotos" on storage.objects;
create policy "equipe troca fotos" on storage.objects
  for update to authenticated using (bucket_id = 'fotos') with check (bucket_id = 'fotos');
drop policy if exists "escritorio apaga fotos" on storage.objects;
create policy "escritorio apaga fotos" on storage.objects
  for delete to authenticated using (bucket_id = 'fotos' and not (select public.eh_campo()));

-- ─── Comprovantes (fotos e PDFs anexados às despesas) ──────────────────────
-- Pasta privada no Storage: só quem tem login no app vê e envia (a conta do
-- Modo Campo não vê os comprovantes).
insert into storage.buckets (id, name, public) values ('comprovantes', 'comprovantes', false) on conflict (id) do nothing;
drop policy if exists "equipe acessa comprovantes" on storage.objects;
create policy "equipe acessa comprovantes" on storage.objects
  for all to authenticated using (bucket_id = 'comprovantes' and not (select public.eh_campo()))
  with check (bucket_id = 'comprovantes' and not (select public.eh_campo()));

-- ─── Link do agrônomo (acesso sem login, só ao estoque de químicos) ────────
-- O agrônomo não tem senha: abre o link com o código. Estas funções conferem o
-- código e devolvem SÓ o estoque (sem preços, vendas ou financeiro). As tabelas
-- continuam fechadas para quem não está logado.
create or replace function public.agronomo_confere(p_token text) returns uuid
language sql security definer set search_path = public stable as $$
  select id from public.links_agronomo where token = p_token and coalesce(ativo, true) limit 1;
$$;
revoke all on function public.agronomo_confere(text) from public, anon, authenticated;

create or replace function public.agronomo_estoque(p_token text) returns jsonb
language plpgsql security definer set search_path = public stable as $$
declare v_link uuid := public.agronomo_confere(p_token);
begin
  if v_link is null then raise exception 'Link inválido ou desativado'; end if;
  return jsonb_build_object(
    'agronomo', (select nome from public.links_agronomo where id = v_link),
    'gerado_em', now(),
    'produtos', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', i.id, 'nome', i.nome, 'fabricante', i.fabricante, 'tipo', i.tipo,
        'principio_ativo', i.principio_ativo, 'unidade', i.unidade,
        'estoque_minimo', i.estoque_minimo, 'ativo', i.ativo, 'observacao', i.observacao,
        'tem_fotos', case when jsonb_typeof(i.fotos_rotulo) = 'array' then jsonb_array_length(i.fotos_rotulo) > 0 else false end,
        'validade', i.validade, 'estoque_inicial', coalesce(i.estoque_inicial, 0),
        'entrou', coalesce((select sum(e.quantidade) from public.insumo_entradas e where e.insumo_id = i.id), 0)
                + coalesce(i.estoque_inicial, 0)
                + coalesce((select sum(j.quantidade) from public.insumo_ajustes j where j.insumo_id = i.id), 0),
        'aplicado', coalesce((select sum(a.quantidade) from public.aplicacoes a where a.insumo_id = i.id), 0)
      )) from public.insumos i), '[]'::jsonb),
    'lotes', coalesce((
      select jsonb_agg(jsonb_build_object(
        'insumo_id', e.insumo_id, 'data', e.data, 'quantidade', e.quantidade, 'lote', e.lote, 'validade', e.validade
      )) from public.insumo_entradas e where e.lote is not null or e.validade is not null), '[]'::jsonb),
    'talhoes', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', t.id, 'nome', t.nome, 'area_ha', t.area_ha, 'cultura_id', t.cultura_id,
        'fazenda', (select f.nome from public.fazendas f where f.id = t.fazenda_id)
      )) from public.talhoes t where coalesce(t.ativo, true)), '[]'::jsonb),
    'culturas', coalesce((
      select jsonb_agg(jsonb_build_object('id', c.id, 'nome', c.nome)) from public.culturas c where coalesce(c.ativo, true)), '[]'::jsonb),
    'minhas', coalesce((
      select jsonb_agg(to_jsonb(r) order by r.criado_em desc) from (
        select id, criado_em, nome, grupo_id, data, agronomo, talhao_id, cultura_id, area_ha, alvo, calda_l_ha, dose_por, ha_por_pipa, itens, observacao, situacao
        from public.recomendacoes where link_id = v_link order by criado_em desc limit 50) r), '[]'::jsonb)
  );
end $$;

create or replace function public.agronomo_fotos(p_token text, p_insumo uuid) returns jsonb
language plpgsql security definer set search_path = public stable as $$
begin
  if public.agronomo_confere(p_token) is null then raise exception 'Link inválido ou desativado'; end if;
  return coalesce((select fotos_rotulo from public.insumos where id = p_insumo), '[]'::jsonb);
end $$;

create or replace function public.agronomo_enviar(p_token text, p_dados jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_link uuid := public.agronomo_confere(p_token);
  v_id uuid := gen_random_uuid();
  v_itens jsonb := coalesce(p_dados -> 'itens', '[]'::jsonb);
begin
  if v_link is null then raise exception 'Link inválido ou desativado'; end if;
  if jsonb_typeof(v_itens) <> 'array' or jsonb_array_length(v_itens) = 0 or jsonb_array_length(v_itens) > 40 then
    raise exception 'Escolha de 1 a 40 produtos';
  end if;
  insert into public.recomendacoes (id, atualizado_em, nome, grupo_id, data, agronomo, talhao_id, cultura_id, area_ha, alvo, calda_l_ha, dose_por, ha_por_pipa, itens, observacao, situacao, link_id)
  values (
    v_id, now(),
    left(p_dados ->> 'nome', 120),
    left(p_dados ->> 'grupo_id', 60),
    coalesce(nullif(p_dados ->> 'data', '')::date, current_date),
    left(p_dados ->> 'agronomo', 120),
    nullif(p_dados ->> 'talhao_id', '')::uuid,
    nullif(p_dados ->> 'cultura_id', '')::uuid,
    nullif(p_dados ->> 'area_ha', '')::numeric,
    left(p_dados ->> 'alvo', 200),
    nullif(p_dados ->> 'calda_l_ha', '')::numeric,
    case when p_dados ->> 'dose_por' = 'pipa' then 'pipa' else 'ha' end,
    nullif(p_dados ->> 'ha_por_pipa', '')::numeric,
    v_itens,
    left(p_dados ->> 'observacao', 2000),
    'nova', v_link
  );
  return v_id;
end $$;

grant execute on function public.agronomo_estoque(text), public.agronomo_fotos(text, uuid), public.agronomo_enviar(text, jsonb) to anon, authenticated;

-- ─── Cadastro inicial (tirado das planilhas) ───────────────────────────────
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000001', 'Milho', 'graos', 'agricola', 'sc60', null, 'sc_ha', false, null, true, null) on conflict (id) do nothing;
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000002', 'Laranja', 'citros', 'agricola', 't', null, 'kg_pe', true, null, true, null) on conflict (id) do nothing;
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000003', 'Abóbora', 'hortalicas', 'agricola', 'kg', null, 't_ha', false, null, true, null) on conflict (id) do nothing;
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000004', 'Amendoim', 'graos', 'agricola', 'sc60', null, 'sc_ha', false, null, true, null) on conflict (id) do nothing;
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000005', 'Silagem', 'forragem', 'agricola', 'saco', null, 't_ha', false, null, true, null) on conflict (id) do nothing;
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000006', 'Milho verde', 'hortalicas', 'agricola', 'unidade', null, 'nenhuma', false, null, true, null) on conflict (id) do nothing;
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000007', 'Confinamento', 'pecuaria', 'pecuaria', 'arroba', null, 'nenhuma', false, null, true, null) on conflict (id) do nothing;
insert into public.culturas (id, nome, grupo, tipo, unidade, peso_saca, produtividade, turma_colheita, custo_turma_ton, ativo, observacao) values ('00000000-0000-4000-8000-000000000008', 'Laranja de terceiros', 'citros', 'agricola', 't', null, 'nenhuma', false, null, true, null) on conflict (id) do nothing;
insert into public.fazendas (id, nome, posse, socio, area_ha, municipio, ativo, observacao) values ('00000000-0000-4000-8100-000000000001', 'São Raimundo', 'propria', null, null, null, true, null) on conflict (id) do nothing;
insert into public.fazendas (id, nome, posse, socio, area_ha, municipio, ativo, observacao) values ('00000000-0000-4000-8100-000000000002', 'Murtinha', 'propria', null, null, null, true, null) on conflict (id) do nothing;
insert into public.fazendas (id, nome, posse, socio, area_ha, municipio, ativo, observacao) values ('00000000-0000-4000-8100-000000000003', 'Triunfo / Juerana', 'propria', null, null, null, true, null) on conflict (id) do nothing;
insert into public.fazendas (id, nome, posse, socio, area_ha, municipio, ativo, observacao) values ('00000000-0000-4000-8100-000000000004', 'Águas Claras', 'sociedade', 'Gilberto', 25, null, true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000001', 'Galpão', '00000000-0000-4000-8100-000000000001', 6.6, 4059, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000002', 'Meio', '00000000-0000-4000-8100-000000000001', 5.8, 3567, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000003', 'Gilton', '00000000-0000-4000-8100-000000000001', 24.2, 14883, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000004', 'Faria', '00000000-0000-4000-8100-000000000001', 8.5, 5227, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000005', 'Barragem', '00000000-0000-4000-8100-000000000001', 8, 4920, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000006', 'Coqueiro', '00000000-0000-4000-8100-000000000001', 8.9, 5473, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000007', 'Espinho', '00000000-0000-4000-8100-000000000002', 12, 7380, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000008', 'Murta', '00000000-0000-4000-8100-000000000002', 3.4, 2091, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000009', 'Tanque', '00000000-0000-4000-8100-000000000002', 5.9, 3628, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000010', 'Canabrava', '00000000-0000-4000-8100-000000000002', 6.5, 3997, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000011', 'George', '00000000-0000-4000-8100-000000000002', 32.76, 20147, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000012', 'Triunfo', '00000000-0000-4000-8100-000000000003', 28.2, 16000, '00000000-0000-4000-8000-000000000002', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000013', 'Gameleira', '00000000-0000-4000-8100-000000000003', null, null, '00000000-0000-4000-8000-000000000001', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000014', 'Juerana', '00000000-0000-4000-8100-000000000003', null, null, '00000000-0000-4000-8000-000000000001', true, null) on conflict (id) do nothing;
insert into public.talhoes (id, nome, fazenda_id, area_ha, pes, cultura_id, ativo, observacao) values ('00000000-0000-4000-8200-000000000015', 'Águas Claras', '00000000-0000-4000-8100-000000000004', 25, null, '00000000-0000-4000-8000-000000000001', true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000001', 'Gradagem', '🚜', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000002', 'Aração', '⛏️', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000003', 'Subsolagem', '🪨', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000004', 'Plantio', '🌱', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000005', 'Pulverização', '💦', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000006', 'Adubação', '🧪', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000007', 'Roçagem', '✂️', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000008', 'Colheita', '🌽', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000009', 'Ensilagem', '🌾', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000010', 'Transporte', '🚚', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000011', 'Distribuição de ração', '🐄', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000012', 'Terraplanagem', '🏗️', null, true, null) on conflict (id) do nothing;
insert into public.servicos (id, nome, figura, foto, ativo, observacao) values ('00000000-0000-4000-8300-000000000013', 'Serviço geral', '🔧', null, true, null) on conflict (id) do nothing;

-- ─── Tipo de cultura, medida de produtividade e turma nas culturas antigas ─
update public.culturas set grupo = 'graos', unidade = 'sc60', peso_saca = null, produtividade = 'sc_ha', turma_colheita = false where id = '00000000-0000-4000-8000-000000000001' and grupo is null;
update public.culturas set grupo = 'citros', unidade = 't', peso_saca = null, produtividade = 'kg_pe', turma_colheita = true where id = '00000000-0000-4000-8000-000000000002' and grupo is null;
update public.culturas set grupo = 'hortalicas', unidade = 'kg', peso_saca = null, produtividade = 't_ha', turma_colheita = false where id = '00000000-0000-4000-8000-000000000003' and grupo is null;
update public.culturas set grupo = 'graos', unidade = 'sc60', peso_saca = null, produtividade = 'sc_ha', turma_colheita = false where id = '00000000-0000-4000-8000-000000000004' and grupo is null;
update public.culturas set grupo = 'forragem', unidade = 'saco', peso_saca = null, produtividade = 't_ha', turma_colheita = false where id = '00000000-0000-4000-8000-000000000005' and grupo is null;
update public.culturas set grupo = 'hortalicas', unidade = 'unidade', peso_saca = null, produtividade = 'nenhuma', turma_colheita = false where id = '00000000-0000-4000-8000-000000000006' and grupo is null;
update public.culturas set grupo = 'pecuaria', unidade = 'arroba', peso_saca = null, produtividade = 'nenhuma', turma_colheita = false where id = '00000000-0000-4000-8000-000000000007' and grupo is null;
update public.culturas set grupo = 'citros', unidade = 't', peso_saca = null, produtividade = 'nenhuma', turma_colheita = false where id = '00000000-0000-4000-8000-000000000008' and grupo is null;
