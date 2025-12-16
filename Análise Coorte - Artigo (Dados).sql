/* Cenário:
Você trabalha na equipe de dados da WaveFlix, uma plataforma de streaming de filmes e séries.
O objetivo é entender a retenção dos usuários ao longo do tempo, ou seja, quantos continuam assistindo conteúdo após o cadastro.*/


WITH cadastro as (

SELECT
	usuario_id,
	date_trunc('month', data_cadastro)::date as mes_cadastro

	from wfx.usuarios
),

usuarios_totais as (

	SELECT
		mes_cadastro,
		count(distinct usuario_id) as cadastros_totais

		from cadastro
		group by 1
),

atividade as (

SELECT
	usuario_id,
	date_trunc('month', data_stream)::date as mes_atividade

	from wfx.streams

	WHERE ativo_no_mes = true
),

agregacao as (

SELECT
	c.usuario_id,
	c.mes_cadastro,
	a.mes_atividade,
	(12* EXTRACT(YEAR FROM age(a.mes_atividade, c.mes_cadastro)) + 
	EXTRACT(MONTH FROM age(a.mes_atividade, c.mes_cadastro)))::int AS meses_since

	FROM cadastro c
		JOIN atividade a
			ON c.usuario_id = a.usuario_id

),

counts as (

	SELECT
	mes_cadastro,
	meses_since,
	count(usuario_id) as usuarios

	FROM agregacao

	group by 1,2
),

matriz_coorte as (
	select
	m.mes_cadastro,
	m.cadastros_totais,

	coalesce(max(case when cs.meses_since = 0 then cs.usuarios end), 0)::decimal as m0,
	coalesce(max(case when cs.meses_since = 1 then cs.usuarios end), 0)::decimal as m1,
	coalesce(max(case when cs.meses_since = 2 then cs.usuarios end), 0)::decimal as m2,
	coalesce(max(case when cs.meses_since = 3 then cs.usuarios end), 0)::decimal as m3,
	coalesce(max(case when cs.meses_since = 4 then cs.usuarios end), 0)::decimal as m4,
	coalesce(max(case when cs.meses_since = 5 then cs.usuarios end), 0)::decimal as m5
	
	from usuarios_totais m
		left join counts cs
		on m.mes_cadastro = cs.mes_cadastro

	group by 1,2
	order by 1)


	select
	mes_cadastro,
	cadastros_totais,
	((m0/cadastros_totais)*100)::decimal(10,2) as retencao_m0,
	((m1/cadastros_totais)*100)::decimal(10,2) as retencao_m1,
	((m2/cadastros_totais)*100)::decimal(10,2) as retencao_m2,
	((m3/cadastros_totais)*100)::decimal(10,2) as retencao_m3,
	((m4/cadastros_totais)*100)::decimal(10,2) as retencao_m4,
	((m5/cadastros_totais)*100)::decimal(10,2) as retencao_m5

	from matriz_coorte
