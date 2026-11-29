# Decomplexus — Gestão empresarial, desembaraçada — Pacote Windows all-in-one

Instalador único para Windows 10/11 que leva **tudo** para a máquina
do estabelecimento: runtime AdvPP, interface web, API REST, PostgreSQL
embarcado e agendador de rotinas. Não exige administrador nem
conhecimento técnico — depois de instalar, o Decomplexus abre no navegador.

## O que o instalador faz

`geban-setup.exe` instala em `%LOCALAPPDATA%\Decomplexus` (por usuário):

| Componente | Origem |
|---|---|
| `advplc.exe` | build Windows do repo AdvPP (`cmd/advplc`, **>= 4.11.0**) |
| `geban-launcher.exe` | `launcher/` — bootstrap em Go (stdlib) |
| `geban-proxy.exe` | `scripts/geban-proxy` — porta única same-origin |
| `geban-periferico.exe` | opcional — agente PDV (`pdv/build-pdv-agent.sh`) |
| `src/`, `public/` | fontes X-Polio do ERP |
| `pg/` | binários PostgreSQL 16 Windows (EDB, só `bin/lib/share`) |
| `periferico/` | serviço de periféricos + config padrão |

Portas na máquina do cliente (todas localhost):

| Porta | Serviço |
|---|---|
| **8081** | `geban-proxy` — entrada única: ERP, `/pdv`, `/api/*`, `/pdv/ws` |
| 8082 | `advplc serve` — TUI do ERP (backend do proxy) |
| 8090 | `advplc run GEBWEB` — API REST + PDV web (backend do proxy) |
| 9100 | `geban-periferico` — WebSocket de periféricos (se instalado) |
| 5432 | PostgreSQL embarcado |

Na primeira execução, `geban-launcher.exe`:

1. roda `initdb` no PostgreSQL embarcado (senha gerada aleatoriamente);
2. cria a role/banco da aplicação;
3. sobe `advplc serve src/GEBTUI.prw` (:8082), `advplc run
   src/GEBWEB.prw` (:8090), `geban-periferico.exe` (:9100, se presente)
   e `geban-proxy.exe` (:8081);
4. registra a tarefa agendada "Decomplexus Scheduler" (`GEBSCHJOB`, 1/min);
5. abre `http://127.0.0.1:8081` no navegador.

O primeiro boot cria a conta `super` com a senha `Geban#2026` — o
primeiro login exige a troca da senha e já cria a primeira empresa
(não há wizard separado). Para outra senha inicial, defina
`GEBAN_SUPER_SENHA` em `geban.env` antes do primeiro boot. Credenciais
do banco ficam em `geban.env` na pasta de instalação (visível só ao
usuário do Windows).

## Gerar o instalador

```bash
./build-package.sh           # monta payload e roda makensis
# saída: dist/geban-setup.exe (~38 MB)
```

Variáveis úteis: `ADVPP_SRC` (checkout do AdvPP), `PG_ZIP`/`PG_URL`
(binários PostgreSQL), `ADVPLC_WIN` (advplc.exe pronto).

## Agente de periféricos PDV

Balança, TEF e impressora serial/USB precisam do serviço Python
`periferico/periferico_service.py`. Para ter `geban-periferico.exe`
autocontido (sem Python instalado):

```bash
# no Windows, numa pasta com Python 3.10+
cp -r ../../periferico dist/geban-periferico/   # se quiser regerar
cd pdv && ./build-pdv-agent.sh
# gera dist/geban-periferico.exe — copie para a raiz da instalação
```

Se o `.exe` estiver na raiz ao lado do launcher, ele sobe sozinho em
`:9100` com `periferico/config/perifericos.json` (drivers virtuais de
demonstração: cupom em PNG, leitor, balança, gaveta e TEF simulados).
Sem ele, o PDV abre normalmente — só sem periféricos.

## Limitações conhecidas

- Emissão fiscal real exige certificado digital A1 e homologação na
  SEFAZ — configurar depois da instalação (ver manual de utilização).
- O PDV é **interno ao ERP**: o menu "Frente de loja" abre `/pdv` na
  mesma origem via `FWOPENTAB` + token de sessão (sem segundo login),
  e o `geban-proxy` da :8081 encaminha `/pdv`, `/api/*` e o WebSocket
  `/pdv/ws` aos backends — requer AdvPP **>= 4.11.0**.
- O launcher mostra uma janela de console de supervisão; logs em
  `data/*.log`.
- Antivírus podem questionar o PostgreSQL embarcado na primeira
  execução — autorizar a pasta `%LOCALAPPDATA%\Decomplexus`.
