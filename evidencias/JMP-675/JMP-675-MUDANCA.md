# JMP-675 — MUDANCA: calendário de transição IBS/CBS 2026-2033

Branch: `paperclip/jmp-675-calendario-transicao` (repo `geban-erp`) · HEAD 913966e

## O que mudou
- `src/GEBFIS_MIG.prw`: novas funções **`GEBFFASE(dData)`** (classifica a data na fase do
  cronograma constitucional IBS/CBS: TESTE/CBSPLENA/TRANS/PLENA) e **`GEBFALR(cNCM,dData)`**
  (compara a alíquota vigente em GF2 contra a fase e devolve avisos — referência, nunca trava).
- `tests/T_GEBFIS_MIG.prw`: 8 asserts novos (CALCIBS/ALIQF/GEBFFASE ×5/GEBFALR ×3).
- `docs/02-regras-negocio.md` sec. 3.1 + `docs/05-referencia-tecnica.md`: cronograma documentado.
- `docs/plans/2026-12-19-calendario-transicao-ibscbs-confirmacao.md`: confirmação funcional,
  levantamento Comitê Gestor, critérios de aceite AC-1..AC-5, runbook de validação 1-shot.

## Base legal
Marcos fixos em lei: EC 132/2023 (ADCT arts. 125-137); LC 214/2025 arts. 343 (IBS) e 346 (CBS).
Alíquota efetiva por ente = competência do Comitê Gestor (fora de escopo, issue de integração).

## Evidência de validação (lxc106, advplc v6.1.3 + Postgres `geban_test`)
- **AC-3 (compilação):** `advplc check src/GEBFIS_MIG.prw --include src` → `COMPILE_RC=0`
  (`evidencias/JMP-675/compile-check.log`).
- **AC-4 (runtime):** `advplc run` do `T_GEBFIS_MIG` → `T_GEBFIS_MIG: PASS`
  (`evidencias/JMP-675/test-run.log`). Ressalva: rodado no schema `public` (role `paperclip`
  sem CREATE no banco; GF* isoladas e limpas, `public` restaurado às 9 tabelas).

## Pacote
Fontes completos (produção): `src/GEBFIS_MIG.prw`, `tests/T_GEBFIS_MIG.prw`,
`docs/plans/2026-12-19-calendario-transicao-ibscbs-confirmacao.md` + esta MUDANCA.md + logs de evidência.
