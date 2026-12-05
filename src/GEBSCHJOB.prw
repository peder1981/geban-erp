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
#include "GEBSCH.prw"

/*/{Protheus.doc} GEBSCHJOB
    Executor do agendador. Chamado a cada minuto pelo timer (advplc run src/GEBSCHJOB.prw).
    Percorre as empresas provisionadas e roda o que estiver devido (src/GEBSCH.prw).
    @type Executor
    @since 07/11/2026
/*/
User Function GEBSCHJOB()
    Local nRodou := 0
    // Conecta no PostgreSQL antes de qualquer consulta (sem isso o runtime usa SQLite).
    If !GEBDBConecta()
        ConOut("GEBSCHJOB: falha ao conectar no banco")
        Return .F.
    EndIf
    nRodou := GEBSCHALL()
    ConOut("GEBSCHJOB: rotinas executadas=" + cValToChar(nRodou))
Return .T.
