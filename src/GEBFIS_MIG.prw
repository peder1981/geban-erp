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

/*/{Protheus.doc} GEBFIS_MIG
    Migracao idempotente do fiscal GEBAN (schema de empresa). Cria
    GF1-GF6 via GEBDBTableEnsure. CALCIBS calcula IBS/CBS sobre uma
    base (pura, sem SQL). ALIQF busca a aliquota e o cClassTrib
    vigentes em GF2 por NCM+data (GF2_CCLTR, padrao "000001" -
    tributacao integral sem beneficio, NT 2025.002 Anexo I - quando a
    linha nao tem classificacao propria cadastrada). GEBFFASE
    classifica uma data na fase do cronograma constitucional de
    transicao do IBS/CBS (EC 132/2023, ADCT arts. 125-137; LC 214/2025
    arts. 343 e 346): TESTE (2026), CBSPLENA (2027-2028), TRANS
    (2029-2032, ICMS/ISS cedendo 10% a.a. ao IBS) ou PLENA (2033+).
    GEBFALR compara o cadastro vigente em GF2 (ALIQF) contra essa fase
    e devolve avisos em texto -- array vazio se nada chamar atencao.
    Nenhuma das duas trava cadastro ou emissao: sao so' referencia
    (GF2 continua de cadastro livre, por desenho -- ver docs/02, sec. 3.1).
    GF1-GF7 via GEBDBTableEnsure. CALCIBS calcula IBS/CBS sobre uma
    base (pura, sem SQL). ALIQF busca a aliquota vigente em GF2 por
    NCM+data. CALCIS calcula o Imposto Seletivo (LC 214/2025, Livro
    II) sobre uma base (pura, sem SQL). ALIQIS busca a aliquota
    vigente em GF7 por NCM+data (lista restrita: so' NCM cadastrado
    tem IS; sem vigencia cadastrada => 0).
    @type Modulo de migracao (por empresa)
    @author Peder Munksgaard
    @since 23/09/2026
    @param nBase Base de calculo (CALCIBS/CALCIS)
    @param nAliqIBS Aliquota IBS em % (CALCIBS)
    @param nAliqCBS Aliquota CBS em % (CALCIBS)
    @param cNCM NCM buscado em GF2 (ALIQF/GEBFALR)
    @param dData Data de vigencia YYYYMMDD ou Date (ALIQF/GEBFFASE/GEBFALR)
    @return .T. se migracao OK, .F. se falhar (GEBFMIG); array {nIBS, nCBS} (CALCIBS); array {nIBS, nCBS, cClassTrib} (ALIQF); array {cFase, nSubIBS, nSubCBS} (GEBFFASE); array de texto (GEBFALR)
    @param nAliqIS Aliquota do Imposto Seletivo em % (CALCIS)
    @param cNCM NCM buscado em GF2/GF7 (ALIQF/ALIQIS)
    @param dData Data de vigencia YYYYMMDD ou Date (ALIQF/ALIQIS)
    @return .T. se migracao OK, .F. se falhar (GEBFMIG); array {nIBS, nCBS} (CALCIBS/ALIQF); numero (CALCIS/ALIQIS)
/*/
User Function GEBFMIG()
    Local aArea := GetArea()
    Local lOk := .T.

    ConOut("GEBFMIG criando GF1-GF7")
    lOk := (lOk .AND. CriaGF1())
    lOk := (lOk .AND. CriaGF2())
    lOk := (lOk .AND. CriaGF3())
    lOk := (lOk .AND. CriaGF4())
    lOk := (lOk .AND. CriaGF5())
    lOk := (lOk .AND. CriaGF6())
    lOk := (lOk .AND. CriaGF7())

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf
Return lOk

User Function CALCIBS(nBase, nAliqIBS, nAliqCBS)
    Local nIBS := 0
    Local nCBS := 0

    If nBase == Nil
        nBase := 0
    EndIf
    If nAliqIBS == Nil
        nAliqIBS := 0
    EndIf
    If nAliqCBS == Nil
        nAliqCBS := 0
    EndIf

    nIBS := nBase * nAliqIBS / 100
    nCBS := nBase * nAliqCBS / 100
Return {nIBS, nCBS}

User Function ALIQF(cNCM, dData)
    Local aArea := GetArea()
    Local cData := ""
    Local cFil := FWxFilial("GF2")
    Local nIBS := 0
    Local nCBS := 0
    Local cCCT := ""
    Local aHit := {}
    Local oRow := Nil
    Local nIdx := 0

    If cNCM == Nil
        cNCM := ""
    EndIf
    If dData == Nil
        dData := ""
    EndIf

    If ValType(dData) == "D"
        cData := DToS(dData)
    Else
        cData := dData
    EndIf

    If !GEBDBTableExistsHere("GF2")
        If Len(aArea) > 0
            RestArea(aArea)
        EndIf
        Return {nIBS, nCBS, cCCT}
    EndIf

    aHit := TCSqlQuery("SELECT GF2_IBS, GF2_CBS, GF2_INI, GF2_FIM, GF2_CCLTR FROM GF2 WHERE " + ;
        "GF2_FILIAL = " + GEBDBQuote(cFil) + " AND GF2_NCM = " + GEBDBQuote(AllTrim(cNCM)) + " AND D_E_L_E_T_ = ' ' AND GF2_INI <= '" + ;
        cData + "' AND GF2_FIM >= " + GEBDBQuote(cData) + "")
    For nIdx := 1 To Len(aHit)
        oRow := aHit[nIdx]
        nIBS := Val(oRow:GF2_IBS)
        nCBS := Val(oRow:GF2_CBS)
        // GF2_CCLTR pode vir Nil/vazia em linha migrada de deploy
        // anterior a esta coluna (ALTER TABLE sem DEFAULT); cai no
        // codigo padrao "tributacao integral" (NT 2025.002 Anexo I).
        cCCT := AllTrim(cValToChar(oRow:GF2_CCLTR))
        If Empty(cCCT)
            cCCT := "000001"
        EndIf
    Next nIdx

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf
Return {nIBS, nCBS, cCCT}

/*/{Protheus.doc} GEBFFASE
    Classifica uma data na fase do cronograma constitucional de
    transicao do IBS/CBS (EC 132/2023, ADCT arts. 125-137; LC
    214/2025 arts. 343 e 346). Pura referencia: nao le banco, nao
    trava cadastro nem emissao. nSubIBS/nSubCBS sao o % ja
    substituido, por lei, do ICMS/ISS (pelo IBS) e do PIS/COFINS
    (pela CBS) -- TESTE (2026, IBS 0,1%/CBS 0,9%, substituicao real
    0%), CBSPLENA (2027-2028, CBS 100%), TRANS (2029-2032, IBS
    ganha 10 p.p. ao ano sobre o ICMS/ISS) ou PLENA (2033+, ICMS/ISS
    extintos).
    @type Funcao de referencia (reforma tributaria)
    @author Peder Munksgaard
    @since 19/12/2026
    @param dData Data YYYYMMDD ou Date
    @return Array {cFase, nSubIBS, nSubCBS}
/*/
User Function GEBFFASE(dData)
    Local cData := ""
    Local cAno := ""
    Local cFase := ""
    Local nSubIBS := 0
    Local nSubCBS := 0

    If dData == Nil
        dData := ""
    EndIf
    If ValType(dData) == "D"
        cData := DToS(dData)
    Else
        cData := dData
    EndIf
    cAno := PadR(cData, 4)
    cAno := SubStr(cAno, 1, 4)

    If cAno <= "2026"
        cFase := "TESTE"
        nSubIBS := 0
        nSubCBS := 0
    ElseIf cAno == "2027" .Or. cAno == "2028"
        cFase := "CBSPLENA"
        nSubIBS := 0
        nSubCBS := 100
    ElseIf cAno == "2029"
        cFase := "TRANS"
        nSubIBS := 10
        nSubCBS := 100
    ElseIf cAno == "2030"
        cFase := "TRANS"
        nSubIBS := 20
        nSubCBS := 100
    ElseIf cAno == "2031"
        cFase := "TRANS"
        nSubIBS := 30
        nSubCBS := 100
    ElseIf cAno == "2032"
        cFase := "TRANS"
        nSubIBS := 40
        nSubCBS := 100
    Else
        cFase := "PLENA"
        nSubIBS := 100
        nSubCBS := 100
    EndIf
Return {cFase, nSubIBS, nSubCBS}

/*/{Protheus.doc} GEBFALR
    Compara a aliquota vigente da NCM em GF2 (ALIQF) contra a fase
    do cronograma de transicao (GEBFFASE) e devolve avisos em texto
    -- array vazio quando nao ha nada a dizer. E' so' alerta: nunca
    bloqueia GEBRESTALISC nem ALIQF/CALCIBS (docs/02, sec. 3.1).
    @type Funcao de referencia (reforma tributaria)
    @author Peder Munksgaard
    @since 19/12/2026
    @param cNCM NCM/NBS cadastrado em GF2
    @param dData Data YYYYMMDD ou Date
    @return Array de texto com os avisos encontrados (vazio = sem ressalva)
/*/
User Function GEBFALR(cNCM, dData)
    Local cData := ""
    Local aFase := {}
    Local aAliq := {}
    Local aAviso := {}

    If cNCM == Nil
        cNCM := ""
    EndIf
    If dData == Nil
        dData := ""
    EndIf
    If ValType(dData) == "D"
        cData := DToS(dData)
    Else
        cData := dData
    EndIf

    aFase := GEBFFASE(cData)
    aAliq := ALIQF(cNCM, cData)

    // Teto nacional de teste (2026): IBS 0,1% / CBS 0,9% (LC 214/2025
    // arts. 343/346). Cadastro acima disso nesta janela pode ser a
    // aliquota cheia aplicada cedo demais.
    If aFase[1] == "TESTE" .And. (aAliq[1] > 0.1 .Or. aAliq[2] > 0.9)
        AAdd(aAviso, "fase de teste (" + SubStr(cData, 1, 4) + "): aliquota cadastrada acima do teto nacional de teste (IBS 0,1% / CBS 0,9%, LC 214/2025 arts. 343/346) -- confirme se nao e' a aliquota cheia adiantada")
    EndIf

    // A partir de 2027 a CBS substitui o PIS/COFINS integralmente
    // (EC 132/2023). NCM com CBS zerada nessa janela perdeu cobertura.
    If aFase[3] == 100 .And. aAliq[2] == 0
        AAdd(aAviso, "a partir de 2027 a CBS substitui o PIS/COFINS integralmente -- NCM " + cNCM + " sem CBS vigente em " + cData)
    EndIf

    // A partir de 2033 o ICMS/ISS esta extinto (ADCT art. 128): IBS
    // zerado pode ser lacuna de cadastro (vigencia nao renovada).
    If aFase[1] == "PLENA" .And. aAliq[1] == 0
        AAdd(aAviso, "a partir de 2033 o ICMS/ISS esta extinto e o IBS deveria estar pleno -- NCM " + cNCM + " sem IBS vigente em " + cData)
    EndIf
Return aAviso

User Function CALCIS(nBase, nAliqIS)
    Local nIS := 0

    If nBase == Nil
        nBase := 0
    EndIf
    If nAliqIS == Nil
        nAliqIS := 0
    EndIf

    nIS := nBase * nAliqIS / 100
Return nIS

User Function ALIQIS(cNCM, dData)
    Local aArea := GetArea()
    Local cData := ""
    Local cFil := FWxFilial("GF7")
    Local nAliq := 0
    Local aHit := {}
    Local oRow := Nil
    Local nIdx := 0

    If cNCM == Nil
        cNCM := ""
    EndIf
    If dData == Nil
        dData := ""
    EndIf

    If ValType(dData) == "D"
        cData := DToS(dData)
    Else
        cData := dData
    EndIf

    If !GEBDBTableExistsHere("GF7")
        If Len(aArea) > 0
            RestArea(aArea)
        EndIf
        Return nAliq
    EndIf

    aHit := TCSqlQuery("SELECT GF7_ALIQ, GF7_INI, GF7_FIM FROM GF7 WHERE " + ;
        "GF7_FILIAL = " + GEBDBQuote(cFil) + " AND GF7_NCM = " + GEBDBQuote(AllTrim(cNCM)) + " AND D_E_L_E_T_ = ' ' AND GF7_INI <= '" + ;
        cData + "' AND GF7_FIM >= " + GEBDBQuote(cData) + "")
    For nIdx := 1 To Len(aHit)
        oRow := aHit[nIdx]
        nAliq := Val(oRow:GF7_ALIQ)
    Next nIdx

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf
Return nAliq

Static Function CriaGF1()
Return GEBDBTableEnsure("GF1", ;
    "CREATE TABLE GF1 (R_E_C_N_O_ INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, " + ;
    "D_E_L_E_T_ TEXT DEFAULT ' ', GF1_FILIAL TEXT NOT NULL, GF1_COD TEXT NOT NULL, " + ;
    "GF1_NCM TEXT NOT NULL, GF1_DESC TEXT NOT NULL)", ;
    {}) .And. TCSqlExec("CREATE INDEX IF NOT EXISTS GF1_FILIAL_COD ON GF1 (GF1_FILIAL, GF1_COD)")

Static Function CriaGF2()
Return GEBDBTableEnsure("GF2", ;
    "CREATE TABLE GF2 (R_E_C_N_O_ INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, " + ;
    "D_E_L_E_T_ TEXT DEFAULT ' ', GF2_FILIAL TEXT NOT NULL, GF2_NCM TEXT NOT NULL, " + ;
    "GF2_IBS NUMERIC NOT NULL, GF2_CBS NUMERIC NOT NULL, GF2_INI TEXT NOT NULL, GF2_FIM TEXT NOT NULL, " + ;
    "GF2_CCLTR TEXT NOT NULL DEFAULT '000001')", ;
    {"GF2_CCLTR"}) .And. TCSqlExec("CREATE INDEX IF NOT EXISTS GF2_FILIAL_NCM ON GF2 (GF2_FILIAL, GF2_NCM)")

Static Function CriaGF3()
Return GEBDBTableEnsure("GF3", ;
    "CREATE TABLE GF3 (R_E_C_N_O_ INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, " + ;
    "D_E_L_E_T_ TEXT DEFAULT ' ', GF3_FILIAL TEXT NOT NULL, GF3_CHAVE TEXT NOT NULL, " + ;
    "GF3_TIPO TEXT NOT NULL, GF3_STATUS TEXT NOT NULL, GF3_BASE NUMERIC(18,2) NOT NULL, " + ;
    "GF3_IBS NUMERIC(18,2) NOT NULL, GF3_CBS NUMERIC(18,2) NOT NULL, GF3_EMIS TEXT NOT NULL)", ;
    {}) .And. TCSqlExec("CREATE INDEX IF NOT EXISTS GF3_FILIAL_CHA ON GF3 (GF3_FILIAL, GF3_CHAVE)")

Static Function CriaGF4()
Return GEBDBTableEnsure("GF4", ;
    "CREATE TABLE GF4 (R_E_C_N_O_ INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, " + ;
    "D_E_L_E_T_ TEXT DEFAULT ' ', GF4_FILIAL TEXT NOT NULL, GF4_CHAVE TEXT NOT NULL, " + ;
    "GF4_ITEM TEXT NOT NULL, GF4_PROD TEXT NOT NULL, GF4_QTD NUMERIC(18,4) NOT NULL, " + ;
    "GF4_PRECO NUMERIC(18,2) NOT NULL, GF4_BASE NUMERIC(18,2) NOT NULL, GF4_IBS NUMERIC(18,2) NOT NULL, GF4_CBS NUMERIC(18,2) NOT NULL)", ;
    {}) .And. TCSqlExec("CREATE INDEX IF NOT EXISTS GF4_FILIAL_CHA ON GF4 (GF4_FILIAL, GF4_CHAVE)")

Static Function CriaGF5()
Return GEBDBTableEnsure("GF5", ;
    "CREATE TABLE GF5 (R_E_C_N_O_ INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, " + ;
    "D_E_L_E_T_ TEXT DEFAULT ' ', GF5_FILIAL TEXT NOT NULL, GF5_COMP TEXT NOT NULL, " + ;
    "GF5_DEB NUMERIC(18,2) NOT NULL, GF5_CRED NUMERIC(18,2) NOT NULL, GF5_SALDO NUMERIC(18,2) NOT NULL, GF5_REGIME TEXT NOT NULL)", ;
    {}) .And. TCSqlExec("CREATE INDEX IF NOT EXISTS GF5_FILIAL_COM ON GF5 (GF5_FILIAL, GF5_COMP)")

Static Function CriaGF6()
Return GEBDBTableEnsure("GF6", ;
    "CREATE TABLE GF6 (R_E_C_N_O_ INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, " + ;
    "D_E_L_E_T_ TEXT DEFAULT ' ', GF6_FILIAL TEXT NOT NULL, GF6_COMP TEXT NOT NULL, " + ;
    "GF6_ORIG TEXT NOT NULL, GF6_VALOR NUMERIC(18,2) NOT NULL, GF6_TIPO TEXT NOT NULL)", ;
    {}) .And. TCSqlExec("CREATE INDEX IF NOT EXISTS GF6_FILIAL_COM ON GF6 (GF6_FILIAL, GF6_COMP)")

// GF7: aliquota do Imposto Seletivo (LC 214/2025) por NCM com vigencia.
// Lista restrita (cigarros, bebidas, veiculos etc.) -- NCM sem registro
// aqui nao e' tributado por IS (ALIQIS retorna 0).
Static Function CriaGF7()
Return GEBDBTableEnsure("GF7", ;
    "CREATE TABLE GF7 (R_E_C_N_O_ INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY, " + ;
    "D_E_L_E_T_ TEXT DEFAULT ' ', GF7_FILIAL TEXT NOT NULL, GF7_NCM TEXT NOT NULL, " + ;
    "GF7_ALIQ NUMERIC NOT NULL, GF7_INI TEXT NOT NULL, GF7_FIM TEXT NOT NULL)", ;
    {}) .And. TCSqlExec("CREATE INDEX IF NOT EXISTS GF7_FILIAL_NCM ON GF7 (GF7_FILIAL, GF7_NCM)")
