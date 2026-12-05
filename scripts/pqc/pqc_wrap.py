"""
pqc_wrap.py — wrapper Python dos natives PQ do X-Polio (advplc >= 5.1.0).

Assina/verifica via `advplc run pqc_cli.prw` (env-driven). Chaves ficam
em ~/.advpp/keys/ no formato v2 cifrado; a passphrase vem de
<NOME>_PQ_PASS ou ADVPP_PQ_PASS no ambiente do processo chamador.

Custo por chamada: ~300ms (boot VM + unlock Argon2id). Por isso o verify
cacheia resultados POSITIVOS (mesmo token repete por dias — sessões);
assinatura não é cacheada (cada payload é novo). Hot path não paga spawn:
a primeira verificação de um token paga ~300ms, as seguintes ~0.

Uso:
    from pqc_wrap import pqc_sign, pqc_verify, pqc_pubfpr
    sig = pqc_sign("geban-svc", payload)          # -> b64 | ""
    ok  = pqc_verify("geban-svc", payload, sig)   # -> bool
"""

import os
import subprocess
import threading

ADVPLC = os.getenv("ADVPLC_BIN", "/usr/local/bin/advplc")
PQC_CLI = os.getenv("PQC_CLI_PRW", os.path.join(os.path.dirname(__file__), "pqc_cli.prw"))
PQC_TIMEOUT = float(os.getenv("PQC_TIMEOUT", "30"))

_verify_cache = {}
_cache_lock = threading.Lock()
_CACHE_MAX = 1024


def _run(op: str, ref: str, payload: str = "", sig: str = "") -> str:
    env = dict(os.environ)
    env["PQC_OP"] = op
    env["PQC_REF"] = ref
    env["PQC_PAYLOAD"] = payload
    env["PQC_SIG"] = sig
    try:
        r = subprocess.run(
            [ADVPLC, "run", PQC_CLI],
            env=env, capture_output=True, text=True, timeout=PQC_TIMEOUT,
        )
    except Exception:
        return ""
    if r.returncode != 0 or not r.stdout.strip():
        return ""
    return r.stdout.strip().splitlines()[-1]


def pqc_sign(ref: str, payload: str) -> str:
    """Assina payload com a chave ref -> assinatura base64, ou "" em falha."""
    return _run("sign", ref, payload)


def pqc_verify(ref: str, payload: str, sig: str) -> bool:
    """Verifica assinatura; resultados positivos ficam em cache."""
    key = (ref, payload, sig)
    with _cache_lock:
        if _verify_cache.get(key):
            return True
    ok = _run("verify", ref, payload, sig) == "true"
    if ok:
        with _cache_lock:
            if len(_verify_cache) < _CACHE_MAX:
                _verify_cache[key] = True
    return ok


def pqc_pubfpr(ref: str) -> str:
    """Fingerprint sha3-256 da chave pública ref."""
    return _run("pubfpr", ref)
