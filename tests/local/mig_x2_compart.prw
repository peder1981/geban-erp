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
#include "../../src/GEBDB_CORE.prw"
#include "../../src/GEBDB_TENANT.prw"
#include "../../src/GEBFIL_MIG.prw"
User Function MIGX2()
    Local lOk := .T.
    If !GEBDBConecta()
        ConOut("MIGX2: sem conexao")
        Return .F.
    EndIf
    If !GEBDBSetTenant("99")
        ConOut("MIGX2: falha no tenant 99")
        Return .F.
    EndIf
    lOk := GEFFILMIG()
    ConOut("MIGX2 GEFFILMIG => " + IIf(lOk, "OK", "FAIL"))
Return lOk
