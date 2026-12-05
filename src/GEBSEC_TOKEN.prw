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

/*/{Protheus.doc} GEBSEC_TOKEN
    Gestao de tokens/sessoes GEB_SEC (Task 4 GEB_SECURITY).
    GEBSECTOKEN(cUsuario, cEmpresa, cFilial, cIP) gera token JWT-like
    simples (sem lib externa) e grava em GE2_TOK. Retorna o token.
    GEBSECTOKENDEL(cToken) invalida token (soft-delete em GE2_TOK).
    Interface: U_GEBSECTOKEN -> GEBSECTOKEN(cUsuario, cEmpresa, cFilial, cIP).
    Interface: U_GEBSECTOKENDEL -> GEBSECTOKENDEL(cToken).
    Notas AdvPP: ConOut p/ log; TCSqlQuery/TCSqlExec so literais;
    GetArea/RestArea guardados; If Nil em vez de Default; sem SELECT *.
    Nota TOK_EXPIRES: coluna TEXT no formato "YYYYMMDD HH:MM:SS" (igual
    TOK_CREATED), permite granularidade de minuto. O monitor
    (GEBRESTMONUSU) compara contra now() com esse formato; um
    token expirado mais cedo no mesmo dia ainda conta como online ate a
    virada do dia. Fora do escopo desta funcao corrigir.
    @type Funcao de gestao de sessao
    @author Peder Munksgaard
    @since 23/09/2026
    @param cUsuario   Codigo do usuario
    @param cEmpresa  Codigo da empresa (CHAR 02)
    @param cFilial    Codigo da filial
    @param cIP        IP de origem
    @return cToken    Token gerado ("") se falhar
/*/
User Function GEBSECTOKEN(cUsuario, cEmpresa, cFilial, cIP)
    Local aArea     := GetArea()
    Local cToken    := ""
    Local cData     := ""
    Local cHora     := ""
    Local cSig      := ""
    Local cExpires  := ""
    Local cEmp      := ""
    Local cFil      := ""
    Local cIp       := ""
    Local nHoraAtu  := 0
    Local nMinAtu   := 0
    Local nSegAtu   := 0
    Local nMinTotal := 0
    Local nMinResto := 0
    Local nHoraExp  := 0
    Local cDataExp  := ""

    // Default parametros.
    If cUsuario == Nil
        cUsuario := ""
    EndIf
    If cEmpresa == Nil
        cEmp := ""
    Else
        cEmp := AllTrim(cEmpresa)
    EndIf
    If cFilial == Nil
        cFil := ""
    Else
        cFil := AllTrim(cFilial)
    EndIf
    If cIP == Nil
        cIp := "local"
    Else
        cIp := AllTrim(cIP)
    EndIf

    // Token = 2 UUID v4 (crypto/rand) em hex: 64 caracteres, 244 bits
    // aleatorios. O formato antigo (data+hora+hash de usuario/empresa/IP)
    // era previsivel e repetia para dois logins no mesmo segundo.
    cData  := DToS(Date())
    cHora  := Time()
    cToken := GBSTokAleatorio()
    If cToken == ""
        ConOut("GEBSECTOKEN: falha ao gerar token aleatorio")
        If Len(aArea) > 0
            RestArea(aArea)
        EndIf
        Return ""
    EndIf

    // Pos-quantico: token emitido como "base.sig" (sig = ML-DSA-65 da
    // chave geban-svc, ver docs/pq-migration). Assinatura sobre o token
    // base apenas -- prova de emissao pelo servico, verificavel ANTES
    // de tocar no banco (GEBSECTOKENPQV). Modo off nao assina (token
    // legado de 64 hex); natives PQC* exigem advplc >= 5.1.0 e
    // GEBAN_SVC_PQ_PASS no ambiente do processo.
    If GBSPQMode() != "off"
        cSig := PQCSign("geban-svc", cToken)
        If cSig != ""
            cToken := cToken + "." + cSig
        Else
            ConOut("GEBSECTOKEN: PQCSign falhou (chave/passphrase?) - emitindo token sem assinatura")
        EndIf
    EndIf

    // Expiracao: 8 horas (480 min) a partir de agora. NAO usar
    // "Date() + N" diretamente: neste runtime AdvPP, "Date() + N" (para
    // qualquer N, inclusive 0 ou 1) nao
    // devolve tipo Date, e sim Numeric (ValType "N"), e DToS() desse
    // resultado retorna "" -- confirmado empiricamente rodando contra o
    // Postgres real (servidor). Por isso a virada de dia e' calculada
    // manualmente em Y/M/D (GBSTokDiaSeguinte()), sem usar o operador "+"
    // sobre Date(). "/" tambem nao trunca aqui (retorna Double), entao
    // toda a aritmetica usa apenas "+", "-" e "%" (confirmados corretos).
    nHoraAtu  := Val(SubStr(cHora, 1, 2))
    nMinAtu   := Val(SubStr(cHora, 4, 2))
    nSegAtu   := Val(SubStr(cHora, 7, 2))
    nMinTotal := (nHoraAtu * 60) + nMinAtu + 480

    // nMinTotal cabe em no maximo 1 virada de dia (max 23:59 + 480min = 1919min).
    If nMinTotal >= 1440
        cDataExp  := GBSTokDiaSeguinte(cData)
        nMinResto := nMinTotal - 1440
    Else
        cDataExp  := cData
        nMinResto := nMinTotal
    EndIf

    // Extrai hora:minuto de nMinResto (0..1439) por subtracao.
    nHoraExp := 0
    Do While nMinResto >= 60
        nMinResto := nMinResto - 60
        nHoraExp  := nHoraExp + 1
    EndDo

    cExpires := cDataExp + " " + PadL(cValToChar(nHoraExp), 2, "0") + ;
        ":" + PadL(cValToChar(nMinResto), 2, "0") + ":" + PadL(cValToChar(nSegAtu), 2, "0")

    // Grava em GE2_TOK.
    TCSqlExec("INSERT INTO public.GE2_TOK (D_E_L_E_T_, TOK_TOKEN, TOK_USUARIO, TOK_EMPRESA, TOK_FILIAL, TOK_IP, TOK_CREATED, TOK_EXPIRES) VALUES (' ', " + GEBDBQuote(cToken) + ", " + GEBDBQuote(cUsuario) + ", " + GEBDBQuote(cEmp) + ", " + GEBDBQuote(cFil) + ", " + GEBDBQuote(cIp) + ", " + GEBDBQuote(cData + " " + cHora) + ", " + GEBDBQuote(cExpires) + ")")
    ConOut("GEBSECTOKEN: token gerado para usuario " + cUsuario)

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf
Return cToken

// Calcula o dia seguinte a cData ("YYYYMMDD") sem usar Date()+N (neste
// runtime AdvPP o operador nao devolve tipo Date -- ver nota em
// GEBSECTOKEN). Aritmetica pura em Y/M/D com "+", "-" e "%".
Static Function GBSTokDiaSeguinte(cData)
    Local nAno       := Val(SubStr(cData, 1, 4))
    Local nMes       := Val(SubStr(cData, 5, 2))
    Local nDia       := Val(SubStr(cData, 7, 2))
    Local nUltDia    := 31
    Local lBissexto  := .F.

    lBissexto := ((nAno % 4 == 0 .And. nAno % 100 != 0) .Or. nAno % 400 == 0)

    Do Case
        Case nMes == 4 .Or. nMes == 6 .Or. nMes == 9 .Or. nMes == 11
            nUltDia := 30
        Case nMes == 2
            If lBissexto
                nUltDia := 29
            Else
                nUltDia := 28
            EndIf
        Otherwise
            nUltDia := 31
    EndCase

    nDia := nDia + 1
    If nDia > nUltDia
        nDia := 1
        nMes := nMes + 1
        If nMes > 12
            nMes := 1
            nAno := nAno + 1
        EndIf
    EndIf

Return cValToChar(nAno) + PadL(cValToChar(nMes), 2, "0") + PadL(cValToChar(nDia), 2, "0")

// Invalida token (soft-delete).
User Function GEBSECTOKENDEL(cToken)
    Local aArea  := GetArea()
    Local lOk    := .F.
    Local cTok   := ""

    If cToken == Nil
        cTok := ""
    Else
        cTok := AllTrim(cToken)
    EndIf

    If cTok != ""
        TCSqlExec("UPDATE public.GE2_TOK SET D_E_L_E_T_ = '*' WHERE TOK_TOKEN = " + GEBDBQuote(cTok) + " AND D_E_L_E_T_ = ' '")
        lOk := .T.
        ConOut("GEBSECTOKENDEL: token invalidado")
    EndIf

    If Len(aArea) > 0
        RestArea(aArea)
    EndIf
Return lOk

// GBSPQMode() -> "off" | "hybrid" | "enforce" via GEBAN_PQ_MODE.
// Default "off": comportamento identico ao legado (nenhum native PQC*
// e' chamado -- seguro com advplc < 5.1.0). "hybrid" emite assinado e
// aceita legado; "enforce" exige assinatura valida.
Static Function GBSPQMode()
    Local cMode := Lower(AllTrim(GetEnv("GEBAN_PQ_MODE")))
    If cMode != "hybrid" .And. cMode != "enforce"
        cMode := "off"
    EndIf
Return cMode

// GEBSECTOKENPQV(cToken) -> .T. se o token passa na camada PQ.
// Chamado pelos pontos de autenticacao ANTES do SELECT em GE2_TOK:
// token com assinatura adulterada morre aqui, sem I/O de banco.
// Regras:
//   off      -> sempre .T. (nao verifica; natives podem nem existir)
//   hybrid   -> token "base.sig" exige PQCVerify; token sem "." passa
//   enforce  -> exige "base.sig" com PQCVerify valido
User Function GEBSECTOKENPQV(cToken)
    Local cTok  := ""
    Local cMode := GBSPQMode()
    Local nDot  := 0
    Local cBase := ""
    Local cSig  := ""

    If cToken == Nil
        Return .F.
    EndIf
    cTok := AllTrim(cToken)
    If cTok == ""
        Return .F.
    EndIf
    If cMode == "off"
        Return .T.
    EndIf

    nDot := At(".", cTok)
    If nDot == 0
        // Token legado (64 hex, sem assinatura).
        Return (cMode == "hybrid")
    EndIf
    cBase := SubStr(cTok, 1, nDot - 1)
    cSig  := SubStr(cTok, nDot + 1)
    If Len(cBase) != 64 .Or. cSig == ""
        Return .F.
    EndIf
Return PQCVerify("geban-svc", cBase, cSig)

// GBSTokAleatorio() -> 64 hex de 2 UUID v4 (crypto/rand), ou "" se falhar.
Static Function GBSTokAleatorio()
    Local cU1 := UUIDRandom()
    Local cU2 := UUIDRandom()
    Local cTok := ""
    If ValType(cU1) == "C" .And. ValType(cU2) == "C"
        cTok := Lower(StrTran(AllTrim(cU1), "-", "") + StrTran(AllTrim(cU2), "-", ""))
    EndIf
    If Len(cTok) != 64
        cTok := ""
    EndIf
Return cTok

// GBSPQSigMode() -> "off" | "hybrid" | "enforce" via GEBAN_PQSIG_MODE.
// Controla a verificacao de X-PQ-Sig (assinatura ML-DSA-65 que o
// geban-proxy anexa em cada request proxy->backend). Default "off" --
// compativel com advplc < 5.1.1 (sem __HEADERS nos params).
Static Function GBSPQSigMode()
    Local cMode := Lower(AllTrim(GetEnv("GEBAN_PQSIG_MODE")))
    If cMode != "hybrid" .And. cMode != "enforce"
        cMode := "off"
    EndIf
Return cMode

// GBSNowUTC() -> epoch seconds UTC (sem depender de fuso local).
// DateTimeUTC(@a) devolve data/hora UTC; a subtracao Date-Date devolve
// o numero de dias (numerico) neste runtime.
Static Function GBSNowUTC()
    Local aUTC := {}
    Local nSec := 0
    DateTimeUTC(@aUTC)
    If Len(aUTC) < 2
        Return 0
    EndIf
    nSec := Val(SubStr(aUTC[2], 1, 2)) * 3600 + Val(SubStr(aUTC[2], 4, 2)) * 60 + Val(SubStr(aUTC[2], 7, 2))
Return (StoD(aUTC[1]) - StoD("19700101")) * 86400 + nSec

// GEBSECPQSIG(oReq) -> .T. se a requisicao passa na camada de
// assinatura de origem (X-PQ-Sig). O geban-proxy assina
// "METHOD\nPATH\nbodySHA256hex\nTS_UNIX" com a chave geban-proxy-svc;
// aqui a string e' remontada a partir dos metadados que o
// WSRestServer injeta nos params (advplc >= 5.1.1) e conferida com
// PQCVerify + janela de frescor de 300s contra replay.
// Regras (GBSPQSigMode):
//   off      -> sempre .T.
//   hybrid   -> header presente exige verificacao valida; ausente passa
//   enforce  -> exige header presente e valido (uso interno proxy-only)
User Function GEBSECPQSIG(oReq)
    Local cMode := GBSPQSigMode()
    Local oH    := Nil
    Local cSig  := ""
    Local cTS   := ""
    Local cAlg  := ""
    Local cMet  := ""
    Local cPth  := ""
    Local cHash := ""
    Local cPay  := ""
    Local nSkew := 0
    If cMode == "off"
        Return .T.
    EndIf
    If oReq == Nil
        Return .F.
    EndIf
    oH := oReq["__HEADERS"]
    If oH != Nil
        cSig := cValToChar(oH["X-PQ-SIG"])
        cTS  := cValToChar(oH["X-PQ-TS"])
        cAlg := cValToChar(oH["X-PQ-ALG"])
    EndIf
    If cSig == ""
        // Sem assinatura: passa em hybrid, reprova em enforce.
        Return (cMode == "hybrid")
    EndIf
    cMet  := cValToChar(oReq["__METHOD"])
    cPth  := cValToChar(oReq["__PATH"])
    cHash := cValToChar(oReq["__BODY_SHA256"])
    If cMet == "" .Or. cPth == "" .Or. cHash == "" .Or. cTS == ""
        Return .F.
    EndIf
    If cAlg != "" .And. cAlg != "ML-DSA-65"
        Return .F.
    EndIf
    // Frescor anti-replay: |now - ts| <= 300s.
    nSkew := GBSNowUTC() - Val(cTS)
    If nSkew < 0
        nSkew := -nSkew
    EndIf
    If nSkew > 300
        Return .F.
    EndIf
    cPay := cMet + Chr(10) + cPth + Chr(10) + cHash + Chr(10) + cTS
Return PQCVerify("geban-proxy-svc", cPay, cSig)
