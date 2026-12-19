# Crédito amplo IBS/CBS — changeset (DDL + backfill) e matriz de aceite runtime (JMP-676 / JMP-680)

Autor: Analista Funcional / Processos Protheus.
Complementa `2026-12-19-credito-amplo-ibscbs-especificacao.md`. Este doc dá ao Dev
(JMP-680) o **changeset concreto** (DDL + backfill + ordem de deploy) e a **matriz de
aceite executável em runtime** — a "evidência de runtime" exigida pela regra da casa
sem precisar de mim. Compilar/rodar fica no ambiente advplc/Postgres do geban-erp
(JMP-679).

## 0. Esquema real (base verificada em `src/`)

- Tabela `GCQ7` criada em `GEBCPX.prw:51-53`: `GCQ7_NF, GCQ7_FORN, GCQ7_PROD,
  GCQ7_DATA (TEXT NOT NULL)`, `GCQ7_BASE, GCQ7_IBS, GCQ7_CBS (NUMERIC(18,2) NOT NULL)`.
  `GCQ7_NF` é a chave do `BOTAB`.
- `D_E_L_E_T_` e `GCQ7_FILIAL` **não** aparecem no `CREATE` mas são usados pelo insert
  (`GEBCPX.prw:403`) e pela GF5 (`GEBFIS_APU.prw:217`) → já existem em runtime (migração
  global). Este changeset **não** recria eles.
- Insert atual: `GEBCPX.prw:403-406` — `GCQ7_IBS = Round((nVal+nFr)*aTx[1]/100, 2)`,
  `GCQ7_CBS = Round((nVal+nFr)*aTx[2]/100, 2)`.
- `ALIQF(cNCM, dData)` (`GEBFIS_MIG.prw:70`) retorna **`{nAliqIBS%, nAliqCBS%}`**
  (alíquotas em % de GF2). Insumo: NCM vinda de GF1; serviço: alíquota da classificação
  no lançamento (não há tabela NBS do tomador hoje).
- `GEBFXDESP(cDoc, cForn, nValor, cCond, cEmissao, cCtaDesp, cCC, cHist)` (`GEBFNX.prw:441`)
  retorna `{lOk, cMsg, aTitulos}` e **não** carrega classificação fiscal hoje.

## 1. Colunas novas (adicionais às existentes)

| Coluna | Tipo | Default | Notas |
|---|---|---|---|
| `GCQ7_TIPO` | `CHAR(1) NOT NULL` | `'I'` | `I` insumo · `D` despesa · `S` serviço |
| `GCQ7_ORIG` | `TEXT NOT NULL` | (transitório `''`) | chave de dedup do documento |
| `GCQ7_NCM` | `TEXT` | nulo | código fiscal insumo |
| `GCQ7_NBS` | `TEXT` | nulo | código do serviço |
| `GCQ7_ALIQ_IBS` | `NUMERIC(8,4) NOT NULL` | `0` | alíquota IBS aplicada |
| `GCQ7_ALIQ_CBS` | `NUMERIC(8,4) NOT NULL` | `0` | alíquota CBS aplicada |

**Decisão de chave de dedup (correção de inconsistência interna da spec):**
o índice único é sobre `(GCQ7_FILIAL, GCQ7_ORIG)`. Para que insumo importado
(`GEBCPXENT`) e lançamento manual não se duplicuem **e** as linhas legacy sobrevivam
ao backfill, a codificação de `GCQ7_ORIG` tem que ser **idêntica em todos os fluxos**:
- insumo → `GCQ7_ORIG = GCQ7_NF || '|' || GCQ7_PROD` (número da NF + item), **não** a
  chave de 44 dígitos. A spec (seções D2/dedup) usava `cChaveNF|prod`; o backfill de
  linha legacy só tem `GCQ7_NF|GCQ7_PROD`, então usar `chave` geraria codificações
  mistas e quebraria a dedup import+manual (critério 4). Padronizo em `NF|PROD`.
- despesa/serviço → `GCQ7_ORIG = cDoc`.

## 2. Changeset — ordem exata (um release, DDL + código juntos)

`GCQ7_ORIG` é `NOT NULL` sem default: em Postgres, adicionar coluna `NOT NULL` sem
default em tabela com dados **falha**. Por isso se adiciona com default transitório,
backfila e remove o default. DDL e o update do insert `GEBCPXENT`/`GEBFXDESP` saem no
**mesmo** release (sem janela em que o insert antigo quebre).

```sql
-- (2.1) pré-checagem: não pode haver colisão no (FILIAL, ORIG) entre linhas ativas
SELECT GCQ7_FILIAL, (GCQ7_NF || '|' || GCQ7_PROD) AS ORIG, COUNT(*)
FROM GCQ7 WHERE D_E_L_E_T_ = ' '
GROUP BY 1,2 HAVING COUNT(*) > 1;            -- deve retornar 0 linhas

-- (2.2) adicionar colunas
ALTER TABLE GCQ7 ADD COLUMN GCQ7_TIPO       CHAR(1)      NOT NULL DEFAULT 'I';
ALTER TABLE GCQ7 ADD COLUMN GCQ7_ORIG       TEXT         NOT NULL DEFAULT ''; -- transitório
ALTER TABLE GCQ7 ADD COLUMN GCQ7_NCM        TEXT;
ALTER TABLE GCQ7 ADD COLUMN GCQ7_NBS        TEXT;
ALTER TABLE GCQ7 ADD COLUMN GCQ7_ALIQ_IBS   NUMERIC(8,4) NOT NULL DEFAULT 0;
ALTER TABLE GCQ7 ADD COLUMN GCQ7_ALIQ_CBS   NUMERIC(8,4) NOT NULL DEFAULT 0;

-- (2.3) backfill de linhas insumo legacy
UPDATE GCQ7 SET GCQ7_TIPO = 'I' WHERE D_E_L_E_T_ = ' ' AND GCQ7_TIPO IS NULL;
UPDATE GCQ7 SET GCQ7_ORIG = GCQ7_NF || '|' || GCQ7_PROD
             WHERE D_E_L_E_T_ = ' ' AND GCQ7_ORIG = '';
-- alíquotas legacy: IBS/CBS são valores calculados; a alíquota de origem não foi
-- gravada → deixar 0 (legado = "não capturado"). Opcional, aproximado, só se auditoria
-- exigir: UPDATE GCQ7 SET GCQ7_ALIQ_IBS = ROUND(100.0*GCQ7_IBS/GCQ7_BASE,4)
--          WHERE D_E_L_E_T_=' ' AND GCQ7_BASE > 0;
--          (análogo p/ CBS). Não recomendado p/ auditoria (erro de arredondamento).

-- (2.4) remover default transitório (agora o código sempre grava ORIG explícito)
ALTER TABLE GCQ7 ALTER COLUMN GCQ7_ORIG DROP DEFAULT;

-- (2.5) índice único — parcial, só linhas ativas (soft-delete não pode colidir)
CREATE UNIQUE INDEX uq_gcq7_filial_orig ON GCQ7 (GCQ7_FILIAL, GCQ7_ORIG)
       WHERE D_E_L_E_T_ = ' ';
```

Deploy/código no **mesmo** release (JMP-680):
- `GEBCPXENT` (`GEBCPX.prw:393-408`): insert passa a gravar `GCQ7_TIPO='I'`,
  `GCQ7_ORIG=GCQ7_NF|GCQ7_PROD`, `GCQ7_NCM=cNCM`, `GCQ7_ALIQ_IBS=aTx[1]`,
  `GCQ7_ALIQ_CBS=aTx[2]`.
- `GEBFISCRED` (nova rotina dedicada, dona de crédito+dedup) chamada de `GEBCPXENT`
  (insumo) e `GEBFXDESP` (despesa/serviço, `GCQ7_TIPO=D/S`, `ORIG=cDoc`,
  `GCQ7_NBS`, `ALIQ` da classificação; se `excecao_art57` → não grava).
- `GF5/ApuCredito` (`GEBFIS_APU.prw:217`) **não muda**: continua `SUM(GCQ7_IBS+GCQ7_CBS)`.
  A dedup garante 1 linha por documento → sem dupla contagem.

Rollback: reverter código → `DROP INDEX uq_gcq7_filial_orig` → `ALTER TABLE GCQ7
DROP COLUMN` das 6 novas. Linhas legacy intactas.

## 3. Matriz de aceite executável em runtime (o Dev reporta cada linha)

Pré: filial de teste + 1 NF-e de insumo (2 itens, com frete) + 1 despesa de serviço
tributado IBS/CBS. Coluna **Evidência** = screenshot/log de `SELECT` + log da GF5.

| # | Cenário | Ação | Esperado em `GCQ7` | Check na GF5 (`GEBFIS_APU.prw:217`) |
|---|---|---|---|---|
| T1 | Regressão insumo (fluxo atual) | Importar NF-e insumo via `GEBCPXENT` | 1 linha/ativo por item, `TIPO='I'`, `ORIG=NF\|PROD`, `ALIQ_IBS/CBS`=GF2, `IBS/CBS`=base·alíq | valores insumo **idênticos** ao pré-migração |
| T2 | Serviço tributado IBS/CBS | Lançar despesa c/ `tipo='S'`, alíq X | **exatamente 1** linha `TIPO='S'`, `ORIG=cDoc`, `NBS` preenchido, `ALIQ_X`=X | soma entra na competência **1x** |
| T3 | Dedup mesmo documento | Re-lançar a **mesma** `cDoc` | **0** linha nova (índice único rejeita) | GF5 não duplica |
| T4 | Dedup import + manual | Importar NF-e **e** lançar manual c/ `ORIG=NF\|PROD` igual | total de linhas p/ o doc = 1 (não 2) | GF5 conta o doc 1x |
| T5 | Exceção art. 57 | Lançar despesa c/ `excecao_art57=TRUE` (uso pessoal) | **nenhuma** linha `GCQ7` | GF5 não conta |
| T6 | Insumo IBS=0, CBS>0 | NF-e c/ NCM onde IBS=0, CBS=Y | 1 linha, `ALIQ_IBS=0`, `ALIQ_CBS=Y`, `IBS=0`, `CBS=base·Y` | CBS entra, IBS=0 |
| T7 | Frete não duplica | Insumo c/ frete **e** despesa de serviço | frete só no base do insumo (`nVal+nFr`); despesa usa valor **sem** somar frete à parte | sem soma dupla de frete na GF5 |
| T8 | Ativo imobilizado | (fora de escopo) | **nenhuma** linha `GCQ7` (módulo inexistente) | issue separada |
| T9 | Estorno/devolução | (fora de escopo) | comportamento pré-existente inalterado | issue separada |
| T10 | Legado pós-migração | `SELECT * WHERE TIPO IS NULL OR ORIG=''` | **0** linhas (backfill completo) | `SUM` legacy inalterado |

Critério global: compilação do conjunto tocado = **0 errors**; cada linha T1–T10 com
evidência de runtime anexada (JMP-679). Falha em qualquer T bloqueia o aceite.

## 4. Referência de design — `GEBFISCRED` (algoritmo p/ o Dev transcrever em `.prw`)

Não é código-fonte final (isso é JMP-680); é o desenho de referência para que a
implementação seja quase mecânica. `GEBFISCRED` é a única rotina dona de
**credito + dedup**; os dois fluxos só a chamam. O índice único parcial (§2.5)
cobre o caso de corrida (dois fluxos simultâneos gravando o mesmo doc).

### 4.1 Assinatura (alinhada à spec D2 + excecao do D4)
```
User Function GEBFISCRED(cOrig, cTipo, cNCM, cNBS, nAliqIBS, nAliqCBS, nBase, dData)
   // retorna {lOk, cMsg, lGravada}
   // cOrig já codificado pelo chamador (insumo=NF|PROD, desp/serv=cDoc)
```

### 4.2 Algoritmo (pseudocódigo)
```
cFil := FWxFilial("GCQ7")
// (1) dedup: já existe linha ativa com este (FILIAL, ORIG)?
aEx := SELECT GCQ7_NF FROM GCQ7 WHERE GCQ7_FILIAL=cFil AND GCQ7_ORIG=cOrig AND D_E_L_E_T_=' '
If Len(aEx) > 0
   Return {.TRUE., "dedup: credito ja registrado", .FALSE.}      // não duplica
EndIf
// (2) valores (IBS e CBS separados — ALIQF retorna as duas)
nIBS := Round(nBase * nAliqIBS / 100, 2)
nCBS := Round(nBase * nAliqCBS / 100, 2)
// (3) insert (GCQ7_ORIG NOT NULL → sempre explícito)
INSERT INTO GCQ7 (D_E_L_E_T_, GCQ7_FILIAL, GCQ7_NF, GCQ7_FORN, GCQ7_PROD, GCQ7_DATA,
                  GCQ7_BASE, GCQ7_IBS, GCQ7_CBS,
                  GCQ7_TIPO, GCQ7_ORIG, GCQ7_NCM, GCQ7_NBS, GCQ7_ALIQ_IBS, GCQ7_ALIQ_CBS)
   VALUES (' ', cFil, <por tipo>, <por tipo>, <por tipo>, dData,
           nBase, nIBS, nCBS, cTipo, cOrig, cNCM, cNBS, nAliqIBS, nAliqCBS)
Return {.TRUE., "credito gravado", .TRUE.}
```
Chamador **antes** de `GEBFISCRED`: se `excecao_art57 = .TRUE.` → **não chama**
(nenhuma linha de crédito, T5). Se `nAliqIBS+nAliqCBS = 0` → não chama (sem tributo).

### 4.3 Preenchimento por tipo (a coluna muda pelo fluxo)
| Coluna | Insumo (`I`) | Despesa/Serviço (`D`/`S`) |
|---|---|---|
| `GCQ7_ORIG` | `cNF\|cPROD` (item) | `cDoc` |
| `GCQ7_NF` | `cNF` | `cDoc` |
| `GCQ7_FORN` | fornecedor | `cForn` |
| `GCQ7_PROD` | código do item | `cDoc` (sem produto físico) |
| `GCQ7_BASE` | `nVal+nFr` (frete embutido) | `nValor` (**sem** frete à parte, T7) |
| `GCQ7_NCM` | NCM do item em GF1 | `cNCM` da classificação |
| `GCQ7_NBS` | — | `cNBS` do serviço |
| `GCQ7_ALIQ_*` | `ALIQF(NCM)` | alíquota da classificação no lançamento |

### 4.4 Call-site 1 — insumo (`GEBCPXENT`, `GEBCPX.prw:393-408`)
Substitui o insert direto atual pela chamada; `cOrig` usa `NF|PROD`:
```
cNCM := NCM do item em GF1 (busca atual, :396-400)
aTx  := ALIQF(cNCM, cData)                 // {nAliqIBS, nAliqCBS}
nBase:= nVal + nFr
If aTx[1] + aTx[2] > 0
   GEBFISCRED(cNF + "|" + cProd, "I", cNCM, "", aTx[1], aTx[2], nBase, cData)
EndIf
```

### 4.5 Call-site 2 — despesa/serviço (`GEBFXDESP`, `GEBFNX.prw:441`)
`GEBFXDESP` recebe o **bloco de classificação** (novos parâmetros) repassado dos
pontos de entrada (UI `GEBTUI.prw:589`, API `GEBBO.prw:223`):
`(lTipoFis, cNCM, cNBS, nAliqIBS, nAliqCBS, lExcecaoArt57)`. Backward-compat:
bloco todo vazio → não grava crédito. Após criar o título `aT`:
```
If !lExcecaoArt57 .And. nAliqIBS + nAliqCBS > 0
   cTipo := "S" if servico else "D"         // definido no bloco de classificação
   GEBFISCRED(cDoc, cTipo, cNCM, cNBS, nAliqIBS, nAliqCBS, nValor, dEmissao)
EndIf
```

### 4.6 Invariante da GF5 (não muda)
`ApuCredito` / `GEBFIS_APU.prw:217` continua `SUM(GCQ7_IBS+GCQ7_CBS)` por filial+
competência. Com a dedup (§2.5), cada documento tem ≤ 1 linha ativa de crédito →
sem dupla contagem (T4, T7).
