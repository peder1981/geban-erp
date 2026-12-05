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
#include "../../src/GEBTUI.prw"
User Function T_SAIR()
    Local aE := {}
    Local aF := {}
    GEBDBConecta()
    GEBDBSetTenant("99")
    ConOut("login: " + cValToChar(GEBSECLOGIN("super", "Demo#2026", "tui")))
    aE := GEBTUIEMPRESAS("super")
    ConOut("emps: " + cValToChar(Len(aE)))
    aF := GEBTUIFILIAL("super", "99")
    ConOut("fils: " + cValToChar(Len(aF)))
Return
