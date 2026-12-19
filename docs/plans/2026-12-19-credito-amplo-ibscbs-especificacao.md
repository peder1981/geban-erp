# Especificação funcional — crédito financeiro amplo IBS/CBS (JMP-676 / JMP-671)

Autor: Analista Funcional / Processos Protheus.
Base: `2026-12-19-credito-amplo-ibscbs-levantamento.md` (levantamento, findings) +
verificação no código de `src/`. Este doc decide as 6 lacunas do levantamento
e define critérios de aceite para o Dev. **Não contém código** — é a gate de
design. A implementação fica bloqueada no ambiente advplc/Postgres (JMP-679).

## Decisões (as 6 lacunas do levantamento)

### D1 — Mesma GCQ7 ou tabela nova? → **Mesma GCQ7**
A apuração GF5 já lê GCQ7 (`ApuCredito`, `GEBFIS_APU.prw:213-219`,
`SUM(GCQ7_IBS+GCQ7_CBS)` por filial+competência). Tabela nova exigiria
alterar o SUM da GF5 e abrir segunda fonte de crédito → mais risco de dupla
contagem, não menos. Estender por `ALTER TABLE ... ADD COLUMN` é não-quebrante.

Novos campos (estendo a criação de `GEBCPX.prw:51-53`):
- `GCQ7_TIPO CHAR(1) NOT NULL DEFAULT 'I'` — `I`=insumo (fluxo atual),
  `D`=despesa, `S`=serviço.
- `GCQ7_ORIG TEXT NOT NULL` — chave de dedup do documento de origem.
- `GCQ7_NCM TEXT`, `GCQ7_NBS TEXT` — código fiscal da linha (auditoria).
- `GCQ7_ALIQ NUMERIC(8,4) NOT NULL DEFAULT 0` — alíquota IBS aplicada (auditoria).

`GCQ7_NF`/`GCQ7_PROD` já existem e são `NOT NULL`: para despesa/serviço,
`GCQ7_NF` = id do documento de despesa (`cDoc`) e `GCQ7_PROD` = código do
serviço/produto ou `cDoc` (sem produto físico).

### D2 — Evento gatilho do crédito de despesa/serviço? → **Rotina dedicada `GEBFISCRED`**
Uma única rotina dona da gravação de crédito amplo + dedup:
`GEBFISCRED(cOrig, cTipo, cNCM, cNBS, nAliq, nBase, dData)`.
- Insumo: chamada dentro do `GEBCPXENT` (`GEBCPX.prw:393-408`), substituindo o
  insert de GCQ7 atual — preenche `GCQ7_TIPO='I'`, `GCQ7_ORIG=cChave|prod`,
  `GCQ7_NCM=cNCM` (busca atual em GF1), `GCQ7_ALIQ`.
- Despesa/serviço: chamada no `GEBFXDESP` (`GEBFNX.prw:441`), após o título
  `aT` ser criado, quando a classificação fiscal indicar crédito — preenche
  `GCQ7_TIPO` `D`/`S`, `GCQ7_ORIG=cDoc`, `GCQ7_NCM`/`GCQ7_NBS`, `GCQ7_ALIQ`.
- Racional: evita espalhar lógica fiscal pelos fluxos; dedup centralizada.
- `ALIQF` (`GEBFIS_MIG.prw:70`) só busca por NCM em GF2; para serviço, a
  alíquota vem da classificação no lançamento (não de GF2) — sem tabela de
  NBS no lado tomador hoje.

### D3 — Ativo imobilizado? → **Fora de escopo** (issue separada)
Não existe módulo de imobilizado no Decomplexus (busca por "imobilizado" em
`src/`/`docs/` só retorna este doc). Se o cliente confirmar necessidade, abrir
issue própria.

### D4 — Exceções do art. 57 (LC 214/2025)? → **Classificação manual no lançamento**
Adicionar no lançamento de despesa (UI `GEBTUI.prw:589` + API `GEBBO.prw:223`)
um campo `excecao_art57` (flag) + `ncm`/`nbs` + `aliquota`. Se `excecao_art57`
= uso/consumo pessoal → **não** grava linha de crédito. Não há tabela de NBS
no lado tomador; o cadastro fiscal de serviço `GDFC` (`GEBDFE_NFSE.prw:51`,
`GDFC_CNBS`/`GDFC_PALIQ`) já existe no lado emissor e pode ser reutilizado
como referência futura — mas nesta fase é manual.

### D5 — Estorno de GCQ7 em devolução/cancelamento? → **Pendente separada (pré-existente)**
`GEBCPXDEV` (`GEBCPX.prw:448+`) não estorna GCQ7; é débito pré-existente,
agravado pela ampliação. Registrar como issue própria. O índice único de
dedup (D6) não interfere em estorno.

### D6 — Gravar NCM/NBS + alíquota na linha de crédito? → **Sim**
`GCQ7_NCM`/`GCQ7_NBS`/`GCQ7_ALIQ` (D1). Hoje a NCM é lida de GF1 no momento
da gravação (`GEBCPX.prw:396-400`) e se perde a rastreabilidade se o cadastro
mudar depois. Gravar na linha permite auditoria das exceções do art. 57.

### Dedup / risco de dupla contagem na GF5 (secção 2 do levantamento)
- **Índice único** em `(GCQ7_FILIAL, GCQ7_ORIG)` impede o mesmo documento por
  dois fluxos (distribuição `GEBDFE_DIST.prw:370` **e** lançamento manual
  `GEBFXDESP`). Insumo: `GCQ7_ORIG = cChave|prod` (único por documento-item,
  pois uma NF-e tem vários itens). Despesa/serviço: `GCQ7_ORIG = cDoc`.
- **Frete**: base do insumo segue `nVal+nFr` (atual); despesa/serviço usa a
  base do valor da despesa **sem somar frete à parte** (evita duplicar o
  componente de frete já embutido no crédito de mercadoria).
- **ApuCredito (GF5) não muda**: continua `SUM(GCQ7_IBS+GCQ7_CBS)`; com a
  dedup, cada documento contribui com no mais uma linha → sem dupla contagem.

## Critérios de aceite (para o Dev validar em runtime)

1. GCQ7 estendida com os novos campos; linhas insumo existentes seguem
   funcionando (`GCQ7_TIPO='I'`), valores insumo idênticos ao de antes
   (regressão).
2. Despesa lançada como serviço tributado por IBS/CBS (alíquota X) gera
   **exatamente 1** linha GCQ7 com `GCQ7_TIPO='S'`, base correta e
   `GCQ7_IBS`/`GCQ7_CBS` = base·alíquota.
3. Re-lançar a mesma despesa (mesmo `cDoc`) **não** cria 2ª linha
   (dedup por índice único FILIAL+ORIG).
4. Documento de compra importado por distribuição (`GEBCPXENT`) **e** o mesmo
   lançado manualmente gera crédito **1x** (dedup por `cChave|prod`+FILIAL).
5. `excecao_art57` marcado → **nenhuma** linha de crédito gravada.
6. `GF5_CRED` (ApuCredito) = soma `GCQ7_IBS+GCQ7_CBS` da competência, sem
   dupla contagem (massa: 1 compra + frete + 1 serviço).
7. Compilação do conjunto tocado = 0 errors; evidência de runtime (JMP-679).

## Fora de escopo (registrar, não implementar aqui)
- Ativo imobilizado (issue própria).
- Estorno de GCQ7 em devolução/cancelamento (issue própria, pré-existente).
- Distribuição de NFS-e recebida (futura).
- Tabela de NBS no lado tomador (classificação manual nesta fase).

## Dependência de validação
Exige ambiente advplc/Postgres de teste do geban-erp (JMP-679) para compilar
e rodar os critérios acima com massa real. Até lá a **implementação** fica
bloqueada; esta especificação é o design gate e pode ser revisada sem
ambiente.
