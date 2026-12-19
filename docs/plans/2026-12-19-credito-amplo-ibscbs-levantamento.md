# Levantamento funcional — crédito financeiro amplo IBS/CBS (JMP-676 / JMP-671)

## Objetivo

Hoje o crédito de compra do Decomplexus só é gravado em `GCQ7` por `GEBCPX.prw`,
pela alíquota vigente da NCM do produto comprado (crédito físico por insumo).
A reforma (LC 214/2025) prevê crédito financeiro amplo: em regra, qualquer
aquisição tributada por IBS/CBS gera crédito, salvo as exceções do art. 57
(uso/consumo pessoal, bens de uso pessoal etc.), não só insumo de produção.

Este documento é o levantamento funcional pedido antes de qualquer código —
escopo da JMP-676. Não há implementação neste commit.

## 1. Como o crédito é gravado hoje (`src/GEBCPX.prw`)

- Tabela `GCQ7` criada em `GEBCPXMIG` (`GEBCPX.prw:51-53`), índice não-único em
  `(GCQ7_FILIAL, GCQ7_NF)` — sem chave que impeça duplicidade.
- Gravação em `GEBCPXENT` (`GEBCPX.prw:393-408`): para cada item recebido,
  busca NCM do produto em GF1, calcula alíquota vigente via `ALIQF(cNCM, cData)`
  e só insere em GCQ7 se `aTx[1]+aTx[2] > 0`.
- Condições que hoje impedem o crédito: tabelas GF1/GF2 ausentes; NCM sem
  vigência/alíquota em GF2; item fora de Pedido de Compra `ABERTO/PARCIAL` +
  `LIBERADO` (`:322-327`); sem CFOP/natureza de operação checados em nenhum
  ponto (busca confirmou ausência de `CFOP` no arquivo).
- Base de cálculo inclui `nVal + nFr` (mercadoria + frete rateado, `:401-406`).
- Devolução de compra (`GEBCPXDEV`, `:448+`) **não estorna** GCQ7 — não há
  nenhuma outra referência a GCQ7 no arquivo além da criação e do insert.

## 2. Consumo em `GEBFIS_APU.prw` (apuração GF5) e risco de dupla contagem

`ApuCredito(cComp)` (`GEBFIS_APU.prw:212-219`) soma `GCQ7_IBS + GCQ7_CBS` por
filial e competência (`SUBSTR(GCQ7_DATA,1,6)`), **sem deduplicar por
documento/produto** e sem nenhum campo de origem/tipo. `GEBFAPU` grava o total
em `GF5_CRED` (`GrvGF5`, `:239-254`); a idempotência existe só para GF5
(`BaixaGF5`), não para GCQ7.

Riscos concretos de dupla contagem ao ampliar o escopo:
1. Sem chave de deduplicação em GCQ7, um mesmo documento processado por dois
   fluxos (ex.: distribuição automática de NF-e do fornecedor **e** lançamento
   manual de despesa) pode gerar crédito duas vezes.
2. Frete já embutido no crédito de mercadoria (`nVal+nFr`); tratar frete como
   serviço tributado à parte duplicaria esse componente.
3. Ausência de estorno em GCQ7 para devolução/cancelamento — ampliar o volume
   de aquisições elegíveis aumenta a superfície desse problema pré-existente.
4. Sem campo de classificação (insumo/ativo/serviço/despesa) na própria linha
   de GCQ7, não há como aplicar depois, via auditoria, as exceções do art. 57
   — o filtro teria que ser 100% confiável no momento da gravação.

## 3. O que já está documentado

`docs/02-regras-negocio.md` (`:59-88`, `:306-328`) descreve IBS/CBS, `ALIQF`,
cronograma de transição (`GEBFFASE`) e "glosas" — mas só por vigência de NCM
ou crédito GF6 sem lastro. **Não há nenhuma menção** a crédito financeiro
amplo, ativo imobilizado, uso/consumo ou art. 57 em `docs/` ou `CHANGELOG.md`;
`docs/plans/` não tinha, até este commit, nenhum plano de arquitetura para
este tema.

## 4. Estrutura atual de GCQ7

Campos: `GCQ7_FILIAL, GCQ7_NF, GCQ7_FORN, GCQ7_PROD, GCQ7_DATA, GCQ7_BASE,
GCQ7_IBS, GCQ7_CBS` (+ `R_E_C_N_O_`/`D_E_L_E_T_`). Faltam: tipo/origem do
crédito, NCM/NBS gravada na linha (hoje só lida de GF1 no momento, perde
rastreabilidade se o cadastro mudar depois), CFOP/natureza de operação do
documento de origem, e mecanismo de estorno. Dá para estender via
`ALTER TABLE ADD COLUMN` sem quebrar o schema atual.

## 5. O que passa e o que não passa por GEBCPX hoje

**Passa:** aquisição de produto com Pedido de Compra liberado, recebida com
movimentação de estoque — via API de entrada (`GEBBO.prw:308`) ou distribuição
automática de NF-e do fornecedor (`GEBDFE_DIST.prw:370`).

**Não passa (não gera crédito nenhum hoje):**
- Despesas gerais administrativas e serviços tomados: fluxo é `GEBFXDESP`
  (`GEBFNX.prw:441-463`) — só gera título a pagar e lançamento contábil de
  despesa; nenhum toque em NCM, `ALIQF` ou GCQ7.
- Ativo imobilizado: **não existe módulo de ativo imobilizado no sistema**
  hoje (busca por "imobilizado" não retornou nada em `src/`/`docs/`).
- Qualquer compra sem Pedido de Compra vinculado e liberado.

## Lacunas para o Analista Funcional decidir antes da implementação

1. Crédito financeiro amplo grava na mesma `GCQ7` (com novos campos de
   tipo/origem, CFOP, referência ao documento de despesa/serviço) ou em tabela
   nova, somada à GCQ7 na apuração?
2. Qual evento dispara o crédito de despesas/serviços tomados — alterar
   `GEBFXDESP`, nova rotina dedicada, ou novo tipo de documento em `GEBDFE`
   (nota de serviço recebida)?
3. Ativo imobilizado: crédito integral no mês da aquisição (mais simples) ou
   fica para outra issue, dado que não existe módulo de imobilizado?
4. Exceções do art. 57: sinalização explícita no cadastro do produto/serviço
   (NCM/NBS marcado "uso/consumo pessoal") ou checagem manual? Hoje não há
   campo de classificação fiscal para essa marcação.
5. Estorno de GCQ7 em devolução/cancelamento entra no escopo desta issue ou
   fica registrado como pendência separada (problema pré-existente, agravado
   pela ampliação de escopo)?
6. Gravar NCM/NBS e alíquota aplicada na própria linha de crédito, para
   auditoria e rastreabilidade caso a classificação mude depois?

## Recomendação

Não codificar nesta issue. Resolver as 6 perguntas acima com o Analista
Funcional / CTO antes de desenhar a extensão de schema e o novo fluxo de
crédito — o risco de dupla contagem em GF5 (seção 2) é real e decorre de
lacunas estruturais em GCQ7 que precisam de decisão de design, não de
correção pontual de código.
