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

/*/{Protheus.doc} GEBI18N
    Internacionalizacao da TUI (pt-BR, en, es). A fonte continua em
    portugues: os rotulos literais sao pesquisados neste dicionario no
    ponto de consumo. Se a string nao tem traducao cadastrada, volta o
    proprio texto (fallback pt) � cobertura incremental nunca quebra a tela.
    Mensagens compostas (prefixo + dados dinamicos) passam pelo passe de
    fragmentos: pedacos catalogados com espaco na borda sao substituidos
    dentro da mensagem, sem precisar traduzir cada montagem na fonte.
    O idioma vem da sessao: PoApp:Language() (o browser posta o idioma do
    navegador no login e cada troca do seletor do po-page-login dispara
    OnLanguageChange, que a ponte registra no app).
    @type Modulo i18n
    @author Peder Munksgaard
    @since 29/11/2026
/*/
Static aGEBI18N := Nil
Static aGEBI18NF := Nil

/*/{Protheus.doc} GEBI18NDICT
    Dicionario {pt, en, es} das strings visiveis da TUI. Montado uma vez
    (Static) e compartilhado � e' read-only depois de criado.
    @type function
    @return {aDict}
/*/
Static Function GEBI18NDICT()
    If aGEBI18N == Nil
        aGEBI18N := 
{
    {"Banco ou catalogo indisponivel.", "Database or catalog unavailable.", "Base de datos o cat�logo no disponible."},
    {"Informe seu usu�rio", "Enter your user", "Ingrese su usuario"},
    {"Informe sua senha", "Enter your password", "Ingrese su contrase�a"},
    {"Usu�rio", "User", "Usuario"},
    {"Senha", "Password", "Contrase�a"},
    {"Login autom�tico", "Remember me", "Acceso autom�tico"},
    {"Usu�rio ou senha inv�lidos", "Invalid user or password", "Usuario o contrase�a inv�lidos"},
    {"Defina uma nova senha para continuar", "Set a new password to continue", "Defina una nueva contrase�a para continuar"},
    {"Regras da senha", "Password rules", "Reglas de la contrase�a"},
    {"Nova senha de ", "New password for ", "Nueva contrase�a de "},
    {"Nova senha", "New password", "Nueva contrase�a"},
    {"Confirme a nova senha", "Confirm the new password", "Confirme la nueva contrase�a"},
    {"Trocar senha", "Change password", "Cambiar contrase�a"},
    {"Tamanho", "Length", "Longitud"},
    {"Composicao", "Composition", "Composici�n"},
    {"Evite", "Avoid", "Evite"},
    {"Validade", "Validity", "Vigencia"},
    {"Minimo de 8 caracteres", "Minimum 8 characters", "M�nimo de 8 caracteres"},
    {"Maiuscula, minuscula, digito e caractere especial", "Uppercase, lowercase, digit and special character", "May�scula, min�scula, d�gito y car�cter especial"},
    {"Sequencias (abc, 123) e o mesmo caractere 3 vezes seguidas", "Sequences (abc, 123) and the same character 3 times in a row", "Secuencias (abc, 123) y el mismo car�cter 3 veces seguidas"},
    {"90 dias; vencida, o login pede a troca", "90 days; once expired, login asks for a change", "90 d�as; vencida, el acceso pide el cambio"},
    {"As senhas nao conferem.", "Passwords do not match.", "Las contrase�as no coinciden."},
    {"Senha recusada: ", "Password refused: ", "Contrase�a rechazada: "},
    {"Senha alterada.", "Password changed.", "Contrase�a cambiada."},
    {"Nenhuma empresa vinculada a este usuario. Peca ao administrador.", "No company linked to this user. Ask the administrator.", "Ninguna empresa vinculada a este usuario. Consulte al administrador."},
    {"Primeira empresa", "First company", "Primera empresa"},
    {"Instalacao nova", "New installation", "Instalaci�n nueva"},
    {"cada empresa tem os dados separados (um schema proprio)", "each company keeps its data separate (its own schema)", "cada empresa tiene los datos separados (un esquema propio)"},
    {"letras, digitos e _ (ex.: 01)", "letters, digits and _ (e.g.: 01)", "letras, d�gitos y _ (ej.: 01)"},
    {"no Nucleo: filiais, usuarios, vinculos e permissoes", "in Core: branches, users, links and permissions", "en N�cleo: sucursales, usuarios, v�nculos y permisos"},
    {"Catalogo vazio: crie a primeira empresa", "Empty catalog: create the first company", "Cat�logo vac�o: cree la primera empresa"},
    {"Codigo (letras, digitos e _)", "Code (letters, digits and _)", "C�digo (letras, d�gitos y _)"},
    {"Criar empresa", "Create company", "Crear empresa"},
    {"voce esta vinculado a ", "you are linked to ", "est� vinculado a "},
    {" empresas", " companies", " empresas"},
    {"cada empresa tem os dados separados", "each company keeps its data separate", "cada empresa tiene los datos separados"},
    {"Trocar depois", "Change later", "Cambiar despu�s"},
    {"Sair e entrar de novo", "Log out and back in", "Salir y volver a entrar"},
    {"Escolha a empresa", "Choose the company", "Elija la empresa"},
    {"Informe codigo e nome.", "Enter code and name.", "Ingrese c�digo y nombre."},
    {"Falha ao criar a empresa. Confira o codigo (letras, digitos e _).", "Failed to create the company. Check the code (letters, digits and _).", "Error al crear la empresa. Verifique el c�digo (letras, d�gitos y _)."},
    {"Sem vinculo com esta empresa.", "No link to this company.", "Sin v�nculo con esta empresa."},
    {"a empresa sem filial", "the company without a branch", "la empresa sin sucursal"},
    {"as tabelas e os relatorios mostram os dados da filial escolhida", "tables and reports show the data of the chosen branch", "las tablas y los informes muestran los datos de la sucursal elegida"},
    {"Escolha a filial", "Choose the branch", "Elija la sucursal"},
    {"Empresa indisponivel.", "Company unavailable.", "Empresa no disponible."},
    {"Sessao recusada.", "Session refused.", "Sesi�n rechazada."},
    {"Minha senha", "My password", "Mi contrase�a"},
    {"Bem-vindo, ", "Welcome, ", "Bienvenido, "},
    {"Trocar minha senha", "Change my password", "Cambiar mi contrase�a"},
    {"Inicio", "Home", "Inicio"},
    {"Sair", "Log out", "Salir"},
    {"Resultado", "Result", "Resultado"},
    {"Voltar", "Back", "Volver"},
    {"Atualizar", "Refresh", "Actualizar"},
    {"Confirmar", "Confirm", "Confirmar"},
    {"Aviso", "Notice", "Aviso"},
    {"Rastreabilidade", "Traceability", "Trazabilidad"},
    {"Incluir item", "Add item", "Agregar �tem"},
    {"Remover item selecionado", "Remove selected item", "Quitar �tem seleccionado"},
    {"Preencha o item antes de incluir.", "Fill in the item before adding.", "Complete el �tem antes de agregar."},
    {"Selecione um item na tabela.", "Select an item in the table.", "Seleccione un �tem en la tabla."},
    {"Itens", "Items", "�tems"},
    {"Fiscal", "Tax", "Fiscal"},
    {"Financeiro", "Finance", "Finanzas"},
    {"Derrama", "Derrama", "Derrama"},
    {"Estoque", "Inventory", "Inventario"},
    {"Contabil", "Accounting", "Contabilidad"},
    {"Compras", "Purchasing", "Compras"},
    {"Faturamento", "Billing", "Facturaci�n"},
    {"Frente de loja", "Storefront", "Frente de tienda"},
    {"Nucleo", "Core", "N�cleo"},
    {"Produtos", "Products", "Productos"},
    {"Notas", "Invoices", "Notas"},
    {"Apuracoes do Simples", "Simples assessments", "Liquidaciones del Simples"},
    {"Atividades do Simples", "Simples activities", "Actividades del Simples"},
    {"Contas", "Accounts", "Cuentas"},
    {"Guias", "Payment slips", "Gu�as"},
    {"Saldos", "Balances", "Saldos"},
    {"Vendas", "Sales", "Ventas"},
    {"Plano de contas", "Chart of accounts", "Plan de cuentas"},
    {"Lancamentos", "Entries", "Asientos"},
    {"Fornecedores", "Suppliers", "Proveedores"},
    {"Pedidos", "Orders", "Pedidos"},
    {"Clientes", "Customers", "Clientes"},
    {"Precos", "Prices", "Precios"},
    {"Pedidos de venda", "Sales orders", "Pedidos de venta"},
    {"Regras Sarney", "Sarney rules", "Reglas Sarney"},
    {"Historico Sarney", "Sarney history", "Historial Sarney"},
    {"Wallets crypto", "Crypto wallets", "Billeteras cripto"},
    {"Pagamentos crypto", "Crypto payments", "Pagos cripto"},
    {"Empresas", "Companies", "Empresas"},
    {"Unidades", "Units", "Unidades"},
    {"Filiais", "Branches", "Sucursales"},
    {"Usuarios", "Users", "Usuarios"},
    {"Operacoes", "Operations", "Operaciones"},
    {"Relatorios", "Reports", "Informes"},
    {"Banco", "Bank", "Banco"},
    {"Simples Nacional", "Simples Nacional", "Simples Nacional"},
    {"Documentos eletronicos", "Electronic documents", "Documentos electr�nicos"},
    {"NF-e de fornecedores", "Supplier e-invoices", "NF-e de proveedores"},
    {"Sarney", "Sarney", "Sarney"},
    {"Crypto", "Crypto", "Cripto"},
    {"Sessao", "Session", "Sesi�n"},
    {"Empresa", "Company", "Empresa"},
    {"Filial", "Branch", "Sucursal"},
    {"Matriz", "Headquarters", "Matriz"},
    {"Data", "Date", "Fecha"},
    {"Saldo em contas", "Balance in accounts", "Saldo en cuentas"},
    {"Titulos em aberto", "Open receivables", "T�tulos en aberto"},
    {"Guias da Derrama", "Derrama slips", "Gu�as de Derrama"},
    {"Estoque abaixo do minimo", "Stock below minimum", "Inventario por debajo del m�nimo"},
    {"Saldo por conta", "Balance per account", "Saldo por cuenta"},
    {"Nenhuma conta cadastrada. Crie em Financeiro > Nova conta.", "No account registered. Create one in Finance > New account.", "Ninguna cuenta registrada. Cree una en Finanzas > Nueva cuenta."},
    {"Acesso rapido", "Quick access", "Acceso r�pido"},
    {" conta(s)", " account(s)", " cuenta(s)"},
    {" titulo(s)", " receivable(s)", " t�tulo(s)"},
    {" vencido(s)", " overdue", " vencido(s)"},
    {" em aberto", " open", " en aberto"},
    {" vencida(s)", " overdue", " vencida(s)"},
    {" produto(s)", " product(s)", " producto(s)"},
    {"saldo menor que o minimo", "balance below minimum", "saldo menor que el m�nimo"},
    {"Rastrear documento", "Track document", "Rastrear documento"},
    {"Origem", "Source", "Origen"},
    {"Pedido de compra", "Purchase order", "Pedido de compra"},
    {"Venda", "Sale", "Venta"},
    {"Nota fiscal (chave)", "Invoice (key)", "Nota fiscal (clave)"},
    {"Guia da Derrama", "Derrama slip", "Gu�a de Derrama"},
    {"Documento", "Document", "Documento"},
    {"Caminho do documento", "Document path", "Ruta del documento"},
    {"Informe o documento.", "Enter the document.", "Ingrese el documento."},
    {"Anexo I", "Annex I", "Anexo I"},
    {"Contas a pagar", "Accounts payable", "Cuentas a pagar"},
    {"Contas a receber", "Accounts receivable", "Cuentas a recibir"},
    {" Para enviar o .pfx abra ", " To send the .pfx open ", " Para enviar el .pfx abra "},
    {". Peca ao administrador.", ". Ask the administrator.", ". Consulte al administrador."},
    {". Peca ao super: Nucleo > Permissoes.", ". Ask the super user: Core > Permissions.", ". Consulte al super: N�cleo > Permisos."},
    {"Novo produto", "New product", "Nuevo producto"},
    {"Emitir nota", "Issue invoice", "Emitir nota"},
    {"Apurar competencia", "Assess period", "Liquidar per�odo"},
    {"Competencia (AAAAMM)", "Period (YYYYMM)", "Per�odo (AAAAMM)"},
    {"Nova conta", "New account", "Nueva cuenta"},
    {"Titulo parcelado", "Installment receivable", "T�tulo parcelado"},
    {"Condicao (codigo ou dias)", "Terms (code or days)", "Condici�n (c�digo o d�as)"},
    {"Baixa com juros e multa", "Write-off with interest and fine", "Baja con intereses y multa"},
    {"Calcular juros e multa", "Calculate interest and fine", "Calcular intereses y multa"},
    {"Transferencia entre contas", "Transfer between accounts", "Transferencia entre cuentas"},
    {"Conta de origem", "Source account", "Cuenta de origen"},
    {"Data (AAAAMMDD)", "Date (YYYYMMDD)", "Fecha (AAAAMMDD)"},
    {"Movimento avulso", "Standalone movement", "Movimiento suelto"},
    {"Despesa a pagar", "Expense payable", "Gasto a pagar"},
    {"Emissao (AAAAMMDD)", "Issue date (YYYYMMDD)", "Emisi�n (AAAAMMDD)"},
    {"Condicao de pagamento", "Payment terms", "Condici�n de pago"},
    {"Relatorio: titulos por atraso", "Report: receivables by delay", "Informe: t�tulos por atraso"},
    {"Relatorio: extrato da conta", "Report: account statement", "Informe: extracto de la cuenta"},
    {"Relatorio: fluxo de caixa projetado", "Report: projected cash flow", "Informe: flujo de caja proyectado"},
    {"Inicio (AAAAMMDD)", "Start (YYYYMMDD)", "Inicio (AAAAMMDD)"},
    {"Banco: dados de cobranca da conta", "Bank: account billing data", "Banco: datos de cobranza de la cuenta"},
    {"Conta financeira", "Financial account", "Cuenta financiera"},
    {"001 Banco do Brasil", "001 Banco do Brasil", "001 Banco do Brasil"},
    {"033 Santander", "033 Santander", "033 Santander"},
    {"104 Caixa", "104 Caixa", "104 Caixa"},
    {"237 Bradesco", "237 Bradesco", "237 Bradesco"},
    {"341 Itau", "341 Itau", "341 Itau"},
    {"756 Sicoob", "756 Sicoob", "756 Sicoob"},
    {"Agencia/cooperativa (4 digitos)", "Branch/coop (4 digits)", "Agencia/cooperativa (4 d�gitos)"},
    {"Carteira (Santander: 101/104)", "Portfolio (Santander: 101/104)", "Cartera (Santander: 101/104)"},
    {"Banco: gerar boleto do titulo", "Bank: generate slip for receivable", "Banco: generar boleto del t�tulo"},
    {"Titulo a receber (documento com a parcela)", "Receivable (document with installment)", "T�tulo a recibir (documento con la parcela)"},
    {"Banco: gerar remessa CNAB", "Bank: generate CNAB remittance", "Banco: generar remesa CNAB"},
    {"Conta de cobranca", "Billing account", "Cuenta de cobranza"},
    {"Banco: ler retorno CNAB (baixa)", "Bank: read CNAB return (write-off)", "Banco: leer retorno CNAB (baja)"},
    {"Banco: importar extrato OFX", "Bank: import OFX statement", "Banco: importar extracto OFX"},
    {"Banco: conciliar automatico", "Bank: auto reconcile", "Banco: conciliar autom�tico"},
    {"Banco: conciliar na mao", "Bank: manual reconcile", "Banco: conciliar manual"},
    {"Banco: lancar linha do extrato (tarifa)", "Bank: post statement line (fee)", "Banco: registrar l�nea del extracto (tarifa)"},
    {"Centro de custo (vazio = nenhum)", "Cost center (empty = none)", "Centro de costo (vac�o = ninguno)"},
    {"Relatorio: conciliacao bancaria", "Report: bank reconciliation", "Informe: conciliaci�n bancaria"},
    {"Saldo e custo medio", "Balance and average cost", "Saldo y costo medio"},
    {"Controle de lote/serie/endereco", "Lot/serial/bin control", "Control de lote/serie/ubicaci�n"},
    {"Controla endereco", "Controls bin", "Controla ubicaci�n"},
    {"Cadastrar endereco", "Register bin", "Registrar ubicaci�n"},
    {"Mudar lote de endereco", "Move lot between bins", "Mover lote de ubicaci�n"},
    {"Endereco de origem", "Source bin", "Ubicaci�n de origen"},
    {"Fechar mes", "Close month", "Cerrar mes"},
    {"Reabrir ultimo mes fechado", "Reopen last closed month", "Reabrir �ltimo mes cerrado"},
    {"Relatorio: kardex", "Report: kardex", "Informe: kardex"},
    {"Relatorio: posicao valorizada", "Report: valued position", "Informe: posici�n valorizada"},
    {"Armazem (vazio = todos)", "Warehouse (empty = all)", "Almac�n (vac�o = todos)"},
    {"Relatorio: saldo por lote/endereco", "Report: balance by lot/bin", "Informe: saldo por lote/ubicaci�n"},
    {"Produto (vazio = todos)", "Product (empty = all)", "Producto (vac�o = todos)"},
    {"Relatorio: lotes a vencer", "Report: lots to expire", "Informe: lotes a vencer"},
    {"Vencendo em ate (dias)", "Expiring within (days)", "Venciendo en hasta (d�as)"},
    {"Relatorio: fechamento do mes", "Report: month closing", "Informe: cierre del mes"},
    {"Centro de custo", "Cost center", "Centro de costo"},
    {"Codigo do centro", "Center code", "C�digo del centro"},
    {"Corrigir lancamentos antigos (estorno e lancamento certo)", "Fix old entries (reversal and correct entry)", "Corregir asientos antiguos (extorno y asiento correcto)"},
    {"Relatorio: razao da conta", "Report: account ledger", "Informe: raz�n de la cuenta"},
    {"Conta (ex.: 1.01.001)", "Account (e.g.: 1.01.001)", "Cuenta (ej.: 1.01.001)"},
    {"Relatorio: balancete do periodo", "Report: trial balance for period", "Informe: balance de comprobaci�n del per�odo"},
    {"Relatorio: DRE do periodo", "Report: income statement for period", "Informe: DRE del per�odo"},
    {"Relatorio: resultado por centro de custo", "Report: result by cost center", "Informe: resultado por centro de costo"},
    {"Gerar pedidos da solicitacao (menor preco)", "Generate orders from request (lowest price)", "Generar pedidos de la solicitud (menor precio)"},
    {"Aprovar ou rejeitar pedido (alcada)", "Approve or reject order (authority)", "Aprobar o rechazar pedido (al�ada)"},
    {"Regra de retencao (ISS, IRRF, INSS, PIS, COFINS, CSLL)", "Withholding rule (ISS, IRRF, INSS, PIS, COFINS, CSLL)", "Regla de retenci�n (ISS, IRRF, INSS, PIS, COFINS, CSLL)"},
    {"Codigo da retencao", "Withholding code", "C�digo de retenci�n"},
    {"Aliquota %", "Rate %", "Al�cuota %"},
    {"NF-e: buscar na SEFAZ", "e-invoice: search SEFAZ", "NF-e: buscar en SEFAZ"},
    {"NF-e: manifestar", "e-invoice: acknowledge", "NF-e: manifestar"},
    {"Chave da NF-e recebida", "Received e-invoice key", "Clave de la NF-e recibida"},
    {"Nao realizada", "Not performed", "No realizada"},
    {"Justificativa (so' nao realizada; minimo 15 letras)", "Justification (only 'not performed'; min 15 letters)", "Justificaci�n (solo 'no realizada'; m�nimo 15 letras)"},
    {"NF-e: importar como entrada", "e-invoice: import as inbound", "NF-e: importar como entrada"},
    {"Relatorio: pedidos em aberto", "Report: open orders", "Informe: pedidos en aberto"},
    {"Relatorio: compras por fornecedor", "Report: purchases by supplier", "Informe: compras por proveedor"},
    {"Relatorio: solicitacoes pendentes", "Report: pending requests", "Informe: solicitudes pendientes"},
    {"Relatorio: retencoes do mes", "Report: month withholdings", "Informe: retenciones del mes"},
    {"Relatorio: NF-e recebidas", "Report: received e-invoices", "Informe: NF-e recibidas"},
    {"Cliente (novo ou alterar)", "Customer (new or update)", "Cliente (nuevo o modificar)"},
    {"Preco na tabela", "Price in table", "Precio en la tabla"},
    {"Tabela (vazio = PADRAO)", "Table (empty = PADRAO)", "Tabla (vac�o = PADRAO)"},
    {"Sarney: regra de reajuste programado de precos", "Sarney: scheduled price adjustment rule", "Sarney: regla de reajuste programado de precios"},
    {"Total de aplicacoes", "Total applications", "Total de aplicaciones"},
    {"Sarney: % proprio do produto na regra (0 remove)", "Sarney: product's own % in rule (0 removes)", "Sarney: % propio del producto en la regla (0 quita)"},
    {"Regra (codigo)", "Rule (code)", "Regla (c�digo)"},
    {"Crypto: wallet (recebimento em moeda digital)", "Crypto: wallet (digital currency receipt)", "Cripto: billetera (recibo en moneda digital)"},
    {"Endereco da wallet", "Wallet address", "Direcci�n de la billetera"},
    {"Liberar pedido (credito/estoque)", "Release order (credit/stock)", "Liberar pedido (cr�dito/inventario)"},
    {"Cancelar pedido", "Cancel order", "Cancelar pedido"},
    {"Relatorio: faturamento e margem", "Report: billing and margin", "Informe: facturaci�n y margen"},
    {"Agrupar por", "Group by", "Agrupar por"},
    {"Relatorio: carteira de pedidos", "Report: order backlog", "Informe: cartera de pedidos"},
    {"Relatorio: curva ABC", "Report: ABC curve", "Informe: curva ABC"},
    {"Lancar credito", "Post credit", "Registrar cr�dito"},
    {"Aliquota da NCM (IBS/CBS)", "NCM rate (IBS/CBS)", "Al�cuota de la NCM (IBS/CBS)"},
    {"Vigencia inicio (AAAAMMDD)", "Validity start (YYYYMMDD)", "Vigencia inicio (AAAAMMDD)"},
    {"Simples: configurar anexo padrao", "Simples: set default annex", "Simples: configurar anexo est�ndar"},
    {"Inicio de atividade (AAAAMM; vazio se tem mais de 12 meses)", "Activity start (YYYYMM; empty if over 12 months)", "Inicio de actividad (AAAAMM; vac�o si tiene m�s de 12 meses)"},
    {"Simples: atividade (codigo e anexo)", "Simples: activity (code and annex)", "Simples: actividad (c�digo y anexo)"},
    {"Codigo da atividade (ate 10 caracteres)", "Activity code (up to 10 chars)", "C�digo de la actividad (hasta 10 caracteres)"},
    {"Simples: produto (atividade, ST, monofasico)", "Simples: product (activity, ST, monophase)", "Simples: producto (actividad, ST, monof�sico)"},
    {"ICMS por substituicao tributaria", "ICMS tax substitution", "ICMS por sustituci�n tributaria"},
    {"Simples: nota de exportacao", "Simples: export invoice", "Simples: nota de exportaci�n"},
    {"Chave da nota", "Invoice key", "Clave de la nota"},
    {"Simples: folha e receita externa do mes", "Simples: payroll and external monthly revenue", "Simples: n�mina e ingreso externo del mes"},
    {"Folha do mes (salarios + pro-labore + encargos)", "Monthly payroll (wages + pro-labore + charges)", "N�mina del mes (salarios + pro-labore + cargas)"},
    {"Simples: feriado municipal/estadual", "Simples: municipal/state holiday", "Simples: feriado municipal/estatal"},
    {"Data do feriado (AAAAMMDD)", "Holiday date (YYYYMMDD)", "Fecha del feriado (AAAAMMDD)"},
    {"Simples: apurar mes (DAS)", "Simples: assess month (DAS)", "Simples: liquidar mes (DAS)"},
    {"Relatorio: extrato da apuracao do Simples", "Report: Simples assessment statement", "Informe: extracto de la liquidaci�n del Simples"},
    {"Relatorio: acompanhamento anual do Simples", "Report: Simples annual tracking", "Informe: seguimiento anual del Simples"},
    {"Ano (AAAA)", "Year (YYYY)", "A�o (AAAA)"},
    {"Movimento com custo (entrada/saida)", "Movement with cost (in/out)", "Movimiento con costo (entrada/salida)"},
    {"Endereco (vazio se nao controla)", "Bin (empty if not controlled)", "Ubicaci�n (vac�o si no controla)"},
    {"Inventario (contagem)", "Stocktake (count)", "Inventario (conteo)"},
    {"Custo se o produto nao tem custo medio", "Cost if product has no average cost", "Costo si el producto no tiene costo medio"},
    {"Lote/series separadas por ; (vazio se nao controla)", "Lots/serials separated by ; (empty if not controlled)", "Lotes/series separados por ; (vac�o si no controla)"},
    {"Transferencia entre armazens", "Transfer between warehouses", "Transferencia entre almacenes"},
    {"Validade (AAAAMMDD)", "Expiration (YYYYMMDD)", "Vencimiento (AAAAMMDD)"},
    {"Rateio entre centros de custo", "Split between cost centers", "Distribuci�n entre centros de costo"},
    {"Codigo do rateio", "Split code", "C�digo de distribuci�n"},
    {"Solicitacao de compra", "Purchase request", "Solicitud de compra"},
    {"Pedido de compra com itens", "Purchase order with items", "Pedido de compra con �tems"},
    {"Documento de entrada", "Inbound document", "Documento de entrada"},
    {"Nota fiscal", "Invoice", "Nota fiscal"},
    {"Retencoes (codigos separados por virgula)", "Withholdings (codes separated by comma)", "Retenciones (c�digos separados por coma)"},
    {"Produto recebido (sem itens = todo o pendente)", "Received product (no items = all pending)", "Producto recibido (sin �tems = todo el pendiente)"},
    {"Devolucao de compra", "Purchase return", "Devoluci�n de compra"},
    {"Nota fiscal de entrada", "Inbound invoice", "Nota fiscal de entrada"},
    {"Chave da NF-e do fornecedor (vazio = a da entrada)", "Supplier e-invoice key (empty = inbound one)", "Clave de la NF-e del proveedor (vac�o = la de entrada)"},
    {"Produto devolvido", "Returned product", "Producto devuelto"},
    {"Pedido de venda", "Sales order", "Pedido de venta"},
    {"Faturar pedido (documento de saida)", "Bill order (outbound document)", "Facturar pedido (documento de salida)"},
    {"Produto a faturar (sem itens = todo o saldo)", "Product to bill (no items = all balance)", "Producto a facturar (sin �tems = todo el saldo)"},
    {"Devolucao de venda", "Sales return", "Devoluci�n de venta"},
    {"Baixar titulo", "Write off receivable", "Bajar t�tulo"},
    {"Gerar guia", "Generate slip", "Generar gu�a"},
    {"Baixar guia", "Write off slip", "Bajar gu�a"},
    {"Parcelar guia", "Split slip in installments", "Parcelar gu�a"},
    {"Calcular juros", "Calculate interest", "Calcular intereses"},
    {"Protestar guia", "Protest slip", "Protestar gu�a"},
    {"Vender fiado", "Sell on credit", "Vender fiado"},
    {"Juros do fiado", "Credit interest", "Intereses del fiado"},
    {"Conta a debito", "Debit account", "Cuenta a d�bito"},
    {"Cotacao de fornecedor", "Supplier quote", "Cotizaci�n de proveedor"},
    {"Menor preco cotado", "Lowest quoted price", "Menor precio cotizado"},
    {"Novo fornecedor", "New supplier", "Nuevo proveedor"},
    {"informe a UF e o municipio", "enter state and city", "informe la UF y el municipio"},
    {"nenhum municipio de ", "no city in ", "ning�n municipio de "},
    {" com '", " with '", " con '"},
    {"municipio ambiguo, use o codigo IBGE: ", "ambiguous city, use IBGE code: ", "municipio ambiguo, use el c�digo IBGE: "},
    {"cotacao de ", "quote from ", "cotizaci�n de "},
    {" gravada: ", " saved: ", " guardada: "},
    {"fornecedor ou produto inexistente, ou preco invalido", "supplier or product not found, or invalid price", "proveedor o producto inexistente, o precio inv�lido"},
    {"sem cotacao para ", "no quote for ", "sin cotizaci�n para "},
    {"menor preco cotado de ", "lowest quoted price from ", "menor precio cotizado de "},
    {"credito recusado", "credit refused", "cr�dito rechazado"},
    {"credito ", "credit ", "cr�dito "},
    {"Anexo ", "Annex ", "Anexo "},
    {" | aliquota efetiva ", " | effective rate ", " | al�cuota efectiva "},
    {" vence ", " due ", " vence "},
    {"Municipio (nome ou codigo IBGE)", "City (name or IBGE code)", "Municipio (nombre o c�digo IBGE)"},
    {"1 contribuinte (com IE)", "1 taxpayer (with state reg.)", "1 contribuyente (con IE)"},
    {"Inscricao estadual (vazio se nao contribuinte)", "State registration (empty if not taxpayer)", "Inscripci�n estatal (vac�o si no contribuyente)"},
    {"DF-e: o que falta para emitir (roteiro)", "e-docs: what's missing to issue (checklist)", "DF-e: qu� falta para emitir (ruta)"},
    {"Testar a comunicacao com a SEFAZ agora", "Test SEFAZ communication now", "Probar la comunicaci�n con SEFAZ ahora"},
    {"DF-e: emitente (CNPJ, IE, regime, endereco)", "e-docs: issuer (tax id, state reg., regime, address)", "DF-e: emisor (CNPJ, IE, r�gimen, direcci�n)"},
    {"Nome fantasia", "Trade name", "Nombre fantasia"},
    {"Inscricao municipal (vazio = nao tem)", "Municipal registration (empty = none)", "Inscripci�n municipal (vac�o = no tiene)"},
    {"DF-e: certificado digital A1", "e-docs: A1 digital certificate", "DF-e: certificado digital A1"},
    {"DF-e: configuracao (ambiente, NFC-e, serie, CSC, padroes)", "e-docs: settings (environment, NFC-e, series, CSC, defaults)", "DF-e: configuraci�n (ambiente, NFC-e, serie, CSC, est�ndares)"},
    {"2 homologacao", "2 sandbox", "2 homologaci�n"},
    {"1 producao", "1 production", "1 producci�n"},
    {"NFC-e na frente de loja", "NFC-e at storefront", "NFC-e en frente de tienda"},
    {"NF-e no faturamento e nas devolucoes", "e-invoice in billing and returns", "NF-e en facturaci�n y devoluciones"},
    {"Forma de pagamento da NF-e de venda (15 boleto, 99 outros...)", "Payment method of sales e-invoice (15 slip, 99 other...)", "Forma de pago de la NF-e de venta (15 boleto, 99 otros...)"},
    {"NFS-e (servicos, padrao nacional)", "service e-invoice (national standard)", "NFS-e (servicios, est�ndar nacional)"},
    {"Proximo numero da NFC-e (vazio = segue a numeracao)", "Next NFC-e number (empty = follows numbering)", "Pr�ximo n�mero de la NFC-e (vac�o = sigue la numeraci�n)"},
    {"CSOSN padrao (Simples)", "Default CSOSN (Simples)", "CSOSN est�ndar (Simples)"},
    {"ID do CSC (so' QR Code versao 2)", "CSC ID (QR Code version 2 only)", "ID del CSC (solo QR Code versi�n 2)"},
    {"Responsavel tecnico: CNPJ (vazio = nao informa)", "Technical responsible: tax id (empty = omit)", "Responsable t�cnico: CNPJ (vac�o = no informa)"},
    {"Responsavel tecnico: e-mail", "Technical responsible: e-mail", "Responsable t�cnico: e-mail"},
    {"DF-e: perfil fiscal de produto", "e-docs: product fiscal profile", "DF-e: perfil fiscal de producto"},
    {"GTIN/EAN (vazio = do codigo de barras da loja)", "GTIN/EAN (empty = store barcode)", "GTIN/EAN (vac�o = c�digo de barras de la tienda)"},
    {"CST do ICMS (regime normal; vazio = padrao)", "ICMS CST (normal regime; empty = default)", "CST del ICMS (r�gimen normal; vac�o = est�ndar)"},
    {"Origem 0 a 8 (vazio = padrao)", "Origin 0 to 8 (empty = default)", "Origen 0 a 8 (vac�o = est�ndar)"},
    {"DF-e: status do servico da SEFAZ", "e-docs: SEFAZ service status", "DF-e: estado del servicio de SEFAZ"},
    {"DF-e: transmitir NFC-e em contingencia", "e-docs: transmit NFC-e in contingency", "DF-e: transmitir NFC-e en contingencia"},
    {"DF-e: consultar documento na SEFAZ", "e-docs: query document at SEFAZ", "DF-e: consultar documento en SEFAZ"},
    {"Chave de acesso", "Access key", "Clave de acceso"},
    {"DF-e: cancelar documento", "e-docs: cancel document", "DF-e: cancelar documento"},
    {"DF-e: inutilizar faixa de numeros", "e-docs: void number range", "DF-e: inutilizar rango de n�meros"},
    {"65 NFC-e", "65 NFC-e", "65 NFC-e"},
    {"55 NF-e", "55 NF-e", "55 NF-e"},
    {"DF-e: inutilizar numeros das notas rejeitadas", "e-docs: void numbers of rejected invoices", "DF-e: inutilizar n�meros de las notas rechazadas"},
    {"Justificativa (minimo 15 letras)", "Justification (min 15 letters)", "Justificaci�n (m�nimo 15 letras)"},
    {"DF-e: cadastro fiscal de cliente ou fornecedor (NF-e)", "e-docs: customer/supplier fiscal register (e-invoice)", "DF-e: registro fiscal de cliente o proveedor (NF-e)"},
    {"DF-e: carta de correcao (NF-e)", "e-docs: correction letter (e-invoice)", "DF-e: carta de correcci�n (NF-e)"},
    {"Chave de acesso da NF-e", "E-invoice access key", "Clave de acceso de la NF-e"},
    {"Correcao (15 a 1000 letras; nao corrige valores, impostos, quantidades, datas nem as partes)", "Correction (15-1000 letters; does not fix amounts, taxes, quantities, dates or parties)", "Correcci�n (15 a 1000 letras; no corrige valores, impuestos, cantidades, fechas ni las partes)"},
    {"DF-e: resolver NF-e/NFS-e sem resposta da SEFAZ", "e-docs: resolve e-invoice with no SEFAZ reply", "DF-e: resolver NF-e/NFS-e sin respuesta de SEFAZ"},
    {"NF-e: ", "e-invoice: ", "NF-e: "},
    {" | NFS-e: ", " | service e-invoice: ", " | NFS-e: "},
    {"DF-e: DANFE/DANFSe de um documento (link)", "e-docs: DANFE/DANFSe of a document (link)", "DF-e: DANFE/DANFSe de un documento (enlace)"},
    {"Abra no navegador: ", "Open in the browser: ", "Abra en el navegador: "},
    {"DF-e: servico fiscal (NFS-e)", "e-docs: fiscal service (service invoice)", "DF-e: servicio fiscal (NFS-e)"},
    {"Codigo do servico", "Service code", "C�digo del servicio"},
    {"Codigo de tributacao nacional (6 digitos, ex.: 010101)", "National tax code (6 digits, e.g.: 010101)", "C�digo de tributaci�n nacional (6 d�gitos, ej.: 010101)"},
    {"NBS (9 digitos; vazio = nao informa)", "NBS (9 digits; empty = omit)", "NBS (9 d�gitos; vac�o = no informa)"},
    {"DF-e: faturar servico (NFS-e)", "e-docs: bill service (service invoice)", "DF-e: facturar servicio (NFS-e)"},
    {"Descricao complementar", "Complementary description", "Descripci�n complementaria"},
    {"ISS retido pelo tomador", "ISS withheld by payer", "ISS retenido por el tomador"},
    {"DF-e: cancelar NFS-e", "e-docs: cancel service invoice", "DF-e: cancelar NFS-e"},
    {"Chave da NFS-e (50 digitos)", "Service e-invoice key (50 digits)", "Clave de la NFS-e (50 d�gitos)"},
    {"1 erro na emissao", "1 issuance error", "1 error en la emisi�n"},
    {"DF-e: SPED Fiscal (EFD ICMS/IPI) da competencia", "e-docs: SPED Fiscal (EFD ICMS/IPI) for period", "DF-e: SPED Fiscal (EFD ICMS/IPI) del per�odo"},
    {"0 original", "0 original", "0 original"},
    {"1 retificadora total", "1 full amendment", "1 rectificadora total"},
    {"DF-e: configuracao da EFD (contabilista, receitas, vencimento)", "e-docs: EFD settings (accountant, revenues, due date)", "DF-e: configuraci�n de la EFD (contador, ingresos, vencimiento)"},
    {"Perfil de apresentacao (A, B ou C, conforme a UF)", "Presentation profile (A, B or C, per state)", "Perfil de presentaci�n (A, B o C, seg�n la UF)"},
    {"0 industrial ou equiparado", "0 industrial or equivalent", "0 industrial o equiparado"},
    {"Codigo de receita do ICMS proprio (UF)", "Revenue code for own ICMS (state)", "C�digo de ingreso del ICMS propio (UF)"},
    {"Codigo de receita do DIFAL", "Revenue code for DIFAL", "C�digo de ingreso del DIFAL"},
    {"Dia do vencimento do ICMS no mes seguinte", "ICMS due day in following month", "D�a del vencimiento del ICMS en el mes siguiente"},
    {"Saldo credor de ICMS antes do 1o arquivo (0 se nao ha)", "ICMS credit balance before 1st file (0 if none)", "Saldo acreedor de ICMS antes del 1er archivo (0 si no hay)"},
    {"Contabilista: nome", "Accountant: name", "Contador: nombre"},
    {"Contabilista: CRC", "Accountant: CRC", "Contador: CRC"},
    {"Contabilista: e-mail", "Accountant: e-mail", "Contador: e-mail"},
    {"Contabilista: CEP", "Accountant: ZIP", "Contador: CEP"},
    {"Contabilista: numero", "Accountant: number", "Contador: n�mero"},
    {"Contabilista: UF", "Accountant: state", "Contador: UF"},
    {"Relatorio: documentos eletronicos", "Report: electronic documents", "Informe: documentos electr�nicos"},
    {"Situacao (vazio = todas)", "Status (empty = all)", "Situaci�n (vac�o = todas)"},
    {"Nenhum certificado instalado.", "No certificate installed.", "Ning�n certificado instalado."},
    {"Instalado: ", "Installed: ", "Instalado: "},
    {"), valido ate ", "), valid until ", "), v�lido hasta "},
    {"Nova empresa", "New company", "Nueva empresa"},
    {"Nova unidade", "New unit", "Nueva unidad"},
    {"Codigo UU (2 digitos)", "UU code (2 digits)", "C�digo UU (2 d�gitos)"},
    {"Nova filial", "New branch", "Nueva sucursal"},
    {"Codigo EEUUFF", "EEUUFF code", "C�digo EEUUFF"},
    {"Novo usuario", "New user", "Nuevo usuario"},
    {"Codigo (letras, numeros e _)", "Code (letters, numbers and _)", "C�digo (letras, n�meros y _)"},
    {"Senha (min 8, maiuscula, minuscula, numero e simbolo)", "Password (min 8, upper, lower, digit and symbol)", "Contrase�a (m�n 8, may�scula, min�scula, n�mero y s�mbolo)"},
    {"Vincular usuario a empresa", "Link user to company", "Vincular usuario a empresa"},
    {"Alterar usuario (senha, nome, perfil)", "Update user (password, name, profile)", "Modificar usuario (contrase�a, nombre, perfil)"},
    {"Usuario (vazio = voce)", "User (empty = you)", "Usuario (vac�o = usted)"},
    {"Confirme a senha", "Confirm the password", "Confirme la contrase�a"},
    {"Permissao de perfil", "Profile permission", "Permiso de perfil"},
    {"Perfil (ex.: USUARIO, OPERADOR)", "Profile (e.g.: USUARIO, OPERADOR)", "Perfil (ej.: USUARIO, OPERADOR)"},
    {"Ciclo do usuario", "User lifecycle", "Ciclo del usuario"},
    {"Eliminar acessos", "Revoke accesses", "Eliminar accesos"},
    {"Conta de servico: voltar a trocar", "Service account: switch back", "Cuenta de servicio: volver a cambiar"},
    {"Agendar rotina", "Schedule routine", "Programar rutina"},
    {"Horario HHMM", "Time HHMM", "Horario HHMM"},
    {"Dia (D = diario, M01..M28 = dia do mes)", "Day (D = daily, M01..M28 = day of month)", "D�a (D = diario, M01..M28 = d�a del mes)"},
    {"Desativar agendamento", "Disable schedule", "Desactivar programaci�n"},
    {"Relatorio: permissoes do perfil", "Report: profile permissions", "Informe: permisos del perfil"},
    {"Relatorio: agendamentos", "Report: schedules", "Informe: programaciones"},
    {"senhas diferentes", "passwords differ", "contrase�as diferentes"},
    {"usuario atualizado", "user updated", "usuario actualizado"},
    {"nada a alterar", "nothing to change", "nada a modificar"},
    {"somente o super altera a conta super", "only super can change the super account", "solo el super modifica la cuenta super"},
    {"usuario inexistente", "user not found", "usuario inexistente"},
    {"informe o perfil", "enter the profile", "informe el perfil"},
    {" concedido a ", " granted to ", " concedido a "},
    {" revogado de ", " revoked from ", " revocado de "},
    {"informe o usuario", "enter the user", "informe el usuario"},
    {"feito: ", "done: ", "hecho: "},
    {"Ultima execucao", "Last run", "�ltima ejecuci�n"},
    {"Produto ", "Product ", "Producto "},
    {": quantidade ", ": quantity ", ": cantidad "},
    {"sem permissao FATURAMENTO/LIBERA para forcar", "no FATURAMENTO/LIBERA permission to force", "sin permiso FATURAMENTO/LIBERA para forzar"},
    {"Linha digitavel: ", "Digitable line: ", "L�nea digitale: "},
    {" | nosso numero ", " | our number ", " | nuestro n�mero "},
    {" | vencimento ", " | due ", " | vencimiento "},
    {"arquivo vazio ou nao encontrado: ", "empty or missing file: ", "archivo vac�o o no encontrado: "},
    {"Sem permissao para ", "No permission for ", "Sin permiso para "},
    {" recusado: ", " refused: ", " rechazado: "},
    {"Tabela ", "Table ", "Tabla "},
    {" ainda nao existe nesta empresa.", " does not exist yet in this company.", " a�n no existe en esta empresa."},
    {"Relatorio vazio.", "Empty report.", "Informe vac�o."},
    {" fora do search_path", " out of search_path", " fuera del search_path"},
    {" indisponivel.", " unavailable.", " no disponible."},
    {"sem_permissao: so ADMIN da empresa altera outro usuario dela", "no_permission: only company ADMIN changes its users", "sin_permiso: solo ADMIN de la empresa modifica sus usuarios"},
    {"sem_permissao: ninguem altera o proprio perfil", "no_permission: nobody changes their own profile", "sin_permiso: nadie modifica su propio perfil"},
    {"senha_recusada: ", "password_refused: ", "contrase�a_rechazada: "},
    {"sem resposta", "no reply", "sin respuesta"},
    {"Fiscal - produtos", "Tax - products", "Fiscal - productos"},
    {"Fiscal - notas", "Tax - invoices", "Fiscal - notas"},
    {"Fiscal - apuracao, credito, aliquota", "Tax - assessment, credit, rate", "Fiscal - liquidaci�n, cr�dito, al�cuota"},
    {"Estoque, vendas e fiado", "Inventory, sales and credit", "Inventario, ventas y fiado"},
    {"Usuarios (API)", "Users (API)", "Usuarios (API)"},
    {"Empresas e unidades (API)", "Companies and units (API)", "Empresas y unidades (API)"},
    {"Monitor de sessoes (API)", "Session monitor (API)", "Monitor de sesiones (API)"},
    {"Relatorio gerencial (API)", "Management report (API)", "Informe gerencial (API)"},
    {"Compras - aprovacao de alcada", "Purchasing - authority approval", "Compras - aprobaci�n de al�ada"},
    {"Faturamento - liberacao forcada", "Billing - forced release", "Facturaci�n - liberaci�n forzada"},
    {"Frente de loja - orcamento", "Storefront - quote", "Frente de tienda - presupuesto"},
    {"Frente de loja - cadastros e gerencial", "Storefront - registers and management", "Frente de tienda - registros y gerencial"},
    {"Frente de loja - libera desconto acima do limite", "Storefront - release discount above limit", "Frente de tienda - libera descuento sobre el l�mite"},
    {"Financeiro - boleto, CNAB e conciliacao", "Finance - slip, CNAB and reconciliation", "Finanzas - boleto, CNAB y conciliaci�n"},
    {"Fiscal - documentos eletronicos: emitente, certificado, cancelamento, inutilizacao", "Tax - e-docs: issuer, certificate, cancellation, voiding", "Fiscal - documentos electr�nicos: emisor, certificado, cancelaci�n, inutilizaci�n"},
    {"so o ADMIN da empresa ou o super alteram permissoes", "only company ADMIN or super can change permissions", "solo el ADMIN de la empresa o el super modifican permisos"},
    {"o ADMIN so altera permissoes da propria empresa", "ADMIN only changes permissions of its own company", "el ADMIN solo modifica permisos de su propia empresa"},
    {"empresa nao informada", "company not informed", "empresa no informada"},
    {"perfil invalido: use letras, numeros e _", "invalid profile: use letters, numbers and _", "perfil inv�lido: use letras, n�meros y _"},
    {"o perfil ADMIN tem todas as permissoes e nao e editavel", "the ADMIN profile has all permissions and is not editable", "el perfil ADMIN tiene todos los permisos y no es editable"},
    {"area inexistente: ", "unknown area: ", "�rea inexistente: "},
    {"falha ao gravar a permissao", "failed to save permission", "fallo al grabar el permiso"},
    {"ok", "ok", "ok"},
    {"so o super altera permissoes para todas as empresas", "only super changes permissions for all companies", "solo el super modifica permisos para todas las empresas"}
}
     as Array
    EndIf
Return aGEBI18N

/*/{Protheus.doc} GEBI18NFRAG
    Fragmentos para traducao de mensagens compostas: chaves do dicionario
    com espaco numa das bordas (+ poucos sufixos pontuados), da mais longa
    para a mais curta para evitar sombreamento parcial.
    @type function
    @return {aFrags}
/*/
Static Function GEBI18NFRAG()
    If aGEBI18NF == Nil
        aGEBI18NF := {
    "municipio ambiguo, use o codigo IBGE: ",
    ". Peca ao super: Nucleo > Permissoes.",
    "arquivo vazio ou nao encontrado: ",
    " ainda nao existe nesta empresa.",
    " Para enviar o .pfx abra ",
    ". Peca ao administrador.",
    "voce esta vinculado a ",
    "menor preco cotado de ",
    " | aliquota efetiva ",
    "nenhum municipio de ",
    " fora do search_path",
    "Abra no navegador: ",
    "Sem permissao para ",
    "area inexistente: ",
    "sem cotacao para ",
    "Linha digitavel: ",
    "senha_recusada: ",
    "Senha recusada: ",
    " | nosso numero ",
    "), valido ate ",
    " | vencimento ",
    "Nova senha de ",
    " indisponivel.",
    ": quantidade ",
    " revogado de ",
    " concedido a ",
    " recusado: ",
    "Bem-vindo, ",
    " vencido(s)",
    "cotacao de ",
    "Instalado: ",
    " vencida(s)",
    " produto(s)",
    " em aberto",
    " titulo(s)",
    " | NFS-e: ",
    " gravada: ",
    " empresas",
    " conta(s)",
    "credito ",
    "Produto ",
    "feito: ",
    "Tabela ",
    " vence ",
    " com '",
    "NF-e: ",
    "Anexo ",
    {"Codigo", "Code", "C�digo"},
    {"Descricao", "Description", "Descripci�n"},
    {"Nome", "Name", "Nombre"},
    {"Valor", "Amount", "Valor"},
    {"Total", "Total", "Total"},
    {"Quantidade", "Quantity", "Cantidad"},
    {"Data", "Date", "Fecha"},
    {"Hora", "Time", "Hora"},
    {"Usuario", "User", "Usuario"},
    {"Documento", "Document", "Documento"},
    {"Vencimento", "Due date", "Vencimiento"},
    {"Emissao", "Issue", "Emisi�n"},
    {"Competencia", "Period", "Per�odo"},
    {"Condicao", "Terms", "Condici�n"},
    {"Preco", "Price", "Precio"},
    {"Produto", "Product", "Producto"},
    {"Fornecedor", "Supplier", "Proveedor"},
    {"Minimo", "Minimum", "M�nimo"},
    {"Situacao", "Status", "Situaci�n"},
    {"Status", "Status", "Estado"},
    {"Conta", "Account", "Cuenta"},
    {"Numero", "Number", "N�mero"},
    {"Guia", "Slip", "Gu�a"},
    {"Perfil", "Profile", "Perfil"},
    {"Saldo", "Balance", "Saldo"},
    {"Endereco", "Bin", "Ubicaci�n"},
    {"Lote", "Lot", "Lote"},
    {"Unidade", "Unit", "Unidad"},
    {"Cliente", "Customer", "Cliente"},
    {"Tipo", "Type", "Tipo"},
    {"Serie", "Series", "Serie"},
    {"Anexo", "Annex", "Anexo"},
    {"Atividade", "Activity", "Actividad"},
    {"Uf", "State", "UF"},
    {"Municipio", "City", "Municipio"},
    {"Rastrear", "Track", "Rastrear"},
    {"Entrar", "Sign in", "Entrar"},
    {"Continuar", "Continue", "Continuar"},
    {"Pedido", "Order", "Pedido"},
    {"Entrada", "Inbound", "Entrada"},
    {"Nota", "Invoice", "Nota"},
    {"Calculo", "Calculation", "C�lculo"},
    {"Apuracao", "Assessment", "Liquidaci�n"},
    {"Parcelas", "Installments", "Parcelas"},
    {"Cobranca", "Collection", "Cobranza"},
    {"Baixa", "Write-off", "Baja"},
    {"Depois", "After", "Despu�s"},
    {"Acesso", "Access", "Acceso"},
    {"Dados", "Data", "Datos"},
    {"Itens", "Items", "�tems"},
    {"Trocar depois", "Change later", "Cambiar despu�s"}
} as Array
    EndIf
Return aGEBI18NF

/*/{Protheus.doc} GEBLANG
    Idioma corrente da sessao (2 letras): "pt" (default), "en" ou "es".
    Aceita oApp ou a sigla ja normalizada.
    @type function
    @param oApp, PoApp, app da sessao (usa oApp:Language())
    @return {cLang}
/*/
User Function GEBLANG(oApp)
    Local cL := "" as Character

    If oApp != Nil .And. ValType(oApp) == "O"
        cL := Lower(AllTrim(oApp:Language()))
    ElseIf ValType(oApp) == "C"
        cL := Lower(AllTrim(oApp))
    EndIf
    cL := Left(cL, 2)
    If !(aScan({"pt", "en", "es"}, {|x| x == cL}) > 0)
        cL := "pt"
    EndIf
Return cL

/*/{Protheus.doc} GEBT
    Traduz uma string pt-BR para o idioma da sessao. Tres passes:
    match exato do texto inteiro; substituicao de fragmentos dentro de
    mensagens compostas; fallback devolve o texto original.
    @type function
    @param oApp, PoApp, app da sessao (ou a sigla do idioma)
    @param cTxt, caracter, texto-fonte em portugues
    @return {cOut}
/*/
User Function GEBT(oApp, cTxt)
    Local cL  := GEBLANG(oApp) as Character
    Local nP  := 0 as Numeric
    Local aD  := GEBI18NDICT() as Array
    Local aF  := GEBI18NFRAG() as Array
    Local cOut := cTxt as Character
    Local nI  := 0 as Numeric
    Local nA  := 0 as Numeric
    Local nOff := 0 as Numeric

    If cTxt == Nil .Or. cL == "pt"
        Return cTxt
    EndIf
    nP := aScan(aD, {|x| x[1] == cTxt})
    If nP > 0
        Return IIf(cL == "en", aD[nP][2], aD[nP][3])
    EndIf
    // Passe de fragmentos: cobre "prefixo + dados" montados na fonte.
    // Varredura por posicao (nOff) � nunca re-varre o trecho ja traduzido:
    // se o fragmento pt coincidir com a traducao (pt==es: "Saldo"->"Saldo"),
    // o At() voltaria na mesma posicao e o Do While nao terminaria.
    For nI := 1 To Len(aF)
        nP := aScan(aD, {|x| x[1] == aF[nI]})
        If nP > 0
            nOff := 1
            nA := At(aF[nI], cOut)
            Do While nA > 0
                cOut := Left(cOut, nA - 1) + IIf(cL == "en", aD[nP][2], aD[nP][3]) + SubStr(cOut, nA + Len(aF[nI]))
                nOff := nA + Max(1, Len(IIf(cL == "en", aD[nP][2], aD[nP][3])))
                nA := At(aF[nI], SubStr(cOut, nOff))
                If nA > 0
                    nA := nA + nOff - 1
                EndIf
            EndDo
        EndIf
    Next nI
Return cOut

/*/{Protheus.doc} GEBTOPTS
    Traduz os rotulos de uma lista de opcoes {{rotulo, valor}, ...} no
    formato dos PoSelect/PoRadioGroup.
    @type function
    @return {aOut}
/*/
User Function GEBTOPTS(oApp, aOpts)
    Local aOut := {} as Array
    Local nI   := 0 as Numeric

    If aOpts == Nil
        Return aOpts
    EndIf
    For nI := 1 To Len(aOpts)
        AAdd(aOut, {GEBT(oApp, aOpts[nI][1]), aOpts[nI][2]})
    Next nI
Return aOut

/*/{Protheus.doc} GEBTUILANGS
    Lista de idiomas do seletor do po-page-login (prop "languages").
    @type function
    @return {aLangs}
/*/
User Function GEBTUILANGS()
    Local aOut := {} as Array
    Local oL   := Nil

    oL := JsonObject():New()
    oL["language"] := "pt"
    oL["description"] := "Portugu�s"
    AAdd(aOut, oL)
    oL := JsonObject():New()
    oL["language"] := "en"
    oL["description"] := "English"
    AAdd(aOut, oL)
    oL := JsonObject():New()
    oL["language"] := "es"
    oL["description"] := "Espa�ol"
    AAdd(aOut, oL)
Return aOut

/*/{Protheus.doc} GEBTUILIT
    Literals do po-page-login no idioma da sessao. Reaplicado a cada
    OnLanguageChange � o componente re-renderiza ao receber props novas.
    @type function
    @param oApp, PoApp, app da sessao (ou a sigla do idioma)
    @return {oLit}
/*/
User Function GEBTUILIT(oApp)
    Local cL   := GEBLANG(oApp) as Character
    Local oLit := JsonObject():New()

    If cL == "en"
        oLit["title"] := "Sign in"
        oLit["welcome"] := "Enterprise management, untangled"
        oLit["highlightInfo"] := "Tax, finance, inventory, accounting, purchasing and storefront (POS) � multiple companies and branches in a single installation."
        oLit["loginPlaceholder"] := "Enter your user"
        oLit["passwordPlaceholder"] := "Enter your password"
        oLit["loginLabel"] := "User"
        oLit["passwordLabel"] := "Password"
        oLit["rememberUser"] := "Remember me"
        oLit["loginErrorPattern"] := "Invalid user or password"
        oLit["submitLabel"] := "Sign in"
        oLit["submittedLabel"] := "Signing in..."
    ElseIf cL == "es"
        oLit["title"] := "Acceso"
        oLit["welcome"] := "Gesti�n empresarial, desenredada"
        oLit["highlightInfo"] := "Fiscal, finanzas, inventario, contabilidad, compras y frente de tienda (PDV) � varias empresas y sucursales en una sola instalaci�n."
        oLit["loginPlaceholder"] := "Ingrese su usuario"
        oLit["passwordPlaceholder"] := "Ingrese su contrase�a"
        oLit["loginLabel"] := "Usuario"
        oLit["passwordLabel"] := "Contrase�a"
        oLit["rememberUser"] := "Acceso autom�tico"
        oLit["loginErrorPattern"] := "Usuario o contrase�a inv�lidos"
        oLit["submitLabel"] := "Entrar"
        oLit["submittedLabel"] := "Entrando..."
    Else
        oLit["title"] := "Acesso"
        oLit["welcome"] := "Gest�o empresarial, desembara�ada"
        oLit["highlightInfo"] := "Fiscal, financeiro, estoque, cont�bil, compras e frente de loja (PDV) � v�rias empresas e filiais numa �nica instala��o."
        oLit["loginPlaceholder"] := "Informe seu usu�rio"
        oLit["passwordPlaceholder"] := "Informe sua senha"
        oLit["loginLabel"] := "Usu�rio"
        oLit["passwordLabel"] := "Senha"
        oLit["rememberUser"] := "Login autom�tico"
        oLit["loginErrorPattern"] := "Usu�rio ou senha inv�lidos"
        oLit["submitLabel"] := "Entrar"
        oLit["submittedLabel"] := "Entrando..."
    EndIf
Return oLit
