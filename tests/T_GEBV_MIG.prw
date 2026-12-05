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
#include "../src/GEBV_MIG.prw"

User Function T_GEBV_MIG()
    Local lOk := .T.

    If !GEBDBConecta()
        Return .F.
    EndIf
    TCSqlExec("DROP SCHEMA IF EXISTS emp_test_v CASCADE")
    TCSqlExec("CREATE SCHEMA IF NOT EXISTS emp_test_v")
    TCSqlExec("SET search_path TO emp_test_v")

    If !GEBVMIG()
        lOk := .F.
    EndIf
    If !GEBDBTableExists("GV1") .Or. !GEBDBTableExists("GV2") .Or. !GEBDBTableExists("GV3")
        lOk := .F.
    EndIf
    If !GEBVMIG()
        lOk := .F.
    EndIf

    TCSqlExec("DROP SCHEMA IF EXISTS emp_test_v CASCADE")

    If lOk
        ConOut("T_GEBV_MIG: PASS")
    Else
        ConOut("T_GEBV_MIG: FAIL")
    EndIf
Return lOk
