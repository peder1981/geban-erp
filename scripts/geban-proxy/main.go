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

// geban-proxy — reverse proxy same-origin do ambiente de demonstracao Decomplexus.
//
// Expõe um unico ponto de entrada (padrao :8081) que divide o trafego:
//
//	/pdv, /pdv/*, /api/*  -> GEBWEB (PDV web + API REST, :8090)
//	demais caminhos       -> advplc serve GEBTUI (ERP TUI X-Polio, :8082)
//
// Com tudo na mesma origem, o FWOPENTAB("/pdv#tok=...") do menu "Frente de
// loja" abre o PDV na mesma porta do ERP — sem segunda credencial (o token
// da sessao viaja no fragmento) e com WebSocket /pdv/ws funcionando
// (httputil.ReverseProxy faz hijack do upgrade).
//
// Uso: geban-proxy [-listen :8081] [-erp http://127.0.0.1:8082] [-web http://127.0.0.1:8090]
package main

import (
	"flag"
	"log"
	"net/http"
	"net/http/httputil"
	"net/url"
)

func proxyTo(target string) *httputil.ReverseProxy {
	u, err := url.Parse(target)
	if err != nil {
		log.Fatalf("alvo invalido %q: %v", target, err)
	}
	p := httputil.NewSingleHostReverseProxy(u)
	p.ErrorHandler = func(w http.ResponseWriter, r *http.Request, err error) {
		log.Printf("proxy %s -> %s: %v", r.URL.Path, target, err)
		http.Error(w, "backend indisponivel", http.StatusBadGateway)
	}
	return p
}

func main() {
	listen := flag.String("listen", ":8081", "endereco de escuta do proxy")
	erp := flag.String("erp", "http://127.0.0.1:8082", "backend do ERP (advplc serve GEBTUI)")
	web := flag.String("web", "http://127.0.0.1:8090", "backend do PDV/API (advplc run GEBWEB)")
	perif := flag.String("perif", "http://127.0.0.1:9100", "backend do servico de perifericos (WebSocket)")
	flag.Parse()

	pERP := proxyTo(*erp)
	pWEB := proxyTo(*web)
	pPER := proxyTo(*perif)

	mux := http.NewServeMux()
	// /pdv/ws e' o WebSocket dos perifericos (o GEBWEB so' devolve JSON de
	// status nessa rota) — vai direto para o servico :9100, que aceita
	// qualquer path. O padrao exato tem precedencia sobre a subarvore /pdv/.
	mux.Handle("/pdv/ws", pPER)
	// PDV e API sao do GEBWEB; todo o resto e' do ERP.
	for _, prefix := range []string{"/pdv", "/pdv/", "/api/"} {
		mux.Handle(prefix, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			pWEB.ServeHTTP(w, r)
		}))
	}
	mux.Handle("/", pERP)

	log.Printf("geban-proxy escutando em %s (erp=%s web=%s perif=%s)", *listen, *erp, *web, *perif)
	log.Fatal(http.ListenAndServe(*listen, mux))
}
