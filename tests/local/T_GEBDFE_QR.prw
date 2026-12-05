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
#include "../../src/GEBDFE_QR.prw"

/*/{Protheus.doc} T_GEBDFE_QR
    Teste local (sem banco): imprime a matriz do QR Code de cada texto em
    cada mascara (e na automatica) para T_GEBDFE_QR.sh comparar com a
    biblioteca Python qrcode.
    @type Teste automatizado
    @author Peder Munksgaard
    @since 19/10/2026
/*/
User Function T_GEBDFE_QR()
    Local aTxt := {"A", "https://www.homologacao.nfce.fazenda.sp.gov.br/qrcode?p=35261012345678000195650010000000011123456789|3|2", ;
        Replicate("0123456789ABCDEF", 30), Replicate("x", 800)}
    Local aQ := {}
    Local cLin := ""
    Local nT := 0
    Local nK := 0
    Local nR := 0
    Local nC := 0
    For nT := 1 To Len(aTxt)
        For nK := -1 To 7
            aQ := GEBQRMATRIZ(aTxt[nT], nK)
            ConOut("QR " + cValToChar(nT) + " " + cValToChar(nK) + " " + cValToChar(aQ[1]))
            For nR := 1 To Len(aQ[2])
                cLin := ""
                For nC := 1 To Len(aQ[2][nR])
                    cLin += cValToChar(aQ[2][nR][nC])
                Next nC
                ConOut(cLin)
            Next nR
        Next nK
    Next nT
    ConOut("SVG " + Left(GEBQRSVG("teste"), 60))
Return .T.
