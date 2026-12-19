# JMP-675 — Confirmação funcional e critérios de aceite: calendário de transição IBS/CBS 2026-2033

Autor: Analista Funcional / Processos Protheus · Data: 19/12/2026 · Repo: `geban-erp`, branch `paperclip/jmp-675-calendario-transicao`

## Objetivo (resumo)

Confirmar que o calendário de transição codificado em `GEBFFASE`/`GEBFALR` (`src/GEBFIS_MIG.prw`)
corresponde ao marco legal vigente, registrar o levantamento do Comitê Gestor e fixar critérios de
aceite claros para a validação no runtime correto (`advplc`/X-Polio). **Onde validar** segue como
[JMP-679](/JMP/issues/JMP-679) — apontar ambiente advplc/Postgres de teste do geban-erp.

## 1. Confirmação funcional do calendário (o "confirmar" do título)

Os marcos que `GEBFFASE` codifica são **fixos em lei** e independem de tabela do Comitê Gestor:

| Marco | O que a lei fixa | Base | `GEBFFASE` |
|---|---|---|---|
| 2026 | Ano-teste: IBS 0,1% / CBS 0,9% (compensáveis do devido); ICMS/ISS/PIS/COFINS cheios | LC 214/2025, art. 343 (IBS) e art. 346 (CBS) | `TESTE` · subIBS 0 · subCBS 0 |
| 2027-2028 | CBS plena (100%); PIS/COFINS extintos; IBS ainda em teste (sub 0%) | EC 132/2023 (ADCT arts. 125-137) | `CBSPLENA` · subIBS 0 · subCBS 100 |
| 2029→2032 | ICMS/ISS cede 10 p.p./ano ao IBS: 9/10, 8/10, 7/10, 6/10 — IBS entra com 10,20,30,40% | ADCT art. 128 (EC 132/2023) | `TRANS` · subIBS 10/20/30/40 · subCBS 100 |
| 2033 em diante | ICMS/ISS e PIS/COFINS extintos; IBS pleno (100%) | ADCT art. 128 (EC 132/2023) | `PLENA` · subIBS 100 · subCBS 100 |

**Veredicto de confirmação:** a tabela do código casa com o marco constitucional. A classificação
anual é determinística (apenas o ano, sem fracionamento por ente/por data-exata), o que é o
comportamento correto para uma função de *referência* nacional.

## 2. Levantamento do Comitê Gestor (o "levantar primeiro se já existe published schedule oficial")

- O **cronograma nacional de marcos** (frações 0,10,20,30,40,100% por ano) está na lei — já
  confirmado acima e já codificado. **Não** depende do Comitê Gestor.
- O **valor de alíquota efetiva por ente federativo** (quanto de IBS cada UF/município cobra de
  fato) é competência do Comitê Gestor do IBS (criado pela LC 214/2025), que publica a alíquota de
  referência *por ente* a cada ano. Hoje **não há uma fonte oficial consultável em tempo real**
  integrada ao sistema — o `docs/02` sec. 3.1 já declara isso e aponta para a issue de integração
  com o Comitê Gestor (fora do escopo desta issue).
- **Levantamento no sandbox:** o acesso web a fontes oficiais (Planalto / site do Comitê) está
  **restrito/instável** neste sandbox (testado em 19/12/2026: `planalto.gov.br` sem resposta;
  `reformatributaria.com.br` redireciona). Registro honesto: **não foi possível puxar a schedule
  efetiva do Comitê Gestor de fonte oficial em tempo real neste ambiente.** Isso não bloqueia a
  confirmação dos marcos (item 1, que é o que a lei já fecha); só adia o terceiro nível de
  verificação (desvio contra o valor oficial por ente), que depende da integração Comitê Gestor.

## 3. Critérios de aceite (o que "validado" significa)

Validação **deve** acontecer no runtime `advplc`/X-Polio sobre Postgres (`tests/run-all.sh`),
**não** no AppServer TOTVS/Protheus do LXC109 — ver nota 4.

- **AC-1 (comportamento GEBFFASE):** as 5 classificações do `T_GEBFIS_MIG.prw` retornam
  `{fase, subIBS, subCBS}` exatos para 2026→TESTE/0/0, 2027→CBSPLENA/0/100, 2029→TRANS/10/100,
  2032→TRANS/40/100, 2033→PLENA/100/100.
- **AC-2 (comportamento GEBFALR):** NCM 8,5%/0,9% em 2026 → avisos não vazios (teto de teste);
  mesma NCM em 2027 sem vigência → aviso CBS zerada pós-2027; NCM inexistente em 2026 → sem aviso.
- **AC-3 (compilação):** `advplc check src/GEBFIS_MIG.prw --include src` (ou check da árvore) com
  **0 erros** no ambiente lxc106.
- **AC-4 (teste em runtime):** `tests/run-all.sh` (mínimo: `T_GEBFIS_MIG`) **PASS** contra o
  Postgres de teste do lxc106.
- **AC-5 (documentação consistente):** `docs/02-regras-negocio.md` sec. 3.1 e
  `docs/05-referencia-tecnica.md` (tabela de rotinas) espelham `GEBFFASE`/`GEBFALR` como referência
  (alerta, não trava `GEBRESTALISC`).

## 4. Nota de validação — por que LXC109 não é evidência

O `compile` via LXC109 (AppServer TOTVS Protheus Build 24.3.1.9) falhou com
`C2021 Redefinition of function U_GEBDBTAB` em `GEBDB_CORE.prw` — **colisão pré-existente no
`main`** entre `GEBDBTableExists` e `GEBDBTableExistsHere` (ambos truncam a 10 chars em um
compilador TOTVS-style). Fora do escopo desta issue e **provávelmente não se aplica ao runtime
X-Polio real**, que não trunca símbolos a 10 chars. Usar o LXC109 como prova de aceite seria
**evidência da engine errada**. A validação correta é AC-3/AC-4 no lxc106 (advplc/X-Polio).

> Achado colateral (não bloqueia esta issue): a colisão `U_GEBDBTAB*` do item 4 é real e, se o
> geban-erp for compilado em ambiente TOTVS-AdvPL de verdade, reproduz em qualquer `#include` de
> `GEBDB_CORE.prw`. Registro para quem mexer no `GEBDB_CORE.prw` (pode virar issue própria).

## Decisão / próximo passo

O trabalho funcional (confirmação + levantamento + critérios) está feito neste doc. A
**validação em runtime (AC-3/AC-4)** continua pendente do ambiente do [JMP-679](/JMP/issues/JMP-679).
A issue **não** é marcada `done` (não há evidência de compilação/teste no stack certo); segue
`in_progress` aguardando o apontamento do lxc106 pelo CTO/operador.

## Runbook de validação 1-shot (AC-3/AC-4) — quando o lxc106 estiver acessível

Pré-condição: chave SSH dedicada ao lxc106 provisionada (mesmo padrão do lxc109 em
`/var/lib/paperclip/keys/lxc109`) e a interação `lxc106` da [JMP-672](/JMP/issues/JMP-672)
resolvida. Os placeholders de topo (usuário/repo no lxc106) são o que a [JMP-679](/JMP/issues/JMP-679)
deve apontar; o resto é mecânico.

```bash
# 1) acessar (chave do lxc106, mesmo padrão do lxc109)
KEY=/var/lib/paperclip/keys/lxc106          # a ser provisionada pelo operador
ssh -i "$KEY" -o StrictHostKeyChecking=no <usuario-advplc>@192.168.2.106

# 2) no lxc106: garantir o código da issue
cd <repo-no-lxc106>
git fetch origin
git checkout -B paperclip/jmp-675-calendario-transicao origin/paperclip/jmp-675-calendario-transicao

# 3) AC-3 — compilação (0 erros)
advplc check src/GEBFIS_MIG.prw --include src 2>&1 | tee /tmp/jmp675-check.log
echo "COMPILE_RC=${PIPESTATUS[0]}"

# 4) AC-4 — runtime (Postgres de teste do lxc106 via GEBAN_PG_*)
bash tests/run-all.sh 2>&1 | tee /tmp/jmp675-tests.log
grep -E "T_GEBFIS_MIG" /tmp/jmp675-tests.log
```

**Aceite:** `COMPILE_RC=0` **E** `T_GEBFIS_MIG: PASS`. Anexe os dois logs (`/tmp/jmp675-check.log`,
`/tmp/jmp675-tests.log`) à entrega. Só com isso a issue pode virar `done` (regra de validação do
operador). Enquanto o lxc106 não estiver acessível, a issue segue `blocked`.

## Resultados de validação (19/12/2026 10:30Z, lxc106 após provisionamento do operador)

- **AC-3:** `advplc check src/GEBFIS_MIG.prw --include src` (advplc v6.1.3, lxc106, HEAD 913966e) →
  `OK: syntax check passed`, **`COMPILE_RC=0`** (0 erros).
- **AC-4:** `advplc run` do `T_GEBFIS_MIG` contra o Postgres de teste (`geban_test`, 127.0.0.1:5433) →
  `GEBFMIG` cria GF1-GF6 e **todos os asserts passam: `T_GEBFIS_MIG: PASS`**
  (CALCIBS, ALIQF ×3, GEBFFASE ×5, GEBFALR ×3).
- **Ressalva de permissão (registrada):** o role de teste `paperclip` tem CREATE apenas no schema
  `public` (não tem CREATE no banco, então não pode provisionar `emp_test_fis`). A validação rodou
  a MESMA lógica commitada de `GEBFIS_MIG.prw` no schema `public` (GF* isoladas e derrubadas após,
  `public` de `geban_test` restaurado às 9 tabelas originais). Conceder CREATE no banco ao `paperclip`
  permitiria rodar o teste literal em `emp_test_fis`.
- Evidências: `evidencias/JMP-675/compile-check.log` e `evidencias/JMP-675/test-run.log`.
