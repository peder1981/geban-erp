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
#include "GEBREST.prw"
#include "GEBSEC_LOGIN.prw"
#include "GEBSEC_RBA.prw"
#include "GEBLOJ.prw"
#include "GEBLOJ_OPE.prw"
#include "GEBPERIF_MIG.prw"
#include "GEBPIX.prw"

/*/{Protheus.doc} GEBPDVCAIXALST
    Lista caixas cadastrados via API REST.
    @type Consulta caixa
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVCAIXALST(cUsuario)
    Local aArea := GetArea()
    Local cFil  := FWxFilial("GLJ1")
    Local aHit  := {}
    Local aR    := {}
    Local nI    := 0

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    If !GEBDBTableExistsHere("GLJ1")
        Return PDVRES(.F., "tabela_nao_existente", {})
    EndIf

    aHit := TCSqlQuery("SELECT GLJ1_COD, GLJ1_NOME, GLJ1_CONTA, GLJ1_LOCAL FROM GLJ1 " + ;
        "WHERE GLJ1_FILIAL = " + GEBDBQuote(cFil) + " AND D_E_L_E_T_ = ' ' " + ;
        "ORDER BY GLJ1_COD")

    For nI := 1 To Len(aHit)
        aAdd(aR, {BOCOL(aHit[nI]:GLJ1_COD), BOCOL(aHit[nI]:GLJ1_NOME), BOCOL(aHit[nI]:GLJ1_CONTA), BOCOL(aHit[nI]:GLJ1_LOCAL)})
    Next

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf

Return PDVRES(.T., "caixas_listados", aR)

/*/{Protheus.doc} GEBPDVCAIXASS
    Lista sessoes de caixa abertas (GLJ2) via API REST -- permite ao PDV web
    retomar uma sessao ja aberta em vez de depender so do GLJ1.
    @type Consulta caixa
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBPDVCAIXASS(cUsuario)
    Local aArea := GetArea()
    Local cFil  := FWxFilial("GLJ2")
    Local aHit  := {}
    Local aR    := {}
    Local nI    := 0

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    If !GEBDBTableExistsHere("GLJ2")
        Return PDVRES(.F., "tabela_nao_existente", {})
    EndIf

    aHit := TCSqlQuery("SELECT GLJ2_SESSAO, GLJ2_CAIXA, GLJ2_OPER, GLJ2_FUNDO, GLJ2_ABERT, GLJ2_HORA FROM GLJ2 " + ;
        "WHERE GLJ2_FILIAL = " + GEBDBQuote(cFil) + " AND GLJ2_STATUS = 'ABERTA' AND D_E_L_E_T_ = ' ' " + ;
        "ORDER BY GLJ2_ABERT, GLJ2_SESSAO")

    For nI := 1 To Len(aHit)
        aAdd(aR, {BOCOL(aHit[nI]:GLJ2_SESSAO), BOCOL(aHit[nI]:GLJ2_CAIXA), BOCOL(aHit[nI]:GLJ2_OPER), BOVAL(aHit[nI]:GLJ2_FUNDO), BOCOL(aHit[nI]:GLJ2_ABERT), BOCOL(aHit[nI]:GLJ2_HORA)})
    Next

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf

Return PDVRES(.T., "sessoes_listadas", aR)

/*/{Protheus.doc} GEBPDVCAIXAABR
    Abre sessao de caixa via API REST.
    @type Operacao caixa
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVCAIXAABR(cUsuario, aBody)
    Local cCaixa  := ""
    Local cOper   := ""
    Local nFundo  := 0
    Local aR      := {}
    Local cData   := ""

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cCaixa  := BOCOL(aBody:CAIXA)
    cOper   := BOCOL(aBody:OPERADOR)
    nFundo  := BOVAL(aBody:FUNDO)
    cData   := BOHOJE()

    If cCaixa == ""
        Return PDVRES(.F., "caixa_obrigatorio", {})
    EndIf

    aR := GEBLOJABRE(cCaixa, cOper, nFundo, cData)

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVCAIXAFECH
    Fecha sessao de caixa via API REST.
    @type Operacao caixa
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVCAIXAFECH(cUsuario, aBody)
    Local cSessao := ""
    Local nContado := 0
    Local aR      := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cSessao := BOCOL(aBody:SESSAO)
    nContado := BOVAL(aBody:CONTADO)

    If cSessao == ""
        Return PDVRES(.F., "sessao_obrigatoria", {})
    EndIf

    aR := GEBLOJFECHA(cSessao, nContado)

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVCUPOMNOV
    Cria novo cupom via API REST.
    @type Operacao cupom
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVCUPOMNOV(cUsuario, aBody)
    Local cSessao := ""
    Local aItens  := {}
    Local aPagtos := {}
    Local cCli    := ""
    Local nDesc   := 0
    Local cVend   := ""
    Local cCPF    := ""
    Local aR      := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cSessao := BOCOL(aBody:SESSAO)
    aItens  := aBody:ITENS
    aPagtos := aBody:PAGAMENTOS
    cCli    := BOCOL(aBody:CLIENTE)
    nDesc   := BOVAL(aBody:DESCONTO)
    cVend   := BOCOL(aBody:VENDEDOR)
    cCPF    := BOCOL(aBody:CPF)

    If cSessao == ""
        Return PDVRES(.F., "sessao_obrigatoria", {})
    EndIf
    If Len(aItens) == 0
        Return PDVRES(.F., "itens_obrigatorios", {})
    EndIf
    If Len(aPagtos) == 0
        Return PDVRES(.F., "pagamentos_obrigatorios", {})
    EndIf

    aR := GEBLOJVEN(cSessao, aItens, aPagtos, cCli, nDesc, cVend, cCPF, ;
        BOCOL(aBody:SUPERVISOR), BOCOL(aBody:SENHA_SUPERVISOR), BOCOL(aBody:ORCAMENTO), BOCOL(aBody:REGIME))

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVCUPOMGET
    Busca cupom por ID (segunda via) via API REST.
    @type Consulta cupom
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVCUPOMGET(cUsuario, cCupom)
    Local aR      := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cCupom := AllTrim(cValToChar(cCupom))
    If cCupom == ""
        Return PDVRES(.F., "cupom_obrigatorio", {})
    EndIf

    aR := GEBLOJCUPOM(cCupom)

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVCUPCANC
    Cancela cupom via API REST.
    @type Operacao cupom
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVCUPCANC(cUsuario, aBody)
    Local cCupom  := ""
    Local cMotivo := ""
    Local aR      := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cCupom := BOCOL(aBody:ID)
    cMotivo := BOCOL(aBody:MOTIVO)

    If cCupom == ""
        Return PDVRES(.F., "cupom_obrigatorio", {})
    EndIf

    aR := GEBLOJCAN(cCupom, cMotivo)

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVPRODUTBUSC
    Busca produto por codigo ou codigo de barras via API REST.
    @type Consulta produto
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVPRODUTBUSC(cUsuario, cCodigo)
    Local aR      := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cCodigo := AllTrim(cValToChar(cCodigo))
    If cCodigo == ""
        Return PDVRES(.F., "codigo_obrigatorio", {})
    EndIf

    aR := GEBLOJCONS(cCodigo, "")

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVPRODLST
    Lista o catalogo de produtos para o grid de quick-pick do PDV.
    Escopo PDV (nao exige permissao de cadastro/fiscal).
    @type Consulta produto
    @author Peder Munksgaard
    @since 28/11/2026
/*/
User Function GEBPDVPRODLST(cUsuario)
    Local aR   := {}
    Local aHit := {}
    Local nI   := 0

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    If !GEBDBTableExistsHere("GF1")
        Return PDVRES(.F., "tabela_ausente", {})
    EndIf

    aHit := TCSqlQuery("SELECT GF1_COD AS C, GF1_NCM AS N, GF1_DESC AS D FROM GF1 " + ;
        "WHERE GF1_FILIAL = " + GEBDBQuote(FWxFilial("GF1")) + " AND D_E_L_E_T_ = ' ' " + ;
        "ORDER BY GF1_DESC, GF1_COD LIMIT 300")
    For nI := 1 To Len(aHit)
        AAdd(aR, {BOCOL(aHit[nI]:C), BOCOL(aHit[nI]:N), BOCOL(aHit[nI]:D)})
    Next

Return PDVRES(.T., "produtos_listados", aR)

/*/{Protheus.doc} GEBPDVRELGER
    Relatorio gerencial da loja via API REST.
    @type Relatorio
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVRELGER(cUsuario, aBody)
    Local cIni   := ""
    Local cFim   := ""
    Local cAgrupa := ""
    Local aR     := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cIni   := BOCOL(aBody:INICIO)
    cFim   := BOCOL(aBody:FIM)
    cAgrupa := BOCOL(aBody:AGRUPA)

    If cIni == "" .Or. cFim == ""
        Return PDVRES(.F., "periodo_obrigatorio", {})
    EndIf

    aR := GEBLOJGER(PDVDATA(cIni), PDVDATA(cFim), cAgrupa)

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVRELCOM
    Relatorio de comissao por vendedor via API REST.
    @type Relatorio
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVRELCOM(cUsuario, aBody)
    Local cIni   := ""
    Local cFim   := ""
    Local aR     := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cIni := BOCOL(aBody:INICIO)
    cFim := BOCOL(aBody:FIM)

    If cIni == "" .Or. cFim == ""
        Return PDVRES(.F., "periodo_obrigatorio", {})
    EndIf

    aR := GEBLOJCOMIS(PDVDATA(cIni), PDVDATA(cFim))

Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVPERIFLIST
    Lista perifï¿½ricos configurados via API REST.
    @type Consulta periferico
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVPERIFLIST(cUsuario, cTipo)
    Local aArea := GetArea()
    Local cFil  := FWxFilial("GEP_PERIFERICOS")
    Local aHit  := {}
    Local aR    := {}
    Local nI    := 0
    Local cSql  := ""

    If !GEBSECRBAC(cUsuario, "CONFIG", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    If !GEBDBTableExistsHere("GEP_PERIFERICOS")
        Return PDVRES(.F., "tabela_nao_existente", {})
    EndIf

    cSql := "SELECT R_E_C_N_O_, GEP_TIPO, GEP_DRIVER, GEP_NOME, GEP_CONFIG, GEP_ATIVO, GEP_STATUS FROM GEP_PERIFERICOS " + ;
        "WHERE GEP_FILIAL = " + GEBDBQuote(cFil) + " AND D_E_L_E_T_ = ' '"

    If !(AllTrim(cValToChar(cTipo)) == "")
        cSql := cSql + " AND GEP_TIPO = " + GEBDBQuote(AllTrim(cValToChar(cTipo)))
    EndIf

    cSql := cSql + " ORDER BY GEP_TIPO, GEP_NOME"

    aHit := TCSqlQuery(cSql)

    For nI := 1 To Len(aHit)
        aAdd(aR, {BOCOL(aHit[nI]:R_E_C_N_O_), BOCOL(aHit[nI]:GEP_TIPO), BOCOL(aHit[nI]:GEP_DRIVER), BOCOL(aHit[nI]:GEP_NOME), BOCOL(aHit[nI]:GEP_CONFIG), BOCOL(aHit[nI]:GEP_ATIVO), BOCOL(aHit[nI]:GEP_STATUS)})
    Next

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf

Return PDVRES(.T., "perifericos_listados", aR)

/*/{Protheus.doc} GEBPDVPERIFREG
    Registra perifï¿½rico via API REST.
    @type Cadastro periferico
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVPERIFREG(cUsuario, aBody)
    Local aArea := GetArea()
    Local cFil  := FWxFilial("GEP_PERIFERICOS")
    Local cData := BOHOJE()
    Local cTipo := ""
    Local cDriver := ""
    Local cNome := ""
    Local jConfig := ""
    Local nId   := 0
    Local aSeq  := {}

    If !GEBSECRBAC(cUsuario, "CONFIG", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cTipo   := BOCOL(aBody:TIPO)
    cDriver := BOCOL(aBody:DRIVER)
    cNome   := BOCOL(aBody:NOME)
    jConfig := BOCOL(aBody:CONFIG)

    If cTipo == "" .Or. cDriver == "" .Or. cNome == ""
        Return PDVRES(.F., "parametros_obrigatorios", 0)
    EndIf

    If !GEBDBTableExistsHere("GEP_PERIFERICOS")
        Return PDVRES(.F., "tabela_nao_existente", 0)
    EndIf

    TCSqlExec("INSERT INTO GEP_PERIFERICOS (D_E_L_E_T_, GEP_FILIAL, GEP_TIPO, GEP_DRIVER, GEP_CONFIG, GEP_NOME, GEP_ATIVO, GEP_STATUS, GEP_DTALT, GEP_USALT) " + ;
        "VALUES (' ', " + GEBDBQuote(cFil) + ", " + GEBDBQuote(cTipo) + ", " + GEBDBQuote(cDriver) + ", " + GEBDBQuote(jConfig) + ", " + GEBDBQuote(cNome) + ", 'S', 'DESCONNECTED', " + GEBDBQuote(cData) + ", '')")

    // ponytail: LAST_VALUE da sequence pode devolver o id de outro registro
    // se dois registros correrem em paralelo (tela admin, raro). Upgrade:
    // INSERT ... RETURNING quando o runtime expuser retorno de linhas no exec.
    aSeq := TCSqlQuery("SELECT LAST_VALUE FROM GEP_PERIFERICOS_R_E_C_N_O_seq")
    If Len(aSeq) > 0
        nId := Val(cValToChar(aSeq[1]:LAST_VALUE))
    EndIf

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf

Return PDVRES(.T., "periferico_registrado: " + cNome, nId)

/*/{Protheus.doc} GEBPDVPERIFDEL
    Remove perifï¿½rico via API REST.
    @type Remocao periferico
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVPERIFDEL(cUsuario, nId)
    Local aArea := GetArea()
    Local cFil  := FWxFilial("GEP_PERIFERICOS")
    Local nIdVal := 0

    If !GEBSECRBAC(cUsuario, "CONFIG", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    nIdVal := Val(cValToChar(nId))
    If nIdVal <= 0
        Return PDVRES(.F., "id_invalido", {})
    EndIf

    If !GEBDBTableExistsHere("GEP_PERIFERICOS")
        Return PDVRES(.F., "tabela_nao_existente", {})
    EndIf

    TCSqlExec("UPDATE GEP_PERIFERICOS SET D_E_L_E_T_ = '*', GEP_DTALT = " + GEBDBQuote(BOHOJE()) + " " + ;
        "WHERE R_E_C_N_O_ = " + cValToChar(nIdVal) + " AND GEP_FILIAL = " + GEBDBQuote(cFil) + " AND D_E_L_E_T_ = ' '")

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf

Return PDVRES(.T., "periferico_removido: " + cValToChar(nIdVal), {})

// ===== SANGRIA / SUPRIMENTO =====

/*/{Protheus.doc} GEBPDVSANGRIA
    Sangria ou suprimento de caixa via API REST.
    @type Operacao caixa
    @author Peder Munksgaard
    @since 21/10/2026
    @param cSessao Sessao do caixa
    @param cTipo SANGRIA (caixa->cofre) ou SUPRIMENTO (cofre->caixa)
    @param nValor Valor
    @param cMotivo Motivo
    @return {lOk, cMsg}
/*/
User Function GEBPDVSANGRIA(cUsuario, aBody)
    Local cSessao := ""
    Local cTipo   := ""
    Local nValor  := 0
    Local cMotivo := ""
    Local aR      := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cSessao := BOCOL(aBody:SESSAO)
    cTipo   := Upper(BOCOL(aBody:TIPO))
    nValor  := BOVAL(aBody:VALOR)
    cMotivo := BOCOL(aBody:MOTIVO)

    If cSessao == "" .Or. (cTipo != "SANGRIA" .And. cTipo != "SUPRIMENTO") .Or. nValor <= 0
        Return PDVRES(.F., "parametros_obrigatorios: sessao, tipo (SANGRIA/SUPRIMENTO), valor", {})
    EndIf

    aR := GEBLOJSAN(cSessao, cTipo, nValor, cMotivo, "")

Return PDVRES(aR[1], aR[2], {})

// ===== RELATï¿½RIOS COM EXPORTAï¿½ï¿½O =====

/*/{Protheus.doc} GEBPDVRELGERCSV
    Relatorio gerencial exportado como CSV.
    @type Relatorio
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVRELGERCSV(cUsuario, aBody)
    Local cIni   := ""
    Local cFim   := ""
    Local cAgrupa := ""
    Local aR     := {}
    Local cCsv   := ""
    Local nI     := 0
    Local nJ     := 0
    Local cLine  := ""

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", "")
    EndIf

    cIni   := BOCOL(aBody:INICIO)
    cFim   := BOCOL(aBody:FIM)
    cAgrupa := BOCOL(aBody:AGRUPA)

    If cIni == "" .Or. cFim == ""
        Return PDVRES(.F., "periodo_obrigatorio", "")
    EndIf

    aR := GEBLOJGER(PDVDATA(cIni), PDVDATA(cFim), cAgrupa)
    If !aR[1]
        Return PDVRES(.F., aR[2], "")
    EndIf

    // Converter array de linhas para CSV
    For nI := 1 To Len(aR[3])
        cLine := ""
        For nJ := 1 To Len(aR[3][nI])
            If nJ > 1
                cLine := cLine + ","
            EndIf
            cLine := cLine + GEBRESTCSVVAL(aR[3][nI][nJ])
        Next
        cCsv := cCsv + cLine + Chr(13) + Chr(10)
    Next

Return PDVRES(.T., "relatorio_gerencial_csv", cCsv)

/*/{Protheus.doc} GEBRESTCSVVAL
    Converte valor para campo CSV (entre aspas se contiver virgula).
    @type Helper
    @author Peder Munksgaard
    @since 21/10/2026
/*/
Static Function GEBRESTCSVVAL(xVal)
    Local cTxt := ""
    cTxt := AllTrim(cValToChar(xVal))
    If At(",", cTxt) > 0 .Or. At(Chr(34), cTxt) > 0 .Or. At(Chr(10), cTxt) > 0
        cTxt := Chr(34) + StrTran(cTxt, Chr(34), Chr(34) + Chr(34)) + Chr(34)
    EndIf
Return cTxt

/*/{Protheus.doc} GEBPDVRELCOMCSV
    Relatorio de comissao exportado como CSV.
    @type Relatorio
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVRELCOMCSV(cUsuario, aBody)
    Local cIni   := ""
    Local cFim   := ""
    Local aR     := {}
    Local cCsv   := ""
    Local nI     := 0
    Local nJ     := 0
    Local cLine  := ""

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", "")
    EndIf

    cIni := BOCOL(aBody:INICIO)
    cFim := BOCOL(aBody:FIM)

    If cIni == "" .Or. cFim == ""
        Return PDVRES(.F., "periodo_obrigatorio", "")
    EndIf

    aR := GEBLOJCOMIS(PDVDATA(cIni), PDVDATA(cFim))
    If !aR[1]
        Return PDVRES(.F., aR[2], "")
    EndIf

    For nI := 1 To Len(aR[3])
        cLine := ""
        For nJ := 1 To Len(aR[3][nI])
            If nJ > 1
                cLine := cLine + ","
            EndIf
            cLine := cLine + GEBRESTCSVVAL(aR[3][nI][nJ])
        Next
        cCsv := cCsv + cLine + Chr(13) + Chr(10)
    Next

Return PDVRES(.T., "comissao_csv", cCsv)

/*/{Protheus.doc} GEBPDVCAIXARESUMO
    Resumo completo da sessao de caixa (para fechamento).
    @type Consulta caixa
    @author Peder Munksgaard
    @since 21/10/2026
/*/
User Function GEBPDVCAIXARESUMO(cUsuario, cSessao)
    Local aArea := GetArea()
    Local cFil  := FWxFilial("GLJ2")
    Local aHit  := {}
    Local aR    := {}
    Local aFormas := {"DINHEIRO", "PIX", "DEBITO", "CREDITO", "FIADO", "VALE", "CRYPTO", "XOTVS"}
    Local nI    := 0
    Local aMov  := {}
    Local aDev  := {}
    Local cSql  := ""
    Local aSes  := {}
    Local aLinhas := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf

    cSessao := Upper(BOCOL(cSessao))

    aSes := TCSqlQuery("SELECT GLJ2_CAIXA, GLJ2_OPER, GLJ2_ABERT, GLJ2_HORA, " + ;
        "GLJ2_FUNDO, GLJ2_STATUS, GLJ2_FECH, GLJ2_CONTADO, GLJ2_ESPERADO, GLJ2_DIFER " + ;
        "FROM GLJ2 WHERE GLJ2_FILIAL = " + GEBDBQuote(cFil) + " " + ;
        "AND GLJ2_SESSAO = " + GEBDBQuote(cSessao) + " AND D_E_L_E_T_ = ' '")

    If Len(aSes) == 0
        If Len(aArea) > 0
            RestArea(aArea)
        EndIf
        Return PDVRES(.F., "sessao_nao_encontrada", {})
    EndIf

    aR := {;
        BOCOL(aSes[1]:GLJ2_CAIXA),;
        BOCOL(aSes[1]:GLJ2_OPER),;
        BOVAL(aSes[1]:GLJ2_FUNDO),;
        BOCOL(aSes[1]:GLJ2_ABERT),;
        BOCOL(aSes[1]:GLJ2_HORA),;
        BOCOL(aSes[1]:GLJ2_STATUS),;
        BOVAL(aSes[1]:GLJ2_CONTADO),;
        BOVAL(aSes[1]:GLJ2_ESPERADO),;
        BOVAL(aSes[1]:GLJ2_DIFER);
    }

    // Consultar movimentacoes (sangrias/suprimentos)
    aMov := TCSqlQuery("SELECT GLJ6_TIPO, GLJ6_VALOR, GLJ6_MOTIVO, GLJ6_DATA " + ;
        "FROM GLJ6 WHERE GLJ6_FILIAL = " + GEBDBQuote(cFil) + " " + ;
        "AND GLJ6_SESSAO = " + GEBDBQuote(cSessao) + " AND D_E_L_E_T_ = ' '" + ;
        " ORDER BY GLJ6_DATA")

    For nI := 1 To Len(aMov)
        aAdd(aLinhas, {BOCOL(aMov[nI]:GLJ6_TIPO), BOCOL(aMov[nI]:GLJ6_MOTIVO), BOVAL(aMov[nI]:GLJ6_VALOR), BOCOL(aMov[nI]:GLJ6_DATA)})
    Next

    // Consultar devolucoes por forma
    For nI := 1 To Len(aFormas)
        aDev := TCSqlQuery("SELECT COALESCE(SUM(GLJ5_VALOR), 0) AS V FROM GLJ5 " + ;
            "JOIN GLJ3 ON GLJ3_FILIAL = GLJ5_FILIAL AND GLJ3_CUPOM = GLJ5_CUPOM " + ;
            "AND GLJ3.D_E_L_E_T_ = ' ' " + ;
            "WHERE GLJ5_FILIAL = " + GEBDBQuote(cFil) + " " + ;
            "AND GLJ5_CUPOM IN (SELECT GLJ3_CUPOM FROM GLJ3 WHERE GLJ3_FILIAL = " + GEBDBQuote(cFil) + ;
            " AND GLJ3_SESSAO = " + GEBDBQuote(cSessao) + " AND GLJ3_STATUS = 'CANCELADO' AND D_E_L_E_T_ = ' ') " + ;
            "AND GLJ5_FORMA = " + GEBDBQuote(aFormas[nI]) + " AND GLJ5.D_E_L_E_T_ = ' '")
        aAdd(aLinhas, {"devolucao_" + aFormas[nI], "", BOVAL(aDev[1]:V), ""})
    Next

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf

Return PDVRES(.T., "resumo_caixa", aR)

// ===== CRYPTO =====

/*/{Protheus.doc} GEBPDVCRYCOT
    Cotacao crypto das moedas com wallet ativa (para o caixa montar o QR).
    @type Consulta crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBPDVCRYCOT(cUsuario)
    Local aR := {}
    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBCRYCOT("")
Return PDVRES(Len(aR) > 0, Iif(Len(aR) > 0, "cotacao_ok", "cotacao_indisponivel"), aR)

/*/{Protheus.doc} GEBPDVCRYWAL LST
    Lista as wallets crypto da empresa.
    @type Consulta crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBPDVCRYWALLST(cUsuario)
    Local aR := {}
    // PDV/01 basta: o caixa precisa ver as moedas ativas para cobrar.
    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBCRYWALLST()
Return PDVRES(aR[1], aR[2], aR[3])

/*/{Protheus.doc} GEBPDVCRYPREV
    Previa do pagamento crypto: cotacao + URI do QR para o caixa exibir
    antes de finalizar. A venda re-cota no servidor na hora (GEBLOJVEN).
    @type Consulta crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBPDVCRYPREV(cUsuario, cMoeda, nBRL)
    Local aR := {}
    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBCRYQRCODE(cMoeda, nBRL)
    If !aR[1]
        Return PDVRES(.F., aR[2], {})
    EndIf
Return PDVRES(.T., "qr_ok", {aR[3][1], aR[3][2], aR[3][3], aR[3][4], BOVAL(nBRL)})

/*/{Protheus.doc} GEBPDVCRYWAL REG
    Cadastra/altera a wallet de uma moeda (CONFIG).
    @type Cadastro crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBPDVCRYWAL(cUsuario, aBody)
    Local aR := {}
    If !GEBSECRBAC(cUsuario, "CONFIG", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBCRYWAL(BOCOL(aBody:MOEDA), BOCOL(aBody:ENDERECO), BOCOL(aBody:ATIVO))
Return PDVRES(aR[1], aR[2], {})

/*/{Protheus.doc} GEBPDVCRYCONF
    Confirma pagamento crypto on-chain (GET /api/pdv/crypto/confirma?
    moeda=XOTVS&endereco=<64hex>&fatias=<n>&desde=<altura>). Hoje so'
    XOTVS tem no consultavel (GE4 CRY_XOTVS_NO): devolve
    {detectada, txid, fatias, altura, confirmacoes, topo, incerto} —
    firme com 6 confirmacoes.
    @type Consulta crypto
    @author Peder Munksgaard
    @since 08/12/2026
/*/
User Function GEBPDVCRYCONF(cUsuario, cMoeda, cEndereco, nFatias, nDesde)
    Local aR := {}
    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    If !(Upper(BOCOL(cMoeda)) == "XOTVS")
        Return PDVRES(.F., "verificacao_so_disponivel_para_xotvs", {})
    EndIf
    aR := GEBCRYXCONF(cEndereco, nFatias, nDesde)
    If !aR[1]
        Return PDVRES(.F., aR[2], {})
    EndIf
Return PDVRES(.T., aR[2], aR[3])

// ===== ORCAMENTOS =====

/*/{Protheus.doc} GEBPDVORCNOV
    Salva o carrinho como orcamento via API REST (POST /api/pdv/orcamento).
    Body: {itens:[[prod,qtd,preco]], cliente, vendedor, desconto}.
    @type Operacao PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVORCNOV(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    If aBody:ITENS == Nil .Or. Len(aBody:ITENS) == 0
        Return PDVRES(.F., "itens_obrigatorios", {})
    EndIf
    aR := GEBLOJORC(aBody:ITENS, BOCOL(aBody:CLIENTE), BOCOL(aBody:VENDEDOR), BOVAL(aBody:DESCONTO), BOHOJE())
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVORCLST
    Lista orcamentos por status (GET /api/pdv/orcamentos?status=ABERTO).
    @type Consulta PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVORCLST(cUsuario, cStatus)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJORCS(cStatus)
Return PDVRES(aR[1], aR[2], aR[3])

/*/{Protheus.doc} GEBPDVORCFIN
    Finaliza um orcamento no caixa (POST /api/pdv/orcamento/finalizar).
    Body: {sessao, orcamento, pagamentos:[[forma,valor,parcelas,documento]],
           cpf, supervisor, senha_supervisor, regime}.
    @type Operacao PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVORCFIN(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    If BOCOL(aBody:SESSAO) == "" .Or. BOCOL(aBody:ORCAMENTO) == ""
        Return PDVRES(.F., "parametros_obrigatorios: sessao, orcamento", {})
    EndIf
    aR := GEBLOJORCFIN(BOCOL(aBody:SESSAO), BOCOL(aBody:ORCAMENTO), aBody:PAGAMENTOS, ;
        BOCOL(aBody:CPF), BOCOL(aBody:SUPERVISOR), BOCOL(aBody:SENHA_SUPERVISOR), BOCOL(aBody:REGIME))
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVORCCAN
    Cancela um orcamento aberto (POST /api/pdv/orcamento/cancelar {orcamento}).
    @type Operacao PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVORCCAN(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJORCCAN(BOCOL(aBody:ORCAMENTO))
Return PDVRES(aR[1], aR[2], aR)

// ===== DEVOLUCAO =====

/*/{Protheus.doc} GEBPDVDEVOLUC
    Devolucao/troca no caixa (POST /api/pdv/devolucao).
    Body: {sessao, cupom, itens:[[prod,qtd]], modo:VALE|DINHEIRO, motivo,
           consumidor:{doc,nome,logradouro,numero,complemento,bairro,uf,
           municipio (nome ou IBGE),cep,fone} (so' se o cupom teve NFC-e)}.
    @type Operacao PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVDEVOLUC(cUsuario, aBody)
    Local aR := {}
    Local aIt := {}
    Local xIt := Nil
    Local oCons := Nil
    Local oC := Nil
    Local aM := {}
    Local nI := 0

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    If BOCOL(aBody:SESSAO) == "" .Or. BOCOL(aBody:CUPOM) == "" .Or. aBody:ITENS == Nil .Or. Len(aBody:ITENS) == 0
        Return PDVRES(.F., "parametros_obrigatorios: sessao, cupom, itens", {})
    EndIf
    // Itens aceitos como arrays posicionais {produto,qtd} ou objetos {produto,quantidade}.
    For nI := 1 To Len(aBody:ITENS)
        xIt := aBody:ITENS[nI]
        If ValType(xIt) $ "OJ"
            aAdd(aIt, {BOCOL(xIt:produto), BOVAL(xIt:quantidade)})
        ElseIf ValType(xIt) == "A"
            aAdd(aIt, xIt)
        EndIf
    Next nI
    If Len(aIt) == 0
        Return PDVRES(.F., "itens_invalidos", {})
    EndIf
    If ValType(aBody:CONSUMIDOR) $ "OJ" .And. !(BOQ(aBody:CONSUMIDOR, "DOC") == "")
        oC := aBody:CONSUMIDOR
        // Municipio: aceita codigo IBGE (7 digitos) ou nome na UF.
        If !(GEBDFEDIG(BOQ(oC, "MUNICIPIO")) == "") .Or. BOQ(oC, "MUNICIPIO") == ""
            oCons := oC
        Else
            aM := GEBDFEMUNBUSCA(BOCOL(BOQ(oC, "MUNICIPIO")), Upper(BOCOL(BOQ(oC, "UF"))))
            If Len(aM) != 1
                Return PDVRES(.F., "municipio_invalido: informe o codigo IBGE", {})
            EndIf
            oC["MUNICIPIO"] := aM[1][1]
            oCons := oC
        EndIf
    EndIf
    aR := GEBLOJDEV(BOCOL(aBody:SESSAO), BOCOL(aBody:CUPOM), aIt, BOCOL(aBody:MODO), BOCOL(aBody:MOTIVO), oCons)
Return PDVRES(aR[1], aR[2], aR)

// ===== CONSULTAS =====

/*/{Protheus.doc} GEBPDVCONSULTA
    Consulta de preco do produto (GET /api/pdv/consulta?codigo=).
    @type Consulta PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVCONSULTA(cUsuario, cCodigo)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJCONS(BOCOL(cCodigo), "")
Return PDVRES(aR[1], aR[2], aR[3])

/*/{Protheus.doc} GEBPDVVALESALDO
    Saldo do vale-troca (GET /api/pdv/vale/{numero}).
    @type Consulta PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVVALESALDO(cUsuario, cVale)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJVALE(BOCOL(cVale))
Return PDVRES(aR[1], aR[2], aR[3])

/*/{Protheus.doc} GEBPDVFIASALDO
    Saldo de fiado do cliente (GET /api/pdv/fiado/saldo?cliente=):
    soma do TOTAL das linhas GV3 ABERTA. O limite e' o mesmo de GEBVFIA.
    @type Consulta PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVFIASALDO(cUsuario, cCli)
    Local aHit := {}
    Local nAberto := 0
    Local nLim := 1000

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    cCli := Upper(BOCOL(cCli))
    If cCli == ""
        Return PDVRES(.F., "cliente_obrigatorio", {})
    EndIf
    aHit := TCSqlQuery("SELECT COALESCE(SUM(GV3_TOTAL), 0) AS T FROM GV3 WHERE GV3_FILIAL = " + GEBDBQuote(FWxFilial("GV3")) + ;
        " AND GV3_CLI = " + GEBDBQuote(cCli) + " AND GV3_STATUS = 'ABERTA' AND D_E_L_E_T_ = ' '")
    If Len(aHit) > 0
        nAberto := BOVAL(aHit[1]:T)
    EndIf
Return PDVRES(.T., "saldo_fiado", {{"cliente", cCli}, {"aberto", nAberto}, {"limite", nLim}, {"disponivel", nLim - nAberto}})

// ===== CADASTROS DA LOJA =====

/*/{Protheus.doc} GEBPDVCADCAIXA
    Cadastra/altera caixa (POST /api/pdv/cadastro/caixa).
    @type Cadastro PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVCADCAIXA(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJCX(BOCOL(aBody:CODIGO), BOCOL(aBody:NOME), BOCOL(aBody:CONTA), BOCOL(aBody:LOCAL), BOCOL(aBody:CC))
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVCADBAR
    Codigo de barras / PLU de balanca (POST /api/pdv/cadastro/barras).
    @type Cadastro PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVCADBAR(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJBAR(BOCOL(aBody:CODIGO), BOCOL(aBody:PRODUTO), BOVAL(aBody:FATOR))
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVCADPROMO
    Cadastra promocao (POST /api/pdv/cadastro/promocao).
    Body: {codigo, produto, tipo:PRECO|LEVE|QTD, n, valor, inicio, fim}.
    @type Cadastro PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVCADPROMO(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJPROMO(BOCOL(aBody:CODIGO), BOCOL(aBody:PRODUTO), Upper(BOCOL(aBody:TIPO)), ;
        BOVAL(aBody:N), BOVAL(aBody:VALOR), PDVDATA(aBody:INICIO), PDVDATA(aBody:FIM))
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVCADVEND
    Cadastra vendedor (POST /api/pdv/cadastro/vendedor).
    @type Cadastro PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVCADVEND(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJVEND(BOCOL(aBody:CODIGO), BOCOL(aBody:NOME), BOVAL(aBody:COMISSAO))
Return PDVRES(aR[1], aR[2], aR)

// ===== RELATORIOS =====

/*/{Protheus.doc} GEBPDVRELVENDAS
    Relatorio de vendas do dia (GET /api/pdv/relatorio/vendas?data=&caixa=).
    @type Relatorio PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVRELVENDAS(cUsuario, cData, cCaixa)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBLOJVENDAS(PDVDATA(cData), BOCOL(cCaixa))
Return PDVRES(aR[1], aR[2], aR[3])

/*/{Protheus.doc} GEBPDVRELTEF
    Relatorio de transacoes TEF do dia (GET /api/pdv/relatorio/tef?data=).
    @type Relatorio PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVRELTEF(cUsuario, cData)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBTEFREL(PDVDATA(cData))
Return PDVRES(aR[1], aR[2], aR[3])

// ===== TEF / NFC-e =====

/*/{Protheus.doc} GEBPDVTEFCFG
    Configura o provedor TEF (POST /api/pdv/tef/config). Exige CONFIG/EMPRES.
    @type Configuracao PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVTEFCFG(cUsuario, aBody)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "CONFIG", "EMPRES")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBTEFCFG(BOCOL(aBody:PROVEDOR), BOCOL(aBody:URL), BOCOL(aBody:MERCHANTID), ;
        BOCOL(aBody:MERCHANTKEY), BOCOL(aBody:CARTAO), BOCOL(aBody:BANDEIRA))
    // PIX (BR Code): mesma tela de pagamentos ï¿½ sem isso a chave so'
    // existia via seed e o QR morria em instalacao limpa (all-in-one).
    If aR[1]
        If !(BOCOL(aBody:PIXCHAVE) == "")
            BOSETPARM("LOJ_PIX_CHAVE", BOCOL(aBody:PIXCHAVE))
        EndIf
        If !(BOCOL(aBody:PIXNOME) == "")
            BOSETPARM("LOJ_PIX_NOME", BOCOL(aBody:PIXNOME))
        EndIf
        If !(BOCOL(aBody:PIXCIDADE) == "")
            BOSETPARM("LOJ_PIX_CIDADE", BOCOL(aBody:PIXCIDADE))
        EndIf
    EndIf
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVTEFCFGGET
    Le a configuracao TEF vigente (GET /api/pdv/tef/config) para a tela
    abrir preenchida ï¿½ antes so' existia POST e os campos apareciam
    vazios mesmo com TEF configurado (achado demo emp_99).
    Retorna [provedor, url, merchant_id, merchant_key, cartao, bandeira,
    pix_chave, pix_nome, pix_cidade].
    @type Configuracao PDV
    @author Peder Munksgaard
    @since 28/11/2026
/*/
User Function GEBPDVTEFCFGGET(cUsuario)
    Local cProv := ""
    Local aPix := {}
    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    // indices 6-8: config PIX (BR Code) ï¿½ a tela de pagamentos edita
    // TEF e PIX numa tacada so'.
    aPix := {BOPARM("LOJ_PIX_CHAVE", ""), BOPARM("LOJ_PIX_NOME", ""), ;
        BOPARM("LOJ_PIX_CIDADE", "")}
    cProv := Upper(BOPARM("LOJ_TEF_PROVEDOR", "SIMULADOR"))
    If cProv == "HTTP"
        // provedor generico usa LOJ_TEF_URL/TOKEN em vez do par CIELO
        Return PDVRES(.T., "tef_config", {cProv, BOPARM("LOJ_TEF_URL", ""), ;
            BOPARM("LOJ_CIELO_MERCHANTID", ""), BOPARM("LOJ_TEF_TOKEN", ""), ;
            BOPARM("LOJ_CIELO_CARTAO", ""), BOPARM("LOJ_CIELO_BANDEIRA", ""), ;
            aPix[1], aPix[2], aPix[3]})
    EndIf
Return PDVRES(.T., "tef_config", {cProv, BOPARM("LOJ_CIELO_URL", ""), ;
    BOPARM("LOJ_CIELO_MERCHANTID", ""), BOPARM("LOJ_CIELO_MERCHANTKEY", ""), ;
    BOPARM("LOJ_CIELO_CARTAO", ""), BOPARM("LOJ_CIELO_BANDEIRA", ""), ;
    aPix[1], aPix[2], aPix[3]})

/*/{Protheus.doc} GEBPDVPIXPREV
    Previa PIX (GET /api/pdv/pix/previa?valor=N): devolve o BR Code
    (copia-e-cola) + chave + txid para o caixa exibir o QR ï¿½ mesmo
    papel de /crypto/previa. O QR e' renderizado no cliente.
    @type Consulta PIX
    @author Peder Munksgaard
    @since 28/11/2026
/*/
User Function GEBPDVPIXPREV(cUsuario, nBRL)
    Local cChave := ""
    Local cTxid  := ""
    Local aR     := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    cChave := BOPARM("LOJ_PIX_CHAVE", "")
    If cChave == ""
        Return PDVRES(.F., "chave_pix_nao_configurada", {})
    EndIf
    If nBRL <= 0
        Return PDVRES(.F., "valor_zerado", {})
    EndIf
    cTxid := "DCPLX" + DToS(Date()) + StrTran(Time(), ":", "")
    aR := GEBPIXBRCODE(cChave, nBRL, cTxid)
    If !aR[1]
        Return PDVRES(.F., aR[2], {})
    EndIf
Return PDVRES(.T., "pix_previa", {aR[3], cChave, cTxid, BOVAL(nBRL)})

/*/{Protheus.doc} GEBPDVTEFRES
    Desfaz transacao TEF pendente (POST /api/pdv/tef/desfazer).
    @type Operacao PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVTEFRES(cUsuario)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBTEFRESOLVE()
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} GEBPDVNFETRANSMITE
    Transmite as NFC-e emitidas em contingencia (POST /api/pdv/nfce/transmitir).
    @type Operacao PDV
    @author Peder Munksgaard
    @since 27/11/2026
/*/
User Function GEBPDVNFETRANSMITE(cUsuario)
    Local aR := {}

    If !GEBSECRBAC(cUsuario, "PDV", "01")
        Return PDVRES(.F., "sem_permissao", {})
    EndIf
    aR := GEBDFETRANSMITE()
Return PDVRES(aR[1], aR[2], aR)

/*/{Protheus.doc} PDVRES
    Resposta HTTP do PDV no envelope que public/pdv.html le:
    {"ok":bool,"msg":texto,"erro":texto|null,"dados":payload}. Volta como
    RAW_HTTP: string comum seria re-codificada pelo servidor (o navegador
    receberia uma string JSON e r.ok seria undefined).
    @type function
    @author Peder Munksgaard
    @since 21/11/2026
    @param lOk, logical, sucesso
    @param cMsg, character, mensagem (vira "erro" quando lOk = .F.)
    @param xDados, variant, payload
    @return array, sentinela RAW_HTTP
/*/
Static Function PDVRES(lOk, cMsg, xDados)
    Local cMsgJ := GEBRESTJSONENC(cValToChar(cMsg)) as Character
    Local cErro := cMsgJ as Character

    If lOk
        cErro := "null"
    EndIf
Return {"__RAW_HTTP__", "application/json; charset=utf-8", '{"ok":' + GEBRESTJSONENC(lOk == .T.) + ',"msg":' + cMsgJ + ',"erro":' + cErro + ',"dados":' + GEBRESTJSONENC(xDados) + '}', 200}

// Aceita data ISO (AAAA-MM-DD, padrao <input type=date>) ou AAAAMMDD.
Static Function PDVDATA(cData)
Return StrTran(BOCOL(cData), "-", "")

/*/{Protheus.doc} GEBRESTPDV
    Dispatcher unico das rotas /pdv/*: o wrapper HTTP (GEBWAPI_PDV*)
    autentica via GEBPDV_AUTH e delega ao GEBREST (rate limit + RBAC);
    aqui o metodo+caminho casa com a tabela GEBPDVTAB e o handler
    GEBPDV* correspondente executa. aParams traz oReq (corpo) ou os
    campos escalares ja' extraidos pelo wrapper.
    @type Endpoint dispatcher
    @author Peder Munksgaard
    @since 27/11/2026
    @param cMetodo, character, metodo HTTP
    @param cResto, character, caminho apos "/pdv/" (ex.: "caixa/lista")
    @param aParams, array, {oReq} ou campos escalares
    @param cUsuario, character, usuario autenticado
    @return array {cStatus, cBody}
/*/
User Function GEBRESTPDV(cMetodo, cResto, aParams, cUsuario)
    Local aTab := {}
    Local nI := 0
    Local aRes := {}

    If aParams == Nil
        aParams := {}
    EndIf
    aTab := GEBPDVTAB()
    For nI := 1 To Len(aTab)
        If aTab[nI][1] == Upper(AllTrim(cMetodo)) .And. GEBPDVMatch(aTab[nI][2], Lower(AllTrim(cResto)))
            aRes := Eval(aTab[nI][3], cUsuario, aParams)
            Return GEBPDVADAPT(aRes)
        EndIf
    Next nI
Return {"404", '{"ok":false,"msg":"rota_inexistente","erro":"rota_inexistente","dados":null}'}

// {metodo, padrao de caminho ("{x}" = um segmento), bloco {|u,a| handler}}.
// "a" e' o aParams recebido do GEBREST.
Static Function GEBPDVTAB()
Local aTab := {}

    aTab := {
        {"GET",    "caixa/lista",           {|u, a| GEBPDVCAIXALST(u)}},;
        {"GET",    "caixa/sessoes",         {|u, a| GEBPDVCAIXASS(u)}},;
        {"POST",   "caixa/abrir",           {|u, a| GEBPDVCAIXAABR(u, a[1])}},;
        {"POST",   "caixa/fechar",          {|u, a| GEBPDVCAIXAFECH(u, a[1])}},;
        {"GET",    "caixa/resumo/{x}",      {|u, a| GEBPDVCAIXARESUMO(u, a[1])}},;
        {"POST",   "caixa/sangria",         {|u, a| GEBPDVSANGRIA(u, a[1])}},;
        {"POST",   "cupom/novo",            {|u, a| GEBPDVCUPOMNOV(u, a[1])}},;
        {"GET",    "cupom/{x}",             {|u, a| GEBPDVCUPOMGET(u, a[1])}},;
        {"POST",   "cupom/{x}/cancelar",    {|u, a| GEBPDVCUPCANC(u, a[1])}},;
        {"GET",    "produtos",              {|u, a| GEBPDVPRODLST(u)}},;
        {"GET",    "produto/busca",         {|u, a| GEBPDVPRODUTBUSC(u, a[1])}},;
        {"GET",    "relatorio/gerencial",      {|u, a| GEBPDVRELGER(u, a[1])}},;
        {"GET",    "relatorio/gerencial/csv",  {|u, a| GEBPDVRELGERCSV(u, a[1])}},;
        {"GET",    "relatorio/comissao",       {|u, a| GEBPDVRELCOM(u, a[1])}},;
        {"GET",    "relatorio/comissao/csv",   {|u, a| GEBPDVRELCOMCSV(u, a[1])}},;
        {"GET",    "perifericos",           {|u, a| GEBPDVPERIFLIST(u, a[1])}},;
        {"POST",   "perifericos",           {|u, a| GEBPDVPERIFREG(u, a[1])}},;
        {"DELETE", "perifericos/{x}",       {|u, a| GEBPDVPERIFDEL(u, a[1])}},;
        {"GET",    "crypto/cotacao",        {|u, a| GEBPDVCRYCOT(u)}},;
        {"GET",    "crypto/wallets",        {|u, a| GEBPDVCRYWALLST(u)}},;
        {"GET",    "crypto/previa",         {|u, a| GEBPDVCRYPREV(u, a[1], a[2])}},;
        {"POST",   "crypto/wallet",         {|u, a| GEBPDVCRYWAL(u, a[1])}},;
        {"POST",   "orcamento",             {|u, a| GEBPDVORCNOV(u, a[1])}},;
        {"GET",    "orcamentos",            {|u, a| GEBPDVORCLST(u, a[1])}},;
        {"POST",   "orcamento/finalizar",   {|u, a| GEBPDVORCFIN(u, a[1])}},;
        {"POST",   "orcamento/cancelar",    {|u, a| GEBPDVORCCAN(u, a[1])}},;
        {"POST",   "devolucao",             {|u, a| GEBPDVDEVOLUC(u, a[1])}},;
        {"GET",    "consulta",              {|u, a| GEBPDVCONSULTA(u, a[1])}},;
        {"GET",    "vale/{x}",              {|u, a| GEBPDVVALESALDO(u, a[1])}},;
        {"GET",    "fiado/saldo",           {|u, a| GEBPDVFIASALDO(u, a[1])}},;
        {"POST",   "cadastro/caixa",        {|u, a| GEBPDVCADCAIXA(u, a[1])}},;
        {"POST",   "cadastro/barras",       {|u, a| GEBPDVCADBAR(u, a[1])}},;
        {"POST",   "cadastro/promocao",     {|u, a| GEBPDVCADPROMO(u, a[1])}},;
        {"POST",   "cadastro/vendedor",     {|u, a| GEBPDVCADVEND(u, a[1])}},;
        {"GET",    "relatorio/vendas",      {|u, a| GEBPDVRELVENDAS(u, a[1], a[2])}},;
        {"GET",    "relatorio/tef",         {|u, a| GEBPDVRELTEF(u, a[1])}},;
        {"GET",    "crypto/confirma",       {|u, a| GEBPDVCRYCONF(u, a[1], a[2], a[3], a[4])}},;
        {"GET",    "pix/previa",            {|u, a| GEBPDVPIXPREV(u, a[1])}},;
        {"GET",    "tef/config",            {|u, a| GEBPDVTEFCFGGET(u)}},;
        {"POST",   "tef/config",            {|u, a| GEBPDVTEFCFG(u, a[1])}},;
        {"POST",   "tef/desfazer",          {|u, a| GEBPDVTEFRES(u)}},;
        {"POST",   "nfce/transmitir",       {|u, a| GEBPDVNFETRANSMITE(u)}}
    }
Return aTab

// Casa cResto (minusculo) com o padrao: segmentos iguais, "{...}" = curinga.
Static Function GEBPDVMatch(cPattern, cResto)
    Local aP := PDVSplit(cPattern)
    Local aR := PDVSplit(cResto)
    Local nI := 0

    If Len(aP) != Len(aR)
        Return .F.
    EndIf
    For nI := 1 To Len(aP)
        If Left(aP[nI], 1) == "{"
            If aR[nI] == ""
                Return .F.
            EndIf
        Else
            If aP[nI] != aR[nI]
                Return .F.
            EndIf
        EndIf
    Next nI
Return .T.

Static Function PDVSplit(cTxt)
    Local aOut := {}
    Local cSeg := ""
    Local nI := 0

    For nI := 1 To Len(cTxt)
        If SubStr(cTxt, nI, 1) == "/"
            AAdd(aOut, cSeg)
            cSeg := ""
        Else
            cSeg += SubStr(cTxt, nI, 1)
        EndIf
    Next nI
    AAdd(aOut, cSeg)
Return aOut

// PDVRES devolve {"__RAW_HTTP__", mime, json, status}; o GEBREST espera
// {cStatus, cBody}. Erros internos viram 500 no envelope PDV.
Static Function GEBPDVADAPT(xRes)
    If ValType(xRes) == "A" .And. Len(xRes) >= 4 .And. xRes[1] == "__RAW_HTTP__"
        Return {cValToChar(xRes[4]), cValToChar(xRes[3])}
    EndIf
Return {"500", '{"ok":false,"msg":"erro_interno","erro":"erro_interno","dados":null}'}
