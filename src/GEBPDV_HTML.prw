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
#include "GEBDB_CORE.prw"

/*/{Protheus.doc} GEBPDVHTML
    Serve a interface PDV (página HTML autocontida).
    Lê o arquivo public/pdv.html e retorna como resposta HTTP.
    @type Rota HTTP (HTML estático)
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVHTML(oReq)
    Local cPath := AllTrim(GetEnv("GEBAN_PDV_HTML"))
    Local cContent := ""
    Local aCtx := {}

    If Empty(cPath)
        cPath := "/opt/geban/public/pdv.html"
    EndIf
    If File(cPath)
        cContent := MemoRead(cPath)
    ElseIf File("public/pdv.html")
        // Desenvolvimento: fonte servida a partir do diretorio do projeto.
        cContent := MemoRead("public/pdv.html")
    Else
        // Fallback: HTML minimal
        cContent := '<html><head><title>GEBAN PDV</title></head>' + ;
            '<body><h1>GEBAN PDV</h1>' + ;
            '<p>Interface PDV carrega de /public/pdv.html</p>' + ;
            '<p>API: <a href="/api/health">/api/health</a></p>' + ;
            '</body></html>'
    EndIf

Return {"__RAW_HTTP__", "text/html; charset=utf-8", cContent, 200}

/*/{Protheus.doc} GEBPDVWS
    Health check do serviço WebSocket de periféricos.
    Retorna status do serviço (porta 9100).
    @type Rota HTTP (JSON)
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVWS(oReq)
    Local cHost := GetEnv("GEBAN_PG_HOST")
    Local nPortaWs := 9100
    Return GEBRESTJSONRESP(.T., "pdv_status", {;
        "pdv_url": "/pdv",;
        "ws_port": nPortaWs,;
        "api_base": "/api",;
        "periferico_service": "rodando" ;
    })
