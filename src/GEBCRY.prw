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
#include "GEBBOLIB.prw"
#include "GEBDB_CORE.prw"

/*/{Protheus.doc} GEBCRY
    Pagamento em crypto na frente de loja. O proprietario cadastra a wallet
    de cada moeda aceita (GCK1); na venda o valor em BRL e' convertido pela
    cotacao e o QR code e' montado no caixa (pdv.html).
    - GCK1 wallet: GCK1_MOEDA (BTC/ETH/XMR/USDC/USDT/XOTVS), GCK1_ENDERECO,
      GCK1_ATIVO.
    - GCK2 pagamento do cupom: moeda, endereco, BRL, quantidade crypto e a
      cotacao usada (auditoria; a segunda via mostra o detalhe).
    - Moedas: BTC bitcoin:, ETH ethereum:, XMR monero:, USDC/USDT ERC-20
      (ethereum:<contrato>/transfer?address=<wallet>&uint256=<qtd*1e6>),
      XOTVS xotvs:<endereco>?valor=<fatias> (1 XOTVS = 1e8 fatias).
    - Financeiro: o valor cai na conta GFN1 apontada por GE4 CRY_CONTA
      (o proprietario cadastra uma conta "CRIPTO" no financeiro).
    - Cotacao: CoinGecko simple/price, timeout GE4 CRY_TIMEOUT (15s).
      A venda em si busca a cotacao no servidor na hora do pagamento.
      Moedas sem id CoinGecko (XOTVS) usam a paridade manual GE4
      CRY_<MOEDA>_BRL (moeda comunitaria: o preco e' convencao local);
      sem parametro vale a paridade arbitrada 1 XOTVS = R$ 1,00
      (1 fatia = 1 centavo — lastro minimo pagavel).
    - XOTVS: o no consultado vem de GE4 CRY_XOTVS_NO (padrao o no publico
      https://xotvs.itmix.com.br); GEBCRYXCONF confere o pagamento nos
      UTXOs da wallet (mempool nao e' exposta: a tx aparece quando minerada,
      alvo ~60 s; firme com 6 confirmacoes).
    @type Modulo pagamentos crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/

// Cria as tabelas crypto no tenant corrente (idempotente).
User Function GEBCRYMIG()
    Local lOk := BOTAB("GCK1", "GCK1_MOEDA TEXT NOT NULL, GCK1_ENDERECO TEXT NOT NULL, GCK1_ATIVO TEXT NOT NULL", "GCK1_MOEDA")
    lOk := lOk .And. BOTAB("GCK2", "GCK2_CUPOM TEXT NOT NULL, GCK2_MOEDA TEXT NOT NULL, GCK2_ENDERECO TEXT NOT NULL, " + ;
        "GCK2_BRL NUMERIC(18,2) NOT NULL, GCK2_QTD NUMERIC(18,8) NOT NULL, GCK2_COT NUMERIC(18,8) NOT NULL", "GCK2_CUPOM")
Return lOk

/*/{Protheus.doc} GEBCRYMOEDAS
    Lista fechada de moedas aceitas: {moeda, id CoinGecko, contrato ERC-20}.
    Contrato "" = nao e' token (BTC/ETH/XMR/XOTVS). Id CoinGecko "" = moeda
    sem listagem (XOTVS): a cotacao vem do parametro GE4 CRY_<MOEDA>_BRL.
    @type Funcao utilitaria
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBCRYMOEDAS()
Return {{"BTC", "bitcoin", ""}, {"ETH", "ethereum", ""}, {"XMR", "monero", ""}, ;
    {"USDC", "usd-coin", "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48"}, ;
    {"USDT", "tether", "0xdAC17F958D2ee523a2206206994597C13D831ec7"}, ;
    {"XOTVS", "", ""}}

/*/{Protheus.doc} GEBCRYWAL
    Cadastra/altera a wallet de uma moeda. Endereco vazio desativa.
    @type Cadastro crypto
    @author Peder Munksgaard
    @since 26/11/2026
    @return {lOk, cMsg}
/*/
User Function GEBCRYWAL(cMoeda, cEndereco, cAtivo)
    Local cFil := FWxFilial("GCK1")
    cMoeda := Upper(BOCOL(cMoeda))
    cEndereco := BOCOL(cEndereco)
    If cMoeda == "" .Or. GEBCRYMOEDAPOS(cMoeda) == 0
        Return {.F., "moeda_invalida: BTC, ETH, XMR, USDC, USDT ou XOTVS"}
    EndIf
    // Endereco XOTVS = SHA-256 em hex minusculo (64 caracteres).
    If cMoeda == "XOTVS" .And. !(cEndereco == "") .And. !CryHex64(cEndereco)
        Return {.F., "endereco_invalido: XOTVS exige 64 hex"}
    EndIf
    If !(cAtivo == "N")
        cAtivo := "S"
    EndIf
    If cEndereco == ""
        cAtivo := "N"
    EndIf
    If !GEBCRYMIG()
        Return {.F., "falha_tabelas"}
    EndIf
    TCSqlExec("UPDATE GCK1 SET D_E_L_E_T_ = '*' WHERE GCK1_FILIAL = " + GEBDBQuote(cFil) + " AND GCK1_MOEDA = " + GEBDBQuote(cMoeda) + " AND D_E_L_E_T_ = ' '")
    TCSqlExec("INSERT INTO GCK1 (D_E_L_E_T_, GCK1_FILIAL, GCK1_MOEDA, GCK1_ENDERECO, GCK1_ATIVO) VALUES (' ', " + GEBDBQuote(cFil) + ", " + ;
        GEBDBQuote(cMoeda) + ", " + GEBDBQuote(cEndereco) + ", " + GEBDBQuote(cAtivo) + ")")
Return {.T., "wallet " + cMoeda + " gravada"}

/*/{Protheus.doc} GEBCRYWALLST
    Lista as wallets da filial (ativas primeiro).
    @type Consulta crypto
    @author Peder Munksgaard
    @since 26/11/2026
    @return {lOk, cMsg, aLinhas}
/*/
User Function GEBCRYWALLST()
    Local aHit := {}
    Local aLin := {{"moeda", "endereco", "ativo"}}
    Local nI := 0
    If !GEBCRYMIG()
        Return {.F., "falha_tabelas", {}}
    EndIf
    aHit := TCSqlQuery("SELECT GCK1_MOEDA AS M, GCK1_ENDERECO AS E, GCK1_ATIVO AS A FROM GCK1 WHERE GCK1_FILIAL = " + ;
        GEBDBQuote(FWxFilial("GCK1")) + " AND D_E_L_E_T_ = ' ' ORDER BY GCK1_MOEDA")
    For nI := 1 To Len(aHit)
        aAdd(aLin, {BOCOL(aHit[nI]:M), BOCOL(aHit[nI]:E), BOCOL(aHit[nI]:A)})
    Next nI
    BOREL(aLin)
Return {.T., "wallets_crypto", aLin}

/*/{Protheus.doc} GEBCRYCOT
    Cotacao BRL das moedas informadas (ou das que tem wallet ativa) via
    CoinGecko; moedas sem id na lista (XOTVS) usam a paridade manual
    GE4 CRY_<MOEDA>_BRL. Devolve {{moeda, brl}...}; {} se a API falhar
    ou nao houver rede/parametro.
    @type Consulta crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBCRYCOT(cMoedas)
    Local aMoedas := GEBCRYMOEDAS()
    Local aIds := {}
    Local aMap := {}
    Local cUrl := ""
    Local cResp := Nil
    Local oJ := Nil
    Local xErr := Nil
    Local oSub := Nil
    Local aRet := {}
    Local nI := 0
    Local cM := ""
    Local lQuero := .F.
    Local xV := Nil
    Local nPar := 0
    Local nTmo := Int(BOVAL(BOPARM("CRY_TIMEOUT", "15")))
    Local aHead := {"Accept: application/json"}

    If !GEBCRYMIG()
        Return {}
    EndIf
    // Quais moedas consultar: as pedidas ou as com wallet ativa.
    For nI := 1 To Len(aMoedas)
        cM := aMoedas[nI][1]
        lQuero := .F.
        If !(cMoedas == Nil) .And. !(cMoedas == "")
            lQuero := ("," + cM + ",") $ ("," + Upper(cValToChar(cMoedas)) + ",")
        Else
            lQuero := Len(TCSqlQuery("SELECT GCK1_MOEDA FROM GCK1 WHERE GCK1_FILIAL = " + GEBDBQuote(FWxFilial("GCK1")) + ;
                " AND GCK1_MOEDA = " + GEBDBQuote(cM) + " AND GCK1_ATIVO = 'S' AND D_E_L_E_T_ = ' '")) > 0
        EndIf
        If lQuero
            If aMoedas[nI][2] == ""
                // Sem listagem no CoinGecko: paridade combinada em GE4;
                // sem parametro vale a arbitrada 1 XOTVS = R$ 1,00.
                nPar := BOVAL(BOPARM("CRY_" + cM + "_BRL", "1"))
                If nPar > 0
                    aAdd(aRet, {cM, nPar})
                EndIf
            Else
                aAdd(aIds, aMoedas[nI][2])
                aAdd(aMap, cM)
            EndIf
        EndIf
    Next nI
    If Len(aIds) == 0
        Return aRet
    EndIf
    For nI := 1 To Len(aIds)
        cUrl := cUrl + Iif(nI > 1, ",", "") + aIds[nI]
    Next nI
    cResp := HttpQuote("https://api.coingecko.com/api/v3/simple/price?ids=" + cUrl + "&vs_currencies=brl", "GET", "", "", nTmo, aHead)
    If cResp == Nil .Or. BOCOL(cResp) == ""
        Return {}
    EndIf
    oJ := JsonObject():New()
    xErr := oJ:FromJson(BOSTR(cResp))
    If ValType(xErr) == "C"
        Return {}
    EndIf
    For nI := 1 To Len(aMap)
        oSub := oJ[aIds[nI]]
        If ValType(oSub) $ "OJ"
            xV := oSub["brl"]
            If xV == Nil
                xV := oSub["BRL"]
            EndIf
            If !(xV == Nil)
                aAdd(aRet, {aMap[nI], BOVAL(xV)})
            EndIf
        EndIf
    Next nI
Return aRet

/*/{Protheus.doc} GEBCRYQRCODE
    Monta o pagamento crypto: wallet ativa da moeda + cotacao BRL do valor.
    Devolve {lOk, cMsg, {cUri, cEndereco, nQtd, nCot, nAltNo}}; nAltNo e' a
    altura do no XOTVS na hora da previa (base p/ GEBCRYXCONF; 0 sem no ou
    nas demais moedas).
    @type Operacao crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBCRYQRCODE(cMoeda, nBRL)
    Local aWal := {}
    Local aCot := {}
    Local nCot := 0
    Local nQtd := 0
    Local cUri := ""
    Local cContrato := ""
    Local nDec := 0
    cMoeda := Upper(BOCOL(cMoeda))
    nBRL := Round(BOVAL(nBRL), 2)
    If GEBCRYMOEDAPOS(cMoeda) == 0
        Return {.F., "moeda_invalida: BTC, ETH, XMR, USDC, USDT ou XOTVS", {}}
    EndIf
    If nBRL <= 0
        Return {.F., "valor_invalido", {}}
    EndIf
    If !GEBCRYMIG()
        Return {.F., "falha_tabelas", {}}
    EndIf
    aWal := TCSqlQuery("SELECT GCK1_ENDERECO AS E FROM GCK1 WHERE GCK1_FILIAL = " + GEBDBQuote(FWxFilial("GCK1")) + ;
        " AND GCK1_MOEDA = " + GEBDBQuote(cMoeda) + " AND GCK1_ATIVO = 'S' AND D_E_L_E_T_ = ' '")
    If Len(aWal) == 0
        Return {.F., "wallet_nao_cadastrada: " + cMoeda, {}}
    EndIf
    aCot := GEBCRYCOT(cMoeda)
    If Len(aCot) == 0
        Return {.F., "cotacao_indisponivel: tente de novo em instantes", {}}
    EndIf
    nCot := BOVAL(aCot[1][2])
    If nCot <= 0
        Return {.F., "cotacao_invalida", {}}
    EndIf
    nQtd := Round(nBRL / nCot, 8)
    If nQtd <= 0
        Return {.F., "valor_muito_pequeno_para_a_moeda", {}}
    EndIf
    cContrato := BOCOL(GEBCRYMOEDAS()[GEBCRYMOEDAPOS(cMoeda)][3])
    If cMoeda == "XOTVS"
        // QR da carteira XOTVS (qr.js): xotvs:<endereco>?valor=<fatias>;
        // a regex da carteira aceita ate 17 digitos de valor.
        If Round(nQtd * 100000000, 0) > 99999999999999999
            Return {.F., "valor_acima_do_limite_xotvs: a carteira aceita ate 17 digitos de fatias", {}}
        EndIf
        cUri := "xotvs:" + BOCOL(aWal[1]:E) + "?valor=" + BONUM(Round(nQtd * 100000000, 0), 0)
    ElseIf cContrato == ""
        If cMoeda == "BTC"
            cUri := "bitcoin:" + BOCOL(aWal[1]:E) + "?amount=" + cValToChar(nQtd)
        ElseIf cMoeda == "ETH"
            cUri := "ethereum:" + BOCOL(aWal[1]:E) + "?value=" + cValToChar(nQtd)
        Else
            cUri := "monero:" + BOCOL(aWal[1]:E) + "?tx_amount=" + cValToChar(nQtd)
        EndIf
    Else
        // ERC-20 (USDC/USDT): EIP-681 transfer?address=&uint256= (6 decimais).
        nDec := 1000000
        cUri := "ethereum:" + cContrato + "/transfer?address=" + BOCOL(aWal[1]:E) + "&uint256=" + BONUM(nQtd * nDec, 0)
    EndIf
Return {.T., "pagamento " + cMoeda, {cUri, BOCOL(aWal[1]:E), nQtd, nCot, Iif(cMoeda == "XOTVS", Max(GEBCRYXSTATUS(), 0), 0)}}

/*/{Protheus.doc} GEBCRYPAGA
    Grava o pagamento crypto do cupom em GCK2 (auditoria/segunda via).
    @type Operacao crypto
    @author Peder Munksgaard
    @since 26/11/2026
/*/
User Function GEBCRYPAGA(cCupom, cMoeda, cEndereco, nBRL, nQtd, nCot)
    If !GEBCRYMIG()
        Return {.F., "falha_tabelas"}
    EndIf
    TCSqlExec("INSERT INTO GCK2 (D_E_L_E_T_, GCK2_FILIAL, GCK2_CUPOM, GCK2_MOEDA, GCK2_ENDERECO, GCK2_BRL, GCK2_QTD, GCK2_COT) VALUES (' ', " + ;
        GEBDBQuote(FWxFilial("GCK2")) + ", " + GEBDBQuote(Upper(BOCOL(cCupom))) + ", " + GEBDBQuote(Upper(BOCOL(cMoeda))) + ", " + ;
        GEBDBQuote(BOCOL(cEndereco)) + ", " + BONUM(BOVAL(nBRL), 2) + ", " + BONUM(BOVAL(nQtd), 8) + ", " + BONUM(BOVAL(nCot), 8) + ")")
Return {.T., "pago " + Upper(BOCOL(cMoeda)) + " registrado"}

/*/{Protheus.doc} GEBCRYPAGOS
    Pagamentos crypto de um cupom (para a segunda via).
    @type Consulta crypto
    @author Peder Munksgaard
    @since 26/11/2026
    @return {lOk, cMsg, aLinhas}
/*/
User Function GEBCRYPAGOS(cCupom)
    Local aHit := {}
    Local aLin := {{"moeda", "endereco", "brl", "quantidade", "cotacao"}}
    Local nI := 0
    cCupom := Upper(BOCOL(cCupom))
    If !GEBCRYMIG()
        Return {.F., "falha_tabelas", {}}
    EndIf
    aHit := TCSqlQuery("SELECT GCK2_MOEDA AS M, GCK2_ENDERECO AS E, GCK2_BRL AS B, GCK2_QTD AS Q, GCK2_COT AS C FROM GCK2 " + ;
        "WHERE GCK2_FILIAL = " + GEBDBQuote(FWxFilial("GCK2")) + " AND GCK2_CUPOM = " + GEBDBQuote(cCupom) + " AND D_E_L_E_T_ = ' '")
    For nI := 1 To Len(aHit)
        aAdd(aLin, {BOCOL(aHit[nI]:M), BOCOL(aHit[nI]:E), BOVAL(aHit[nI]:B), BOVAL(aHit[nI]:Q), BOVAL(aHit[nI]:C)})
    Next nI
    BOREL(aLin)
Return {.T., "pagamentos_" + cCupom, aLin}

// Posicao da moeda na lista fechada (0 = invalida).
Static Function GEBCRYMOEDAPOS(cMoeda)
    Local aM := GEBCRYMOEDAS()
    Local nI := 0
    For nI := 1 To Len(aM)
        If aM[nI][1] == cMoeda
            Return nI
        EndIf
    Next nI
Return 0

/*/{Protheus.doc} GEBCRYCFG
    Configura a paridade XOTVS (R$ por 1 XOTVS, GE4 CRY_XOTVS_BRL) e a URL
    do no consultado na confirmacao de pagamento (GE4 CRY_XOTVS_NO; vazio
    mantem a vigente/padrao). Moeda comunitaria: a paridade e' convencao
    do comerciante com a comunidade, nao preco de mercado.
    @type Configuracao crypto
    @author Peder Munksgaard
    @since 08/12/2026
    @return {lOk, cMsg}
/*/
User Function GEBCRYCFG(nBRL, cNo)
    If !(BOVAL(nBRL) > 0)
        Return {.F., "paridade_invalida: informe R$/XOTVS > 0"}
    EndIf
    BOSETPARM("CRY_XOTVS_BRL", BONUM(BOVAL(nBRL), 8))
    If !(AllTrim(BOCOL(cNo)) == "")
        BOSETPARM("CRY_XOTVS_NO", AllTrim(BOCOL(cNo)))
    EndIf
Return {.T., "xotvs configurado: 1 XOTVS = R$ " + BONUM(BOVAL(nBRL), 2)}

/*/{Protheus.doc} GEBCRYXNO
    URL base do no XOTVS (GE4 CRY_XOTVS_NO, padrao o no publico), sem
    barra final.
    @type Consulta crypto
    @author Peder Munksgaard
    @since 08/12/2026
/*/
User Function GEBCRYXNO()
    Local cNo := AllTrim(BOPARM("CRY_XOTVS_NO", "https://xotvs.itmix.com.br"))
    If Right(cNo, 1) == "/"
        cNo := Left(cNo, Len(cNo) - 1)
    EndIf
Return cNo

/*/{Protheus.doc} GEBCRYXSTATUS
    Altura do topo do no XOTVS (GET /status); -1 se o no nao responder.
    @type Consulta crypto
    @author Peder Munksgaard
    @since 08/12/2026
/*/
User Function GEBCRYXSTATUS()
    Local nTmo := Int(BOVAL(BOPARM("CRY_TIMEOUT", "15")))
    Local cResp := HttpQuote(GEBCRYXNO() + "/status", "GET", "", "", nTmo, {"Accept: application/json"})
    Local oJ := Nil
    Local xErr := Nil
    Local nAlt := -1
    If !(cResp == Nil) .And. !(BOCOL(cResp) == "")
        oJ := JsonObject():New()
        xErr := oJ:FromJson(BOSTR(cResp))
        If !(ValType(xErr) == "C") .And. !(oJ["altura"] == Nil)
            nAlt := Int(BOVAL(oJ["altura"]))
        EndIf
    EndIf
Return nAlt

/*/{Protheus.doc} GEBCRYXCONF
    Confere um pagamento XOTVS no no configurado (GE4 CRY_XOTVS_NO):
    procura nos UTXOs do endereco uma saida com valor >= nFatias minerada
    na altura >= nDesde (capture a altura na previa — elemento 5 do
    GEBCRYQRCODE). Devolve {lOk, cMsg, {lDet, cTxid, nFatias, nAltura,
    nConf, nTopo, lIncerto}}: lDet = pagamento detectado (>= 1
    confirmacao); firme com nConf >= 6; lIncerto = sem altura base, o
    caixa confere na carteira. A mempool nao e' exposta pelo no: a tx so'
    aparece quando minerada (alvo ~60 s).
    @type Consulta crypto
    @author Peder Munksgaard
    @since 08/12/2026
/*/
User Function GEBCRYXCONF(cEndereco, nFatias, nDesde)
    Local nTmo := Int(BOVAL(BOPARM("CRY_TIMEOUT", "15")))
    Local cResp := Nil
    Local oJ := Nil
    Local xErr := Nil
    Local cUtxos := ""
    Local aIt := {}
    Local aU := {}
    Local nI := 0
    Local nTopo := 0
    Local nConf := 0
    Local nVal := 0
    Local nAlt := 0
    Local lDet := .F.
    Local cTxid := ""
    cEndereco := Lower(AllTrim(BOCOL(cEndereco)))
    nFatias := BOVAL(nFatias)
    nDesde := BOVAL(nDesde)
    If !CryHex64(cEndereco)
        Return {.F., "endereco_invalido: XOTVS exige 64 hex", {}}
    EndIf
    If !(nFatias > 0)
        Return {.F., "valor_invalido: fatias > 0", {}}
    EndIf
    nTopo := GEBCRYXSTATUS()
    If nTopo < 0
        Return {.F., "no_xotvs_indisponivel: confira na carteira", {}}
    EndIf
    cResp := HttpQuote(GEBCRYXNO() + "/utxos/" + cEndereco, "GET", "", "", nTmo, {"Accept: application/json"})
    If cResp == Nil .Or. BOCOL(cResp) == ""
        Return {.F., "no_xotvs_indisponivel: confira na carteira", {}}
    EndIf
    oJ := JsonObject():New()
    xErr := oJ:FromJson(BOSTR(cResp))
    If ValType(xErr) == "C"
        Return {.F., "resposta_invalida_do_no", {}}
    EndIf
    cUtxos := BOSTR(oJ["utxos"])
    aIt := StrTokArr(cUtxos, ",")
    For nI := 1 To Len(aIt)
        aU := StrTokArr(aIt[nI], ":")
        If Len(aU) >= 4 .And. BOVAL(aU[3]) >= nFatias .And. Int(BOVAL(aU[4])) >= nDesde
            lDet := .T.
            cTxid := BOCOL(aU[1])
            nVal := BOVAL(aU[3])
            nAlt := Int(BOVAL(aU[4]))
            nConf := nTopo - nAlt + 1
            Exit
        EndIf
    Next nI
Return {.T., Iif(lDet, "pagamento_detectado", "aguardando_mineracao"), ;
    {lDet, cTxid, nVal, nAlt, nConf, nTopo, (nDesde <= 0)}}

// Endereco XOTVS: 64 hex minusculo (SHA-256 da chave publica).
Static Function CryHex64(cEnd)
    Local nI := 0
    Local cCh := ""
    If !(Len(cEnd) == 64)
        Return .F.
    EndIf
    For nI := 1 To 64
        cCh := SubStr(cEnd, nI, 1)
        If !((cCh >= "0" .And. cCh <= "9") .Or. (cCh >= "a" .And. cCh <= "f") .Or. (cCh >= "A" .And. cCh <= "F"))
            Return .F.
        EndIf
    Next nI
Return .T.
