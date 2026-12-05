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

# Variaveis com nome de palavra-chave do AdvPP (aS = AS, oR = OR, oN = ON...) compilam
# mas viram outra coisa (ex.: aS[2] devolve o vetor inteiro). Procura nos fontes.
cd "$(dirname "$0")/../.."
achou=$(grep -nwE "(Local|Private|Static)\s+(aS|oR|oN|aT_|dO|iF|oF|tO|aND|nOT)\b" src/*.prw tests/*.prw tests/local/*.prw 2>/dev/null)
if [ -n "$achou" ]; then echo "$achou"; echo "T_NOMES_RESERVADOS FAIL"; exit 1; fi
echo "T_NOMES_RESERVADOS PASS"
