# Changelog

Formato: [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versões seguem `vX.Y`.
Mudanças desde a última tag (`v0.9`) estão em **Não lançado**, agrupadas por tema.

## [Não lançado]

### Marca e idiomas
- **Rebrand visual GEBAN → Decomplexus** nas superfícies da interface: tela de login (`po-page-login` oficial, tagline "Gestão empresarial, desembaraçada"), PDV web e demais pontos visíveis. Nomenclatura interna (arquivos, tabelas, funções, endpoints) inalterada.
- **Interface multi-idioma (Português, English, Español):** `src/GEBI18N.prw` (novo) traz o dicionário pt→en/es (~450 termos) e `GEBT()`/`GEBLANG()`; os pontos de consumo do TUI (menus, títulos, rótulos de campo e coluna, mensagens, KPIs, ajuda) passam pela tradução com fallback ao português. Seletor de idioma no rodapé da tela de login; a escolha viaja no payload do login (`PoApp:Language()`, AdvPP 4.11.2+) e pode ser trocada em sessão. PDV web ganhou dicionário `I18N` + `t()`/`applyLang()`/`setLang()` com seletor próprio.
- Correções de runtime reveladas pelo i18n: `TUIIndicadores` recebia argumentos desalinhados (KPIs do Início quebravam o login) e `GEBT()` não podia usar `At()` com offset (substituído por varredura manual com avanço mínimo).

### Frente de caixa
- **O módulo "Frente de loja" nativo do TUI foi descontinuado.** A frente de caixa é o PDV web (`public/pdv.html`), servido pelo GEBWEB em `/pdv` — o menu **Frente de loja** do TUI permanece como atalho que abre esse PDV (ver abaixo). Backend inalterado (`GEBLOJVEN`, tabelas GLJ*, permissões `LOJA/*`).
- **Todas as funcionalidades da Frente de loja portadas para o PDV web**, organizado em abas: Venda (carrinho/regime/QR crypto), Caixa (abrir/fechar/sangria/suprimento/cancelar cupom/resumo), Orçamentos (salvar carrinho, listar por status, finalizar em cupom, cancelar), Devolução (itens do cupom, dinheiro ou vale-troca, consumidor para NF-e de devolução), Consultas (preço, vale-troca, fiado, 2ª via, DANFE), Cadastros (caixa, barras/PLU, promoção, vendedor), Relatórios (vendas do dia, TEF, gerencial/comissão CSV) e TEF/NFC-e (configuração, desfazer pendente, transmitir contingência). Novos endpoints: `POST /api/pdv/orcamento`, `GET /api/pdv/orcamentos`, `POST /api/pdv/orcamento/finalizar`, `POST /api/pdv/orcamento/cancelar`, `POST /api/pdv/devolucao`, `GET /api/pdv/consulta`, `GET /api/pdv/vale/{n}`, `GET /api/pdv/fiado/saldo`, `POST /api/pdv/cadastro/{caixa|barras|promocao|vendedor}`, `GET /api/pdv/relatorio/{vendas|tef}`, `POST /api/pdv/tef/config`, `POST /api/pdv/tef/desfazer`, `POST /api/pdv/nfce/transmitir`. `GEBPDVCUPOMNOV` aceita `orcamento`, `supervisor` e `senha_supervisor`.
- PDV web: alias `POST /api/pdv/login` (mesmo handler de `/api/login`) para publicação em bordas que bloqueiam `/api/login`; tema claro do ERP.
- **PIX com QR Code (BR Code/EMV-MPM do BACEN):** `src/GEBPIX.prw` gera o payload (GUI `br.gov.bcb.pix`, chave, recebedor/cidade, valor, txid `GEBAN<data><hora>`) com CRC16-CCITT; `GET /api/pdv/pix/previa` devolve copia-e-cola para o QR renderizado localmente no PDV (mesma lib vendada do QR crypto — sem API externa). Aba TEF/NFC-e ganhou seção **PIX** para configurar chave/nome/cidade (`LOJ_PIX_*`); `GET /api/pdv/tef/config` passa a retornar os 3 campos PIX (índices 6-8).
- **Menu "Frente de loja" abre o PDV web sem segundo login:** `TUIPdvAbre` (`src/GEBTUIPDV.prw`) gera token real da sessão (`GEBSECTOKEN`) e chama `FWOPENTAB("/pdv#tok=...&u=...&emp=...")` — o PDV sobe em nova aba já autenticado (mesmo usuário/empresa/filial; o token viaja no fragmento, fora do servidor e de logs, e expira pelo TTL normal). Requer **AdvPP 4.11.0+** (`FWOPENTAB`) e same-origin — na demo, o `geban-proxy` serve `/pdv` na `:8081`.
- **XOTVS como meio de pagamento (moeda da comunidade, https://github.com/charcutaria-xotvs/xotvs):** `src/GEBCRY.prw` aceita moedas sem listagem no CoinGecko — a cotação vem da paridade manual `GE4 CRY_XOTVS_BRL` (R$ por 1 XOTVS, convenção local; sem parâmetro vale a arbitrada **1 XOTVS = R$ 1,00 — 1 fatia = 1 centavo**, com guarda do teto de 17 dígitos de fatias do QR da carteira) e o QR segue o formato da carteira (`xotvs:<endereco hex64>?valor=<fatias>`, 1 XOTVS = 10⁸ fatias). Endereço validado como 64 hex no cadastro de wallet (`GCK1`, mesmo fluxo CRYPTO). O PDV ganhou **forma própria XOTVS** (botão dedicado com coruja): `GEBLOJVEN` aceita `XOTVS` com doc = endereço puro, cai na conta `CRY_CONTA` e audita em `GCK2`; NFC-e sai como `tPag=99`/`xPag="Crypto XOTVS"`. **Verificação on-chain:** `GET /api/pdv/crypto/confirma?moeda=XOTVS&endereco=&fatias=&desde=` consulta o nó (`GE4 CRY_XOTVS_NO`, padrão `https://xotvs.itmix.com.br`) — `/status` + `/utxos/{end}` — e reporta confirmações (firme com 6); a prévia devolve a altura do nó como base (`desde`). A mempool não é exposta pelo nó: a tx aparece quando minerada (alvo ~60 s), com polling de 15 s na tela. TUI: cadastro de wallet aceita XOTVS e nova entrada **"Crypto: XOTVS"** (paridade + URL do nó). Resumo do caixa devolve totais de CRYPTO e XOTVS por forma. Seed `emp_99`: paridade R$ 5, wallet demo e venda XOTVS determinística na sessão completa.
- **Correções no PDV:** relatórios passam a aceitar data ISO `AAAA-MM-DD` (antes rejeitavam); devolução em modo vale-troca (`VALE`) corrigida; WS do TEF `authorize_transaction` lia o campo errado do payload.

### Infraestrutura e demonstração
- **`geban-proxy`** (`scripts/geban-proxy/`, unit `geban-proxy.service`, binário `~/.local/bin/geban-proxy`): reverse proxy same-origin na `:8081` — `/pdv`, `/pdv/` e `/api/` → GEBWEB `:8090`; todo o resto → `advplc serve src/GEBTUI.prw` na `:8082` (inclusive upgrade de WebSocket `/pdv/ws`). `:8081/pdv` volta a funcionar e o `FWOPENTAB` do menu resolve na mesma origem. Não é gerenciado pelo `geban-demo.sh`.
- **Novos periféricos virtuais** no serviço `:9100`: além de `escpos_virtual` (cupom PNG/TXT), `barcode_virtual`, `peso_virtual`, `gaveta_virtual` e `tef_virtual` — os 5 cadastrados por padrão no seed (`GEP_PERIFERICOS` + `periferico/config/perifericos.json`).
- **Seed `emp_99` ampliado** (`seed_full.prw`, idempotente): promoção `PROMO-DEM` (DEM-P30 a R$ 9,90), fiado `ABERTA` em `DEM-C005`/`DEM-C010`, vale-troca com saldo, consumidor (`SF_CONS`) nas devoluções de cupom com NFC-e e conferência da EFD incluindo as NFC-e/NF-e emitidas pelo caixa (docs `CP*`).

### Documentação
- **Nomenclatura oficial:** `GEBAN` passa a ser a sigla de **Gestão Empresarial Brasileira e Automação em Nuvem** — nome formal do ERP em todos os documentos (README, manuais, guias, deploy, pacote Windows).
- **Manual do usuário** (`docs/08-manual-do-usuario.md` e PDF): passo a passo de todas as telas, com capturas reais anotadas (moldura numerada e balão no menu, campo ou botão a usar), a rotina executada numa empresa de demonstração e a referência dos 153 formulários dos 9 módulos.

### Interface (AdvPP 4.8.5, X-Polio)
- **Requer AdvPP 4.8.5 ou posterior** (`Nil` e `NULL` do banco como texto vazio, passagem por referência `@var`, curto-circuito, aritmética de datas).
- **Cancelar cupom** volta à frente de loja (aba Caixa); **Cotação de fornecedor** e **Menor preço cotado** ganham formulário em Compras.
- Tabelas da interface nunca mostram colunas de credencial; login e troca de senha em duas colunas; grade de itens com números no formato brasileiro.
- Documentação técnica e manual atualizados para a interface nova; telas novas no README.
- **Relatórios por sessão:** cada janela do navegador tem a sua grade de relatório; dois usuários gerando relatório ao mesmo tempo não se misturam (o Simples Nacional passou a usar a mesma grade).
- Páginas de empresa, filial e primeira empresa em duas colunas; aviso no Início quando não há contas.
- Inventário de tabelas e de funções da referência técnica gerados a partir dos fontes (`scripts/doc-tabelas.py`, `scripts/doc-funcoes.py`).
- **Pacote Windows** revalidado em Windows 10 limpo: instalador em português do Brasil, mensagem final corrigida e agendador rodando sem abrir janela.
- **Todas as operações viram formulários de tela única** nos módulos (abas por grupo: Operações, Banco, NF-e, Simples Nacional, Documentos eletrônicos, Relatórios); operações com vários itens têm grade para incluir e remover itens. Saem as telas de perguntas em sequência.
- **Frente de loja (PDV):** venda numa tela só (carrinho, preço e promoção resolvidos, vários pagamentos com troco, CPF na nota, vendedor e supervisor), caixa, orçamentos, consultas, devolução com os dados do consumidor da NFC-e, cadastros, relatórios e TEF/NFC-e.
- **Início** com indicadores e gráfico; **Rastreabilidade** em árvore.
- Código morto removido (interface antiga `GEBGUI_*`, `GEBAN.prw`, `GEBINIC` e afins).

### Licença
- Projeto licenciado sob **GNU Affero General Public License v3.0** (AGPL-3.0-or-later; antes Apache License 2.0 — `LICENSE`).

### Acessos e segurança
- **Permissão por empresa:** a permissão de módulo deixa de valer para todas as empresas. Cada linha de permissão tem a empresa (`*` = todas, legado preservado).
- **Perfil por empresa:** o mesmo usuário pode ser ADMIN numa empresa e USUARIO em outra. O ADMIN só age sobre a própria empresa.
- **Login independente da filial:** a credencial é localizada pelo usuário. Divergência de filial deixa de derrubar o login.
- **Vínculo obrigatório:** sem vínculo com a empresa da sessão, não há acesso a nenhum módulo.
- **Lista de empresas filtrada:** o usuário vê só as empresas em que está vinculado.
- **Ciclo de vida do usuário** (referência: Gestão de Usuários):
  - bloquear e desbloquear (só super);
  - validade do acesso, `AAAAMMDD` (só super): vencida = bloqueada;
  - eliminar acessos (super: todas as empresas; ADMIN: só a própria), reversível;
  - excluir, só usuário que nunca acessou (só super);
  - troca obrigatória no próximo logon;
  - conta de serviço que ignora a troca periódica de senha (só super).
- **Expiração de senha** de 90 dias, aplicada no login depois da senha correta. Senhas legadas sem data não expiram.
- **Conta super** não é bloqueada, não vence, não é excluída e não perde acessos.
- Login web e GUI deixam de criar vínculo ao entrar o super.
- **Bootstrap do primeiro acesso:** instalação com catálogo vazio cria automaticamente a conta `super` (`GEBSECBOOT`, chamada por `GEBDBProvisionaCatalogo`) com senha padrão `Geban#2026` — customizável via `GEBAN_SUPER_SENHA` — e `SEC_FORCE='S'`: o primeiro login exige troca de senha. O login TUI conduz a troca na hora; a API web devolve `troca de senha obrigatoria`. Catálogo populado nunca é tocado.

### Agendador de rotinas
- Agendamentos por empresa (`SCH_JOB`) e histórico de execuções (`SCH_LOG`).
- Rotinas de uma lista fechada: coleta de DF-e por NSU (`DFE_DIST`) e apuração do Simples do mês anterior (`SN_APU`).
- Horário `HHMM` e dia diário ou dia do mês (1 a 28). Atraso: roda na próxima passada, uma vez por dia.
- Trava por empresa evita execução dupla.
- Tela **Núcleo > Agendamentos** para agendar, desativar e consultar.
- Executor `GEBSCHJOB`, disparado a cada minuto por timer systemd.

### Cadastro e hierarquia
- Filial exige unidade cadastrada, sempre.
- A lista de filiais é lida do schema da empresa escolhida (antes falhava para usuário com mais de uma filial).

### Fiscal
- Motor de documentos eletrônicos com NF-e, NFC-e, NFS-e (padrão nacional), CC-e, DANFE A4 e NFC-e.
- EFD ICMS/IPI gerada a partir dos XML guardados, com apuração, ST, DIFAL e FCP.
- Recebimento de NF-e de fornecedores por distribuição de DF-e, com manifestação do destinatário.
- Grupo IBS/CBS e tributos aproximados da Lei 12.741.
- **NFS-e: grupo IBS/CBS opt-in (`DFE_NFSE_IBSCBS`, padrão `N`), leiaute RTC v2.00 (NT 004/SE-CGNFSE, produção restrita).** Reaproveita `ALIQF`/`GF2` pelo NBS do serviço (mesma classificação cClassTrib da NF-e) e `DFEIbsCbs` já existente; serviço sem NBS cadastrado recusa com `servico_sem_nbs_cadastrado`. Com o parâmetro desligado (padrão), o leiaute 1.01 atual não muda. Levantamento e implementação em JMP-678 (ainda sem evidência de compilação/teste no runtime — pendente de acesso ao lxc106).
- **cClassTrib por NCM (reforma tributária, NT 2025.002):** `GF2` ganha `GF2_CCLTR`, cadastrável por NCM com vigência em `POST /aliquotas` (6º campo do body, opcional). Antes o cClassTrib do grupo IBS/CBS era sempre `DFE_CCLASSTRIB` fixo ("000001" por padrão) para toda nota; agora `GEBDFETRIB`/`ALIQF` usam a classificação registrada da NCM (ex. `200001` para cesta básica nacional alíquota zero) e só caem no parâmetro fixo quando a NCM não tem vigência cadastrada em GF2.

### Frente de loja
- Código de barras e balança, promoções, vendedor e comissão, CPF na nota, limite de desconto.
- Devolução de NFC-e no caixa com NF-e de entrada.

### Financeiro, contábil e operação
- Integração entre módulos: Derrama como livro único dos tributos, com título no financeiro.
- Retenções (como tomadora), correção contábil por estorno e lançamento novo.
- Backoffice para empresas do Simples Nacional: estoque com custo médio, financeiro, contábil com razão e DRE, compras e faturamento.
- Boletos e CNAB para os bancos 001, 033, 104, 237, 341 e 756; TEF Cielo.
- `o script de publicacao`: testes 100% → backup → envio → conferência → rollback automático.

### Correções
- DRE e balancete calculavam sobre competência vazia.
- Conversão de dinheiro de REAL para NUMERIC pelo caminho que preserva os centavos.
- Comentários que ainda citavam SQLite foram trocados por PostgreSQL.
- `/pdv` deixou de depender do caminho fixo `/opt/geban/public`: agora
  respeita `GEBAN_PUBLIC_DIR` e cai para `public/` relativo ao diretório
  de trabalho (necessário para a instalação Windows all-in-one).

### Empacotamento e instalação
- `deploy/`: instalador do servidor Linux (modelo central + web) com
  units systemd para interface, API, agendador e periférico.
- `packaging/windows/`: pacote all-in-one para Windows — `geban-setup.exe`
  (NSIS) com advplc.exe, launcher Go que sobe o PostgreSQL embarcado,
  interface, API e agendador; instalação por usuário, sem administrador.
- Agente de periféricos PDV para Windows documentado em
  `packaging/windows/pdv/` (build via PyInstaller, no Windows).

### Ambiente de demonstração
- **Empresa 99 (`emp_99`) pronta para apresentar**, semeada por `tests/local/seed_full.prw` (idempotente, chaves `DEM-*`): 40 NF-e + 15 NFC-e autorizadas no SEFAZ emulado, 8 NF-e de fornecedor recebidas, EFD gerada, 120 títulos com CNAB liquidado pelo retorno, 30 pedidos de compra, balancete/DRE fechados, DAS do Simples com Fator R, 19 cupons de loja multi-forma e guias da Derrama.
- **`scripts/geban-demo.sh`** como ponto de entrada (`up`/`up --all`/`down`/`reset`/`status`/`seed`) sobre units `systemd --user` em `deploy/systemd-user/`; modo sob-demanda com watchdog always-on `tests/emuladores/demo_watchdog.py` (`127.0.0.1:18768`, `GET /health` e `/ensure`).
- **Auto-spawn dos emuladores no login da empresa 99:** hook `GEBDEMOENSURE()` (`src/GEBDEMO.prw`, fire-and-forget 4 s) chamado por `GEBWEB_LOGINAPI` (`/api/login` e `/api/pdv/login`) e `TUIAbre` (`GEBTUI.prw`); falha nunca quebra o login.
- **Emulador de banco novo** `tests/emuladores/banco_emulador.py` (`:18767`): CNAB 240 remessa/retorno/boleto no layout real do `GEBBCOREM`/`GEBBCORET` (segmento P out, T/U in).
- **Driver `escpos_virtual`** no serviço de periféricos: renderiza o cupom ESC/POS em `periferico/saidas/cupom-<ts>.txt`/`.png` (Pillow opcional) e conecta sozinho no boot.
- **`tests/T_GEBAN_DEMO.prw`**: health-check read-only da massa demo (suíte agora com **90 testes**).
- **Correção EFD:** entradas deduplicam por chave (`DISTINCT ON (GDF8_CHAVE)` em `src/GEBDFE_EFD.prw`) — a mesma NF-e de fornecedor não sai duplicada no SPED.
- **`docs/demo-roteiro.md`**: roteiro de apresentação passo a passo por módulo.

## [v0.10]
- Integração do PDV ao GEBWEB; correção do boot do gebweb em produção.

## [v0.9] e anteriores
Ver o histórico de tags do git (`v0.6` a `v0.9`).
