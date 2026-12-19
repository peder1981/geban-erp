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
#include "../src/GEBDB_CORE.prw"
#include "../src/GEBDB_TENANT.prw"
#include "../src/GEBPERIF_MIG.prw"
#include "../src/GEBFIS_MIG.prw"

User Function T_GEBFIS_MIG()
    Local lOk := .T.
    Local aRes := {}

    If !GEBDBConecta()
        Return .F.
    EndIf
    TCSqlExec("DROP SCHEMA IF EXISTS emp_test_fis CASCADE")
    TCSqlExec("CREATE SCHEMA IF NOT EXISTS emp_test_fis")
    TCSqlExec("SET search_path TO emp_test_fis")

    If !GEBFMIG()
        lOk := .F.
    EndIf
    If !GEBDBTableExists("GF1") .Or. !GEBDBTableExists("GF2") .Or. ;
       !GEBDBTableExists("GF3") .Or. !GEBDBTableExists("GF4") .Or. ;
       !GEBDBTableExists("GF5") .Or. !GEBDBTableExists("GF6") .Or. ;
       !GEBDBTableExists("GF7")
        lOk := .F.
    EndIf

    aRes := CALCIBS(1000, 8.5, 0.9)
    If aRes[1] != 85 .Or. aRes[2] != 9
        lOk := .F.
    EndIf

    // ALIQF sem vigencia cadastrada: {0, 0, ""} (sem classificacao,
    // pois nao ha tributo registrado para a NCM).
    aRes := ALIQF("12345678", "20260101")
    If aRes[1] != 0 .Or. aRes[2] != 0 .Or. !Empty(aRes[3])
        lOk := .F.
    EndIf

    // Cadastra vigencia sem GF2_CCLTR explicito: usa o DEFAULT da coluna
    // ("000001", tributacao integral sem beneficio).
    TCSqlExec("INSERT INTO GF2 (D_E_L_E_T_, GF2_FILIAL, GF2_NCM, GF2_IBS, GF2_CBS, GF2_INI, GF2_FIM) " + ;
        "VALUES (' ', '      ', '12345678', 8.5, 0.9, '20260101', '20261231')")
    aRes := ALIQF("12345678", "20260615")
    If aRes[1] != 8.5 .Or. aRes[2] != 0.9 .Or. aRes[3] != "000001"
        lOk := .F.
    EndIf
    // Fora da vigencia: {0, 0, ""}.
    aRes := ALIQF("12345678", "20270101")
    If aRes[1] != 0 .Or. aRes[2] != 0 .Or. !Empty(aRes[3])
        lOk := .F.
    EndIf

    // NCM com classificacao propria (ex.: cesta basica, aliquota zero):
    // ALIQF propaga o GF2_CCLTR cadastrado em vez do padrao fixo.
    TCSqlExec("INSERT INTO GF2 (D_E_L_E_T_, GF2_FILIAL, GF2_NCM, GF2_IBS, GF2_CBS, GF2_INI, GF2_FIM, GF2_CCLTR) " + ;
        "VALUES (' ', '      ', '87654321', 0, 0, '20260101', '20261231', '200001')")
    aRes := ALIQF("87654321", "20260615")
    If aRes[1] != 0 .Or. aRes[2] != 0 .Or. aRes[3] != "200001"
        lOk := .F.
    EndIf

    // Testa isolamento por filial: insere mesma NCM com filial diferente
    // e confirma ALIQF retorna a aliquota da filial correta (nao cross-filial).
    TCSqlExec("INSERT INTO GF2 (D_E_L_E_T_, GF2_FILIAL, GF2_NCM, GF2_IBS, GF2_CBS, GF2_INI, GF2_FIM) " + ;
        "VALUES (' ', '999999', '12345678', 99.9, 99.9, '20260101', '20261231')")
    aRes := ALIQF("12345678", "20260615")
    If aRes[1] != 8.5 .Or. aRes[2] != 0.9
        lOk := .F.
    EndIf

    // GEBFFASE: classifica a data no cronograma constitucional da
    // transicao (EC 132/2023, ADCT arts. 125-137; LC 214/2025 arts.
    // 343/346). Pura, sem SQL.
    aRes := GEBFFASE("20260615")
    If aRes[1] != "TESTE" .Or. aRes[2] != 0 .Or. aRes[3] != 0
        lOk := .F.
    EndIf
    aRes := GEBFFASE("20270101")
    If aRes[1] != "CBSPLENA" .Or. aRes[2] != 0 .Or. aRes[3] != 100
        lOk := .F.
    EndIf
    aRes := GEBFFASE("20290101")
    If aRes[1] != "TRANS" .Or. aRes[2] != 10 .Or. aRes[3] != 100
        lOk := .F.
    EndIf
    aRes := GEBFFASE("20320101")
    If aRes[1] != "TRANS" .Or. aRes[2] != 40 .Or. aRes[3] != 100
        lOk := .F.
    EndIf
    aRes := GEBFFASE("20330101")
    If aRes[1] != "PLENA" .Or. aRes[2] != 100 .Or. aRes[3] != 100
        lOk := .F.
    EndIf

    // GEBFALR: alerta de referencia, nunca trava. NCM "12345678" tem
    // 8,5%/0,9% vigente em 2026 (cadastrado acima) -- acima do teto
    // de teste (IBS 0,1%/CBS 0,9%) -> aviso.
    aRes := GEBFALR("12345678", "20260615")
    If Len(aRes) == 0
        lOk := .F.
    EndIf
    // Mesma NCM em 2027 (CBS plena): sem vigencia cadastrada nesse
    // ano -> ALIQF = {0,0} -> aviso de CBS zerada pos-2027.
    aRes := GEBFALR("12345678", "20270101")
    If Len(aRes) == 0
        lOk := .F.
    EndIf
    // NCM sem nenhum cadastro em GF2, data dentro da vigencia de
    // teste (2026): aliquota {0,0} nao ultrapassa o teto -> sem aviso.
    aRes := GEBFALR("00000000", "20260615")
    If Len(aRes) != 0
        lOk := .F.
    EndIf

    // CALCIS: calculo puro do Imposto Seletivo (LC 214/2025), sem SQL.
    If CALCIS(1000, 12) != 120
        lOk := .F.
    EndIf
    If CALCIS(Nil, Nil) != 0
        lOk := .F.
    EndIf

    // ALIQIS sem vigencia cadastrada em GF7: 0 (NCM fora da lista restrita de IS).
    If ALIQIS("22021000", "20260101") != 0
        lOk := .F.
    EndIf

    // Cadastra vigencia de IS (ex.: bebida acucarada) e confirma que ALIQIS encontra.
    TCSqlExec("INSERT INTO GF7 (D_E_L_E_T_, GF7_FILIAL, GF7_NCM, GF7_ALIQ, GF7_INI, GF7_FIM) " + ;
        "VALUES (' ', '      ', '22021000', 12, '20260101', '20261231')")
    If ALIQIS("22021000", "20260615") != 12
        lOk := .F.
    EndIf
    // Fora da vigencia: 0.
    If ALIQIS("22021000", "20270101") != 0
        lOk := .F.
    EndIf

    // Isolamento por filial, mesma regra de GF2/ALIQF.
    TCSqlExec("INSERT INTO GF7 (D_E_L_E_T_, GF7_FILIAL, GF7_NCM, GF7_ALIQ, GF7_INI, GF7_FIM) " + ;
        "VALUES (' ', '999999', '22021000', 99.9, '20260101', '20261231')")
    If ALIQIS("22021000", "20260615") != 12
        lOk := .F.
    EndIf

    TCSqlExec("DROP SCHEMA IF EXISTS emp_test_fis CASCADE")

    If lOk
        ConOut("T_GEBFIS_MIG: PASS")
    Else
        ConOut("T_GEBFIS_MIG: FAIL")
    EndIf
Return lOk
