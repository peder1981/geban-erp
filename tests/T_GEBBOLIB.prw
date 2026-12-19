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

#include "../src/GEBDB_CORE.prw"
#include "../src/GEBDB_TENANT.prw"
#include "../src/GENUC_MIG.prw"
#include "../src/_init.prw"
#include "../src/GEBBOLIB.prw"

/*/{Protheus.doc} T_GEBBOLIB
    Biblioteca base (src/GEBBOLIB.prw) -- coercoes de tipo usadas por
    todo o ERP; regressao aqui quebra todos os modulos:
    - BOSTR: nil -> "", string passa, numero vira texto, logico/data
    - BOCOL: aparado (trim) de colunas
    - BOVAL: numero passa, string numerica vira numero, lixo -> 0
    - BONUM: formatacao com decimais e default 2
    - BOTAB/BOMIG: criacao de tabela padrao BO no schema descartavel
      (R_E_C_N_O_ identity, D_E_L_E_T_, filial, indice) e idempotencia
    Schema descartavel test_gebbolib.
    @type Teste automatizado
    @since 19/12/2026
    @return .T. se todos os asserts passarem
/*/
User Function T_GEBBOLIB()
    Local lOk := .T.

    If !GEBDBConecta()
        ConOut("T_GEBBOLIB FAIL (GEBDBConecta)")
        Return .F.
    EndIf
    TCSqlExec("DROP SCHEMA IF EXISTS test_gebbolib CASCADE")
    TCSqlExec("CREATE SCHEMA test_gebbolib")
    TCSqlExec("SET search_path TO test_gebbolib")
    ConOut("=== T_GEBBOLIB ===")

    // 1. BOSTR -- coercao para string.
    lOk := Chk(BOSTR(Nil) == "", "bostr nil vazio", lOk)
    lOk := Chk(BOSTR("abc") == "abc", "bostr string", lOk)
    lOk := Chk(BOSTR(123) == "123", "bostr numero", lOk)
    lOk := Chk(ValType(BOSTR(.T.)) == "C", "bostr logico vira char", lOk)

    // 2. BOCOL -- trim.
    lOk := Chk(BOCOL("  x  ") == "x", "bocol trim", lOk)
    lOk := Chk(BOCOL(Nil) == "", "bocol nil", lOk)

    // 3. BOVAL -- coercao para numero.
    lOk := Chk(BOVAL(42.5) == 42.5, "boval numero", lOk)
    lOk := Chk(BOVAL("42.5") == 42.5, "boval string numerica", lOk)
    lOk := Chk(BOVAL("lixo") == 0, "boval lixo zero", lOk)
    lOk := Chk(BOVAL(Nil) == 0, "boval nil zero", lOk)

    // 4. BONUM -- formatacao.
    lOk := Chk(BONUM(1.5) == "1.50", "bonum default 2 dec", lOk)
    lOk := Chk(BONUM(1.5, 3) == "1.500", "bonum 3 dec", lOk)
    lOk := Chk(BONUM("2", 0) == "2", "bonum 0 dec", lOk)

    // 4b. BOSAC -- transliteracao Latin-1 para ASCII (runtime UTF-8):
    // regressao do bug CNAB/PIX -- acentos viram ASCII, nao bytes quebrados.
    lOk := Chk(BOSAC("abc") == "abc", "bosac ascii inalterado", lOk)
    lOk := Chk(BOSAC("S" + Chr(195) + "O") == "SAO", "bosac A-til maiusculo", lOk)
    lOk := Chk(BOSAC("jos" + Chr(233)) == "jose", "bosac e-agudo minusculo", lOk)
    lOk := Chk(BOSAC("n" + Chr(227) + "o") == "nao", "bosac a-til minusculo", lOk)
    lOk := Chk(BOSAC(Chr(199) + "edila") == "Cedila", "bosac c-cedilha", lOk)
    lOk := Chk(BOSAC(Chr(186) + " anno") == "o anno", "bosac ordinal masc", lOk)
    lOk := Chk(BOSAC(Nil) == "", "bosac nil", lOk)
    lOk := Chk(Len(BOSAC("S" + Chr(195) + "O")) == 3, "bosac sem byte multibyte", lOk)

    // 5. BOTAB -- cria tabela padrao e e' idempotente.
    lOk := Chk(BOTAB("GXX1", "GXX1_A TEXT NOT NULL", "GXX1_A"), "botab cria", lOk)
    lOk := Chk(BOTAB("GXX1", "GXX1_A TEXT NOT NULL", "GXX1_A"), "botab idempotente", lOk)
    lOk := Chk(TCSqlExec("INSERT INTO GXX1 (GXX1_FILIAL, GXX1_A) VALUES ('01','x')"), "botab insert", lOk)

    TCSqlExec("DROP SCHEMA IF EXISTS test_gebbolib CASCADE")
    If lOk
        ConOut("T_GEBBOLIB PASS")
    Else
        ConOut("T_GEBBOLIB FAIL")
    EndIf
Return lOk

Static Function Chk(lCond, cMsg, lOk)
    If lCond
        ConOut("  OK " + cMsg)
    Else
        ConOut("  FAIL " + cMsg)
    EndIf
Return lOk .And. lCond
