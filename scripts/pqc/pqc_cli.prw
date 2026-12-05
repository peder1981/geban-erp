// Decomplexus (GEBAN-ERP) - driver CLI dos natives PQC* (advplc >= 5.1.0)
// para consumo por processos nao-AdvPL (Python, shell).
//
// Uso: advplc run pqc_cli.prw  com variaveis de ambiente:
//   PQC_OP      = "sign" | "verify" | "pubfpr"
//   PQC_REF     = nome da chave em ~/.advpp/keys/ (verify tambem aceita
//                 file:... ou JSON de certificado v2 inline)
//   PQC_PAYLOAD = payload (string crua)
//   PQC_SIG     = assinatura base64 (op verify)
//   <NOME>_PQ_PASS ou ADVPP_PQ_PASS = passphrase da chave v2
//
// Saida (ultima linha do stdout):
//   sign   -> assinatura base64 (vazio em falha)
//   verify -> "true" | "false"
//   pubfpr -> fingerprint sha3-256:... (vazio em falha)
//
// Custo por invocacao: boot da VM + Argon2id do unlock da chave (~300ms).
// Chamadores devem cachear resultados de verify (ver pqc_wrap.py).
#include "totvs.ch"

User Function Main()
    Local cOp      := Lower(AllTrim(GetEnv("PQC_OP")))
    Local cRef     := AllTrim(GetEnv("PQC_REF"))
    Local cPayload := GetEnv("PQC_PAYLOAD")
    Local cSig     := GetEnv("PQC_SIG")

    Do Case
        Case cOp == "sign"
            ConOut(PQCSign(cRef, cPayload))
        Case cOp == "verify"
            If PQCVerify(cRef, cPayload, cSig)
                ConOut("true")
            Else
                ConOut("false")
            EndIf
        Case cOp == "pubfpr"
            ConOut(PQCPubFpr(cRef))
        Otherwise
            ConOut("ERRO: PQC_OP invalido ou ausente (" + cOp + ")")
    EndCase
Return
