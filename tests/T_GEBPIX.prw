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
#include "../src/GENUC_MIG.prw"
#include "../src/_init.prw"
#include "../src/GEBBOLIB.prw"
#include "../src/GEBPIX.prw"

/*/{Protheus.doc} T_GEBPIX
    PIX (src/GEBPIX.prw): BR Code EMV Merchant Presented Mode conforme
    o Manual de Padroes para Iniciacao do PIX (BACEN). Cobre:
    - rejeicao de chave vazia/nil
    - CRC16-CCITT contra o vetor canonico "123456789" = 0x29B1
      (referencia independente de catalogo CRC, nao da propria impl.)
    - payload completo byte-a-byte contra vetores calculados por
      implementacao independente (Python binascii.crc_hqx init 0xFFFF)
    - formatacao do valor (campo 54): centavos, arredondamento 0.999
    - sanitizacao ASCII de txid/nome/cidade (acentos, chars invalidos)
    - defaults de configuracao GE4 e override via BOSETPARM
    Schema descartavel test_gebpix.
    @type Teste automatizado
    @since 19/12/2026
    @return .T. se todos os asserts passarem
/*/
User Function T_GEBPIX()
    Local lOk := .T.
    Local aR := {}
    Local cP := ""

    If !GEBDBConecta()
        ConOut("T_GEBPIX FAIL (GEBDBConecta)")
        Return .F.
    EndIf
    TCSqlExec("DROP SCHEMA IF EXISTS test_gebpix CASCADE")
    TCSqlExec("CREATE SCHEMA test_gebpix")
    TCSqlExec("SET search_path TO test_gebpix")
    lOk := Chk(GENMIG(), "mig nucleus", lOk)
    ConOut("=== T_GEBPIX ===")

    // 1. Chave obrigatoria.
    aR := GEBPIXBRCODE("", 1.00, "X")
    lOk := Chk(!aR[1] .And. aR[2] == "chave_pix_vazia", "chave vazia", lOk)
    aR := GEBPIXBRCODE(Nil, 1.00, "X")
    lOk := Chk(!aR[1] .And. aR[2] == "chave_pix_vazia", "chave nil", lOk)

    // 2. CRC16-CCITT: vetor canonico de catalogo ("123456789" -> 0x29B1 = 10673).
    lOk := Chk(PixCRC16("123456789") == 10673, "crc16 vetor canonico", lOk)

    // 3. Payload byte-a-byte (vetores de implementacao independente).
    aR := GEBPIXBRCODE("fulano@exemplo.com", 1.00, "")
    lOk := Chk(aR[1] .And. aR[2] == "brcode_ok", "v1 retorno", lOk)
    cP := "00020126400014br.gov.bcb.pix0118fulano@exemplo.com52040000530398654041.005802BR5911DECOMPLEXUS6009SAO PAULO62070503***6304C236"
    lOk := Chk(aR[3] == cP, "v1 payload chave email valor 1.00 txid default", lOk)

    aR := GEBPIXBRCODE("+5511999999999", 0, "CUPOM123")
    cP := "00020126360014br.gov.bcb.pix0114+55119999999995204000053039865802BR5911DECOMPLEXUS6009SAO PAULO62120508CUPOM1236304EF7B"
    lOk := Chk(aR[1] .And. aR[3] == cP, "v2 sem valor txid CUPOM123", lOk)

    aR := GEBPIXBRCODE("fulano@exemplo.com", 1234.56, "ABC-1")
    cP := "00020126400014br.gov.bcb.pix0118fulano@exemplo.com52040000530398654071234.565802BR5911DECOMPLEXUS6009SAO PAULO62090505ABC-163040926"
    lOk := Chk(aR[1] .And. aR[3] == cP, "v3 valor 1234.56 txid ABC-1", lOk)

    // 4. Campo 54: arredondamento de centavos (0.999 -> 1.00, carry p/ inteiro).
    aR := GEBPIXBRCODE("fulano@exemplo.com", 0.999, "R1")
    lOk := Chk(aR[1] .And. At("54041.00", aR[3]) > 0, "valor 0.999 vira 1.00", lOk)
    aR := GEBPIXBRCODE("fulano@exemplo.com", 10.5, "R2")
    lOk := Chk(aR[1] .And. At("540510.50", aR[3]) > 0, "valor 10.5 vira 10.50", lOk)
    // Valor negativo/zero: campo 54 omitido.
    aR := GEBPIXBRCODE("fulano@exemplo.com", -5, "R3")
    lOk := Chk(aR[1] .And. At("54", aR[3]) == 0, "valor negativo omite 54", lOk)

    // 5. Sanitizacao ASCII: acentos viram letra base; invalidos caem; trunca.
    lOk := Chk(PixAscii("S" + Chr(195) + "O PAULO", 15) == "SAO PAULO", "ascii acento A-til", lOk)
    lOk := Chk(PixAscii("A#B$C%", 25) == "ABC", "ascii invalidos caem", lOk)
    lOk := Chk(Len(PixAscii("ABCDEFGHIJKLMNOPQRSTUVWXYZ123456", 25)) == 25, "ascii trunca 25", lOk)
    // txid minusculo vira maiusculo; chars invalidos caem.
    aR := GEBPIXBRCODE("fulano@exemplo.com", 1.00, "abc-def")
    lOk := Chk(aR[1] .And. At("0507ABC-DEF", aR[3]) > 0, "txid upper sanitizado", lOk)

    // 6. Config GE4: override de nome/cidade reflete no payload.
    BOSETPARM("LOJ_PIX_NOME", "MINHA LOJA")
    BOSETPARM("LOJ_PIX_CIDADE", "CURITIBA")
    aR := GEBPIXBRCODE("fulano@exemplo.com", 2.00, "CFG")
    lOk := Chk(aR[1] .And. At("5910MINHA LOJA", aR[3]) > 0, "nome custom no payload", lOk)
    lOk := Chk(aR[1] .And. At("6008CURITIBA", aR[3]) > 0, "cidade custom no payload", lOk)
    // Nome com acento: sanitizado dentro do BR Code.
    BOSETPARM("LOJ_PIX_NOME", "S" + Chr(195) + "O JOS" + Chr(201) + " LTDA")
    aR := GEBPIXBRCODE("fulano@exemplo.com", 2.00, "CFG2")
    lOk := Chk(aR[1] .And. At("SAO JOSE LTDA", aR[3]) > 0, "nome acentuado sanitizado", lOk)

    // 7. Estrutura: campos na ordem regulamentar e terminador 6304+CRC.
    aR := GEBPIXBRCODE("fulano@exemplo.com", 1.00, "ORD")
    lOk := Chk(At("00020126", aR[3]) == 1, "inicio 00+26", lOk)
    lOk := Chk(At("52040000", aR[3]) < At("5303986", aR[3]), "mcc antes de moeda", lOk)
    lOk := Chk(At("5802BR", aR[3]) < At("59", aR[3]), "pais antes de nome", lOk)
    lOk := Chk(SubStr(aR[3], Len(aR[3]) - 7, 4) == "6304", "terminador 6304+crc", lOk)

    TCSqlExec("SET search_path TO test_gebpix")
    TCSqlExec("DROP SCHEMA IF EXISTS test_gebpix CASCADE")

    If lOk
        ConOut("T_GEBPIX PASS")
    Else
        ConOut("T_GEBPIX FAIL")
    EndIf
Return lOk

Static Function Chk(lCond, cMsg, lOk)
    If lCond
        ConOut("  OK " + cMsg)
    Else
        ConOut("  FAIL " + cMsg)
    EndIf
Return lCond .And. lOk
