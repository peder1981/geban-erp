#include "totvs.ch"
#include "../../src/GEBDB_CORE.prw"
#include "../../src/GEBDB_TENANT.prw"
#include "../../src/GEBFIL_MIG.prw"
User Function MIGX2()
    Local lOk := .T.
    If !GEBDBConecta()
        ConOut("MIGX2: sem conexao")
        Return .F.
    EndIf
    If !GEBDBSetTenant("99")
        ConOut("MIGX2: falha no tenant 99")
        Return .F.
    EndIf
    lOk := GEFFILMIG()
    ConOut("MIGX2 GEFFILMIG => " + IIf(lOk, "OK", "FAIL"))
Return lOk
