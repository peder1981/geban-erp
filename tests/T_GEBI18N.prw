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
#include "../src/GEBI18N.prw"

/*/{Protheus.doc} T_GEBI18N
    Internacionalizacao (src/GEBI18N.prw) -- logica pura, sem banco:
    - GEBLANG: sigla direta, objeto com Language(), invalido -> pt,
      vazio -> pt, case-insensitive, prefixo de 2 letras (pt-BR -> pt)
    - GEBT: match exato en/es, fallback devolve original, pt devolve
      original sem custo, fragmento dentro de mensagem composta,
      string desconhecida permanece intacta, Nil -> Nil
    - GEBTOPTS: traduz rotulos preservando valores, Nil -> Nil
    @type Teste automatizado
    @since 19/12/2026
    @return .T. se todos os asserts passarem
/*/
User Function T_GEBI18N()
    Local lOk := .T.
    Local aO := {}

    ConOut("=== T_GEBI18N ===")

    // 1. GEBLANG -- deteccao de idioma.
    lOk := Chk(GEBLANG("en") == "en", "lang sigla en", lOk)
    lOk := Chk(GEBLANG("ES") == "es", "lang sigla ES upper", lOk)
    lOk := Chk(GEBLANG("pt-BR") == "pt", "lang pt-BR prefixo", lOk)
    lOk := Chk(GEBLANG("en-US") == "en", "lang en-US prefixo", lOk)
    lOk := Chk(GEBLANG("fr") == "pt", "lang fr invalido -> pt", lOk)
    lOk := Chk(GEBLANG("") == "pt", "lang vazio -> pt", lOk)
    lOk := Chk(GEBLANG(Nil) == "pt", "lang nil -> pt", lOk)

    // 2. GEBT -- match exato.
    lOk := Chk(GEBT("en", "Senha") == "Password", "exato en", lOk)
    lOk := Chk(GEBT("es", "Senha") == "Contrase" + Chr(241) + "a" /* enye U+00F1 */, "exato es", lOk)
    lOk := Chk(GEBT("pt", "Senha") == "Senha", "pt passthrough", lOk)

    // 3. Fallback: string desconhecida volta intacta.
    lOk := Chk(GEBT("en", "Texto que nao existe no dicionario zzz") == "Texto que nao existe no dicionario zzz", "fallback desconhecido", lOk)
    lOk := Chk(GEBT("en", Nil) == Nil, "nil -> nil", lOk)

    // 4. Passe de fragmentos: "Senha recusada: " + motivo.
    lOk := Chk(GEBT("en", "Senha recusada: curta demais") == "Password refused: curta demais", "fragmento en", lOk)

    // 5. GEBTOPTS -- rotulos traduzidos, valores preservados.
    aO := GEBTOPTS("en", {{"Senha", "S"}, {"Tamanho", "T"}})
    lOk := Chk(Len(aO) == 2 .And. aO[1][1] == "Password" .And. aO[1][2] == "S" .And. aO[2][1] == "Length", "opts traduzidas", lOk)
    lOk := Chk(GEBTOPTS("en", Nil) == Nil, "opts nil", lOk)

    If lOk
        ConOut("T_GEBI18N PASS")
    Else
        ConOut("T_GEBI18N FAIL")
    EndIf
Return lOk

Static Function Chk(lCond, cMsg, lOk)
    If lCond
        ConOut("  OK " + cMsg)
    Else
        ConOut("  FAIL " + cMsg)
    EndIf
Return lOk .And. lCond
