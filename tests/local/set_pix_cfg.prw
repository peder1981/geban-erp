#include "totvs.ch"
#include "../../src/GEBDB_CORE.prw"
#include "../../src/GEBDB_TENANT.prw"
#include "../../src/GEBBOLIB.prw"
User Function SETPIXC()
    GEBDBConecta()
    If !GEBDBSetTenant("99")
        Return .F.
    EndIf
    BOSETPARM("LOJ_PIX_CHAVE", "geban@pix.demo")
    BOSETPARM("LOJ_PIX_NOME", "GEBAN DEMO LTDA")
    BOSETPARM("LOJ_PIX_CIDADE", "SAO PAULO")
    ConOut("PIX cfg: " + BOPARM("LOJ_PIX_CHAVE","?") + " | " + BOPARM("LOJ_PIX_NOME","?") + " | " + BOPARM("LOJ_PIX_CIDADE","?"))
Return .T.
