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

/*/{Protheus.doc} GEBPIX
    PIX — geracao de BR Code (EMV Merchant Presented Mode) conforme o
    "Manual de Padroes para Iniciacao do PIX" do BACEN. O payload e' a
    "linha digitavel" do PIX copia-e-cola; o mesmo texto alimenta o QR
    (renderizado no pdv.html pelo qrcode-generator vendado).
    Layout: campos TLV ID(2)+LEN(2)+VALOR, CRC16-CCITT (poly 0x1021,
    init 0xFFFF) sobre tudo ate "6304".
    Config (GE4): LOJ_PIX_CHAVE (obrigatoria), LOJ_PIX_NOME (<=25,
    ASCII), LOJ_PIX_CIDADE (<=15, ASCII).
    @type Modulo PIX
    @author Peder Munksgaard
    @since 28/11/2026
/*/
User Function GEBPIXBRCODE(cChave, nValor, cTxid)
    Local cPayload := ""
    Local cMAI     := ""
    Local cAd      := ""
    Local cNome    := ""
    Local cCidade  := ""
    Local cAmt     := ""

    If cChave == Nil .Or. AllTrim(cChave) == ""
        Return {.F., "chave_pix_vazia", ""}
    EndIf
    cChave := AllTrim(cChave)
    If cTxid == Nil .Or. AllTrim(cTxid) == ""
        cTxid := "***"
    EndIf
    cTxid := PixAscii(Upper(AllTrim(cTxid)), 25)
    cNome := PixAscii(Upper(AllTrim(BOPARM("LOJ_PIX_NOME", "DECOMPLEXUS"))), 25)
    cCidade := PixAscii(Upper(AllTrim(BOPARM("LOJ_PIX_CIDADE", "SAO PAULO"))), 15)

    // Merchant Account Information (ID 26): GUI fixa + chave
    cMAI := PixEMV("00", "br.gov.bcb.pix") + PixEMV("01", cChave)

    cPayload := PixEMV("00", "01")                  // payload format
    cPayload += PixEMV("26", cMAI)                  // merchant account
    cPayload += PixEMV("52", "0000")                // MCC (nao categorizado)
    cPayload += PixEMV("53", "986")                 // moeda BRL
    If nValor != Nil .And. nValor > 0
        cAmt := PixValor(nValor)
        cPayload += PixEMV("54", cAmt)              // valor da transacao
    EndIf
    cPayload += PixEMV("58", "BR")
    cPayload += PixEMV("59", cNome)
    cPayload += PixEMV("60", cCidade)
    cAd := PixEMV("05", cTxid)                      // txid unico p/ conciliacao
    cPayload += PixEMV("62", cAd)
    cPayload += "6304"
    cPayload += Upper(PixHex(PixCRC16(cPayload), 4))
Return {.T., "brcode_ok", cPayload}

/*/{Protheus.doc} PixEMV
    Monta um campo TLV do BR Code: ID + LEN(2) + valor.
/*/
Static Function PixEMV(cId, cVal)
Return cId + StrZero(Len(cVal), 2) + cVal

/*/{Protheus.doc} PixValor
    Valor no formato do campo 54: decimal com ponto, sem milhar.
/*/
Static Function PixValor(nV)
    Local nInt := Int(nV)
    Local nCent := Int(Round((nV - nInt) * 100, 0))
    If nCent >= 100
        nInt += 1
        nCent := 0
    EndIf
Return AllTrim(Str(nInt)) + "." + StrZero(nCent, 2)

/*/{Protheus.doc} PixAscii
    Sanitiza para o conjunto aceito nos campos textuais do BR Code:
    A-Z, 0-9 e espaco -- acentos viram a letra base, demais chars caem.
    O runtime e' UTF-8: Chr(n) de letra acentuada gera sequencia
    multibyte, entao a transliteracao usa StrTran sobre o caractere
    completo ANTES do filtro byte-a-byte (mesmo padrao de GEBDFETXT);
    o loop byte-a-byte anterior perdia as letras acentuadas ("SAO"
    virava "SO" no BR Code).
/*/
Static Function PixAscii(cTxt, nMax)
    Local cOut := ""
    Local cCh := ""
    Local nI := 0
    Local nJ := 0
    Local aMap := {{192, 198, "A"}, {199, 199, "C"}, {200, 203, "E"}, {204, 207, "I"}, {209, 209, "N"}, {210, 214, "O"}, {216, 216, "O"}, ;
        {217, 220, "U"}, {221, 221, "Y"}, {224, 230, "A"}, {231, 231, "C"}, {232, 235, "E"}, {236, 239, "I"}, {241, 241, "N"}, ;
        {242, 246, "O"}, {248, 248, "O"}, {249, 252, "U"}, {253, 253, "Y"}, {255, 255, "Y"}}
    If cTxt == Nil
        Return ""
    EndIf
    cTxt := Upper(BOSTR(cTxt))
    For nI := 1 To Len(aMap)
        For nJ := aMap[nI][1] To aMap[nI][2]
            cTxt := StrTran(cTxt, Chr(nJ), aMap[nI][3])
        Next nJ
    Next nI
    For nI := 1 To Len(cTxt)
        cCh := SubStr(cTxt, nI, 1)
        If (cCh >= "A" .And. cCh <= "Z") .Or. (cCh >= "0" .And. cCh <= "9") .Or. cCh == " " .Or. cCh == "*" .Or. cCh == "-" .Or. cCh == "@"
            cOut += cCh
        EndIf
    Next nI
Return Left(cOut, nMax)

/*/{Protheus.doc} PixCRC16
    CRC16-CCITT (polinomio 0x1021, init 0xFFFF, sem reflexao) exigido
    pelo campo 63 do BR Code. Implementado em aritmetica pura — o
    runtime nao expoe operadores bitwise (XOR via PixXOR).
    Referencia de validacao: payload "000201" => CRC p/ string cheia.
/*/
Static Function PixCRC16(cStr)
    Local nCrc := 65535
    Local nI := 0
    Local nB := 0
    Local nByte := 0
    For nI := 1 To Len(cStr)
        nByte := Asc(SubStr(cStr, nI, 1))
        nCrc := PixXOR(nCrc, nByte * 256)
        For nB := 1 To 8
            If nCrc >= 32768
                nCrc := PixXOR(nCrc * 2 - 65536, 4129)
            Else
                nCrc := nCrc * 2
            EndIf
        Next nB
    Next nI
Return nCrc

/*/{Protheus.doc} PixXOR
    XOR de dois inteiros de 16 bits por decomposicao binaria
    (substitui o operador bitwise inexistente).
/*/
Static Function PixXOR(nA, nB)
    Local nR := 0
    Local nP := 1
    Local nI := 0
    For nI := 1 To 16
        If (nA % 2) != (nB % 2)
            nR += nP
        EndIf
        nA := Int(nA / 2)
        nB := Int(nB / 2)
        nP := nP * 2
    Next nI
Return nR

/*/{Protheus.doc} PixHex
    Inteiro -> hex sem prefixo, com nDig digitos (preenche com 0).
/*/
Static Function PixHex(nNum, nDig)
    Local cHex := "0123456789abcdef"
    Local cOut := ""
    Local nN := nNum
    Do While nN > 0
        cOut := SubStr(cHex, (nN % 16) + 1, 1) + cOut
        nN := Int(nN / 16)
    EndDo
    Do While Len(cOut) < nDig
        cOut := "0" + cOut
    EndDo
Return cOut
