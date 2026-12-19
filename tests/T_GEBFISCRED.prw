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
#include "../src/GENUC_MIG.prw"
#include "../src/GENUC_MNT.prw"
#include "../src/GEBEXP_MIG.prw"
#include "../src/GEBSEC_MIG.prw"
#include "../src/GEBAUD.prw"
#include "../src/GEBFIS_MIG.prw"
#include "../src/GEBFIN_MIG.prw"
#include "../src/GEBCTB_MIG.prw"
#include "../src/GEBV_MIG.prw"
#include "../src/GEBV_EST.prw"
#include "../src/GEBCOM_MIG.prw"
#include "../src/GEBCOM_FOR.prw"
#include "../src/GEBBOLIB.prw"
#include "../src/GEBCTX.prw"
#include "../src/GEBEST.prw"
#include "../src/GEBFNX.prw"
#include "../src/GEBCPX.prw"
#include "../src/GEBFIS_CAD.prw"
#include "../src/GEBFIS_EMI.prw"
#include "../src/GEBFIS_APU.prw"
#include "../src/GEBFIN_CON.prw"
#include "../src/GEBFIN_BAI.prw"
#include "../src/GEBDER_MIG.prw"
#include "../src/GEBDER_GUI.prw"
#include "../src/GEBDER_BAI.prw"
#include "../src/GEBDER_COB.prw"
#include "../src/GEBFAT.prw"
#include "../src/GEBTEF.prw"
#include "../src/GEBLOJ.prw"
#include "../src/GEBDFE_XML.prw"
#include "../src/GEBDFE_WS.prw"
#include "../src/GEBDFE_MUN.prw"
#include "../src/GEBDFE_IE.prw"
#include "../src/GEBDFE_CAD.prw"
#include "../src/GEBDFE.prw"
#include "../src/GEBDFE_QR.prw"
#include "../src/GEBDFE_DANFE.prw"
#include "../src/GEBLOJ_CAD.prw"
#include "../src/GEBLOJ_OPE.prw"
#include "../src/GEBDFE_DIST.prw"
#include "../src/GEBDFE_EFD.prw"
#include "../src/GEBDFE_NFSE.prw"
#include "../src/GEBDFE_NFE.prw"
#include "../src/GEBDFE_DANFE55.prw"
#include "../src/GEBSEC_POL.prw"
#include "../src/GEBSEC_LOGIN.prw"
#include "../src/GEBSEC_RBA.prw"
#include "../src/GEBDER_FIN.prw"
#include "../src/GEBRET.prw"
#include "../src/GEBSN.prw"

/*/{Protheus.doc} T_GEBFISCRED
    Teste do credito amplo IBS/CBS (JMP-676/JMP-680): GEBFISCRED e os dois
    call-sites (GEBCPXENT insumo, GEBFXDESP despesa/servico), matriz T1/T2/
    T3/T5 da especificacao (docs/plans/2026-12-19-credito-amplo-ibscbs-*).
    @type Teste automatizado
    @author Desenvolvedor Protheus Senior
    @since 19/12/2026
    @return .T. se todos os asserts passarem
/*/
User Function T_GEBFISCRED()
    Local lOk := .T.
    Local aR := {}
    Local aLin := {}

    If !GEBDBConecta()
        ConOut("T_GEBFISCRED FAIL (GEBDBConecta)")
        Return .F.
    EndIf
    TCSqlExec("DROP SCHEMA IF EXISTS test_gebfiscred CASCADE")
    TCSqlExec("CREATE SCHEMA test_gebfiscred")
    TCSqlExec("SET search_path TO test_gebfiscred")
    lOk := Chk(lOk, "mig", GENMIG() .And. GEBFMIG() .And. GEBCPXMIG())

    // Seed NCM + aliquota (10% IBS, 5% CBS) para o insumo.
    TCSqlExec("INSERT INTO GF1 (D_E_L_E_T_, GF1_FILIAL, GF1_COD, GF1_NCM, GF1_DESC) VALUES (' ', '      ', 'PCRED1', 'NCMCRED1', 'Produto credito amplo')")
    TCSqlExec("INSERT INTO GF2 (D_E_L_E_T_, GF2_FILIAL, GF2_NCM, GF2_IBS, GF2_CBS, GF2_INI, GF2_FIM) VALUES (' ', '      ', 'NCMCRED1', 10, 5, '20200101', '20301231')")
    GEBCMFOR("FCRED1", "Fornecedor credito amplo")

    // --- T1: insumo via GEBCPXENT grava GCQ7 com os novos campos ---
    GEBCPXPED("PCCRED1", "FCRED1", {{"PCRED1", 10, 100}}, "0", "", "20261201")
    aR := GEBCPXENT("NFCRED1", "PCCRED1", {}, 0, "20261205")
    lOk := Chk(lOk, "t1 entrada ok", aR[1])
    aLin := TCSqlQuery("SELECT GCQ7_TIPO AS TIPO, GCQ7_ORIG AS ORIG, GCQ7_NCM AS NCM, GCQ7_ALIQ_IBS AS AIBS, GCQ7_ALIQ_CBS AS ACBS, " + ;
        "GCQ7_IBS AS IBS, GCQ7_CBS AS CBS, GCQ7_BASE AS BASE FROM GCQ7 WHERE GCQ7_NF = 'NFCRED1' AND D_E_L_E_T_ = ' '")
    lOk := Chk(lOk, "t1 1 linha", Len(aLin) == 1)
    If Len(aLin) == 1
        lOk := Chk(lOk, "t1 tipo I", BOCOL(aLin[1]:TIPO) == "I")
        lOk := Chk(lOk, "t1 orig NF|PROD", BOCOL(aLin[1]:ORIG) == "NFCRED1|PCRED1")
        lOk := Chk(lOk, "t1 ncm", BOCOL(aLin[1]:NCM) == "NCMCRED1")
        lOk := Chk(lOk, "t1 aliq ibs", BOVAL(aLin[1]:AIBS) == 10)
        lOk := Chk(lOk, "t1 aliq cbs", BOVAL(aLin[1]:ACBS) == 5)
        lOk := Chk(lOk, "t1 base", BOVAL(aLin[1]:BASE) == 1000)
        lOk := Chk(lOk, "t1 ibs = base*aliq", BOVAL(aLin[1]:IBS) == 100)
        lOk := Chk(lOk, "t1 cbs = base*aliq", BOVAL(aLin[1]:CBS) == 50)
    EndIf

    // --- T2: despesa/servico via GEBFXDESP com bloco de classificacao ---
    aR := GEBFXDESP("DOCCRED1", "FCRED1", 2000, "0", "20261210", "", "", "servico tributado", "S", "", "NBSCRED1", 7, 2, .F.)
    lOk := Chk(lOk, "t2 despesa ok", aR[1])
    aLin := TCSqlQuery("SELECT GCQ7_TIPO AS TIPO, GCQ7_ORIG AS ORIG, GCQ7_NBS AS NBS, GCQ7_ALIQ_IBS AS AIBS, GCQ7_ALIQ_CBS AS ACBS, " + ;
        "GCQ7_IBS AS IBS, GCQ7_CBS AS CBS FROM GCQ7 WHERE GCQ7_ORIG = 'DOCCRED1' AND D_E_L_E_T_ = ' '")
    lOk := Chk(lOk, "t2 exatamente 1 linha", Len(aLin) == 1)
    If Len(aLin) == 1
        lOk := Chk(lOk, "t2 tipo S", BOCOL(aLin[1]:TIPO) == "S")
        lOk := Chk(lOk, "t2 nbs", BOCOL(aLin[1]:NBS) == "NBSCRED1")
        lOk := Chk(lOk, "t2 ibs = 2000*7%", BOVAL(aLin[1]:IBS) == 140)
        lOk := Chk(lOk, "t2 cbs = 2000*2%", BOVAL(aLin[1]:CBS) == 40)
    EndIf

    // --- T3: dedup - 2a chamada de GEBFISCRED com o mesmo cOrig nao duplica ---
    aR := GEBFISCRED("DOCCRED1", "S", "DOCCRED1", "FCRED1", "DOCCRED1", "", "NBSCRED1", 7, 2, 2000, "20261210")
    lOk := Chk(lOk, "t3 dedup nao grava de novo", aR[1] .And. !aR[3])
    lOk := Chk(lOk, "t3 continua 1 linha", Len(TCSqlQuery("SELECT GCQ7_NF AS N FROM GCQ7 WHERE GCQ7_ORIG = 'DOCCRED1' AND D_E_L_E_T_ = ' '")) == 1)

    // --- T5: excecao art. 57 - nenhuma linha de credito gravada ---
    aR := GEBFXDESP("DOCCRED2", "FCRED1", 500, "0", "20261211", "", "", "uso pessoal", "D", "NCMCRED2", "", 10, 5, .T.)
    lOk := Chk(lOk, "t5 despesa ok", aR[1])
    lOk := Chk(lOk, "t5 nenhuma linha gcq7", Len(TCSqlQuery("SELECT GCQ7_NF AS N FROM GCQ7 WHERE GCQ7_ORIG = 'DOCCRED2' AND D_E_L_E_T_ = ' '")) == 0)

    // --- Backward-compat: GEBFXDESP sem bloco de classificacao nao quebra nem grava credito ---
    aR := GEBFXDESP("DOCCRED3", "FCRED1", 300, "0", "20261212", "", "", "sem classificacao fiscal")
    lOk := Chk(lOk, "compat despesa ok sem bloco", aR[1])
    lOk := Chk(lOk, "compat sem credito gravado", Len(TCSqlQuery("SELECT GCQ7_NF AS N FROM GCQ7 WHERE GCQ7_ORIG = 'DOCCRED3' AND D_E_L_E_T_ = ' '")) == 0)

    // --- GF5 (ApuCredito) soma os dois creditos (insumo T1 + servico T2) sem dupla contagem ---
    lOk := Chk(lOk, "apu credito soma", GEBFAPU("202612"))
    aLin := TCSqlQuery("SELECT GF5_CRED AS C FROM GF5 WHERE GF5_COMP = '202612' AND D_E_L_E_T_ = ' '")
    lOk := Chk(lOk, "gf5 1 linha", Len(aLin) == 1)
    If Len(aLin) == 1
        lOk := Chk(lOk, "gf5 credito = 100+50+140+40", BOVAL(aLin[1]:C) == 330)
    EndIf

    TCSqlExec("DROP SCHEMA IF EXISTS test_gebfiscred CASCADE")
    If lOk
        ConOut("T_GEBFISCRED PASS")
    Else
        ConOut("T_GEBFISCRED FAIL")
    EndIf
Return lOk

Static Function Chk(lOk, cNome, lCond)
    If !lCond
        ConOut("  FAIL: " + cNome)
        Return .F.
    EndIf
Return lOk
