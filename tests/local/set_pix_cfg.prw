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
#include "../../src/GEBBOLIB.prw"
User Function SETPIXC()
    GEBDBConecta()
    If !GEBDBSetTenant("99")
        Return .F.
    EndIf
    BOSETPARM("LOJ_PIX_CHAVE", "geban@pix.demo")
    BOSETPARM("LOJ_PIX_NOME", "GEBAN DEMO LTDA")
    BOSETPARM("LOJ_PIX_CIDADE", "SAO PAULO")
    ConOut("PIX cfg: " + BOPARM("LOJ_PIX_CHAVE","?") + " | " + BOPARM("LOJ_PIX_NOME","?") + " | " + BOPARM("LOJ_PIX_CIDADE","?"))
Return .T.
