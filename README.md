# Decomplexus — Gestão empresarial, desembaraçada

**Decomplexus** — ERP de gestão empresarial completo, com fiscal, financeiro, contábil, estoque e loja, para várias empresas em uma única instalação.

Escrito em X-Polio, roda no runtime advplc sobre PostgreSQL. Cada empresa tem seu próprio schema de dados. O acesso é controlado por usuário, empresa, filial e módulo, com regras claras e trilha de auditoria.

![Início](docs/img/03-inicio.jpg)

---

## Por que o Decomplexus

- **Várias empresas, uma instalação.** Dados isolados por schema, um login, filiais e unidades organizadas.
- **Fiscal de ponta a ponta.** NF-e, NFC-e, NFS-e no padrão nacional, CC-e, DANFE, EFD ICMS/IPI, recebimento de notas de fornecedores e IBS/CBS.
- **Acesso que se controla.** Perfil por empresa, permissão por módulo, bloqueio e validade de usuário, troca obrigatória de senha, expiração e contas de serviço.
- **Rotinas que rodam sozinhas.** Agendador por empresa, com histórico de cada execução.
- **Operação segura.** Deploy com testes obrigatórios, backup antes de cada publicação e reversão automática se algo falhar.

---

## Módulos

| Módulo | O que resolve |
|--------|---------------|
| **Núcleo** | Empresas, unidades, filiais, usuários, vínculos, permissões, ciclo de vida do usuário e agendamentos |
| **Fiscal** | Documentos eletrônicos, produtos e NCM, apuração, EFD, DF-e de fornecedores, IBS/CBS e Lei 12.741 |
| **Simples Nacional** | Apuração mensal, faixas, Fator R, DAS e vencimentos |
| **Financeiro** | Títulos, baixas, fluxo de caixa, aging, boletos e CNAB, TEF |
| **Contábil** | Plano de contas, lançamento padrão, razão, balancete e DRE |
| **Estoque e compras** | Custo médio, kardex, lotes e séries, solicitação, pedido e recebimento |
| **Faturamento e loja** | Pedidos, notas, devoluções, frente de loja com caixa, balança e promoções |
| **Derrama** | Tributos com título no financeiro e retenções |

---

## Ambiente de demonstração

Os emuladores da empresa `99` rodam **sob demanda** ("opção B"): a única peça sempre-online é o watchdog `geban-demo-watchdog.service`, que escuta em `127.0.0.1:18768`. No primeiro login na empresa `99` — web (`/api/login`, `/api/pdv/login`) ou TUI — o hook `GEBDEMOENSURE()` (`src/GEBDEMO.prw`, incluído pelos dois entrypoints) chama `GET /ensure` e o watchdog sobe os emuladores que estiverem fora (`systemctl --user start` na unit; fallback `Popen` com log em `~/.local/state/geban-demo/`). `scripts/geban-demo.sh seed` também chama `/ensure` e espera as portas. `GET /health` reporta o estado de cada serviço sem subir nada. Falha do watchdog nunca quebra o login — é fire-and-forget com timeout de 2s.

`scripts/geban-demo.sh` é apenas um wrapper fino sobre as units systemd de usuário:

```bash
scripts/geban-demo.sh up       # instala/atualiza as units; enable --now SÓ do watchdog
                                # (emuladores ficam instalados mas desabilitados = sob demanda)
scripts/geban-demo.sh up --all # modo sempre-online: enable --now nas 4 de emulador + watchdog
scripts/geban-demo.sh status   # saúde: estado das units + portas
scripts/geban-demo.sh seed     # /ensure + espera portas + seed_full uma vez (manual; idempotente)
scripts/geban-demo.sh down     # para os emuladores, mas MANTÉM o watchdog — o próximo acesso à emp_99 os sobe de novo
scripts/geban-demo.sh reset    # para TUDO (inclui o watchdog) + DROP SCHEMA emp_99 CASCADE + rm periferico/saidas/cupom-*
                                # pede confirmação "SIM" (ou use -y/--yes); depois rode up + seed
```

Units (modelos em `deploy/systemd-user/`, renderizadas com o caminho real do repo em `~/.config/systemd/user/` no `up`):

| Unit | Serviço | Porta | Modo default |
|---|---|---|---|
| `geban-demo-watchdog` | watchdog `/health` `/ensure` | `:18768` | **always-on** |
| `geban-emu-sefaz` | emulador SEFAZ (NF-e/NFC-e, `SEFAZ_SEED_NOTAS=9`) | HTTPS `:18766` | sob demanda |
| `geban-emu-cielo` | emulador Cielo | `:18765` | sob demanda |
| `geban-emu-banco` | emulador CNAB (`/health`) | `:18767` | sob demanda |
| `geban-periferico` | periférico WebSocket — 5 drivers virtuais de demo (impressora/cupom, leitor de código, balança, gaveta e TEF) | `:9100` | sob demanda |

Requer `advplc`, PostgreSQL de teste, Python 3 com `websockets`, `curl` e `systemctl --user` (Linux); `reset` também requer `psql`. Para um venv já preparado com `periferico/requirements.txt`, informe `GEBAN_DEMO_PYTHON=/caminho/venv/bin/python`. Não instala dependências automaticamente.

Conexão via `GEBAN_PG_HOST/PORT/DB/USER/PASSWORD`, padrões `localhost/5432/geban_test/postgres/postgres`. O seed aceita apenas `geban_test`; nunca aponte para produção. Certificado local autoassinado: o seed exporta `ADVPP_HTTP_INSECURE=1` apenas para o subprocesso.

**Semântica de `down`/`reset`:** `down` faz `systemctl --user stop` só nas 4 units de emulador — o watchdog **continua** rodando (é a peça always-on) e o próximo login/acesso à empresa `99` chama `/ensure` e sobe tudo de novo. `reset` para tudo (watchdog incluído), apaga `emp_99` e `periferico/saidas/cupom-*`, e orienta a recriar com `up` + `seed`. O script **não mata processos estranhos**: se algo externo ocupar uma porta, a unit falha ao dar bind e o `status` mostra o conflito honestamente — encerre o processo manualmente (`kill <pid>`) para a unit assumir.

**Persistência:** units de usuário exigem sessão de login ou *lingering*. Nesta máquina `Linger=yes` já está ativo; em outra, rode `sudo loginctl enable-linger $USER` uma vez para o watchdog subir sem login. No modo sob-demanda só o watchdog precisa de boot; os emuladores sobem sob demanda mesmo sem login prévio (o primeiro acesso pode levar alguns segundos de cold start). Para desabilitar de vez: `systemctl --user disable geban-demo-watchdog geban-emu-sefaz geban-emu-cielo geban-emu-banco geban-periferico`. Logs: `journalctl --user -u geban-demo-watchdog -u geban-emu-sefaz -u geban-emu-cielo -u geban-emu-banco -u geban-periferico`; no fallback Popen do watchdog, logs em `~/.local/state/geban-demo/<nome>.log`.

**Login:** empresa `99`, usuários `DEM_*` com senha `Demo#2026` (criados no primeiro `seed`; o seed não redefine senha de conta existente). Conta `super`: senha inicial `Geban#2026` (ou `GEBAN_SUPER_SENHA`), com troca obrigatória no primeiro login.

A interface web usa o **geban-proxy** (`scripts/geban-proxy/`, unit `geban-proxy.service`, binário `~/.local/bin/geban-proxy`): reverse proxy **same-origin** na `:8081` que divide o tráfego — `/pdv` e `/api/*` vão para o GEBWEB (`:8090`, PDV web + API REST) e todo o resto para o `advplc serve src/GEBTUI.prw`, que então roda na **`:8082`**. Com tudo na mesma origem, `http://127.0.0.1:8081/pdv` funciona e o menu **Frente de loja** do TUI abre o PDV web sem segundo login. Sem o proxy, suba a TUI direto na porta que preferir (`advplc serve src/GEBTUI.prw --port 8081`) — o menu Frente de loja precisará do proxy (ou de servir o GEBWEB na mesma porta) para o `/pdv` resolver. O `geban-demo` **não** gerencia nem o proxy nem os serves: eles rodam por conta própria em dev.

## Telas

Interface web em componentes X-Polio (`advplc serve src/GEBTUI.prw`): menu lateral com os módulos permitidos, tabelas ao vivo em abas e cada operação num formulário de tela única. Dados das imagens: empresa de demonstração fictícia.

| | |
|---|---|
| ![Login](docs/img/01-login.jpg) **Login** — instalação nova já traz a conta `super`; o primeiro acesso pede troca de senha | ![Troca obrigatória](docs/img/11-troca-senha.jpg) **Troca de senha obrigatória**, com as regras da política ao lado |
| ![Início](docs/img/03-inicio.jpg) **Início** — sessão, indicadores e saldo por conta | ![PDV](docs/img/25-pdv-web-crypto.jpg) **PDV** — frente de caixa web (`public/pdv.html`): abre do menu **Frente de loja** já autenticada (SSO por token da sessão), carrinho, pagamentos, troco e QR crypto |
| ![Fiscal](docs/img/04-modulo-fiscal.jpg) **Fiscal** — produtos, notas e Simples em abas; operações em formulários | ![Documentos eletrônicos](docs/img/18-documentos-eletronicos.jpg) **Documentos eletrônicos** — emitente, configuração, SEFAZ, NFS-e e EFD |
| ![Financeiro](docs/img/05-modulo-financeiro.jpg) **Financeiro** — contas, títulos, baixa com juros e banco | ![Estoque](docs/img/06-modulo-estoque.jpg) **Estoque** — saldos, lotes e endereços, fechamento do mês |
| ![Compras](docs/img/20-modulo-compras.jpg) **Compras** — fornecedores, pedidos, NF-e de fornecedores | ![Grade de itens](docs/img/17-formulario-itens.jpg) **Formulário com grade de itens** (pedido de compra) |
| ![Contábil](docs/img/07-modulo-contabil.jpg) **Contábil** — plano, lançamentos, centros de custo, balancete e DRE | ![Faturamento](docs/img/08-modulo-faturamento.jpg) **Faturamento** — clientes, pedidos, faturamento e devolução |
| ![Núcleo](docs/img/09-modulo-nucleo.jpg) **Núcleo** — empresas, unidades, filiais, usuários, permissões e agendamentos | ![Usuários](docs/img/10-nucleo-usuarios.jpg) **Usuários** — cadastro e vínculos por empresa |
| ![Rastreabilidade](docs/img/19-rastreabilidade.jpg) **Rastreabilidade** — o caminho de um documento em árvore | |

## PDV: crypto, Sarney e regime de venda

A frente de caixa é o **PDV web** (`public/pdv.html`, rota `/pdv` do GEBWEB), organizado em abas: Venda, Caixa, Orçamentos, Devolução, Consultas, Cadastros, Relatórios e TEF/NFC-e. O menu **Frente de loja** do TUI abre esse PDV numa **nova aba do navegador já autenticada**: `TUIPdvAbre` (`src/GEBTUIPDV.prw`) gera um token real da sessão (`GEBSECTOKEN`) e chama `FWOPENTAB("/pdv#tok=...")` — mesmo usuário, empresa e filial, **sem segundo login** (o token viaja no fragmento `#tok=`, fora do servidor e de logs; expira pelo TTL normal do token). Requer **AdvPP 4.11.0+** (função `FWOPENTAB`) e same-origin — na demo, o `geban-proxy` na `:8081` faz `/pdv` resolver para o GEBWEB. Para totens/tablets fora do ERP, o mesmo `/pdv` aceita **login próprio**.

- **Venda** — carrinho, desconto, regime (fiscal/comprovante), pagamentos (dinheiro, PIX, cartões, fiado, vale, crypto) e QR Code
- **Caixa** — abrir/fechar sessão, sangria/suprimento, cancelar cupom e resumo da sessão
- **Orçamentos** — salvar o carrinho como orçamento, listar por status, finalizar em cupom e cancelar
- **Devolução** — devolução/troca de itens do cupom, modo dinheiro ou vale-troca, dados do consumidor para NF-e de devolução
- **Consultas** — preço, saldo de vale-troca, saldo de fiado, segunda via do cupom e DANFE NFC-e
- **Cadastros** — caixa, código de barras/PLU de balança, promoção e vendedor
- **Relatórios** — vendas do dia, transações TEF e gerencial/comissão (CSV)
- **TEF / NFC-e** — configuração do provedor TEF, desfazer transação pendente e transmissão de NFC-e emitidas em contingência

Três recursos da operação de balcão, propagados por PDV, faturamento, fiscal, financeiro e contábil:

- **Crypto** — pagamento em BTC, ETH, XMR, USDC e USDT. O caixa escolhe a moeda, o sistema converte o total de BRL pela cotação e gera o QR Code para o cliente pagar. Exige wallet do estabelecimento cadastrada; o lançamento cai na conta crypto configurada e o cancelamento estorna a moeda.
- **Gatilho Sarney** — reajuste automático de preços sem etiquetadora: percentual geral ou por produto, número de repetições e frequência diária, executado pelo agendador com histórico de cada rodada.
- **DIFAL extraoficial** — o regime é negociado no balcão: **comprovante** (só garantia, sem documento fiscal, com teto de desconto em dinheiro mais vantajoso) ou **fiscal** (emite NFC-e/NF-e normalmente). No comprovante nada entra na apuração de impostos.

| | |
|---|---|
| ![Gatilho Sarney](docs/img/21-faturamento-sarney.jpg) **Gatilho Sarney** — regras de reajuste no Faturamento | ![Wallets crypto](docs/img/22-faturamento-wallets-crypto.jpg) **Wallets crypto** — endereços por moeda |
| ![Regime no pedido](docs/img/23-faturamento-pedido-regime.jpg) **Regime no pedido** — comprovante ou fiscal | ![PDV crypto](docs/img/24-pdv-crypto.jpg) **PDV crypto** — forma CRYPTO com QR Code |
| ![PDV web crypto](docs/img/25-pdv-web-crypto.jpg) **PDV web** — cotação BTC e regime comprovante | ![Venda comprovante](docs/img/26-pdv-web-venda-finalizada.jpg) **Venda finalizada** — comprovante sem documento fiscal |
| ![Aba Venda](docs/img/29-pdv-web-aba-venda.jpg) **PDV web — Venda** — carrinho, formas e regime | ![Aba Caixa](docs/img/27-pdv-web-aba-caixa.jpg) **PDV web — Caixa** — abrir/fechar, sangria, resumo |
| ![Aba Orçamentos](docs/img/28-pdv-web-aba-orcamentos.jpg) **PDV web — Orçamentos** — lista com ações | ![Finalizar orçamento](docs/img/30-pdv-web-orcamento-finalizar.jpg) **Orçamento → cupom** — pagamento, CPF e regime |
| ![Aba Devolução](docs/img/31-pdv-web-aba-devolucao.jpg) **PDV web — Devolução** — itens, modo e consumidor | ![Aba Consultas](docs/img/32-pdv-web-aba-consultas.jpg) **PDV web — Consultas** — preço, vale, fiado, 2ª via |
| ![Aba Cadastros](docs/img/33-pdv-web-aba-cadastros.jpg) **PDV web — Cadastros** — caixa, PLU, promo, vendedor | ![Aba Relatórios](docs/img/34-pdv-web-aba-relatorios.jpg) **PDV web — Relatórios** — vendas do dia e TEF |
| ![Aba TEF/NFC-e](docs/img/35-pdv-web-aba-tef.jpg) **PDV web — TEF/NFC-e** — config, desfazer, contingência | |

## Como funciona

```mermaid
flowchart LR
    U[Usuario] --> L[Login]
    L --> V{Vinculo com a empresa?}
    V -- nao --> X[Acesso negado]
    V -- sim --> F[Escolhe filial]
    F --> P{Permissao no modulo?}
    P -- nao --> X
    P -- sim --> M[Modulo]
    M --> D[(PostgreSQL<br/>schema da empresa)]
```

**Acessos em camadas.** A permissão só vale com vínculo com a empresa. Sem vínculo, nada se abre, mesmo que a permissão exista.

```mermaid
flowchart TB
    S[Super] -->|tudo, em todas as empresas| E1[Empresa A]
    S --> E2[Empresa B]
    A[ADMIN da empresa A] -->|so' a empresa A| E1
    C[Usuario comum] -->|modulos liberados| E1
```

---

## Ciclo de vida do usuário

| Ação | Quem pode | Efeito |
|------|-----------|--------|
| Bloquear / desbloquear | Super | Impede o login em todas as empresas |
| Validade do acesso | Super | Acesso vence na data; vencido = bloqueado |
| Eliminar acessos | Super ou ADMIN | Remove os vínculos; reversível |
| Excluir | Super | Só para quem nunca acessou |
| Trocar senha no próximo logon | Super ou ADMIN | Obriga a troca antes de entrar |
| Conta de serviço | Super | Dispensa a troca periódica de senha |

A conta super nunca é bloqueada, nunca vence e nunca perde acessos. Erros de login não revelam se a conta existe.

---

## Agendador de rotinas

Cada empresa agenda as próprias rotinas. Um executor roda a cada minuto e dispara o que está devido.

```mermaid
flowchart LR
    T[Timer a cada minuto] --> E[Executor]
    E --> C{Empresa tem rotina devida?}
    C -- nao --> Z[Fim]
    C -- sim --> R[Executa a rotina]
    R --> H[(Histórico)]
```

- **Horário e dia:** diário ou dia do mês (1 a 28).
- **Atraso:** se o horário passou, roda na próxima passada, uma vez por dia.
- **Rotinas disponíveis:** coleta de DF-e por NSU e apuração do Simples do mês anterior. O gatilho Sarney de reajuste de preços também roda a cada minuto, fora da agenda.
- **Segurança:** só rotinas de uma lista fechada, e só o super ou o ADMIN da empresa agendam.

![Núcleo](docs/img/09-modulo-nucleo.jpg)

---

## Fiscal

![Módulo fiscal](docs/img/04-modulo-fiscal.jpg)

Documentos emitidos, transmitidos, cancelados e inutilizados com a mesma regra de negócio. A emissão real depende de certificado digital A1 e da homologação na SEFAZ de cada UF.

---

## Requisitos

- **advplc 4.11.0** ou mais novo (mínimo para o menu **Frente de loja** abrir o PDV via `FWOPENTAB`).
- **PostgreSQL**.
- Certificado digital A1, para emissão real de documentos fiscais.

## Começando

```bash
# verificar a sintaxe de um fonte
advplc check src/GEBTUI.prw --include src

# terminal (TUI) — na demo roda na :8082, atrás do geban-proxy :8081
advplc serve src/GEBTUI.prw --port 8082

# proxy same-origin (opcional em dev): :8081 → /pdv+/api/* para :8090, resto para :8082
go run ./scripts/geban-proxy    # ou o binário geban-proxy instalado

# API e login web
advplc run src/GEBWEB.prw
```

Configure a conexão com as variáveis `GEBAN_PG_HOST`, `GEBAN_PG_PORT`, `GEBAN_PG_USER`, `GEBAN_PG_PASSWORD` e `GEBAN_PG_DB`.

### Primeiro acesso

Numa instalação nova (catálogo de usuários vazio), o primeiro boot cria automaticamente a conta administrativa global **`super`** com a senha **`Geban#2026`**. No primeiro login o sistema exige a troca da senha antes de liberar o acesso — a senha padrão não volta a valer. Para usar outra senha inicial, exporte `GEBAN_SUPER_SENHA` **antes** do primeiro boot.

Com o `super` você cria a primeira empresa (o sistema pede código e nome na hora) e depois cadastra os usuários do dia a dia em **Núcleo**. Instalações existentes nunca têm a credencial redefinida por esse mecanismo.

### Validação no Windows (all-in-one)

O pacote `packaging/windows/dist/geban-setup.exe` foi instalado e exercitado de ponta a ponta numa máquina **Windows 10 limpa** (sem ferramentas de desenvolvimento, sem VC++ Redistributable prévio):

- Instalação por usuário em `%LOCALAPPDATA%\Decomplexus`, sem exigir administrador; desinstalador, atalhos e inicialização com o Windows funcionando.
- PostgreSQL embarcado inicializado no primeiro boot (`initdb`), escutando só em `127.0.0.1:5432`; UI em `127.0.0.1:8081` e API em `127.0.0.1:8090` — sem alerta do Firewall e sem exposição na rede local.
- Login completo na interface web do Windows: `super` → troca de senha obrigatória → criação da primeira empresa → menu principal com todos os módulos.

Revalidado em 21/11/2026 com o AdvPP 4.8.5 e a interface X-Polio, numa instalação limpa: instalador em português do Brasil, primeiro boot, login, troca obrigatória, primeira empresa e Início. O agendador (`GEBSCHJOB`, a cada minuto) roda em segundo plano, sem abrir janela.

| Login | Troca de senha obrigatória | Primeira empresa | Início |
|---|---|---|---|
| ![Login Windows](docs/img/12-windows-login.jpg) | ![Troca de senha Windows](docs/img/13-windows-troca-senha.jpg) | ![Primeira empresa Windows](docs/img/14-windows-primeira-empresa.jpg) | ![Início Windows](docs/img/15-windows-menu.jpg) |

Depois:

1. Crie a empresa e a filial no **Núcleo**.
2. Cadastre os usuários e vincule cada um às empresas e filiais.
3. Libere os módulos em **Núcleo → Permissão de perfil**.
4. Agende as rotinas recorrentes em **Núcleo → Agendar rotina**.

## Testes

89 suítes em `tests/T_*.prw`. Cada teste cria schemas descartáveis e os remove ao final; o catálogo de identidade (`GE1`, `GE2*`) é global em `public` e os fixtures limpam depois de si.

```bash
GEBAN_PG_HOST=localhost GEBAN_PG_PORT=5432 GEBAN_PG_DB=geban_test \
GEBAN_PG_USER=postgres GEBAN_PG_PASSWORD=senha ADVPP_HTTP_INSECURE=1 \
  tests/run-all.sh [filtro]
```

Rode em um banco de teste dedicado, nunca no banco de produção. Testes que tocam SEFAZ/Cielo precisam dos emuladores de `tests/emuladores/` no ar (:18766 e :18765).

## Estado atual

- **Emissão fiscal:** motor completo e testado contra emuladores de SEFAZ e Sefin. A homologação real em cada UF ainda precisa ser feita com certificado A1.
- **EFD ICMS/IPI:** gerada e validada localmente. A validação no programa PVA da Receita ainda não foi feita.
- **Agendador:** em produção, com as rotinas de DF-e e Simples.

## Documentação

| Documento | Conteúdo |
|-----------|----------|
| [Manual do usuário](docs/08-manual-do-usuario.md) ([PDF](docs/08-manual-do-usuario.pdf)) | Passo a passo de todas as telas, com capturas anotadas de cada módulo e de cada formulário |
| [Documentação técnica](docs/01-documentacao-tecnica.md) | Arquitetura e módulos |
| [Regras de negócio](docs/02-regras-negocio.md) | Regras de negócio e domínio |
| [Especificação funcional](docs/03-especificacao-funcional.md) | Especificação funcional |
| [Manual de utilização](docs/04-manual-utilizacao.md) | Passo a passo de uso |
| [Referência técnica](docs/05-referencia-tecnica.md) | Rotas, tabelas e funções |
| [Guia funcional](docs/06-guia-funcional.md) | Guia para o dia a dia |
| [Changelog](CHANGELOG.md) | Histórico de mudanças |

## Licença

[GNU Affero General Public License v3.0](LICENSE) (AGPL-3.0-or-later) — copyleft forte: uso,
modificação e redistribuição são livres, mas versões modificadas distribuídas ou
oferecidas como serviço de rede devem publicar o código-fonte completo sob a mesma licença.
Copyright 2026 Peder Munksgaard.
