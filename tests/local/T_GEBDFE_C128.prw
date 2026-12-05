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
#include "../../src/GENUC_MIG.prw"
#include "../../src/GEBBOLIB.prw"
#include "../../src/GEBDFE_XML.prw"
#include "../../src/GEBDFE_DANFE55.prw"

/*/{Protheus.doc} T_GEBDFE_C128
    Teste local: imprime as larguras Code 128 (C) de chaves de acesso para
    T_GEBDFE_C128.sh comparar com o reportlab.
    @type Teste automatizado
    @author Peder Munksgaard
    @since 19/10/2026
/*/
User Function T_GEBDFE_C128()
    Local aC := {"35261012345678000195550010000000011123456789", "43150108287693000157651010000000971000001251", "00", "99887766554433221100"}
    Local nI := 0
    For nI := 1 To Len(aC)
        ConOut("C128 " + aC[nI] + " " + GEBC128(aC[nI]))
    Next nI
    ConOut("SVG " + Left(GEBC128SVG(aC[1], 40), 40))
    ConOut("IMPAR [" + GEBC128("123") + "]")
Return .T.
