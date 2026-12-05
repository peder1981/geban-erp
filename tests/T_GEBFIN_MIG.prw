// Decomplexus (GEBAN-ERP) - ERP em AdvPL/X-Polio
// Copyright (C) 2026 Peder Munksgaard
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

#include "totvs.ch"
#include "../src/GEBDB_CORE.prw"
#include "../src/GEBDB_TENANT.prw"
#include "../src/GEBPERIF_MIG.prw"
#include "../src/GEBFIN_MIG.prw"

User Function T_GEBFIN_MIG()
    Local lOk := .T.

    If !GEBDBConecta()
        Return .F.
    EndIf
    TCSqlExec("DROP SCHEMA IF EXISTS emp_test_fin CASCADE")
    TCSqlExec("CREATE SCHEMA IF NOT EXISTS emp_test_fin")
    TCSqlExec("SET search_path TO emp_test_fin")

    If !GEBFNMIG()
        lOk := .F.
    EndIf
    If !GEBDBTableExists("GFN1") .Or. !GEBDBTableExists("GFN2") .Or. ;
       !GEBDBTableExists("GFN3") .Or. !GEBDBTableExists("GFN4")
        lOk := .F.
    EndIf

    // GEBFNCON: cria conta nova.
    If !GEBFNCON("CAIXA01", "Caixa Loja 1")
        lOk := .F.
    EndIf
    // Idempotente: chamar de novo com a mesma conta nao duplica.
    If !GEBFNCON("CAIXA01", "Caixa Loja 1")
        lOk := .F.
    EndIf
    If Len(TCSqlQuery("SELECT GFN1_CONTA FROM GFN1 WHERE GFN1_CONTA = 'CAIXA01'")) != 1
        lOk := .F.
    EndIf
    // Conta vazia falha.
    If GEBFNCON("", "Sem Codigo")
        lOk := .F.
    EndIf

    TCSqlExec("DROP SCHEMA IF EXISTS emp_test_fin CASCADE")

    If lOk
        ConOut("T_GEBFIN_MIG: PASS")
    Else
        ConOut("T_GEBFIN_MIG: FAIL")
    EndIf
Return lOk
