#!/usr/bin/env bash
# Decomplexus (GEBAN-ERP) - ERP em AdvPL/X-Polio
# Copyright (C) 2026 Peder Munksgaard
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published
# by the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

# Roda a suite tests/T_*.prw contra o Postgres de teste e consolida
# o veredito real de cada teste.
#
# Uso:
#   GEBAN_PG_HOST=localhost GEBAN_PG_PORT=5432 GEBAN_PG_DB=geban_test \
#   GEBAN_PG_USER=postgres GEBAN_PG_PASSWORD=senha ./tests/run-all.sh [padrao]
#
#   padrao (opcional): roda so' testes cujo nome contenha o texto
#   (ex.: ./tests/run-all.sh GEBSEC).
#
# Veredito: procura "T_NOME PASS"/"PASS" na saida; FAIL explicito ou
# ausencia de veredito positivo conta como falha. Testes que precisam
# dos emuladores (SEFAZ :18766, Cielo :18765, Banco :18767) falham sem eles — suba
# tests/emuladores/ antes se for o caso. O watchdog :18768 NAO e'
# necessario: os emuladores podem vir das units systemd ou de qualquer
# outro meio; T_GEBAN_DEMO apenas dispara /ensure como cortesia e
# tolera o watchdog fora do ar. T_GEBAN_DEMO exige o ambiente demo
# semeado (emp_99 via scripts/geban-demo.sh seed) e e' read-only.
#
# Rode SEMPRE num banco de teste dedicado, nunca em producao.
set -uo pipefail

# Emuladores SEFAZ usam certificado proprio: os testes DF-e precisam
# desta variavel para aceitar a conexao HTTPS (ver T_GEBDFE.prw).
export ADVPP_HTTP_INSECURE=1
cd "$(dirname "$0")/.."

# Isolamento: a suite sobe emuladores PRIVADOS em portas alternativas,
# com a massa de distribuicao minima (SEFAZ_SEED_NOTAS=2) e estado
# zerado a cada execucao — independe das units systemd do demo
# (que rodam com seed=9 e estado cumulativo) e elimina a necessidade
# de reiniciar servicos entre rodadas. Encerrados via trap na saida.
export GEBAN_EMU_SEFAZ=${GEBAN_EMU_SEFAZ:-18776}
export GEBAN_EMU_CIELO=${GEBAN_EMU_CIELO:-18775}
SEFAZ_SEED_NOTAS=2 python3 tests/emuladores/sefaz_emulador.py "$GEBAN_EMU_SEFAZ" >/dev/null 2>&1 &
EMU_SEFAZ_PID=$!
python3 tests/emuladores/cielo_emulador.py "$GEBAN_EMU_CIELO" >/dev/null 2>&1 &
EMU_CIELO_PID=$!
trap "kill \"$EMU_SEFAZ_PID\" \"$EMU_CIELO_PID\" 2>/dev/null" EXIT
sleep 2

PADRAO=${1:-}
PASS=0; FAIL=0; ERRO=0; SKIP=0
declare -a FALHAS=()
declare -a PULADOS=()

for f in tests/T_*.prw; do
    nome=$(basename "$f" .prw)
    [ -n "$PADRAO" ] && [[ "$nome" != *"$PADRAO"* ]] && continue

    out=$(timeout 300 advplc run "$f" 2>&1)
    rc=$?

    # Veredito = ultima ocorrencia de "T_ALGO PASS|FAIL" (formatos vistos:
    # "T_X PASS", "T_X: PASS", "T_X PASS algo"). FAIL no fim vence PASS.
    verdict=$(printf '%s' "$out" | grep -oE "T_[A-Za-z0-9_]+:? (PASS|FAIL|SKIP)" | tail -1 | awk '{print $NF}')

    if [ "$verdict" = "PASS" ]; then
        PASS=$((PASS+1))
    elif [ "$verdict" = "SKIP" ]; then
        SKIP=$((SKIP+1)); PULADOS+=("$nome")
    elif [ "$verdict" = "FAIL" ]; then
        FAIL=$((FAIL+1)); FALHAS+=("$nome")
    elif [ $rc -ne 0 ]; then
        ERRO=$((ERRO+1)); FALHAS+=("$nome (rc=$rc, sem veredito)")
    else
        FAIL=$((FAIL+1)); FALHAS+=("$nome (sem veredito)")
    fi
done

echo "=============================================="
echo "RESULTADO: $PASS PASS, $FAIL FAIL, $ERRO erro(s), $SKIP SKIP"
if [ ${#FALHAS[@]} -gt 0 ]; then
    printf '  - %s\n' "${FALHAS[@]}"
fi
if [ ${#PULADOS[@]} -gt 0 ]; then
    echo "pulados (dependencia de ambiente ausente):"
    printf '  - %s\n' "${PULADOS[@]}"
fi
[ $FAIL -eq 0 ] && [ $ERRO -eq 0 ]
