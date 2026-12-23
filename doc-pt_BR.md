# Construindo uma Aplicação Full Stack Profissional em Dart com AngularDart, `limitless_ui`, `essential_core` e `shelf`

Este guia mostra como desenhar e construir uma aplicação full stack séria em Dart usando:

- `ngdart: 8.0.0-dev.4`
- `ngforms: 5.0.0-dev.3`
- `ngrouter: 4.0.0-dev.3`
- `ngtest: ^5.0.0-dev.3`
- `build_runner: ^2.4.12`
- `build_test: ^2.2.2`
- `build_web_compilers: ^4.0.11`
- `limitless_ui`
- `essential_core: ^1.2.0`
- `shelf` no backend
- opcionalmente `shelf_router`, `shelf_cors_headers`, `eloquent` e `get_it`

A arquitetura recomendada aqui segue a mesma direção prática um monorepo com um pacote `core` compartilhado, um frontend AngularDart e um backend `shelf` modular capaz de escalar com múltiplos isolates.

Este não é um setup de demonstração simples. O objetivo é uma estrutura que consiga suportar módulos CRUD reais, DTOs e filtros reutilizáveis, guards de rota e middleware de autenticação, testes de browser e testes de integração no backend, deploy em produção com múltiplos isolates e manutenção de longo prazo.

Observação importante de terminologia: em servidores Dart, "multithread" normalmente significa **multi-isolate**. Isolates Dart não compartilham memória da mesma forma que threads nativas do sistema operacional. Esse é o modelo mental correto para backend escalável em Dart.

## Validação declarativa de formulários no `limitless_ui`

Para formulários AngularDart com `limitless_ui`, a direção recomendada agora é concentrar as validações simples e repetitivas no próprio componente, em vez de espalhar `invalid`, `errorText`, `class.is-invalid` e helpers manuais por toda a página.

Os blocos principais dessa API são:

- `liType`: preset de alto nível para `li-input`, útil para casos comuns como `cpf`, `email`, `phone` e `requiredText`.
- `liRules`: regras declarativas compostas por `LiRule.required()`, `LiRule.minLength(...)`, `LiRule.cpf()`, `LiRule.custom(...)` e outras.
- `liMessages`: sobrescrita por código de regra, como `required`, `cpf`, `requiredTrue` e `minLength`.
- `liValidationMode`: controla quando o erro aparece, com modos como `dirty`, `touchedOrDirty`, `submitted`, `submittedOrTouched` e `submittedOrTouchedOrDirty`. O padrão do pacote é `submittedOrTouchedOrDirty`.

### Regras e mensagens são campos do componente, não literais no template

Antes dos exemplos, uma restrição do AngularDart que define a forma correta de usar essa API: **expressões de template não aceitam literais de lista nem de mapa**. Escrever `[liRules]="[LiRule.required()]"` ou `[liMessages]="{'required': 'Informe o CPF.'}"` não compila — o compilador de templates rejeita com `Parser Error: ListLiteralImpl: Not a subset of supported Dart expressions` e `SetOrMapLiteralImpl: ...`. Closures dentro do template, como `LiRule.custom((value) => ...)`, caem na mesma regra.

Declare as regras e as mensagens como campos do componente e faça o binding pelo nome. Além de ser o único jeito que compila, isso segue a orientação geral de manter código Dart fora do template e mantém as listas com identidade estável entre ciclos de change detection.

Os construtores de regra são `const factory`, então listas fixas podem ser `static const`. A exceção é `LiRule.custom(...)`, que recebe um callback e por isso não é const: use `static final`.

Exemplo com `li-input`:

```html
<li-input
    label="CPF"
    liType="cpf"
    [liMessages]="cpfMessages"
    liValidationMode="submitted"
    [(ngModel)]="person.cpf">
</li-input>
```

```dart
static const Map<String, String> cpfMessages = <String, String>{
  'required': 'Informe o CPF.',
  'cpf': 'Digite um CPF válido.',
};
```

Exemplo com selects e seleção múltipla:

```html
<li-select
    [dataSource]="departments"
    labelKey="label"
    valueKey="id"
    [liRules]="departmentRules"
    [liMessages]="departmentMessages"
    liValidationMode="submitted"
    [(ngModel)]="person.departmentId">
</li-select>

<li-multi-select
    [dataSource]="channels"
    labelKey="label"
    valueKey="id"
    [liRules]="channelRules"
    liValidationMode="submitted"
    [(ngModel)]="person.channelIds">
</li-multi-select>
```

```dart
static const List<LiRule> departmentRules = <LiRule>[LiRule.required()];

static const Map<String, String> departmentMessages = <String, String>{
  'required': 'Escolha um departamento.',
};

// LiRule.custom recebe um callback, então não é const.
static final List<LiRule> channelRules = <LiRule>[
  LiRule.custom(
    (value) => value is Iterable && value.length >= 2
        ? null
        : 'Selecione ao menos 2 canais.',
  ),
];
```

Exemplo com checkbox e rádio:

```html
<li-checkbox
    label="Aceito os termos"
    [required]="true"
    [liMessages]="termsMessages"
    liValidationMode="submitted"
    [(ngModel)]="acceptedTerms">
</li-checkbox>

<li-radio-group
    [legend]="approvalLegend"
    [value]="approvalMode"
    [liRules]="approvalRules"
    [liMessages]="approvalMessages"
    liValidationMode="submitted">
  ...
</li-radio-group>
```

```dart
static const Map<String, String> termsMessages = <String, String>{
  'requiredTrue': 'Confirme o aceite.',
};

static const List<LiRule> approvalRules = <LiRule>[LiRule.required()];

static const Map<String, String> approvalMessages = <String, String>{
  'required': 'Selecione um modo de aprovação.',
};
```

Essa mesma base também vale para `li-date-picker`, `li-time-picker` e `li-file-upload`, com a vantagem de manter a precedência antiga:

- `invalid`, `dataInvalid` e `errorText` externos continuam tendo prioridade;
- `required`, `minLength`, `maxLength`, `pattern` e `validator` legado ainda funcionam onde já existiam;
- regras declarativas entram para reduzir verbosidade e centralizar mensagens.

Quando o formulário é maior, combine os campos com `liForm`:

```html
<form liForm #ui="liForm">
  <li-input liType="cpf" [(ngModel)]="person.cpf"></li-input>
  <li-select [liRules]="departmentRules" [(ngModel)]="person.departmentId"></li-select>
</form>
```

```dart
final isValid = await ui.validateAndFocusFirstInvalid();
```

Esse fluxo é o ponto de equilíbrio recomendado no projeto:

- regras universais ficam nos componentes;
- regras contextuais continuam na página ou no serviço;
- erros de backend ainda podem sobrescrever a mensagem final do campo.

## Nome das exportações do datatable na `1.0.0-dev.56`

### O defeito

As exportações XLSX e PDF próprias do `li-datatable` procuravam `.card-title, .datatable-title` dentro do elemento `#card` da própria tabela (o `dataTables_wrapper` interno), que nunca tem título. Toda exportação saía como `Relatório.xlsx`/`Relatório.pdf`, com "Relatório" no cabeçalho do PDF e no nome da planilha, inclusive em inglês, e a página não tinha como escolher outro nome.

### `exportFileName`

A busca no DOM saiu. O nome vem de uma entrada nova:

```html
<li-datatable
  [settings]="settings"
  [data]="data"
  exportFileName="Processos ativos">
</li-datatable>
```

- `exportFileName` (padrão `''`) dá nome ao arquivo `.xlsx`/`.pdf`, ao título no cabeçalho do PDF e à planilha.
- `resolvedExportFileName` devolve o valor sem espaços nas pontas ou, vazio, o padrão do `locale`: "Relatório" em português e "Report" em inglês.
- O nome do arquivo perde os caracteres que os sistemas de arquivos recusam (`\ / : * ? " < > |` e caracteres de controle), trocados por espaço. O nome da planilha segue as regras do XLSX: sem `[ ] : * ? / \`, sem apóstrofo nas pontas e com no máximo 31 caracteres. O cabeçalho do PDF mostra o nome como foi informado. Nome que fica vazio depois disso volta para o padrão do `locale`.
- A linha "Emitido em ... | Página n" do cabeçalho do PDF também segue o `locale`: em inglês sai "Issued on MM/dd/yyyy at HH:mm | Page n"; em português continua igual (`dd/MM/yyyy 'às' HH:mm`).

`onExportXlsx`/`onExportPdf` não mudam: a exportação customizada continua montando o próprio arquivo.

### Testes

`test/datatable/li_datatable_component_test.dart` planta um `.card-title`/`.datatable-title` dentro da tabela, exporta pelo componente e confere os nomes baixados: `Relatório` por padrão em `pt_BR`, `Report` em `en` e o `exportFileName` informado vencendo, sem os caracteres proibidos. `test/datatable/datatable_exporter_test.dart` cobre as regras de nome de arquivo e de planilha e a linha de emissão localizada. A aba de visão geral da página do datatable no exemplo tem um campo `exportFileName` ao lado dos botões XLSX e PDF.

## Rolagem do `li-pdf-viewer` no celular na `1.0.0-dev.55`

Encontrado numa aplicação que abre PDFs num `li-modal` em tela cheia no celular, e reproduzido no Chrome headless com o CSS real do tema.

### Celular: a área do documento ficava sem altura

O viewer é uma coluna flex: a toolbar e, abaixo, o `.li-pdf-viewer__content-shell` (uma linha flex com a pilha do documento e o painel lateral opcional). O `#viewerContainer`, elemento que rola, tem `height: 100%` da pilha, e a pilha ganha altura por ser esticada como item flex do shell.

Abaixo de 768 px o CSS trocava o shell para `display: block` (o painel lateral já fica escondido nessa largura). A pilha deixava de ser item flex, a altura dela virava `auto`, os `100%` do `#viewerContainer` passavam a valer a altura do conteúdo — o PDF inteiro — e o `overflow: hidden` do host cortava tudo abaixo da dobra. Nada rolava. Agora o shell continua linha flex em qualquer largura; no celular só o painel lateral se esconde.

### A barra de rolagem sumia sobre a área escura

A área do documento é escura em todos os temas (`--pdf-viewer-bg`), mas não definia a própria barra, e quem decidia era o CSS da página. Uma folha de estilo da aplicação com `::-webkit-scrollbar { width: 6px }` e polegar preto a 15%, ou `* { scrollbar-width: thin; scrollbar-color: <escuro> transparent }`, deixava a área sem barra visível nenhuma.

O `#viewerContainer` agora define `scrollbar-width` e `scrollbar-color` (Firefox, e Chrome 121+, onde um valor diferente de `auto` também desliga as regras `::-webkit-scrollbar` da página para aquele elemento) e os pseudo-elementos `::-webkit-scrollbar` para Safari e Chromium antigo. O seletor de id com o atributo de encapsulamento vence as regras globais. Os valores saem de variáveis CSS declaradas no host, e a aplicação muda a barra sem `::ng-deep`:

```css
li-pdf-viewer {
  --pdf-scrollbar-width: auto;
  --pdf-scrollbar-size: 12px;
  --pdf-scrollbar-thumb: rgba(255, 255, 255, 0.55);
  --pdf-scrollbar-thumb-hover: rgba(255, 255, 255, 0.75);
  --pdf-scrollbar-track: var(--pdf-viewer-bg);
}
```

O `--pdf-viewer-bg` ganhou fallback para `--body-bg` e `--dark`: sem ele, numa página sem as variáveis do Limitless, a calha resolvia para um valor inválido e a declaração `scrollbar-color` inteira caía na herdada.

### Rotação gravada no PDF

O `getViewport({rotation})` do PDF.js **substitui** o `/Rotate` da página, não soma. O viewer passava só a própria rotação (0 por padrão), e uma página gravada deitada — comum em anexo escaneado — aparecia deitada. A página agora lê `PDFPageProxy.rotate` e entrega `(rotação do viewer + rotação da página) % 360` ao PDF.js, como o viewer do PDF.js faz; `getPageInfo` informa a rotação da página e a largura e altura correspondentes. Enquanto uma rotação é redesenhada, a imagem da orientação antiga fica escondida: escalada para a caixa nova, ela vazava sobre as páginas vizinhas.

### Páginas ainda não carregadas

Só a primeira página ganhava tamanho quando o documento carregava; as outras ficavam com os 816x1056 px do CSS até o próprio `PDFPageProxy` carregar, em qualquer zoom. A altura de rolagem ficava errada, "Ir para a página" caía em posições erradas e, no celular em "Largura da página", os 816 px das páginas provisórias forçavam rolagem horizontal. Agora toda página começa com o tamanho da primeira no zoom atual, corrigido quando ela carrega (o PDF.js faz igual). No celular o respiro lateral vem do padding do `.pdfViewer`, não de margens fixas da página, e uma página com zoom reduzido continua centralizada.

### Testes

`test/pdf_viewer/li_pdf_viewer_layout_test.dart` confere a altura e a rolagem da área do documento e, na largura de celular, copia o viewer renderizado, com todas as folhas de estilo da página, para um iframe de 390 px (as media queries seguem a largura da janela) e confere o mesmo lá; também cobre a barra sob uma folha de estilo hostil, o `/Rotate`, o tamanho das páginas provisórias e o "page-width". `ui_test/e2e/pdf_viewer_mobile_scroll_test.dart` abre o exemplo em 390x844 com o PDF.js e a folha hostil ligada, e rola até a última página.

## Fundo das colunas fixadas do datatable na `1.0.0-dev.54`

### O defeito

Depois de trocar o tema, as colunas fixadas do `li-datatable` (e o header sticky da rolagem virtual) ficavam com a cor do tema anterior — uma coluna rosa clara no tema escuro, por exemplo — até algo redesenhar a tabela: um filtro, uma troca de página, um redimensionamento.

### A causa

Uma célula sticky precisa ser opaca, senão as células que rolam por baixo aparecem através dela, e precisa ter a cor da superfície onde a tabela está. Desde a `1.0.0-dev.40` o datatable obtinha essa cor por script: a cada layout das colunas fixadas, subia do container de rolagem até o primeiro ancestral que pintava um fundo, lia a cor com `getComputedStyle` e a gravava no próprio elemento como `--li-datatable-sticky-bg`. O `getComputedStyle` devolve uma cor literal (`rgb(253, 242, 246)`), não uma referência ao tema. A troca de tema só muda o atributo `data-color-theme` do `<html>`; ela não refaz o layout das colunas fixadas, e o literal do tema antigo ficava. Observar o atributo remendaria o sintoma mantendo um script que lê estilos a cada layout.

### A correção: a superfície é declarada, a cor continua referência

O tema do Limitless já modela as superfícies com variáveis. Cada uma declara a própria cor no próprio elemento, e cada tema a redefine ali:

```css
.card { --card-bg: var(--white); }
.modal { --modal-bg: var(--white); }
.offcanvas { --offcanvas-bg: var(--white); }
[data-color-theme=dark] .card:not([data-color-theme]) { --card-bg: #2c2d33; }
```

e as colunas fixadas do próprio DataTables do tema (`.dtfc-fixed-left`/`.dtfc-fixed-right`) são pintadas por uma variável do componente, `--dtfc-bg`, redefinida por tema do mesmo jeito. Então o datatable só precisa dizer em que superfície está, no próprio CSS:

```scss
:host { --li-datatable-surface-bg: var(--body-bg, #fff); }
:host-context(.offcanvas) { --li-datatable-surface-bg: var(--offcanvas-bg, var(--body-bg, #fff)); }
:host-context(.modal) { --li-datatable-surface-bg: var(--modal-bg, var(--body-bg, #fff)); }
:host-context(.card) { --li-datatable-surface-bg: var(--card-bg, var(--body-bg, #fff)); }

td.datatable-fixed-col {
    background-color: var(--li-datatable-sticky-bg, var(--li-datatable-surface-bg));
    background-image: linear-gradient(var(--table-bg, transparent), var(--table-bg, transparent));
}
```

O valor é uma cadeia de referências resolvida pelo navegador, então acompanha o tema no instante em que o atributo muda, sem script e sem nada para manter em sincronia. Vale também para um card com `data-color-theme` próprio, porque o tema redefine `--card-bg` nesse card.

Por que nomear cada superfície em vez de uma cadeia de fallbacks como `var(--card-bg, var(--modal-bg, ...))`: os temas próprios (azul, rosa, laranja...) declaram `--card-bg` também na raiz, e dentro de um modal a cadeia acharia o `--card-bg` da raiz e pintaria a cor do card sobre a do modal. Com `:host-context`, decide a superfície em que a tabela está. O `.card` vem por último, então num card dentro de modal vale o card, que é o que está atrás da tabela ali; `li-modal` e `li-offcanvas` são anexados ao `body`, então o aninhamento inverso não acontece.

O `--table-bg` da célula é pintado sobre a superfície como uma camada de gradiente, então `.table-light`/`.table-dark` mantêm a cor nas colunas fixadas, e as linhas zebradas, com hover ou ativas continuam pintando por cima pelo `box-shadow` inset do tema.

### Forçar uma cor

O `--li-datatable-sticky-bg` continua valendo e, como propriedade customizada, é herdado, então pode ser definido em qualquer ancestral — para uma tabela numa superfície que o tema não modela com variável, como um bloco `.bg-light`:

```css
.meu-painel.bg-light {
    --li-datatable-sticky-bg: var(--light);
}
```

### Testes

`test/datatable/li_datatable_component_test.dart` confere a página, o card, o modal (com um `--card-bg` na raiz, como nos temas próprios), o card dentro de modal, o offcanvas, a cor forçada e a camada do `--table-bg`, e que mudar o `--card-bg` repinta a coluna sem detecção de mudanças. `ui_test/e2e/datatable_sticky_background_test.dart` abre a demo de colunas fixadas do exemplo, rola a tabela e passa por todos os temas do exemplo mudando só o `data-color-theme`, conferindo a coluna fixada contra o card e depois contra o `li-modal`; grava uma captura por tema e superfície.

## Nome acessível e preenchimento automático de `li-select` e `li-multi-select` na `1.0.0-dev.53`

Os dois componentes desenham um elemento `role="combobox"` (um `<button>`, ou uma `div` quando a página projeta o
próprio gatilho) que controla uma `role="listbox"` num painel portado para o `body`. Até a dev.52 nenhum deles tinha
como receber nome: o `id` do host ficava no host, que não é um elemento rotulável, então `<label for>` não nomeava
nada, e não havia entrada de `aria-label`/`aria-labelledby`. O leitor de tela anunciava só o valor ("Rio de Janeiro,
caixa de combinação"), e o axe-core acusava `aria-input-field-name` (grave) — o papel `combobox` não tira o nome do
conteúdo, então o valor visível não é nome.

### Entradas

| entrada | vai para | observações |
|---|---|---|
| `inputId` | `id` do elemento combobox | gerado (`li-select-<n>-combobox`) quando vazio |
| `ariaLabelledBy` | `aria-labelledby` do combobox e da listbox | vence `ariaLabel` e o `<label for>` |
| `ariaLabel` | `aria-label` do combobox e da listbox | só enquanto `ariaLabelledBy` está vazio |
| `autocomplete` | `autocomplete` de um `<select>` nativo oculto | veja abaixo; vazio ou `off` não desenha nada |

Os nomes seguem a biblioteca: `ariaLabelledBy` como em `li-modal`, `li-offcanvas`, `li-progress-bar` e
`li-quill-text-editor`; `inputId` como em `li-date-picker` e `li-time-picker`; `ariaLabel` como em todo lugar.

### Por que `inputId` e não o `id` do host

O Angular desenha um `id="x"` estático no elemento host e também o passa para a entrada; copiá-lo para o combobox
deixaria dois elementos com o mesmo id. `inputId` põe o id só no elemento focável.

### `<label for>`: associação nativa mais `aria-labelledby`

O `<button>` do gatilho é um elemento rotulável, então `<label for="<inputId>">` já o nomeia no navegador (e um clique
no rótulo o ativa, abrindo o painel, como um clique no campo). Isso sozinho não basta: o gatilho próprio é uma `div`,
que um rótulo não nomeia, e a listbox do painel — que o combobox só de seleção da APG rotula com o mesmo rótulo —
ficaria sem nome. Por isso o componente procura `label[for="<inputId>"]` na mesma árvore (depois da primeira
renderização, quando `inputId` muda e quando o campo recebe o foco, o que cobre um rótulo desenhado depois por um
`*ngIf`) e aponta o combobox e a listbox para ele por `aria-labelledby`. Rótulo sem id ganha `<inputId>-label`. Um
`ariaLabel` explícito continua vencendo, como `aria-label` vence o rótulo nativo no cálculo do nome acessível.

Ordem de preferência numa página: `<label for>` visível + `inputId`; `ariaLabelledBy` quando o texto visível não é um
`<label>` (um título, um cabeçalho de tabela); `ariaLabel` só quando não há texto visível.

### O que `autocomplete` consegue num combobox customizado

O navegador só preenche controles de formulário. Um `<button role="combobox">` não tem atributo `autocomplete`, e o
campo de busca do painel não serve: fica oculto com o painel fechado (navegadores não preenchem campo de texto
oculto), filtra em vez de escolher, e preenchê-lo deixaria o valor sem seleção.

Então `autocomplete` desenha, ao lado do gatilho, um `<select>` nativo com o token, uma primeira opção vazia e uma
opção por item (valor = o valor do item quando é texto, número ou bool, senão o rótulo; texto = o rótulo). Ele fica
recortado em 1px (não `display: none`, para continuar sendo campo de formulário), com `tabindex="-1"` e
`aria-hidden="true"`, desabilitado enquanto o componente está desabilitado ou somente leitura, e não é enviado (sem
`name`). Quando o navegador o preenche, o componente lê a posição da opção escolhida e:

- o `li-select` escolhe essa opção por `select()`, então `ngModel`, `currentValueChange`, `modelChange` e
  `userValueChange` disparam como num clique; opção desabilitada é recusada e o campo oculto volta ao valor atual;
- o `li-multi-select` acrescenta a opção à seleção (a seleção atual é mantida) e esvazia o campo oculto para o próximo
  preenchimento.

Navegadores Chromium (Chrome, Edge) preenchem selects nativos ocultos — o mesmo mecanismo em que selects customizados
como o Select2 se apoiam —, comparando o valor salvo com o valor ou o texto da opção; uma lista de UFs com `RJ` no
valor e `Rio de Janeiro` no rótulo casa com qualquer das duas formas. Navegadores que só preenchem campos visíveis
ignoram o select oculto, e o campo segue sendo escolhido à mão. O select oculto acompanha a seleção do `li-select`.

O app de exemplo mostra um pequeno formulário de endereço (logradouro, CEP, UF com `address-level1`, município com
`address-level2`, país com `country`) na aba Acessibilidade da página de select, e as três formas de nome mais
`address-level2` na página de multi-select, cada uma com o `id`, o `aria-labelledby` e o `aria-label` ao vivo.

## Correções de acessibilidade na `1.0.0-dev.52`

Auditoria de todos os componentes e diretivas para quem usa leitor de tela e teclado, mirando a WCAG 2.2 AA, o
e-MAG 3.1 e o padrão WAI-ARIA Authoring Practices (APG) de cada widget. Começou pelos componentes usados por um portal
público construído sobre a biblioteca e depois cobriu o catálogo inteiro. Nenhuma entrada mudou de sentido; as
entradas e os parâmetros novos são opcionais, e os padrões mantêm a aparência atual, exceto onde uma seção abaixo diz
o contrário (veja "Mudanças visíveis e de comportamento").

O app de exemplo documenta tudo: a página "Acessibilidade" (normas, padrões comuns, idioma, tabela-resumo por
componente) e uma aba ou card "Acessibilidade" em cada página de componente, com o papel, os estados, a tabela de
teclado, as opções, um exemplo vivo para testar com Tab e leitor de tela, o estado ARIA mostrado em tempo real e um
seletor pt/en.

### `li-input` e `li-password-input`: mensagens ligadas ao campo

A mensagem de erro, a de válido e o `helperText` eram `div`s soltas sob o campo, sem `id`, e o campo nativo não tinha
`aria-invalid` nem `aria-describedby`. O leitor de tela, ao focar o campo, lia o rótulo e mais nada: o erro só existia
para quem enxerga (WCAG 1.3.1, 3.3.1).

Cada mensagem agora tem `id` derivado do `id` do campo, e o campo nativo — input ou textarea, rótulo no topo ou
flutuante, dentro de input group, com ou sem máscara — aponta para as que estão na tela:

| Elemento           | Id                        | Entra no `aria-describedby`            |
|--------------------|---------------------------|----------------------------------------|
| mensagem de erro   | `<id>-invalid-feedback`   | enquanto aparece                       |
| mensagem de válido | `<id>-valid-feedback`     | enquanto aparece                       |
| `helperText`       | `<id>-helper`             | quando não está vazio                  |
| `describedBy`      | ids passados pela página  | sempre, depois dos três acima          |

`<id>` é a entrada `id` ou, sem ela, o `li-input-N`/`li-password-input-N` gerado, então os ids são únicos por
instância. Sem nada a descrever, o atributo fica de fora em vez de apontar para elemento inexistente.
`aria-invalid="true"` acompanha o mesmo estado que desenha o `is-invalid` e sai quando o campo fica válido. Os
outros campos receberam o mesmo tratamento; veja "Campos: mensagens ligadas ao controle" abaixo.

```html
<li-input id="cpf" label="CPF" liType="cpf" helperText="Só números" describedBy="cpf-onde-encontrar"></li-input>
<p id="cpf-onde-encontrar">Está impresso na sua identidade.</p>
```

### `SweetAlertPopover.showPopover`: a recusa é falada

O popover é como a página diz por que o botão "não fez nada" — nenhuma linha marcada, campo obrigatório vazio. Ele não
tinha `role`, nem região viva, nem ligação com o botão: quem usa leitor de tela apertava o botão e ouvia silêncio
(WCAG 4.1.3).

O balão agora é `role="alert"` com `aria-live="assertive"` e `aria-atomic="true"`, e o alvo recebe o `id` do balão no
`aria-describedby` enquanto ele está aberto; os ids que já estavam lá são mantidos. O `id` sai em toda forma de
fechar: clique no balão, clique fora, Esc, `timeout` ou um popover novo.

`alert` é o padrão porque a chamada típica é uma recusa: o motivo tem de ser falado na hora, e com o `timeout` padrão
de 3 s um anúncio educado (`polite`) pode ficar na fila atrás de outra fala e se perder quando o balão some. Uma região
inserida já com o texto dentro também só é anunciada com segurança como `alert`. Para um aviso neutro, que pode
esperar, passe `role: 'status'` (educado):

```dart
SweetAlertPopover.showPopover(botao, 'Marque ao menos uma linha.', timeout: null);
SweetAlertPopover.showPopover(botao, 'Salvo como rascunho.', role: 'status');
```

Só existe um popover por vez (eles dividem o mesmo `id`). O novo removia o elemento anterior e deixava o timer e os
ouvintes dele vivos — o timer depois tirava do `body` as classes do popover que estava na tela. Agora o novo fecha o
anterior de verdade, e é isso que tira o `aria-describedby` do alvo anterior. `timeout: null` e o posicionamento não
mudaram.

### `LiSimpleLoading`: a cortina é anunciada

A cortina era uma `div` muda: quem usa leitor de tela não sabia que a página estava ocupada, nem por que os cliques não
faziam nada (WCAG 4.1.3). Toda apresentação (`show`, `showOnBody`, `showSimple`, `showHorizontal`, `showHorizontal2`)
agora é uma região `role="status"`, `aria-live="polite"`, `aria-busy="true"` com um rótulo `visually-hidden`
(Bootstrap 5), e o spinner e as barras ficam `aria-hidden`. O `LiNarratedFullScreenLoading` já fazia assim.

O rótulo é escrito `LiSimpleLoading.labelDelay` (100 ms) depois de a cortina ser montada. Leitores de tela anunciam
mudanças dentro de uma região viva que já existe; uma região inserida com o texto pronto muitas vezes não é lida. De
quebra, uma carga mais curta que o atraso não é anunciada, o que poupa o usuário de uma palavra a cada requisição
rápida.

```dart
final loading = LiSimpleLoading(label: 'Enviando o arquivo'); // ou LiSimpleLoading() → "Carregando"/"Loading"
loading.show();
try { await enviar(); } finally { loading.hide(); }

// no main(): o idioma de toda cortina sem rótulo próprio
LiLocale.defaultLocale = 'en_US';          // → "Loading"
// ou um texto fixo, que vence o idioma
LiSimpleLoading.defaultLabel = 'Aguarde';
```

`show`/`hide` mantêm a semântica: uma instância por carga, e o `hide` remove só o `_root` atual (e cancela o rótulo
ainda pendente). Saíram os `aria-label` em inglês da barra do `showHorizontal2` (`"loading"` e `"active progress 0
secondary progress 0"`); o rótulo do status fala por ela.

Observação: o `aria-busy="true"` segue a referência do `LiNarratedFullScreenLoading`. O NVDA ignora `aria-busy`; o JAWS
pode segurar os anúncios de uma região ocupada, então com o JAWS o rótulo pode não ser lido.

### `SweetAlert`: o botão de fechar segue o idioma

O botão de fechar (`showCloseButton`) tinha `aria-label="Close"` fixo. Agora resolve o nome nesta ordem:

1. o `closeButtonAriaLabel` da chamada (`SweetAlert.show`, `confirm`, `prompt`, `SweetAlertService`, ou
   `liSweetAlertCloseButtonAriaLabel` na diretiva);
2. o `SweetAlert.defaultCloseButtonAriaLabel`, campo estático anulável (`null` por padrão) para a aplicação que quer um
   texto fixo em todo lugar;
3. o texto do idioma de `LiLocale.defaultLocale`: `Fechar` em português, `Close` em inglês.

O `SweetAlert.resolveCloseButtonAriaLabel(String?)` expõe a mesma resolução. O `LiSimpleLoading.defaultLabel` funciona
do mesmo jeito. Os textos visíveis dos botões (`OK`, `Cancel`, `Confirm`) não foram mexidos. As demais correções do
`SweetAlert` estão em "Overlays", abaixo.

### `li-modal`: o Tab fica dentro do diálogo

O `li-modal` já tinha `role="dialog"`, `aria-modal`, foco levado para dentro ao abrir e devolvido ao fechar, e Esc. Mas
o `aria-modal` só manda o leitor de tela ignorar a página; o navegador continua tabulando nela. O modal se move para o
fim do `body`, então o Tab no último elemento saía da página e o Shift+Tab no primeiro caía nos campos cobertos pelo
backdrop (WCAG 2.4.3).

Enquanto o modal é o do topo, um ouvinte de `keydown` faz o foco circular: Tab no último elemento tabulável vai para o
primeiro, Shift+Tab no primeiro (ou no próprio diálogo, que tem o foco logo depois de abrir) vai para o último.
Tabulável é o que não está desabilitado, não tem `tabindex="-1"`, está renderizado e fora de `inert`. Entre os
elementos internos o navegador move o foco como sempre. Foco perdido no `body` volta para dentro; foco fora do diálogo
mas num lugar real — painel de dropdown portalado no `body`, SweetAlert por cima — fica onde está.
`[trapFocus]="false"` desliga.

### `liDropdown` e `li-dropdown-menu`: foco de volta ao gatilho

Os dois já tinham `aria-expanded` no gatilho e devolviam o foco no Esc. Fechar ativando um item não devolvia: o item
sumia com o foco nele, e o Tab seguinte partia do nada. Agora:

- `liDropdown`: clique num item que está com o foco devolve o foco ao gatilho. Com Enter ou Espaço o menu continua
  fechando no `keydown`, mas o foco só muda depois que a tecla é solta: o clique do item vem depois do `keydown` (no
  `keypress` para Enter, no `keyup` para Espaço) e vai para o elemento focado, então mover o foco no `keydown`
  clicaria o gatilho e reabriria o menu. O foco só muda se ainda estiver no item escondido ou perdido no `body`; um
  item que levou o usuário para outro lugar (uma rota que foca o próprio título) é respeitado. O `close()` chamado
  pela página faz o mesmo.
- `li-dropdown-menu`: escolher uma opção que está com o foco devolve o foco ao gatilho.
- Clique fora deixa o foco onde ele foi.

A auditoria depois foi além; veja "Dropdowns" abaixo. Em especial, o Tab não fecha mais um `liDropdown` aberto: ele
percorre os itens, e o menu fecha quando o foco sai.

O `aria-haspopup` não foi acrescentado de propósito: o menu não tem `role="menu"` nem os itens `role="menuitem"` — é o
padrão de divulgação (*disclosure*) que a WAI recomenda para menus de navegação —, e `aria-haspopup="menu"` anunciaria
um menu que a marcação não entrega.

### Idioma dos textos de leitor de tela

Todo texto que a biblioteca escreve para tecnologia assistiva — o nome de um botão só de ícone, "Fechar",
"Carregando", "Página 2 de 10", "Selecionar todas as linhas", os anúncios das regiões vivas — existe em português do
Brasil e em inglês.

- **Componentes** escolhem o idioma pela entrada `locale`, que já existia em cerca de vinte componentes e foi
  acrescentada onde um componente passou a escrever esses textos (`li-modal`, `li-offcanvas`, `li-pagination`,
  `li-breadcrumb`, `li-page-header`, `li-alert`, `li-toast`, `li-slider`, `li-rating`, `li-carousel`, `li-wizard`,
  `li-button`, `li-progress-bar`, `li-dropdown-menu`, `li-highlight`, `li-pdf-viewer`, `li-quill-text-editor`...).
  O padrão continua `pt_BR`; valor começando com `en` (sem diferenciar maiúsculas) escolhe inglês.
- **Entradas que tinham padrão em inglês** (`closeButtonAriaLabel = 'Close'` no `li-alert`, no `li-toast` e no
  notification toast, `ariaLabel = 'Breadcrumb'`, os rótulos da paginação, o `'Slider'` do `li-slider`, o `'Rating'`
  do `li-rating`...) passaram a ter padrão `''`, resolvido pelo `locale`: `en` mantém o texto em inglês de antes,
  `pt_BR` recebe o português. O tipo continua `String`, e o texto passado pela aplicação continua vencendo.
- **APIs sem componente** (`SweetAlert`, `SweetAlertPopover`, `LiSimpleLoading`, `LiSimpleDialog`, `LiSimplePopover`,
  os toasts por serviço) leem o novo `LiLocale.defaultLocale` (`pt_BR` por padrão), exportado por
  `limitless_ui.dart`. A ordem é: o parâmetro da chamada, depois o campo estático específico onde houver
  (`SweetAlert.defaultCloseButtonAriaLabel`, `LiSimpleLoading.defaultLabel`, ambos anuláveis e `null` por padrão),
  depois o texto do idioma de `LiLocale.defaultLocale`.
- A tabela compartilhada é a `LiA11yTexts` (`LiA11yTexts.of(locale)`), com `close`, `loading`,
  `pageOf(pagina, total)`, `selectAllRows`, `selectRow(n)`, `resultsCount(n)`, `removeItem(rotulo)`,
  `slideOf(n, total)` e outros. Componentes com textos próprios mantêm uma tabela local (`li-file-upload`,
  `li-pdf-viewer`, `li-quill-text-editor`).

```dart
void main() {
  LiLocale.defaultLocale = 'en_US'; // SweetAlert, cortina, diálogos, toasts por serviço
  runApp(ng.AppComponentNgFactory);
}
```

```html
<li-pagination locale="en" [collectionSize]="100" [(page)]="pagina"></li-pagination>
```

Textos padrão visíveis que não tinham mecanismo de idioma (os botões `OK`/`Cancel` do `SweetAlert`, os placeholders
do datatable, a barra do `li-pdf-viewer`, que continua em inglês por padrão) não foram mexidos: mudá-los mudaria a
aparência de páginas existentes.

### Campos: mensagens ligadas ao controle

`li-select`, `li-multi-select`, `li-checkbox`, `li-checkbox-group`, `li-radio`, `li-radio-group`, `li-toggle`,
`li-currency-input`, `li-datatable-select`, `li-typeahead`, `li-token-field`, `li-date-picker`,
`li-date-range-picker`, `li-time-picker` e `li-file-upload` tinham o defeito corrigido acima no `li-input`: as mensagens
de erro e de ajuda não tinham id e só entravam no `aria-describedby` se a página passasse `describedBy`. Agora têm id
estável, único por instância, e são ligadas enquanto visíveis, antes dos ids de `describedBy`; `aria-invalid`
acompanha o erro. Grupos aceitam `ariaLabel`; o `li-radio-group` é `radiogroup` e o `li-toggle` é `switch` sobre o
checkbox nativo.

- `li-select`: Delete/Backspace com o combobox fechado limpa a seleção quando `showClearButton` está ligado (o `×` de
  limpar fica dentro do combobox e não recebe foco); o campo de busca do painel expõe `aria-controls`,
  `aria-autocomplete="list"` e `aria-activedescendant`.
- `li-multi-select` não tinha teclado nenhum nas opções (WCAG 2.1.1). ↓/↑/F4/Enter/Espaço abrem; aberto, as setas
  movem o destaque (`aria-activedescendant`, desenhado com `.dropdown-item-hover`), Home/End vão às pontas,
  Espaço/Enter marcam sem fechar, Esc/Tab fecham, Delete/Backspace limpam. O checkbox interno de cada opção fica
  `aria-hidden`, e a opção é lida uma vez só.
- `li-typeahead`: `aria-autocomplete="list"`, entradas novas `ariaLabel` e `describedBy`, e uma região `role="status"`
  que anuncia a quantidade de sugestões, "Nenhum resultado" e o carregamento.
- `li-token-field`: o botão de remover de cada token se chama "Remover <token>"/"Remove <token>"; entradas novas
  `ariaLabel`, `describedBy` e `actionMenuAriaLabel`.
- `li-slider`: os handles expõem `aria-disabled`, `aria-orientation` e `aria-valuenow` numérico; no range, cada handle
  informa os limites que alcança (APG multi-thumb: o `aria-valuemax` do primeiro é o valor do segundo, e vice-versa).
  `ariaLabel` (vazio = "Controle deslizante"/"Slider") e os nomes de mínimo/máximo seguem o `locale`. A área de toque
  do handle passa a 24×24 px (WCAG 2.5.8) sem mudar o desenho.
- `li-rating`: o outline de foco era removido sem substituto; o foco por teclado agora desenha o anel do tema.
  `aria-valuetext` lê "3 de 5 estrelas"/"3 of 5 stars"; `ariaLabel` (vazio = "Avaliação"/"Rating") segue o `locale`;
  os botões de estrela dentro do `role="slider"` ficam `aria-hidden`.

### Seletores de data, hora e cor

- `li-date-picker` e `li-date-range-picker` seguem o "Date Picker Dialog" da APG: o campo é um combobox com
  `aria-haspopup="dialog"`, `aria-expanded` e `aria-controls`; o painel é um diálogo nomeado que prende o Tab; o
  calendário é um `role="grid"` com roving tabindex e dias nomeados por extenso ("quarta-feira, 15 de abril de 2026"),
  com `aria-selected` e `aria-current="date"`. As setas andam por dia e semana, Home/End vão ao início/fim da semana,
  PageUp/PageDown por mês (com Shift, por ano), Enter/Espaço escolhem, Esc fecha sem chegar a um `li-modal` por trás e
  devolve o foco ao campo. O título do mês é anunciado de forma educada. O de período anda entre os dois meses, lê o
  período em rascunho e põe os períodos predefinidos num `role="group"` com `aria-pressed`. Entradas novas `inputId`
  (para um `<label for>` externo) e `ariaLabel`.
- `li-time-picker`: horas e minutos são `role="spinbutton"` com `aria-valuenow/min/max/valuetext`; setas ±1,
  PageUp/PageDown ±3 h / ±5 min, Home/End nos limites. AM/PM é um grupo com `aria-pressed`, o relógio fica
  `aria-hidden`, e o painel é um diálogo com Tab preso e devolução do foco. Entradas novas `inputId` e `ariaLabel`.
- `li-color-picker`: as amostras eram `<span (click)>` e a área de cor, o matiz e a opacidade só funcionavam com
  mouse. As amostras agora são `role="button"` com `tabindex="0"`, nome e `aria-pressed`; matiz (0–359°), opacidade
  (0–100%) e a área de saturação/brilho (←/→ saturação, ↑/↓ brilho) são `role="slider"` operáveis pelo teclado
  (setas ±1, PageUp/PageDown ±10, Home/End). O gatilho anuncia o diálogo, o campo de texto ("Código da cor") e o
  Limpar têm nome, o foco vai para a cor atual ao abrir e volta ao gatilho no Esc. A amostra ativa agora se atualiza ao
  clicar, o que antes não acontecia.

### `li-file-upload`

Uma região educada `role="status"` anuncia toda mudança na lista de arquivos: adicionado, recusado (com o motivo),
removido e substituído. O `aria-describedby` junta os erros por arquivo, o erro geral, a ajuda e o `describedBy`. A
área de soltar é botão só enquanto vazia; com arquivos listados vira um grupo nomeado, para não aninhar botões. Ela
expõe `aria-disabled`, os botões só de ícone levam o nome do arquivo e os ícones ficam `aria-hidden`.

### `li-datatable`

Os checkboxes de seleção tinham `tabindex="-1"` e nenhum nome, e todo cabeçalho tinha `tabindex="0"` mas não ordenava
pelo teclado. Agora:

- os checkboxes de "selecionar todos" e de linha entram no Tab, chamam-se "Selecionar todas as linhas"/"Selecionar
  linha n" (pelo `locale`), e o "selecionar todos" mostra o estado misto nativo na seleção parcial;
- só os cabeçalhos ordenáveis recebem Tab, ordenam com Enter/Espaço como o clique (ignorando os botões de ajuda dentro
  do cabeçalho) e levam `aria-sort="ascending|descending|none"`;
- uma região oculta `role="status"` (`data-label="li_dt_live"`) anuncia "Carregando", "Nenhum registro encontrado" e,
  com rodapé customizado, a contagem;
- a busca, o seletor de campo e o de itens por página têm nome; `searchLabel`, `searchButtonTitle`,
  `exportMenuButtonTitle`, `toggleViewModeButtonTitle`, `toggleColumnsButtonTitle`, `expandRowDetailsLabel` e
  `collapseRowDetailsLabel` vazios usam o texto do `locale` (em português nada muda);
- o `locale` é repassado ao `li-pagination` interno.

### Abas, accordion, collapse e árvore

- `li-tabs` (`li-tabsx`/`li-tabx`) não implementava o padrão de abas. Agora tem `tablist`/`tab`/`tabpanel`,
  `aria-selected`, `aria-controls`/`aria-labelledby` com ids gerados, `aria-orientation`, roving tabindex e setas
  (conforme a orientação), Home/End pulando abas desabilitadas. Entrada nova `manualActivation` (padrão `false`): com
  ela, as setas só movem o foco e Enter/Espaço ativam.
- `liNav`: na navegação por teclado todas as abas ficavam com `tabindex="-1"`, inclusive a focada; agora a focada tem
  `0`. Enter e Espaço ativam o link no modo manual (Espaço não clica num `<a>`), e o `tabpanel` recebe
  `tabindex="0"`.
- `li-accordion`: o painel é `role="region"` rotulado pelo próprio botão (apontava para o título); entrada nova
  `ariaLevel` (cabeçalho que não é `<h*>` fica com nível 2); `[liAccordionToggle]` que não é `<button>` ganha
  `role="button"`, `tabindex` e Enter/Espaço; itens desabilitados expõem `aria-disabled`. O `liCollapseToggle` ganha o
  mesmo `role`/`tabindex`/teclas em hosts que não são botão (`a[href]` mantém o foco nativo).
- `li-treeview`: cada `treeitem` ganha id, `aria-labelledby`, `aria-level`, `aria-expanded` (só com filhos),
  `aria-selected`, `aria-disabled` e roving tabindex; o teclado segue a APG (↑ ↓ → ←, Home/End, Enter/Espaço, `*`).
  Entrada nova `ariaLabel`; "Selecionar tudo"/"Expandir tudo" são `<button>` com `aria-pressed`. O
  `li-treeview-select` ganhou `aria-level`/`aria-selected`, expansor e caixa com nome ("Expandir X", "Selecionar X"),
  ícones e expansor de folha ocultos, Delete/Backspace para limpar e Esc devolvendo o foco; o teclado completo de
  árvore dele ainda não foi feito (veja abaixo).

### Marcos de navegação e orientação

- `li-pagination`: entrada nova `locale`; `ariaLabel`, `firstAriaLabel`, `previousAriaLabel`, `nextAriaLabel` e
  `lastAriaLabel` com padrão `''` resolvido pelo `locale`; cada número se chama "Página N"/"Page N"; a reticência fica
  `aria-hidden`.
- `li-breadcrumb` e `li-page-header`: entrada nova `locale`; `ariaLabel`/`breadcrumbAriaLabel` ("Trilha de
  navegação"/"Breadcrumb") e `homeAriaLabel` resolvidos pelo `locale`. O separador do tema era desenhado por
  `.breadcrumb-item + .breadcrumb-item::before` dentro do link, que era lido como "/ Clientes"; agora usa texto
  alternativo de CSS (`content: var(--breadcrumb-divider, "/") / ""`). Não acrescentei `role="list"`: o item é o
  próprio link, e o `listitem` o sobrescreveria.
- `li-wizard`: entrada nova `locale`; a troca de etapa é anunciada num `role="status"` ("Etapa 2 de 4: Endereço");
  cada etapa leva "concluída"/"com erro" em texto oculto; etapas que não podem ser abertas têm `aria-disabled` e
  `tabindex="-1"`; a lista de etapas tem nome.
- `liScrollspyItem`: `aria-current="true"` no item ativo.

### `li-carousel`: pausa e movimento reduzido

O host tinha `tabindex="0"` com `outline: none`, sem papel nem nome, e o giro automático só parava com o mouse em cima
(WCAG 2.2.2). O host agora é uma `region` com `aria-roledescription` ("carrossel"/"carousel") e nome, e cada slide é
um `group` chamado "Slide N de M". Com `autoPlay`, um botão visível Pausar/Reproduzir (`showRotationControl`, padrão
`true`) com `aria-pressed` fica no canto inferior esquerdo; o giro pausa quando o foco entra no carrossel; o
`aria-live` fica `off` durante o giro e `polite` parado; Home/End vão ao primeiro/último slide. Com
`prefers-reduced-motion: reduce` (`respectReducedMotion`, padrão `true`) o carrossel começa pausado e sem transição.
`previousLabel`/`nextLabel` seguem o `locale`, e o anel de foco usa `:focus-visible`.

### Componentes pequenos

- `li-fab`: o gatilho se chama "Abrir opções" pelo `locale` quando não há `label`, tem `aria-controls`, alterna pelo
  teclado também no modo hover, e o Esc fecha e devolve o foco; ícones ficam `aria-hidden`.
- `li-button`: entradas novas `ariaLabel` e `locale`; durante o `loading`, `aria-busy` e um ", Carregando" oculto; o
  `iconOnly` escondia o texto com `d-none`, o que tirava o nome, e agora usa `visually-hidden`.
- `li-progress-bar`: entradas novas `locale`, `ariaLabel` ("Progresso"/"Progress"), `ariaLabelledBy` e
  `aria-valuetext`.
- `li-timeline`: `list`/`listitem`; o `alt` da imagem é só o `iconImageAlt` (caía no título ou em "Timeline item
  icon"); ícones `<i>` ficam `aria-hidden`.
- `li-highlight`: o bloco de código rola na horizontal mas não era alcançável pelo teclado; agora é uma
  `role="region"` focável chamada "Código <linguagem>" (entradas novas `locale` e `ariaLabel`), com anel de foco. A cor
  dos comentários passou de `#5c6370` (2,3:1 sobre `#282c34`) para `#9198a4` (4,8:1), e a das tags de `#e06c75`
  (4,4:1) para `#e5737c`.

### Etiquetas

O `li-tag-filter` tinha spans `role="button"` de remover etiqueta e de limpar, aninhados dentro do botão combobox, onde
não recebiam foco. Agora ficam `aria-hidden`; Backspace remove a última etiqueta e Delete limpa, o que é explicado por
uma dica oculta no `aria-describedby` do combobox. A lista segue o padrão listbox (opções fora do Tab, setas/Home/End
por `aria-activedescendant`, Enter alterna), a busca e o recarregar têm nome, e um `role="status"` anuncia "nenhuma
etiqueta" e a contagem. No `li-tag-manager` as linhas são `role="checkbox"` alternadas com Espaço/Enter, os botões só
de ícone têm nome ("Editar X", "Excluir X", "Voltar", "Recarregar etiquetas"), e o foco entra no editor e volta ao
botão que o abriu. O `li-tag-editor` liga os rótulos aos campos e nomeia cada cor ("Cor #hex") com `aria-pressed`,
num grupo rotulado "Cor".

### Dropdowns

`liDropdown`, `li-dropdown-menu` e `liDropdownMenuPosition` são disclosure (um botão que mostra uma lista de botões),
por isso nenhum usa `role="menu"`. O gatilho agora aponta o menu por `aria-controls` (um id é gerado quando o menu não
tem). Menus levados ao fim do `<body>` não eram alcançados pelo Tab, e o Esc deles fechava também o modal em volta.
Agora o Tab do gatilho aberto entra no menu, o Tab no último item segue para depois do gatilho e fecha, e o Shift+Tab
no primeiro volta ao gatilho; o menu fecha quando o foco sai; e o Esc é tratado no window em fase de captura, então
fecha uma camada só. O `li-dropdown-menu` ganha `locale`, nome padrão para gatilho só de ícone ("Mais opções"),
`aria-current` na opção escolhida, setas/Home/End, foco no primeiro item quando aberto pelo teclado (o clique do mouse
não move o foco), e o diálogo mobile é rotulado pelo título. `liDropdownItem` desabilitado que não é botão expõe
`aria-disabled`.

### Overlays

- `li-modal`: o botão de fechar do cabeçalho mostrava só um `×` e não tinha nome; entradas novas
  `closeButtonAriaLabel` e `locale` (`Fechar`/`Close`). Esc já tratado (`defaultPrevented`) ou teclado dentro de outro
  diálogo — um offcanvas aberto a partir do modal — não fecha mais o modal (antes fechava o modal e deixava o
  offcanvas aberto).
- `li-offcanvas`: `aria-labelledby` aponta o título sozinho; com backdrop ele é modal (`aria-modal`), então o Tab fica
  preso (entrada nova `trapFocus`, padrão `true`); o Esc fecha só o painel do topo e ignora evento já tratado;
  `closeButtonAriaLabel` tem padrão pelo `locale`.
- `liTooltip`: sobrescrevia e depois apagava o `aria-describedby` que o elemento tinha; agora acrescenta e retira só o
  próprio id, no elemento focável (dentro de `<li-tooltip>`, o botão interno, não o host). O Esc sempre fecha (também
  com `autoClose=false`, WCAG 1.4.13) sem fechar o modal em volta.
- `li-popover`: com `trigger="click"` é um `role="dialog"` não modal nomeado pelo título, e o gatilho ganha
  `aria-expanded` e `aria-controls`; em hover/focus continua `tooltip`. O Esc sempre fecha, e o foco volta ao gatilho
  se estava dentro.
- `SweetAlert`: o modal era também uma região `aria-live="assertive"` (lida duas vezes) e deixou de ser;
  `aria-labelledby` e `aria-describedby` só apontam para título e corpo que existem; os ícones `!`/`i`/`?` ficam
  `aria-hidden`; o Tab fica preso e o foco volta a quem abriu; o Esc fecha só o alerta de cima e não chega à página nem
  a um `li-modal` por trás; Enter no campo do prompt confirma mesmo com `allowEscapeKey: false` (estava dentro desse
  `if`); a validação é `role="alert"` com `aria-invalid`/`aria-describedby`; o `inputLabel` nomeia todo tipo de campo,
  ou o título nomeia; os rádios formam um `radiogroup` com `name` próprio por diálogo; toasts são `alert` para
  erro/aviso e `status` para os demais. O `dismissAll` também encerra as instâncias e seus listeners.
- `LiSimpleDialog`: `alertdialog` no alert/confirm e `dialog` no prompt (o papel era escrito duas vezes), nomeado pelo
  título e descrito pelo corpo; Tab preso; Esc é OK no alert e Cancelar no confirm/prompt; o foco volta a quem abriu;
  "Detalhe" é um `<button aria-expanded aria-controls>`; a validação do prompt usa `role="alert"`, `aria-invalid` e
  `aria-describedby`; os textos padrão seguem o `LiLocale.defaultLocale`.
- `LiSimplePopover`: `role="alert"`, entra no `aria-describedby` do alvo enquanto aberto, fecha o anterior e no Esc,
  `timeout: null` o mantém aberto e a contagem pausa com o mouse em cima; o título padrão ("Atenção"/"Warning") segue o
  `LiLocale.defaultLocale` (era "Warning").
- `LiTargetAlert`: o painel é um `role="group"` nomeado pelo título e descrito pela mensagem, com título e mensagem
  num `role="alert"`; o conteúdo coberto fica `inert` enquanto o painel aparece; o foco que estava na área coberta vai
  para o painel e volta ao fechar.

### Alertas e toasts

- `li-alert`: `role` com padrão `''`, resolvido como `alert` para danger/warning e `status` para as demais variantes
  (o valor da aplicação vence); o botão de fechar tem nome pelo `locale`; ícones ficam `aria-hidden`.
- `li-toast`: `ariaLive` vira o papel (`polite` → `status`, `assertive` → `alert`, `off` → nenhum); o botão de fechar
  tem nome pelo `locale`; a contagem pausa com o mouse em cima ou o foco dentro (WCAG 2.2.1), e o `pauseOnHover` passou
  a vir ligado por padrão (também no `LiToastService`). A pilha repassa o `locale` e não envolve mais os toasts numa
  segunda região viva.
- Notification toast: papel por tipo, pausa por mouse/foco (inclusive a barra de progresso), contador `aria-hidden`,
  `locale` no outlet.

### Visualizador de PDF e editor de texto rico

- `li-pdf-viewer`: a área rolável do documento recebia o foco com `outline: none`, não tinha papel nem nome, os
  overlays eram mudos, o botão de pan não tinha estado, o campo "Ir para página" usava ids fixos, e as setas e teclas
  de página trocavam a página até de dentro de um select, de conteúdo editável ou de um menu. A área agora é
  `role="region"` nomeada por `labels.documentRegion` (ou pela nova entrada `locale`: "Documento PDF"/"PDF document"),
  com anel `:focus-visible` e `aria-busy` durante a carga; o overlay de carregando é `role="status"` e o de erro
  `role="alert"`; o pan tem nome constante (`labels.panMode`) e `aria-pressed`; os ids do "Ir para página" vêm de
  `goToPageInputId` e `goToPageHintId`, únicos por visualizador; as teclas de página são ignoradas quando o elemento
  focado as usa ou o evento já foi tratado. Os textos visíveis continuam vindo de `labels` (inglês por padrão). Os ids
  estruturais (`viewerContainer`, `toolbarContainer`...) ficaram: a folha de estilo e testes de UI de aplicações os
  usam, e nenhuma relação ARIA aponta para eles.
- `li-quill-text-editor`: o `.ql-editor` do Quill não tinha papel nem nome, a toolbar própria não tinha
  `role="toolbar"` e os pickers do tema snow não tinham nome. O editor agora escreve `role="textbox"`,
  `aria-multiline`, `aria-label` (`ariaLabel`, ou `labels.editor`/`locale`: "Editor de texto"/"Text editor") ou
  `aria-labelledby` (`ariaLabelledBy`), `aria-describedby` (`describedBy` mais o id do erro), `aria-readonly` e
  `aria-placeholder`. A toolbar é um `role="toolbar"` nomeado; botões só de ícone, ações personalizadas, selects e
  pickers levam o título como nome; os botões de formato já começam com `aria-pressed`, que o Quill 2 mantém depois; o
  erro é `role="alert"` com id estável.

### Diretivas

- `liEditableText`: com `liEditableTextMaxLength` atingido, chamava `preventDefault` em toda tecla fora de uma lista
  curta, Tab inclusive — uma armadilha de teclado (WCAG 2.1.2). Agora recusa só tecla que insere texto; Tab e atalhos
  Ctrl/Cmd/Alt passam. Ganha `role="textbox"`, `aria-multiline="false"` e `aria-disabled`. Entradas novas
  `liEditableTextCancelOnEscape` (padrão `false`) e `liEditableTextCancel`: com ela, o Esc restaura o valor; sem ela o
  Esc continua confirmando, como antes, porque há aplicações que dependem disso.
- `liOnlyNumber`: a entrada era lida no construtor, antes do binding, então `[liOnlyNumber]="false"` era ignorado;
  agora é lida a cada tecla e a cada colagem. Um número colado com máscara ("123.456.789-09") fica com os dígitos em
  vez de ser recusado, e o modelo é avisado. Escreve `inputmode="numeric"`.
- `liCpfMask` e `liTextMask` com máscara só de dígitos escrevem `inputmode="numeric"`, a menos que a página tenha
  definido um; `liCnpjMask` não escreve, porque o CNPJ é alfanumérico.
- `liClickOutside` só reage a clique; o dartdoc agora diz que popups precisam fechar também na saída do foco e no Esc.

### Utilitários internos

O `lib/src/core/aria.dart` (não exportado) ganhou `liFocusTargetOf(elemento)` (o elemento focável que deve receber a
descrição), `liListenKeydownFirst(handler)` (escuta `keydown` no window em fase de captura, para um overlay tratar o
Esc antes dos que estão por baixo; devolve a função que remove a escuta) e `liTabbableAfter(referencia, {skip,
backwards})` (o próximo elemento tabulável depois de um gatilho, pulando o menu levado ao body).

### Mudanças visíveis e de comportamento

- Anéis de foco por teclado (`:focus-visible`, variáveis do tema `--focus-ring-color`/`--focus-ring-box-shadow`) onde
  a biblioteca removia o outline: `li-rating`, `li-carousel`, nós do `li-treeview`, dias dos calendários, controles do
  seletor de cor, `li-highlight`, área do documento do `li-pdf-viewer`, corpo do `li-wizard`, componentes de etiqueta.
- `li-carousel` com `autoPlay` mostra um botão redondo Pausar/Reproduzir no canto inferior esquerdo; com movimento
  reduzido começa pausado e sem transição.
- Cores de comentário e de tag do `li-highlight`.
- "Selecionar tudo"/"Expandir tudo" do `li-treeview` viraram botões (a aparência pode variar com o tema); o "Detalhe"
  do `LiSimpleDialog` é um `btn-link`.
- `li-multi-select` desenha a opção destacada durante a navegação por teclado.
- O título padrão do `LiSimplePopover` em português é "Atenção" (era "Warning"); o placeholder da busca do
  `li-treeview-select` ganhou acento ("Buscar nó").
- Comportamento: o `pauseOnHover` do `li-toast` vem ligado por padrão; o Tab não fecha mais um `liDropdown` aberto; o
  `li-dropdown-menu` e o `liDropdownMenuPosition` abertos pelo teclado movem o foco para o primeiro item; o
  `LiSimpleDialog` foca OK no alert e Cancelar no confirm; no `SweetAlert`, Enter numa textarea quebra linha em vez de
  confirmar e o `dismissAll` resolve os futures pendentes como `programmatic`; campos com `liOnlyNumber` abrem o
  teclado numérico no celular.
- Com `locale="en"`, os títulos dos botões do datatable ficam em inglês; em `pt_BR` nada muda.

### O que ficou de fora

- `li-treeview-select`: o teclado completo de árvore. Cada nó tem dois ou três `<button>` dentro do `treeitem`; o
  padrão pede roving tabindex no próprio `treeitem`, o que é uma reescrita do template e do estado de foco.
- O `×` de limpar do `li-select`, do `li-multi-select` e do `li-datatable-select` continua dentro do combobox (tirá-lo
  exige refazer o posicionamento absoluto); Delete/Backspace limpam nos dois primeiros.
- Setas dentro da toolbar do `li-quill-text-editor` (roving tabindex) e as amostras de cor dos pickers do Quill.
- `li-accordion`: as setas/Home/End opcionais da APG entre os cabeçalhos.
- Diálogo mobile do `li-dropdown-menu`: `aria-modal` sem prender o foco (fecha quando o foco sai).
- Textos padrão visíveis sem mecanismo de idioma (veja "Idioma dos textos de leitor de tela").

### Testes

Cada componente tem `test/<componente>/li_<componente>_accessibility_test.dart` (datatable, select, pickers, dropdowns,
etiquetas, overlays e diretivas inclusive), com casos em português e em inglês para cada texto. Os defeitos de
comportamento (teclado, foco) foram provados rodando o teste novo contra o código antigo antes da correção. Somam-se os
arquivos da primeira rodada: `test/input/li_input_component_test.dart`, `test/sweet_alert/sweet_alert_popover_test.dart`,
`test/sweet_alert/sweet_alert_test.dart`, `test/helpers/li_simple_loading_accessibility_test.dart`,
`test/modal/li_modal_focus_trap_test.dart`, `test/modal/li_modal_nested_overlay_escape_test.dart`,
`test/dropdown/li_dropdown_directive_test.dart` e `test/dropdown_menu/li_dropdown_menu_component_test.dart`. O
`test/support/key_events.dart` monta `KeyboardEvent` com `key`/`code` para eles.

## Painéis ancorados perto da borda da janela em `1.0.0-dev.50`

### O defeito

Na tela "Solicitações - Pesquisa avançada" do Ciente, os campos de data são dois `li-date-picker` lado a lado, vazios.
Com a janela baixa (DevTools aberto, cerca de 600px de área útil), o calendário não cabia embaixo do campo, virava
para cima e era desenhado no topo da janela: longe do campo, por cima da navbar e cortado, com a linha do mês e as
setas "<" ">" acima da borda, aparecendo só a partir de "Dom Seg Ter...". Com espaço embaixo (o campo "Fechamento",
mais abaixo, com a janela alta), o painel abria embaixo, inteiro e certo. Redimensionar a janela com o calendário
aberto o punha no lugar, colado em cima do campo.

### A causa

Os quatro pickers (data, intervalo, hora e cor), o menu de coluna do datatable e o `liDropdownMenuPosition` rodavam
dois helpers no `onLayout` do popper:

1. `normalizeOverlayVerticalPosition` colava o painel no lado que o popper escolheu, com a altura que o popper mediu:
   em cima do campo, `top = campo.top - alturaNatural`;
2. `constrainOverlayHeightToViewport` depois limitava o `max-height` ao espaço daquele lado, **sem mover o painel**.

Quando a altura natural é maior que o espaço em cima, o passo 1 dá um `top` negativo (o cabeçalho sai pelo alto da
janela) e o passo 2 encolhe o painel por baixo, então a borda de baixo termina `alturaNatural - espaçoEmCima` pixels
acima do campo. Um teste de navegador mediu com o picker vazio, o campo em 422px e o painel com 414px: o painel ia de
-133,6 a 280,4, a 142px do campo.

Por que só na primeira abertura, e por que o resize corrigia: o layout seguinte mede o painel *já limitado*, toma essa
altura como a do painel e cola certo. Abrir roda dois layouts, os dois medidos antes do limite, e nada rodava um
terceiro: o auto update do popper acompanha rolagem, resize e mutações `childList`/`characterData`, e abrir um picker
vazio não muda texto nenhum no painel. Com valor, o rodapé troca de "nenhuma data" para a data ao abrir, essa mutação
roda o terceiro layout e o defeito some — por isso o teste que já existia, com valor, nunca o viu. O popper mede certo
um painel `display: none` (mostra invisível para medir); o painel não era medido cedo demais, era limitado tarde demais.

Mais duas coisas estavam erradas no mesmo ponto. O popper decide o lado pelo *menor estouro* e depois o `shift` dele
empurra o painel para dentro da viewport, então um overlay sem helper por cima (`li-typeahead`, `li-dropdown-menu` e
`liDropdown` no body) ia parar em cima do próprio campo quando não cabia em nenhum lado. E uma mudança de tamanho que
não é mutação de DOM — uma classe, uma folha de estilo, uma fonte web que chega — deixava o painel onde estava.

### A correção: `placeAnchoredOverlay` e `LiOverlayResizeWatch`

`placeAnchoredOverlay` (em `lib/src/core/overlay_positioning.dart`, exportado) substitui os dois helpers e faz, numa
passada síncrona a partir do `onLayout`, o que o Floating UI faz com `flip` + `shift` + `size`:

1. mede a altura natural com o limite da passada anterior retirado (o limite da folha de estilo, como os `15rem` da
   lista do tag filter, continua valendo; a posição de rolagem é mantida). Painel ainda `display: none` é medido
   visível e invisível, como o popper faz;
2. escolhe o lado: o preferido (`bottom`, ou `top` num placement `dropup`/`top-*`) se couber, o outro se couber lá,
   senão o lado com mais espaço;
3. limita: o próprio painel (`max-height`, `overflow-y: auto`) ou, com `scrollElement`, só a lista dentro dele, nunca
   abaixo de `minScrollHeight`;
4. mede de novo e escreve o `transform` para a borda encostar no campo: o topo em `campo.bottom + gap` ou a base em
   `campo.top - gap`;
5. mantém o painel horizontalmente sobre o campo (o shift do popper o mantém na viewport; isto é o `limitShift`).

Reescreve o `data-popper-placement` quando o lado difere do escolhido pelo popper e devolve um `LiOverlayPlacement`
(`side`, `availableHeight`, `naturalHeight`, `capped`). O popper continua decidindo o alinhamento horizontal.

`LiOverlayResizeWatch` põe um `ResizeObserver` no campo e no painel enquanto aberto e roda o layout de novo no frame
seguinte (um por frame, nunca dentro da própria entrega do observer, para o navegador não reclamar de
`ResizeObserver loop`). Trocar para a visão de mês ou ano, uma folha de estilo que aumenta o painel ou o painel
aparecendo depois do primeiro layout, tudo reposiciona.

`normalizeOverlayVerticalPosition` e `constrainOverlayHeightToViewport` continuam públicos, mas obsoletos (saem na
`2.0.0`); o segundo agora desce até o campo um painel limitado em cima dele, então código fora da biblioteca que usa os
dois juntos não fica mais com o vão.

### Quem tinha o defeito, e o que fazem agora

| componente | antes | agora |
|---|---|---|
| `li-date-picker`, `li-date-range-picker`, `li-time-picker` | cabeçalho cortado no topo e painel longe do campo na primeira abertura (medido) | colado, limitado, com rolagem |
| `li-color-picker`, menu de coluna do datatable, `liDropdownMenuPosition` | mesmo código; escondido por um segundo layout (mutação de texto ou update num frame depois) | mesmo helper |
| `li-select`, `li-multi-select`, `li-tag-filter`, `li-treeview-select` | limite da lista por uma estimativa fixa do resto do painel, depois de o popper escolher o lado; quase sempre escondido pelo update 20ms depois de abrir | a lista é o `scrollElement` (mínimo de 50, 50, 64 e 160px) |
| `li-typeahead` | popup empurrado por cima do campo em que se digita (campo em 20px, popup de 8 a 722px) | colado a 4px, a lista de resultados rola |
| `li-dropdown-menu` no body | menu empurrado por cima do gatilho (gatilho em 422px, menu de 8 a 760px) | lado com mais espaço, limite no menu; os itens mantêm o `menuMaxHeight` |
| `liDropdown` com `container="body"` | invólucro empurrado por cima da âncora | invólucro posicionado e limitado; o limite à viewport do próprio menu fica desligado no body, para não haver duas barras de rolagem |

Fora do defeito: o `li-datatable-select` abre um modal; `li-popover` e `li-tooltip` não ficam presos a um campo e
continuam com o `flip`/`shift` do popper; o `liDropdown` sem `container="body"` segue como era.

### Testes e exemplo

- `test/date_picker/li_date_picker_placement_test.dart`: abre embaixo quando cabe; abre em cima e colado quando não
  cabe embaixo, conferido no primeiro frame e sem resize; sem espaço nos dois lados, fica no lado com mais espaço,
  colado, limitado, com rolagem, com o cabeçalho do mês visível e atingido no centro pelo `elementFromPoint`; acompanha
  troca de conteúdo e mudança de tamanho sem mutação de DOM; acompanha a rolagem de um container. O host é vazio, como
  no Ciente; o caso sem espaço e o de tamanho falham na `1.0.0-dev.49`.
- `test/core/anchored_overlay_placement_test.dart`: os mesmos dois casos (sem espaço nos dois lados; perto do topo da
  janela) para select, multi-select, time picker, date range picker, color picker, typeahead, `li-dropdown-menu`,
  `liDropdownMenuPosition` e `liDropdown` no body. Na `1.0.0-dev.49` falham o time picker, o date range picker, o
  typeahead e o `li-dropdown-menu`.
- Uma viewport tão baixa não se consegue redimensionando a janela do teste, então o campo fica numa faixa
  `position: fixed` cujo `top` o teste define, e uma folha de estilo deixa o painel mais alto que os dois lados quando
  o conteúdo não é uma lista longa.
- A página do date picker no app de exemplo ganhou o cartão "Perto do fim da tela": dois campos vazios dentro de uma
  caixa com rolagem própria.

## Área de clique do `li-toggle` em `1.0.0-dev.50`

O switch é um `<input>` dentro de um `<label class="form-check form-switch">`. O label alterna o input com um clique
em qualquer ponto dele, e o `.form-check` do Bootstrap é `display: block`, então a área clicável era a linha inteira:
um clique perdido no espaço vazio ao lado do switch trocava o valor. O label agora recebe também `d-inline-block`, que
restringe a área ao switch e ao texto. Os layouts `inline` (`form-check-inline`) e `reverse` (`form-check-reverse`,
alinhado à direita) ficam como estavam. Coberto em `test/forms/li_selection_controls_components_test.dart`.

## Teclado do `li-select` em `1.0.0-dev.50`

Com campos nativos dá para preencher um formulário só com o teclado: o Tab passa de campo em campo e, num `<select>`
com foco, as setas trocam a opção sem abrir a lista. O `li-select` já entrava na ordem do Tab (o gatilho é um
`<button>`), mas fechado só reagia a Enter e Espaço; as setas moviam um destaque que ninguém via. Agora ele segue o
select nativo fechado do Windows/Linux:

| Painel  | Tecla                                 | Efeito                                                                      |
|---------|---------------------------------------|-----------------------------------------------------------------------------|
| fechado | Seta para baixo / para cima           | seleciona a opção habilitada seguinte/anterior, para nas pontas, sem volta  |
| fechado | Home / End                            | seleciona a primeira/última opção habilitada                                |
| fechado | letras, dígitos                       | seleciona pelo início do rótulo (digitar para selecionar)                   |
| fechado | Enter, Espaço, F4, Alt+Seta           | abre o painel                                                               |
| aberto  | Seta para baixo / para cima           | move o destaque (a lista rola para mantê-lo visível)                        |
| aberto  | Home / End                            | primeira/última opção (dentro do campo de busca movem o cursor)             |
| aberto  | letras, dígitos                       | move o destaque pelo início do rótulo, só sem `searchable`                  |
| aberto  | Enter, Alt+Seta                       | seleciona a opção destacada                                                 |
| aberto  | Escape                                | fecha sem selecionar                                                        |
| aberto  | Tab / Shift+Tab                       | fecha sem selecionar e segue para o campo seguinte/anterior                 |

O "digitar para selecionar" ignora maiúsculas e acentos ("a" encontra "Ácido"), monta um prefixo enquanto as teclas
vêm com menos de um segundo entre elas ("bo" vai para "Bota" passando por "Bairro") e, repetindo a mesma letra,
percorre as opções que começam com ela. Opções desabilitadas são puladas em todos os casos.

A seleção pelo teclado passa pelo mesmo caminho do clique, então `ngModel`, `currentValueChange`, `modelChange` e
`userValueChange` são emitidos como sempre, e o `userValueChange` só quando o valor muda de fato (uma seta na ponta da
lista não emite nada). Selects `readonly` ou desabilitados ignoram tudo isso. No macOS as setas abrem a lista; foi
escolhido o comportamento do Windows por ser o que os usuários destes sistemas conhecem.

A tecla que abre o painel (Enter, F4, Alt+Seta para baixo) chegava ao listener do documento que o painel acabara de
registrar; esse listener agora ignora eventos já tratados (`defaultPrevented`). Coberto em
`test/select/li_select_keyboard_test.dart`.

## Foco na busca do `li-datatable-select` em `1.0.0-dev.50`

Nova entrada opcional `[autofocusSearch]` (padrão `false`): com `true`, o campo de busca do datatable interno recebe o
foco toda vez que o modal abre, e o usuário já pode digitar. Há também um método público, `setInputSearchFocus()`,
igual ao que o `li-datatable` já tinha, para quando a decisão é da página:

```html
<li-datatable-select #eventoSelect [autofocusSearch]="true" ...></li-datatable-select>

<!-- ou, sob demanda -->
<li-datatable-select #eventoSelect (openChange)="onEventoOpenChange($event)" ...></li-datatable-select>
```

```dart
@ViewChild('eventoSelect')
LiDatatableSelectComponent? eventoSelect;

void onEventoOpenChange(bool aberto) {
  if (aberto && buscarPrimeiro) {
    eventoSelect?.setInputSearchFocus();
  }
}
```

Por que não dava para fazer da página sem timer: o `li-datatable` interno é projetado num `li-modal` com
`lazyContent`. No AngularDart o conteúdo projetado é criado pelo dono junto com ele, mesmo com o `<ng-content>` dentro
de um `*ngIf`; o `lazyContent` só decide quando os nós entram no documento. Então, quando o `(openChange)` dispara, o
campo ainda está fora do documento e o `focus()` não faz nada. O `li-datatable-select` agora guarda o pedido e o
atende no `ngAfterViewChecked`, o primeiro momento em que o modal está aberto e o campo está no documento. Um pedido
feito com o modal fechado espera a próxima abertura; um pedido ainda pendente é descartado quando o modal fecha. Com
conteúdo de modal customizado (`liDatatableSelectModalContent`) ou sem `searchInFields` não há campo e nada acontece.

O `li-modal` também parou de roubar o foco: ao abrir, ele agenda um microtask que foca a raiz do diálogo, e esse
microtask podia rodar depois de o conteúdo ter focado um campo. Agora ele só foca a raiz quando o foco ainda não está
dentro do diálogo. Coberto em `test/datatable_select/li_datatable_select_focus_test.dart`.

## Chaves do `li-select` e `dataSource` constante em `1.0.0-dev.49`

As chaves de rótulo e de valor são configuração do componente, não dado, e o normal é passá-las como atributo fixo:
`labelKey="rotulo" valueKey="valor"`, como o `bindLabel="nome"` do ng-select e o `optionLabel="nome"` do PrimeNG.
Essas bibliotecas também aceitam binding (`[bindLabel]="campo"`) porque reagem quando a entrada muda.

Até a `1.0.0-dev.48`, o `li-select` aceitava `[labelKey]`/`[valueKey]` em binding, mas só os lia ao receber o
`dataSource` e não remontava as opções depois. O ngdart aplica um `dataSource` constante (lista de enum,
`DataFrame` `static final`) no bloco da primeira verificação, antes de qualquer outro binding e seja qual for a ordem no
template. Com `[labelKey]="Model.rotuloCol"`, toda opção ficava sem rótulo e com o valor errado, e a lista aparecia
vazia. Com lista vinda do servidor, ela chega depois, com as chaves já definidas, e o defeito passava despercebido.

A partir da `1.0.0-dev.49`, mudar `labelKey`, `valueKey` ou `disabledKey` remonta as opções a partir do último
`dataSource`, e a ordem dos bindings deixa de importar. O atributo fixo continua sendo a forma recomendada.

## `li-pdf-viewer` dentro de modal: tela cheia, toolbar, "Ir para página" e impressão em `1.0.0-dev.48`

Cinco defeitos apareceram com o viewer dentro de um `li-modal` (`size="xxx-large"`, `[enableModalBodyClass]="false"`), que é como as aplicações abrem um documento.

### Tela cheia quando a Fullscreen API é recusada

A aplicação rodava dentro de um iframe sem `allow="fullscreen"`. O viewer chamava `requestFullscreen()` mesmo assim, o Chrome registrava `[Violation] Permissions policy violation: fullscreen is not allowed in this document`, a promessa era rejeitada e o viewer caía na tela cheia por CSS. Esse modo alternativo já movia o host para o `<body>`, e isso está certo: dentro do modal, o `.modal-dialog` tem `transform`, o que o torna o containing block de qualquer descendente com `position: fixed`, e um viewer "fixo" continuaria preso no diálogo. O erro estava na camada: `:host(.pdf-viewer-viewport-fullscreen)` usava `z-index: 1080`, e o `li-modal` desenha em 1200 (mais 10 por modal empilhado). O viewer cobria a página, mas embaixo do modal e do backdrop translúcido.

Um teste de navegador mediu antes da correção: host no `<body>` com z-index 1080, `.modal` em 1200, e o elemento no centro da tela era o `li-modal-backdrop`. O teste também contou o DOM antes, durante e depois: uma toolbar, um viewer e as mesmas páginas o tempo todo. A "toolbar e as páginas repetidas várias vezes" não eram cópias no DOM: era o viewer desenhado embaixo do modal, visto através do backdrop e em volta do diálogo vazio, com a toolbar transparente (próxima seção).

O que mudou:

- o viewer só chama a Fullscreen API quando `document.fullscreenEnabled` é `true`, e o aviso de violação deixa de aparecer; uma promessa rejeitada continua caindo no modo alternativo;
- o modo CSS fica na nova camada `LiOverlayLayers.fullscreenFallback` (1900), aplicada inline ao entrar: acima de todo modal empilhado e abaixo de `dialog` (2000), para uma pergunta feita por cima dele continuar aparecendo;
- Esc sai do modo CSS. O listener fica na fase de captura do `window`, roda antes do listener do `document` com que o `li-modal` se fecha e para a tecla ali: Esc sai da tela cheia e o modal continua aberto;
- um viewer destruído no modo CSS (um `*ngIf`, um modal com `lazyContent` fechando) era recolocado no pai antigo pelo `ngOnDestroy` depois que o Angular já o tinha removido, deixando uma cópia órfã na página. Agora ele só sai do `<body>`.

### O fundo da toolbar

`--pdf-toolbar-bg` era `color-mix(in srgb, var(--card-bg) 88%, var(--body-bg) 12%)`. O tema Limitless só define `--card-bg` dentro de `.card` (e `--modal-bg` só dentro de `.modal`). Num card a toolbar ficava clara; num modal `var(--card-bg)` não resolvia, a `color-mix` inteira ficava inválida e o fundo, transparente. Fora da tela cheia o branco do modal aparecia por trás e ninguém notava; na tela cheia aparecia o fundo escuro do viewer, e o título e o "/ 14" ficavam quase ilegíveis.

O host passa a definir `--pdf-surface-bg: var(--card-bg, var(--modal-bg, var(--white)))`, e no tema escuro (`:host-context([data-color-theme=dark])`) o último recurso é a cor de card escuro do tema, `#2c2d33`, porque lá `--white` continua branco. A toolbar e o campo de página usam essa superfície, e a borda da toolbar usa `--border-color`. Deixa de depender do que está em volta do viewer: card, modal, `<body>` ou a camada do `:fullscreen`.

### "Ir para página"

O campo é `<input type="number" [(ngModel)]>`. O ngforms põe nele um `NumberValueAccessor`, que entrega `num` (ou `null`), e o campo do componente era `String`: cada tecla lançava `TypeError: type 'int' is not a subtype of type 'String'`. Agora é `num? goToPageValue`, e `goToPageTarget` só vira página quando é um inteiro entre 1 e o total. Fora disso o campo ganha `is-invalid`, a dica fica vermelha com `labels.invalidPage` e o OK fica desabilitado. Enter confirma. Os outros `type="number"` do pacote e do exemplo foram conferidos: o `li-input` tem value accessor próprio e o exemplo converte com `toString()`.

O modal usa `[compactHeader]="true"`, como o modal do painel lateral, o único outro diálogo interno do viewer.

### Impressão

No `dart:html`, `IFrameElement.contentWindow` é um wrapper Dart (`WindowBase`), não a janela JS, e `js_util.callMethod(wrapper, 'print', [])` falhava com `NoSuchMethodError: tried to call a non-function`. Além disso, a falha ia para `_setError`, o estado de carga com erro, que trocava o documento pelo painel vermelho "Falha ao carregar o PDF".

A janela passa a ser lida do lado JS, pelo `contentWindow` do elemento ou pelo nome em `window.frames` (como faz o new_sali), recebe `focus()` e depois `print()`. Uma falha, de impressão ou de download, não toca mais no documento carregado: mostra `labels.printFailed` ou `labels.downloadFailed` num aviso por cima do documento, que some sozinho depois de seis segundos ou pelo botão, e emite a mensagem técnica na nova saída `actionError`. O iframe de impressão e o object URL dele também são removidos na falha, não só depois do `afterprint`.

### `showTitle`

O título à esquerda da toolbar já tinha uma entrada desde a `1.0.0-dev.22`, `[showTitle]`, nunca documentada. Com `false` o título não é renderizado e os controles ocupam o espaço. Dentro de um modal cujo cabeçalho já mostra o nome do arquivo, é o ajuste esperado.

### Testes e exemplo

`test/pdf_viewer/li_pdf_viewer_fullscreen_test.dart` põe o viewer num `li-modal` como as aplicações fazem. Cobre a Fullscreen API indisponível (a API não é chamada; o host vai para o `<body>` acima do modal, é o que está no centro da tela, mantém uma toolbar e as mesmas páginas e volta ao lugar), a requisição recusada, entrar e sair duas vezes, Esc saindo da tela cheia com o modal ainda aberto, viewer destruído em tela cheia sem deixar nada para trás, o fundo da toolbar, `showTitle`, digitar e confirmar "Ir para página" com Enter e com OK (e os valores inválidos), a janela JS com `print` chegando à ponte e uma impressão com falha que mostra o aviso e mantém o documento. A página de teste não tem tema, então o teste injeta as variáveis do Limitless como o tema as define, com `--card-bg` só dentro de `.card`. A Fullscreen API passa pela `LiPdfViewerBrowserBridge` (`fullscreenEnabled`, `requestFullscreen`), para o teste poder negá-la.

A página do PDF viewer no exemplo ganhou o cartão "Viewer dentro de modal", que abre o viewer num modal `xxx-large`, com `showTitle` desligado por padrão.

## `li-file-upload` configurável e com ações canceláveis em `1.0.0-dev.48`

Até aqui o `li-file-upload` desenhava sempre as mesmas peças e executava cada ação sem consultar a aplicação. Quem precisava esconder o botão de escolher, impedir que um anexo obrigatório fosse removido ou pedir confirmação antes de limpar a fila acabava com `::ng-deep` e com `display: none` na página, ou trocava o componente pelas diretivas de baixo nível. A `1.0.0-dev.48` acrescenta entradas para cada peça visível e eventos antes e depois de cada ação. Os padrões reproduzem o que o componente já fazia, então uma página que não usa nada disso não muda.

### Entradas

| entrada | padrão | o que faz |
|---|---|---|
| `showCaption` | `true` | campo de legenda somente leitura da barra de baixo e o ícone dele |
| `showBrowseButton` | `true` | botão azul de escolher arquivos; desligado, o `input[type=file]` continua no componente, fora da barra, e o clique na área e `browse()` seguem abrindo o seletor |
| `browseLabel` | `''` (texto do `locale`) | rótulo do botão de escolher |
| `browseIcon` | `'ph-file-plus'` | classe do ícone do botão de escolher; vazio tira o ícone |
| `showClearButton` | `false` | botão "Limpar" da barra, que remove todos os arquivos; só aparece com arquivos |
| `clearLabel` | `''` (texto do `locale`) | rótulo do botão de limpar e nome acessível do "X" da área |
| `showDropzoneClearButton` | `true` | "X" no canto da área tracejada; com arquivos, remove todos, como o de limpar |
| `showPreviewButton` | `true` | lupa que abre o modal, nos cartões de `thumbnails` e `limitless` |
| `showRemoveButton` | `true` | botão de remover de cada arquivo, nos cartões e na lista `compact` |
| `showFileSize` | `true` | tamanho de cada arquivo, nos cartões e na lista |
| `showFileName` | `true` | nome de cada arquivo, nos cartões e na lista |
| `showUploadIndicator` | `true` | ícone verde de cada cartão |
| `dropzoneClickOpensPicker` | `true` | clique (ou Enter/Espaço) na área vazia abre o seletor; soltar arquivos continua funcionando |
| `itemClickAction` | `LiFileItemClickAction.dropzone` | o que o clique no cartão, na miniatura ou na linha faz |
| `confirmAction` | `null` | `Future<bool> Function(LiFileUploadActionEvent)`; quando informado, o componente espera a resposta antes de cada ação e cancela com `false` |

Três peças tinham um comportamento que não estava escrito em lugar nenhum:

- **O botão "Limpar" da barra nunca apareceu.** O componente sempre põe `file-input-ajax-new` na raiz, e o tema Limitless tem `.file-input-ajax-new .fileinput-remove-button { display: none }`. O botão estava no DOM, mas escondido; o que a pessoa via era só o "X" da área. Por isso `showClearButton` nasce `false`: com o padrão, a tela continua igual, e o botão nem é mais renderizado. Com `true`, ele ganha `li-file-upload__clear-button`, que vence a regra do tema.
- **O "X" do canto da área** chama a mesma limpeza que o botão da barra: remove todos os arquivos e fecha o modal. Agora passa por `beforeClear` e `confirmAction`.
- **O ícone verde do cartão** (`.file-upload-indicator`, `ph-file-arrow-up`) não é botão. Veio da marcação do fileinput da Krajee, em que indica arquivo ainda não enviado; o componente não envia nada, e o ícone sempre foi `aria-hidden`, sem clique. Por isso a entrada se chama `showUploadIndicator`, e o ícone ganhou o `title` "Ainda não enviado".

Quando legenda, botão de escolher e botão de limpar estão todos desligados (ou o de limpar ligado, mas sem arquivos), a barra não é renderizada e a raiz ganha `li-file-upload--without-bar`, que tira a margem que a área tracejada reservava para ela. O `input[type=file]` fica fora da barra, com `visually-hidden`, e continua sendo o que o clique na área e o `browse()` acionam.

Com o botão de escolher desligado e a legenda ligada, a barra ganha `li-file-upload__caption--no-browse`: o campo deixa de colar num botão à direita e mantém os próprios cantos.

### O clique no arquivo

`LiFileItemClickAction` tem quatro valores:

- `dropzone` (padrão): o clique sobe até a área tracejada e abre o seletor para **acrescentar** arquivos, se `dropzoneClickOpensPicker` estiver ligado. É o que acontecia antes, porque o cartão fica dentro da área e só os botões eram excluídos do clique.
- `none`: nada acontece.
- `preview`: abre o modal daquele arquivo, quando ele tem visualização (imagem ou PDF, com `enablePreviewModal`).
- `replace`: abre o seletor para **trocar aquele arquivo**. O seletor abre com `multiple` desligado; o primeiro arquivo escolhido toma a posição do antigo, e o evento `replaced` traz os dois.

Com `preview` ou `replace`, o item ganha `cursor: pointer` e a miniatura de PDF deixa de receber o clique (`pointer-events: none`), porque o `iframe` engoliria o evento. Os botões do cartão seguem fazendo só o que fazem.

### Eventos

Cada ação do usuário emite um evento antes, que pode ser cancelado, e outro depois. Todos levam um `LiFileUploadActionEvent`, com `action` (`LiFileUploadAction.add`, `remove`, `clear`, `preview`, `replace` ou `browse`), `file`, `index`, `files` e, no `replaced`, `previousFile`.

| ação | antes | depois |
|---|---|---|
| acrescentar (soltar ou escolher) | `beforeAdd` | `added`, com só os arquivos que entraram |
| remover um | `beforeRemove` | `removed` |
| limpar todos (botão da barra ou "X") | `beforeClear` | `cleared`, com os arquivos que saíram |
| abrir o modal | `beforePreview` | `previewOpened` |
| trocar um (`itemClickAction` `replace`) | `beforeReplace`, antes de abrir o seletor | `replaced`, com `file` novo e `previousFile` antigo |
| abrir o seletor para acrescentar | `beforeBrowse` | — |

`filesChange` e o `ngModel` continuam iguais e continuam disparando a cada mudança da lista.

**O cancelamento pelo evento é síncrono.** Os streams `before*` são `StreamController.broadcast(sync: true)`: o handler roda dentro da chamada do componente, que confere `defaultPrevented` logo que ele retorna. `preventDefault()` precisa vir antes do primeiro `await`; depois disso, a ação já foi executada.

```dart
void antesDeRemover(LiFileUploadActionEvent event) {
  if (event.index == 0) {
    event.preventDefault(); // o primeiro anexo é obrigatório
  }
}
```

```html
<li-file-upload [(ngModel)]="anexos" (beforeRemove)="antesDeRemover($event)">
</li-file-upload>
```

**Para cancelar com algo assíncrono, use `confirmAction`.** Depois do evento `before*` (e só se ninguém cancelou), o componente chama a função e espera o `Future`: com `true` a ação roda, com `false` é cancelada. Um erro também cancela e vai para a zona. A função recebe todas as ações; devolva `true` para as que não precisam de confirmação.

```dart
Future<bool> confirmar(LiFileUploadActionEvent event) async {
  if (event.action != LiFileUploadAction.remove) {
    return true;
  }
  final resultado = await SweetAlert.confirm(
    title: 'Remover ${event.file!.name}?',
    confirmButtonText: 'Remover',
    cancelButtonText: 'Cancelar',
  );
  return resultado.isConfirmed;
}
```

```html
<li-file-upload [(ngModel)]="anexos" [confirmAction]="confirmar"></li-file-upload>
```

Sem `confirmAction`, a ação roda dentro do mesmo clique, como antes. Com ele, abrir o seletor (`browse` e `replace`) fica para depois da resposta: o navegador só abre o seletor de arquivos durante um gesto do usuário, e o clique no botão do SweetAlert é um gesto novo, mas uma verificação demorada sem interação pode ter o seletor bloqueado.

**`beforeAdd` também filtra.** Em `event.files` vêm os arquivos oferecidos (só o primeiro, sem `multiple`), antes do filtro de duplicados e do `maxFiles`. O que o handler (ou o `confirmAction`) deixar na lista é o que entra; pode remover itens ou atribuir outra lista. Lista vazia não acrescenta nada.

```dart
void antesDeAdicionar(LiFileUploadActionEvent event) {
  event.files.removeWhere((file) => file.size > 5 * 1024 * 1024);
}
```

### Métodos

As ações têm duas portas. `browse()`, `requestRemove(index)`, `requestClear()`, `requestPreview(item)` e `requestReplace(index)` fazem o que os botões fazem: passam pelo `before*` e pelo `confirmAction` e devolvem um `Future<bool>` que diz se a ação rodou. `openPicker()`, `removeAt(index)`, `clear()`, `openPreview(item)` e `replaceAt(index, file)` executam na hora, para quando a própria aplicação já decidiu; mesmo assim emitem o evento de depois.

### Duas correções que vieram junto

- O botão de remover de cada cartão tinha como `title` o texto de limpar ("Limpar"); agora é "Remover".
- Enter ou Espaço num botão dentro da área (remover, ampliar) subiam até a área, que cancelava a tecla e abria o seletor. Agora a tecla fica com o botão.

### Testes

`test/file_upload/li_file_upload_actions_test.dart` cobre os padrões, cada entrada de exibição nos três modos, a barra sumindo, `dropzoneClickOpensPicker`, os quatro valores de `itemClickAction`, `beforeRemove` e `beforeClear` cancelados, `confirmAction` com `false` e com `true` e o filtro do `beforeAdd`. Para não abrir a janela de arquivos do sistema, o teste cancela o clique no `input[type=file]` e conta quantas vezes ele aconteceu.

O exemplo ganhou o cartão "Controle total" na página de file upload: interruptores para cada entrada, escolha de `previewMode` e `itemClickAction`, um log de todos os eventos, a remoção do primeiro arquivo bloqueada no `beforeRemove`, a limpeza confirmada por SweetAlert no `confirmAction` e um filtro de imagens e PDFs no `beforeAdd`.

## `li-file-upload` em inglês e português em `1.0.0-dev.48`

O `limitless_ui` não tem serviço global de idioma: cada componente recebe `@Input() locale` (padrão `'pt_BR'`), usa inglês quando o valor começa com `en` e português nos outros casos. O `li-file-upload` já seguia esse mecanismo, mas a página de exemplo não passava `[locale]` a ele. Com o seletor do topo em EN, a página ficava em inglês e o uploader continuava com "Arraste arquivos aqui", "Selecionar arquivos ..." e "Limpar".

Agora todos os textos padrão do componente ficam numa tabela por idioma, inglês e português do Brasil, e o `locale` escolhe a tabela. Isso inclui o título e o subtítulo da área, o placeholder da legenda, os rótulos dos botões de escolher, limpar e cancelar, os `title`/`aria-label` dos botões dos cartões (ampliar, remover e o indicador de envio), os títulos do modal, de PDF, de documento, de anterior e de próximo, os botões de zoom, giro, tela cheia e modo sem borda, e as mensagens de erro de tamanho e de tipo. Os textos em português ganharam os acentos que faltavam: "Visualização do PDF", "Abrir visualização", "Visualizar próximo arquivo", "Girar 90 graus no sentido horário", "Pré-visualização", "tamanho máximo", "Tipo de arquivo não permitido". "Resetar zoom" virou "Restaurar zoom".

O que a aplicação passa por entrada continua valendo sobre o texto padrão: `title`, `subtitle`, `browseLabel`, `clearLabel`, `pdfPreviewTitle`, `documentPreviewTitle`, `previousFileTitle` e `nextFileTitle`.

A troca é ao vivo: mudar `[locale]` refaz a tela, e as mensagens de erro de arquivos que já estão na fila são recalculadas no novo idioma, sem recriar as URLs de visualização. A mensagem de campo obrigatório vem da camada de validação, que já seguia o `locale`. O componente não tem mensagem de quantidade: acima de `maxFiles`, os arquivos que sobram são descartados em silêncio, como antes.

A página de exemplo passa `[locale]="uploadLocale"` (`'pt_BR'` ou `'en_US'`, conforme o seletor do topo) a todos os uploaders e traduz os próprios textos (títulos dos cartões, "Resumo", textos de ajuda e a lista da aba API). `test/file_upload/li_file_upload_locale_test.dart` troca o `locale` de um uploader já desenhado entre `pt_BR` e `en_US` e confere título, subtítulo, placeholder, botões, `title` e `aria-label` dos cartões e a mensagem de tamanho de um arquivo que já estava na fila; outro caso confere que um `browseLabel` informado vence o idioma.

## `li-file-upload` sem o campo de legenda em `1.0.0-dev.48`

A barra de baixo do `li-file-upload` reproduz o fileinput da Krajee que o tema Limitless estiliza: um input somente leitura (`.file-caption-name`, com o placeholder "Selecionar arquivos ...") que lista os nomes dos arquivos escolhidos, o ícone dele (`.file-caption-icon`), o botão de limpar e o de escolher. No modo `compact` essa lista é o único lugar onde vários nomes cabem numa linha, mas em `thumbnails` e `limitless` cada cartão já mostra o nome embaixo da miniatura, e o campo repete os nomes numa caixa que parece editável e não é. As aplicações vinham escondendo o campo com `::ng-deep` na página.

`[showCaption]="false"` deixa de renderizar o campo e o ícone. O padrão continua `true`, então nenhuma página existente muda.

```html
<li-file-upload
  [(ngModel)]="anexos"
  accept="image/*,application/pdf"
  previewMode="limitless"
  [showCaption]="false">
</li-file-upload>
```

Sem o campo, a barra fica só com botões, e as regras de `input-group` do Bootstrap deixariam os cantos deles retos: elas olham `:first-child`/`:last-child` contando também os irmãos escondidos (o botão de cancelar fica sempre no DOM com `display: none`, e até esta versão o de limpar também ficava, escondido pelo tema), então o botão de escolher perderia os cantos. Com `showCaption` desligado a barra ganha `li-file-upload__caption--buttons-only`, e nela cada botão mantém o próprio arredondamento, um espaço separa os botões e o de escolher ocupa a largura que sobra. As regras usam `!important` porque os seletores de `input-group` pesam 0,7,0.

`test/file_upload/li_file_upload_caption_test.dart` desenha um uploader no padrão e outro com `[showCaption]="false"`, com e sem arquivos, e confere que o campo e o ícone só existem no primeiro, que o botão de escolher e o `input[type=file]` dele continuam nos dois e que a classe da barra só de botões só aparece no segundo.

## Um mixin de validação para todos os campos em `1.0.0-dev.47`

Até a `1.0.0-dev.46`, cada componente de formulário tinha a sua própria cópia da camada de validação declarativa: montar as regras efetivas, decidir quando mostrá-las (`liValidationMode` contra touched, dirty e a submissão do `liForm`), respeitar `invalid`/`dataInvalid`/`errorText` vindos de fora, resolver `liMessages` e se registrar no `liForm`. Quatorze cópias foram se distanciando, e foi assim que o `li-checkbox-group` e o `li-typeahead` passaram tanto tempo sem validação.

A `1.0.0-dev.47` leva essa camada para um único mixin, `LiValidatedField` (`lib/src/validation/li_validated_field.dart`, exportado). Os quatorze componentes passam a usá-lo: `li-input`, `li-password-input`, `li-currency-input`, `li-select`, `li-multi-select`, `li-checkbox`, `li-checkbox-group`, `li-radio-group`, `li-typeahead`, `li-date-picker`, `li-time-picker`, `li-datatable-select`, `li-treeview-select` e `li-file-upload`. A API pública não muda: os mesmos inputs, outputs, classes CSS, atributos `data-*` e mensagens.

O que fica onde:

- **Mixin:** os inputs `liRules`, `liMessages`, `liValidationMode`, `validateOnInput`, `invalid` e `dataInvalid` (o ngdart reconhece `@Input` de mixin); o estado de touched, dirty e submitted; a falha atual; os getters que o template usa para pintar (`effectiveInvalid`, `effectiveValid`, `effectiveErrorText`, `showErrorFeedback`, `resolvedAriaInvalid`, `resolvedDataInvalidAttr`); e `connectValidationForm`, `rebuildValidationConfig` e `runValidation`.
- **Componente:** `locale` e a mensagem externa (`errorText` na maioria; `validationErrorText` no typeahead, cujo `errorText` é a falha da busca), o valor que as regras enxergam (`validationValue`) e em que ponto do ciclo de vida chamar o mixin.

A refatoração manteve de propósito os comportamentos que diferem entre componentes, porque unificá-los mudaria o que o usuário vê. As diferenças principais, úteis para quem escreve regra própria:

- o momento em que o componente se inscreve no `liForm` (construtor, `ngOnInit`, `ngAfterChanges` ou `ngAfterViewInit`);
- se tocar no campo de novo revalida ou não;
- o `validateOnInput` é aceito mas ignorado pelos selects, pelos pickers, pelo campo de moeda, pelo datatable-select, pelo treeview-select e pelo upload de arquivos;
- o `fieldName` entregue ao `LiRuleContext` é o `name` nos campos de texto, a `legend` nos grupos e um id, título ou placeholder nos demais.

Um campo próprio da aplicação ganha a camada inteira ao misturar `LiValidatedField`; veja "Building a validated custom field" no README para um componente completo. Coberto por `test/forms/li_validated_field_test.dart`.

## Validação declarativa em `1.0.0-dev.46`

Três componentes tinham ficado de fora da camada declarativa descrita acima: o
`li-checkbox-group` só aceitava `[invalid]`/`[errorText]` montados à mão, o
`li-typeahead` não tinha validação nenhuma e o `li-input` só sabia entregar
texto ao model. A `1.0.0-dev.46` põe os três no mesmo contrato do
`li-radio-group` e do `li-select`: `liRules`, `liMessages`, `liValidationMode`,
`validateOnInput` e `locale`, os inputs externos de inválido e de mensagem
vencendo as regras, e o submit do `liForm` marcando e focando o campo.

### `li-checkbox-group`: o que as regras enxergam

Num grupo de checkboxes cada caixa costuma estar ligada a um campo `bool`
próprio, então não existe coleção na página para as regras lerem. O grupo monta
uma: cada `li-checkbox` projetado encontra o grupo por DI (o grupo é declarado
com `visibility: Visibility.all`, então caixas vindas de `*ngFor` ou de um
componente filho também o encontram), se registra e avisa toda mudança do
estado marcado — clique marca o grupo como sujo, valor escrito pelo `ngModel`
não. Sem `[value]`, as regras recebem a lista com o `trueValue` de cada caixa
marcada.

Quando a página já guarda a seleção como coleção, passe-a em `[value]`. O
setter registra que houve binding, então um `null` ligado significa "nada
selecionado", e não "leia as caixas". O grupo compara a lista pelo conteúdo no
`ngAfterChanges`, então uma lista nova marca o grupo como sujo; uma lista
alterada no lugar nem dispara `ngAfterChanges`, por isso troque a lista em vez
de mutá-la.

- `LiRule.required()` num grupo significa "ao menos um marcado": a lista vazia
  reprova o `required`.
- `LiRule.minSelected(n)` e `LiRule.maxSelected(n)` contam os itens de um
  `Iterable` ou `Map` (um escalar não vazio conta como um). Como toda regra que
  não é `required`/`requiredTrue`, o `minSelected` passa com a seleção vazia, o
  que mantém expressável o "opcional, mas ao menos dois se preencher";
  combine com `required` quando o grupo for obrigatório.

O grupo pinta `is-invalid`/`is-valid`, `aria-invalid` e `data-invalid` no
`fieldset`. O `liForm` encontra campos inválidos pelo DOM, então o
`validateAndFocusFirstInvalid()` cai no primeiro elemento focável dentro do
`fieldset` inválido — a primeira checkbox habilitada.

### `li-typeahead`: `validationErrorText`, não `errorText`

O `li-typeahead` já tem `errorText`, com outro significado: a mensagem que o
popup mostra quando o `searchCallback` lança exceção. Reaproveitá-lo para o erro
do campo faria toda página que personaliza a falha da busca passar a pintar o
campo de vermelho. Por isso o erro externo do campo é um input novo,
`validationErrorText`. `invalidFeedbackText` foi considerado, porque o
`li-input` o tem, mas lá ele é um alias legado que o `errorText` sobrescreve;
batizar um input novo com o nome de um legado induziria a erro.

As regras rodam sobre o valor do model — o que o `ngModel` guarda —, não sobre
o texto visível: o `value` da sugestão escolhida, o texto digitado quando
`editable` está ligado, ou `null`. Com `[editable]="false"`, digitar sem
escolher sugestão emite `null`, então o `LiRule.required()` reprova até uma
sugestão ser escolhida, mesmo com texto no input. Um valor escrito pelo model
antes de um `dataSource` assíncrono chegar conta como preenchido, porque é um
valor real do model.

Digitar e escolher sugestão marcam o campo como sujo; o blur o marca como
tocado. O input interno recebe `is-invalid`/`is-valid`, `aria-invalid` e
`data-invalid`, e a mensagem aparece abaixo dele com
`data-label="li_ta_feedback"`.

### `li-input`: `valueType`

O `writeValue` convertia tudo para `String`, e o `handleInput` entregava esse
texto ao model. Ligado a um campo `num?`, o template gerado faz o cast do valor
do `ngModelChange` para o tipo do campo, e a primeira tecla estoura
`TypeError: type 'String' is not a subtype of type 'num?'`. O `valueType`
acrescenta dois modos numéricos ao `text` padrão:

| `valueType` | model | digitação |
|---|---|---|
| `text` (padrão) | `String` | inalterada |
| `integer` | `int?` | dígitos; `-` inicial com `allowNegative` |
| `decimal` | `double?` | dígitos, `-` inicial com `allowNegative`, um separador decimal da `locale`, no máximo `decimalPlaces` dígitos depois dele |

Detalhes dos modos numéricos:

- Vazio é `null`, e também um `-` ou um separador sozinhos.
- O input nativo continua `type="text"`. Um `type="number"` recusaria a `,` do
  `pt_BR` e devolveria `value` vazio para tudo o que não conseguisse ler.
- O separador decimal vem dos símbolos numéricos do `intl` para a `locale`, com
  fallback para `.` em locales inglesas e `,` nas demais. Só esse separador é
  aceito: em `pt_BR` o `.` digitado é descartado, então um `1.234,56` colado
  vira `1234,56`.
- A digitação é filtrada numa única passada da esquerda para a direita a cada
  evento `input`, e o cursor volta para a mesma posição relativa aos
  caracteres mantidos.
- O `writeValue` aceita `num`, `String` ou `null`. Strings são lidas primeiro
  no formato de máquina (`3.5`), depois no formato da `locale` (`3,5`). A
  exibição não tem agrupamento, número inteiro aparece sem parte fracionária e
  o valor é arredondado para `decimalPlaces` quando ele está definido. Um valor
  fracionário escrito num campo `integer` é mantido como veio — o model não é
  alterado pelas costas da página — e o `LiRule.integer()` acusa.
- O `inputmode` padrão é `numeric` (`integer`) ou `decimal`. Com
  `allowNegative`, ele fica sem valor, porque o teclado numérico do iOS não tem
  a tecla de menos; um `inputMode` explícito sempre vence.
- `min` e `max` guardam números para o `type="number"` nativo. Como os modos
  numéricos desenham `type="text"`, eles viram `LiRule.min`/`LiRule.max`, no
  mesmo lugar de compatibilidade de `required` e `minLength`.
- Máscara, `maskFormatter` e normalizador de `liType` não se aplicam.
- Mudar `valueType`, `locale`, `decimalPlaces` ou `allowNegative` redesenha o
  texto a partir do número atual; mudanças em outros inputs deixam em paz um
  `3,` digitado pela metade.
- `decimalPlaces` é `int?`: use `[decimalPlaces]="2"`. O literal
  `decimalPlaces="2"` é `String` e não compila.

O `LiInputComponent` agora implementa `ControlValueAccessor<dynamic>` em vez de
`ControlValueAccessor<String?>`. O modo texto se comporta exatamente como antes.

### As regras numéricas

`LiRule.min(n)`, `LiRule.max(n)` e `LiRule.integer()` leem `num` direto e
strings do mesmo jeito que o `writeValue`, então também funcionam num
`li-input` de texto. Texto que não é número passa em `min`/`max` (não é
problema delas) e reprova no `integer`. Os limites nas mensagens saem com o
separador decimal da locale (`2,5` em `pt_BR`).

Mensagens padrão:

| código | `pt_BR` | inglês |
|---|---|---|
| `min` | Informe um valor maior ou igual a {n}. | Enter a value greater than or equal to {n}. |
| `max` | Informe um valor menor ou igual a {n}. | Enter a value less than or equal to {n}. |
| `integer` | Informe um número inteiro. | Enter a whole number. |
| `minSelected` | Selecione pelo menos {n} opções. | Select at least {n} options. |
| `maxSelected` | Selecione no máximo {n} opções. | Select no more than {n} options. |

As mensagens novas em português saem acentuadas; as antigas
(`Campo obrigatorio.`, `Digite um CPF valido.`) ficaram como estavam para não
quebrar quem compara o texto.

### Testes

- `test/checkbox/li_checkbox_group_validation_test.dart`
- `test/typeahead/li_typeahead_validation_test.dart`
- `test/input/li_input_numeric_test.dart`
- `test/forms/li_numeric_and_selection_rules_test.dart`

Cada um cobre regra reprovando e passando, modo de validação, erro externo
vencendo, `validateAndFocusFirstInvalid()` marcando e focando, e o campo dentro
de um componente filho de uma página com `liForm`.

## Componentes novos do `limitless_ui` em `1.0.0-dev.22`

Além da camada de formulários declarativos, a versão `1.0.0-dev.22` expandiu o pacote com quatro superfícies importantes: um campo de senha com máscara controlada em Dart, um visualizador de PDF genérico com PDF.js, um editor rico isolado baseado em Quill `2.0.3` e um helper fullscreen imperativo para fluxos longos com mensagens narradas.

### `li-password-input`

`li-password-input` mantém o mesmo contrato de `[(ngModel)]`, validação declarativa e eventos de campo usados por `li-input`, mas renderiza sobre `type="text"` com máscara controlada em Dart. O objetivo é reduzir o impacto de autofill agressivo e de alguns password managers, sem perder o toggle integrado de revelar ou ocultar senha.

Quando usar:

- fluxos de assinatura, confirmação ou credencial temporária em que o host quer mais previsibilidade que um `<input type="password">` puro;
- telas que já usam `liRules`, `liMessages` e `liValidationMode` e precisam da mesma ergonomia no campo de senha.

Exemplo:

```html
<li-password-input
  label="Senha de assinatura"
  helperText="Mascara controlada em Dart para reduzir autofill agressivo"
  autocomplete="new-password"
  [(ngModel)]="signaturePassword">
</li-password-input>
```

Inputs mais relevantes:

- `showPasswordLabel`, `hidePasswordLabel` e `maskChar` para a experiência visual;
- `autocomplete`, `dataLpignore`, `data1pIgnore` e `dataBwignore` para integração com navegadores e password managers;
- `liType`, `liRules`, `liMessages`, `liValidationMode`, `invalid` e `errorText` para validação.

### `li-pdf-viewer`

`li-pdf-viewer` é um visualizador genérico de PDF baseado em PDF.js. Ele foi mantido fora do barrel principal para que aplicações possam importar só o slice de PDF quando quiserem uma dependência mais estreita:

```dart
import 'package:limitless_ui/pdf_viewer.dart';
```

O componente aceita `bytes` ou `url`, expõe ações padrão de navegação e arquivo, e também pontos de extensão para toolbar e painel lateral via API Dart ou template projetado.

Exemplo básico:

```html
<script src="assets/js/pdf.js/5.4.149/build/pdf.export.js" type="module"></script>

<div style="height: 72vh;">
  <li-pdf-viewer
    [bytes]="documentBytes"
    title="Release briefing"
    pdfJsBasePath="assets/js/pdf.js/5.4.149">
  </li-pdf-viewer>
</div>
```

Capacidades principais:

- carregamento por `bytes` ou `url`;
- zoom, paginação, fit width, rotação, pan mode, fullscreen, download e print;
- `LiPdfViewerLabels.portuguese` e `LiPdfViewerLabels.english`, além de `defaultLiPdfViewerZoomOptionsPt` e `defaultLiPdfViewerZoomOptions`;
- `customToolbarActions`, `<template liPdfViewerToolbarActions>` e `<template liPdfViewerSidePanel>` para encaixar ações e conteúdo de negócio sem acoplar o componente;
- APIs como `extractPageText(...)`, `extractDocumentText(...)`, `getPageInfo(...)` e `getAllPageInfo(...)` para inspeção e leitura estruturada do documento.

### `li-quill-text-editor`

`li-quill-text-editor` é um editor rico isolado baseado em Quill `2.0.3`, também publicado em barrel separado:

```dart
import 'package:limitless_ui/quill_text_editor.dart';
```

Ele mantém integração com `[(ngModel)]` via `ControlValueAccessor`, permite configurar toolbar por itens, ações Dart e template projetado, e adiciona uma opção de performance para adiar a propagação do modelo até blur quando o host preferir.

Exemplo básico:

```html
<script src="assets/js/quill/2.0.3/quill.js"></script>
<script src="assets/js/quill_table_better/1.2.3/quill_table_better.js"></script>

<li-quill-text-editor
  [(ngModel)]="htmlValue"
  [labels]="editorLabels"
  [updateModelOnBlur]="true"
  minHeight="20rem">
</li-quill-text-editor>
```

Capacidades principais:

- toolbar configurável via `toolbarItems`, `toolbarActions` e `<template liQuillTextEditorToolbarActions>`;
- presets localizados com `LiQuillTextEditorLabels.portuguese` e `LiQuillTextEditorLabels.english`;
- suporte opcional a tabelas com `enableTableSupport`, `enableTableButton` e `tableMenus`;
- APIs `getHtml()`, `getPlainText()`, `getDeltaJson()`, `setDeltaJson(...)`, `format(...)` e `insertTextAtSelection(...)`;
- opção `updateModelOnBlur` para reduzir a frequência de atualização de `ngModel` em telas pesadas.

### Empilhamento e uso correto dos helpers de loading

`LiSimpleLoading.defaultBodyZIndex` (500000, overlay de tela cheia) e
`defaultTargetZIndex` (50000, overlay preso a um elemento) passaram a ser
`static int` mutáveis. Isso existe para adoção sem risco: uma aplicação que já
tem uma escala de empilhamento própria alinha a lib uma vez no `main()`, sem
encostar em nenhuma chamada.

```dart
void main() {
  // Adota a lib com o comportamento idêntico ao que a tela já tinha.
  LiSimpleLoading.defaultTargetZIndex = 500000;
  // Acima de um alerta próprio que fica em 500100.
  LiNarratedFullScreenLoading.defaultZIndex = 500200;
  runApp(...);
}
```

`LiNarratedFullScreenLoading.defaultZIndex` acompanha
`LiSimpleLoading.defaultBodyZIndex + 1` dinamicamente enquanto não for
atribuído, então mover o overlay simples arrasta o narrado junto em qualquer
ordem de inicialização; `resetDefaultZIndex()` volta a derivar. Como valor
padrão de parâmetro precisa ser constante, o `zIndex` de `showOnBody` virou
opcional — passar um valor explícito continua funcionando.

**Um detalhe que parece estilo mas não é:** `show()` chama `hide()` antes de
montar. Isso não é idempotência de API, é liberação de recurso. `show()` aloca
três `StreamSubscription` e um `ResizeObserver` em campos e reatribui `_root`;
um segundo `show()` sem `hide()` sobrescreve esses campos, os listeners antigos
nunca são cancelados e o `_root` anterior fica órfão no DOM — sem nenhuma
referência capaz de removê-lo. O resultado não é um bug visível, é uma cortina
de z-index 500000 presa na tela.

Para quem quer a convenção "um `hide()` para cada `show()`" sem abrir mão dessa
limpeza, existe `LiSimpleLoading.debugAssertSingleShow`:

```dart
LiSimpleLoading.debugAssertSingleShow = true;
```

Ligada, mostrar sobre um overlay já visível dispara `AssertionError` — que só
roda em desenvolvimento, então o custo em release é zero e a contabilidade
continua valendo. Desligada por padrão de propósito: remostrar é legítimo, dois
carregamentos sobrepostos na mesma tabela chamam `show()` os dois, e
`LiDataTableComponent.showLoading()` é exatamente esse caso.

`LiSimpleLoading.isVisible` expõe o estado, útil em teste e em automação. E os
overlays carregam `class="li-simple-loading"` com
`data-li-simple-loading="true"` (o narrado usa
`data-li-narrated-full-screen-loading`), o que dá um seletor estável para
esperar o loading sumir — bem melhor que varrer `querySelectorAll('div')`
comparando z-index computado, que quebra silenciosamente assim que o valor muda.

### Rolagem de um `li-modal`: o diálogo inteiro ou só o corpo

São dois comportamentos distintos e a escolha é uma linha:

- **Sem `dialogScrollable`** (padrão): o diálogo cresce com o conteúdo e quem
  rola é o overlay `.modal`, levando o cabeçalho junto. É o que a maioria das
  telas quer.
- **Com `[dialogScrollable]="true"`**: o tema prende o `.modal-content` em
  `max-height: 100%` e a rolagem passa a ser interna ao `.modal-body`, com o
  cabeçalho fixo no topo.

A armadilha está no segundo caso. O `.modal-body` só ganha altura limitada
sendo **filho flex direto** do `.modal-content` — é de lá que vem o
`flex: 1 1 auto`. Declarar um `<div class="modal-body">` próprio dentro do
conteúdo projetado casa o seletor `.modal-dialog-scrollable .modal-body` e
recebe o `overflow-y: auto`, mas com altura livre: não há o que rolar, e o
`overflow: hidden` do `.modal-content` apenas corta o excesso. O sintoma engana,
porque só aparece quando o conteúdo cresce — uma tabela de cinco linhas cabe, o
mesmo datatable em modo grade não.

Se precisar de rolagem interna, deixe o `#modalBody` do próprio `li-modal` ser o
`.modal-body` (é o padrão, `enableModalBodyClass` já vem `true`) e projete o
conteúdo direto. Use `[enableModalBodyClass]="false"` quando o conteúdo já traz
o próprio espaçamento e o padding do corpo sobraria — mas aí não recrie um
`.modal-body` por dentro.

### `LiNarratedFullScreenLoading`

`LiNarratedFullScreenLoading` é um helper imperativo para fluxos mais longos no navegador, quando a aplicação precisa de uma overlay fullscreen com mensagens rotativas de status. Ele é exportado pelo barrel principal `package:limitless_ui/limitless_ui.dart`, então pode ser usado ao lado de `LiSimpleLoading` e `LiSimpleDialogComponent` sem uma superfície extra de import.

```dart
import 'package:limitless_ui/limitless_ui.dart';

final loading = LiNarratedFullScreenLoading.pdfGeneration(
  title: 'Gerando PDF',
  messages: const <String>[
    'Preparando estrutura do documento...',
    'Renderizando paginas...',
    'Finalizando metadados...',
  ],
);

loading.showOnBody();

// ... execute a tarefa assincrona ...

loading.updateMessage('Enviando arquivo final...', stopRotation: true);

// ... finalize a tarefa ...

loading.hide();
```

Comportamentos mais relevantes:

- `showOnBody()` monta a overlay no `body` do documento e a mantem acima da pilha de `li-modal` por padrao;
- `pdfGeneration()` oferece uma factory pronta para fluxos orientados a geracao de PDF;
- `updateMessage(..., stopRotation: true)` fixa a mensagem atual e interrompe o timer de rotacao automatica;
- `hide()` remove a overlay e libera o timer interno.

A pagina de helpers no example inclui tanto uma demo standalone quanto uma demo acionada de dentro de `li-modal`, para validar visualmente o comportamento da pilha de overlays.

## Eventos de abertura e carregamento sob demanda em `1.0.0-dev.36`

Até a `1.0.0-dev.35` não havia como saber que um select ou um picker tinha aberto. Isso empurrava as telas para um padrão caro: carregar a lista de opções no `ngOnInit`, mesmo quando o usuário talvez nunca abrisse aquele campo. Em telas com vários lookups, isso é a maior parte do payload inicial — e boa parte dele nunca é usada.

A `1.0.0-dev.36` fecha essa lacuna com três APIs complementares.

### `openChange`: saber que abriu

`openChange` é um `Stream<bool>` que emite `true` ao abrir e `false` ao fechar. Está disponível em `li-select`, `li-multi-select`, `li-treeview-select`, `li-tag-filter`, `li-datatable-select`, `li-date-picker`, `li-date-range-picker` e `li-time-picker`. O `li-color-picker` é anterior a essa convenção e expõe o mesmo estado pelos seus `pickerShow`/`pickerHide`.

Só transições reais são emitidas: reabrir um dropdown já aberto não emite de novo, e fechar um já fechado também não — o que importa, porque caminhos como selecionar uma opção ou apertar Escape chamam `closeDropdown()` sem saber o estado atual. Nada é emitido durante a destruição do componente, então quem segura o componente por um `ViewChild` e assina o stream direto não recebe um `false` espúrio no teardown.

O uso principal é adiar a busca da lista:

```html
<li-select
  [dataSource]="classificacoes"
  labelKey="descricao"
  valueKey="id"
  (openChange)="aoAbrirClassificacoes($event)"
  [(ngModel)]="filtros.codClassificacao">
</li-select>
```

```dart
bool _classificacoesCarregadas = false;

Future<void> aoAbrirClassificacoes(bool aberto) async {
  if (!aberto || _classificacoesCarregadas) {
    return;
  }
  _classificacoesCarregadas = true;
  classificacoes = await _service.listarClassificacoes();
}
```

A guarda de "já carregou" fica no host de propósito: a lib não decide política de cache. Se a tela quiser recarregar a cada abertura, basta remover a guarda.

### `beforeOpen`: vetar a abertura

`li-select` e `li-multi-select` também emitem `beforeOpen` imediatamente antes de abrir, com o dropdown ainda fechado. Chamar `preventDefault()` no evento mantém o dropdown fechado e suprime o `openChange` correspondente:

```html
<li-select
  [dataSource]="cidades"
  (beforeOpen)="exigirEstadoAntes($event)"
  [(ngModel)]="endereco.cidadeId">
</li-select>
```

```dart
void exigirEstadoAntes(LiBeforeOpenEvent event) {
  if (endereco.estadoId == null) {
    event.preventDefault();
    _toastService.warning('Selecione o estado primeiro.');
  }
}
```

O evento segue o mesmo formato cancelável que o `liNav` já usava no `LiNavChangeEvent`, e, como ele, o stream é **síncrono**. Isso tem uma consequência prática que vale memorizar: `preventDefault()` precisa ser chamado dentro do próprio handler. Depois de um `await` ele roda tarde demais — o dropdown já abriu, e o veto passa despercebido. Para condicionar a abertura a um trabalho assíncrono, previna o default, faça o trabalho e chame `openDropdown()` quando ele resolver.

### `requestDataOnOpen`: o caso do `li-datatable-select`

O `li-datatable-select` merece atenção separada. O modal interno dele já renderiza o conteúdo de forma lazy, então o datatable só nasce quando o modal abre — mas nasce mudo: ele só emite `dataRequest` em ação do usuário (paginar, ordenar, buscar), nunca ao ser criado. Uma tela que simplesmente parasse de adiantar a lista abriria um modal vazio até o usuário digitar algo.

O `requestDataOnOpen` resolve isso fazendo o componente emitir `dataRequest` com o `dataTableFilter` atual na primeira abertura:

```html
<li-datatable-select
  [settings]="settings"
  [dataTableFilter]="filtro"
  [data]="usuarios"
  [requestDataOnOpen]="true"
  (dataRequest)="carregarUsuarios($event)"
  [(ngModel)]="form.numcgmResponsavel">
</li-datatable-select>
```

Como o evento carrega o `Filters` correto, o handler que já existia para paginação e busca serve sem mudança. Só a primeira abertura emite; reabrir mantém os dados já carregados. Para recarregar a cada abertura, use `openChange`.

### `li-modal`: o `open` como primitiva

Por baixo dos dois casos acima está o `li-modal`, que agora expõe `open` além do `close` que já tinha. Como o `lazyContent` só cria o conteúdo projetado quando o modal abre, o `open` é o primeiro momento em que dá para carregar dados para esse conteúdo:

```html
<li-modal #modalEncaminhar
    title-text="Encaminhar"
    size="xtra-large"
    [lazyContent]="true"
    (open)="carregarHierarquia()">
  <dropdown-organograma [(ngModel)]="destino"></dropdown-organograma>
</li-modal>
```

Vale um cuidado ao adotar `lazyContent` num modal que já existe: o conteúdo é destruído ao fechar e recriado a cada abertura. Um `@ViewChild` que aponte para dentro do modal fica nulo enquanto ele está fechado, e qualquer busca feita no `ngOnInit` do conteúdo passa a rodar a cada abertura.

## Codificação do texto no PDF em `1.0.0-dev.44`

### O defeito

O `TinePDF` declara a única fonte como `/BaseFont /Helvetica` com
`/Encoding /WinAnsiEncoding`, mas gravava todo texto com `latin1.encode(str)`.
WinAnsiEncoding é o Windows-1252, que difere do ISO-8859-1 justamente em
0x80–0x9F — é ali que moram `€ … — – “ ” ‘ ’ • ™`. O `latin1.encode` lança
exceção para todos eles e para qualquer coisa acima de U+00FF; um único
travessão ou aspa curva numa célula derrubava a exportação de PDF inteira do
`li-datatable` com `Invalid argument (string): Contains invalid characters`.

### O codificador

`TinePDF.encodeWinAnsi(String)` converte o texto nos bytes que a fonte espera e
nunca lança exceção por causa do conteúdo. Código a código:

| entrada | saída |
|---|---|
| U+0000–U+007F e U+00A0–U+00FF | o mesmo byte (Latin-1 direto) |
| `€ ‚ ƒ „ … † ‡ ˆ ‰ Š ‹ Œ Ž ‘ ’ “ ” • – — ˜ ™ š › œ ž Ÿ` | o byte do 1252, 0x80–0x9F |
| marca combinante após uma letra (`e` + U+0301) | a letra pré-composta do 1252 (`é`) quando existe; senão a marca é descartada |
| Latim Estendido-A (`ă ą ć č đ ę ğ ı ł ń ő ř ś ş ţ ů ű ź ż`…), `ș ț` | a letra base; `Ĳ ĳ` viram `IJ ij` |
| `‐ ‑ ‒ ⁃ −` | `-`; `―` vira `—` |
| U+2000–U+200A, U+202F, U+205F, U+3000, U+2028, U+2029 | espaço comum |
| `‛ ′ ‵ ʼ ʹ ❛ ❜` / `‟ ″ ‶ ʺ ❝ ❞` | `'` / `"` |
| `→ ← ↔ ⇒ ≤ ≥ ≠ ≈ ⁄ ∕ ∗ ∙ ‧ ‣ № μ` | `-> <- <-> => <= >= != ~ / / * · · • No µ` |
| formas de largura total U+FF01–U+FF5E | o caractere ASCII |
| espaço de largura zero, joiners, word joiner, BOM, seletores de variação | descartados |
| todo o resto: emoji, CJK, outras escritas, controles C1, surrogates soltos | `?` |

U+00A0 (espaço não separável) e U+00AD (hífen suave) existem no WinAnsi e são
mantidos. Os controles C1 U+0080–U+009F **não** passam direto: no 1252 esses
bytes são outros caracteres. Os escapes de string do PDF para `(`, `)`, `\`, CR
e LF continuam iguais; todo byte fora de 0x20–0x7E sai como escape octal, e o
content stream continua ASCII.

### Larguras

`TinePDF.measureText` usava a tabela da Helvetica só em 0x20–0x7E e contava 556
para o resto. Agora mede os bytes já codificados, com as larguras do AFM da
Helvetica para toda a faixa 0x80–0xFF: `—` e `…` valem 1000, `í` vale 278, `“`
vale 333. Caractere substituído mede como a substituição (`→` como `->`), e o
descartado não ocupa nada. As larguras de coluna e a quebra de linha do
datatable usam esses números, e a quebra não separa mais um par de surrogates
em duas linhas.

### Links

Ações de URI no PDF precisam ser ASCII de 7 bits. `PageContext.link` agora
aplica percent-encoding UTF-8 a caracteres não ASCII e a espaços, preservando
escapes `%XX` existentes, e a URI é sempre gravada como string do PDF — uma URL
relativa começando com `/` saía como nome do PDF.

### HTML nas células exportadas

Para tirar o texto de uma célula cujo valor contém HTML, o exportador fazia
`setInnerHtml(raw, treeSanitizer: NodeTreeSanitizer.trusted)` num
`DivElement`. Mesmo solto, esse elemento pertence ao documento vivo: um
`<img src=x onerror=...>` vindo do dado era baixado e o handler executava quando
o usuário clicava em "exportar". Agora o valor é lido com
`DomParser().parseFromString(raw, 'text/html')`, um documento sem contexto de
navegação — nenhum script roda, nenhum handler dispara, nenhum recurso é
pedido — e o texto sai do `<body>` dele.

### Testes

- `test/tine_pdf_test.dart` (VM): cada byte do 1252 em 0x80–0x9F, Latin-1 e
  acentos do português, composição NFD, redução à letra base, substituições
  tipográficas, `?` para emoji/CJK/C1/surrogate solto, PDF com `“ — … €`
  contendo os escapes octais esperados, URIs de link e larguras.
- `test/datatable/datatable_exporter_test.dart` (Chrome): valor com HTML vira
  texto sem rodar `onerror`/`onload`/`<script>` e sem pedir a imagem;
  `exportPdf` conclui com `“ — … € 😀 中文` nas linhas. Os dois testes falham
  contra a implementação anterior.

## A escala de empilhamento dos overlays em `1.0.0-dev.42`

Uma biblioteca de UI com dez tipos de overlay precisa de **uma** resposta para
"quem fica por cima". Até a `dev.41` a `limitless_ui` tinha várias, e elas não
concordavam entre si.

### O que havia

A escala vivia como número solto em cerca de quinze arquivos e três linguagens —
Dart, SCSS e um `style=` inline no template do notification toast. Ninguém
respondia "o que fica acima do quê" sem `grep`, e cada overlay novo era um
palpite. Dois palpites já haviam colidido:

| colisão | valor | quem ganhava |
|---|---|---|
| `li-toast-stack` × `LiSimpleDialogComponent` | 2000 | o nó que viesse depois no DOM |
| `li-notification-toast` × `SweetAlert` | 3000 | idem |

E os overlays ancorados rodavam em **dois regimes**. Sete deles — tooltip, os
três pickers, multi-select, tag filter e o menu de coluna do datatable — passavam
por `resolveModalAwarePortalOptions` e subiam acima de um modal aberto. Outros
sete — `li-dropdown-menu` (componente e diretiva), `li-select`, `li-typeahead`,
`li-treeview-select`, o popover do alerta e o `li-simple-popover` — fixavam
`hostZIndex: '10000'` e nunca subiam por ninguém, o que também os deixava
pairando sobre diálogos e alertas com os quais não tinham relação.

O `li-offcanvas` ficava em 1201: acima do primeiro modal (1200) e **abaixo** do
segundo (1210). Uma ordem que ninguém escolheu, que só aparecia quando alguém
abria um offcanvas de dentro do segundo modal empilhado.

### O que existe agora

Uma classe, `LiOverlayLayers`, com a escala inteira e o porquê de cada camada:

| camada | valor | por que ali |
|---|---|---|
| `anchored` | 1000 | preso a um campo: acima da página, abaixo do que bloqueia |
| `anchoredMenu` | 1056 | um acima do modal do tema, para um menu dentro de modal funcionar |
| `anchoredTooltip` | 1080 | o nível que o próprio tema usa |
| `anchoredPicker` | 1085 | acima do tooltip, porque picker recebe clique e tooltip não |
| `offcanvas` | 1150 | passa sobre a página, vai sob o modal |
| `modal` | 1200 | mais `modalStep` por modal empilhado |
| `fullscreenFallback` | 1900 | desde a `1.0.0-dev.48`: a tela cheia por CSS do `li-pdf-viewer`, acima de todo modal empilhado e abaixo dos diálogos |
| `dialog` | 2000 | é uma pergunta, então vem sobre qualquer modal |
| `toastStack` | 2100 | um aviso precisa ser legível sobre o diálogo a que ele se refere |
| `alert` | 3000 | interrompe tudo abaixo para ser respondido |
| `notificationToast` | 3100 | mesma razão do `toastStack`, um nível acima |
| `loadingTarget` | 50000 | cobre só o próprio contêiner |
| `loadingBody` | 500000 | cobre a página, acima de tudo, de propósito |

Todo campo é mutável, então uma aplicação com escala própria alinha a biblioteca
a partir do `main()` sem tocar em nenhum ponto de chamada:

```dart
void main() {
  LiOverlayLayers.modal = 3200;
  LiOverlayLayers.dialog = 3400;
  runApp(...);
}
```

### A regra única para overlay ancorado

`LiOverlayStack.resolve` responde "que z-index este overlay precisa": nunca
abaixo da base pedida, acima do contêiner bloqueante que contém a referência, ou
— quando a referência não está dentro de nenhum — acima do mais alto que
estiver no ar.

O que conta como bloqueante está em `LiOverlayStack.blockingSelectors`, e a
lista é mutável: uma aplicação que desenha a própria camada bloqueante faz os
overlays da biblioteca subirem por ela também.

```dart
LiOverlayStack.blockingSelectors.add('.minha-cortina-de-assinatura');
```

O `resolveModalAwarePortalOptions` continua existindo com a mesma assinatura e
passou a usar essa regra — o nome fala em "modal" por compatibilidade, mas agora
ele cumpre o que o nome sempre prometeu. Antes ele procurava
`.modal[data-status="open"]`, que **nunca** casava com o
`LiSimpleDialogComponent`: o diálogo carrega `.modal` na raiz, mas com
`data-open`, não `data-status`. Nem com o `SweetAlert`, nem com o offcanvas.

### A cortina de carregamento não entra na conta

`loadingBody` fica acima de tudo por decisão, e não por descuido: a cortina
existe para impedir que o operador navegue, clique de novo no botão que grava ou
abra outro modal enquanto a operação corre. Uma cortina que cedesse ao diálogo
deixaria exatamente esses cliques passarem.

O preço é real: um diálogo levantado com a cortina no ar nasce **por baixo**
dela, ilegível e sem receber clique — e com `await` isso vira tela morta, porque
o `finally` que fecharia a cortina só roda depois de o operador responder.

A biblioteca **não** resolve isso no lugar de quem chama. Componente que alcança
o estado de outro e o derruba produz efeito colateral que ninguém pediu, e
destravaria a página no meio da operação que a cortina protege. Fechar a cortina
onde a operação termina é decisão da aplicação; `LiSimpleLoading.hideAll()`
existe para quem quiser concentrar isso num lugar só.

### O único que fica acima da cortina: `LiTargetAlert`

Existe exatamente uma camada acima de `loadingBody`, e é a `targetAlert`
(500100). O `LiTargetAlert` é um painel de erro preso a um elemento, e ele é o
que **substitui** uma cortina que falhou — a carga terminou mal, e o painel diz
isso. Por baixo da cortina ele seria invisível, e o operador ficaria olhando um
spinner que não para nunca, que é justamente a falha que essa ordem existe para
evitar.

```dart
class MinhaTelaComponent implements OnDestroy {
  // Uma instância por TELA — `show` esconde o painel anterior antes, então a
  // mesma instância atende todas as tentativas que falharem aqui. É o oposto
  // do LiSimpleLoading, que é criado por operação.
  final LiTargetAlert _erroDaLista = LiTargetAlert();

  @ViewChild('areaDaLista')
  html.Element? areaDaLista;

  Future<void> carregar() async {
    final loading = LiSimpleLoading()..showOnBody();
    try {
      _erroDaLista.hide();
      itens = await servico.listar();
    } catch (e) {
      loading.hide();            // sai a cortina, entra o painel
      _erroDaLista.show(
        target: areaDaLista,
        title: 'Não foi possível carregar a lista',
        message: 'Verifique a conexão e tente de novo.',
        detail: e.toString(),    // recolhido: é o que se cola no chamado
        onRetry: carregar,
      );
    } finally {
      loading.hide();
    }
  }

  @override
  void ngOnDestroy() => _erroDaLista.hide();
}
```

`onAction` acrescenta um segundo botão para quando o erro tem uma saída conhecida
que mora em outro lugar — "Abrir Mapeamentos", "Ir para o passo 4" —, para o
operador não ficar lendo o que fazer e tendo de achar sozinho onde fazer. Os dois
botões escondem o painel antes de rodar o callback, porque o callback costuma
iniciar uma nova carga, e a cortina dela nasceria por baixo do painel. Sem
`target`, o painel cobre a página (`position: fixed`); com ele, é anexado dentro
do alvo e o acompanha em scroll e resize — por isso o `hide()` pertence ao
`ngOnDestroy`: é ele que cancela essas assinaturas e o `ResizeObserver`.

### O defeito que a medição revelou

`resolveModalAwarePortalOptions` descartava um `baseFloatingZIndex` **menor** que
o `baseHostZIndex`: só o delta positivo sobrevivia. O menu de coluna do datatable
pedia host 10000 e painel 1080 e recebia 10000 nos dois — aquele segundo
argumento não fazia nada naquele ponto de chamada. A distância entre host e
painel passou a ser preservada nos dois sentidos.

### O que um consumidor pode notar

- o `li-toast-stack` e o `li-notification-toast` agora ficam **acima** do
  diálogo e do alerta, em vez de empatar com eles;
- o `li-offcanvas` passou a ficar **sob** o modal — mas segue a mesma regra
  dos ancorados: aberto com um modal, diálogo ou alerta já no ar, resolve o
  z-index na hora e sobe por ele (veja abaixo);
- `liDropdown` com `container="body"` e `li-popover` entraram na escala: o
  primeiro fixava o wrapper em 1055, abaixo de qualquer modal, então um menu
  aberto dentro de modal não aparecia; o segundo fazia uma varredura própria
  que só conhecia `li-modal`;
- o grupo que ficava em 10000 resolve o z-index na hora de abrir, então sobe
  pelo modal, diálogo ou alerta que o contém e deixa de pairar sobre os que não
  têm relação com ele.

Quem já fixava o próprio valor pelos parâmetros que esses componentes aceitam não
é afetado.

### O offcanvas aberto de dentro de um modal

Na escala o offcanvas (1150) fica sob o modal (1200): um offcanvas é navegação,
um modal é uma tarefa. É o que o Bootstrap 5 faz — `.offcanvas` em 1045,
`.modal` em 1055 — e um offcanvas aberto com um modal no ar nasce atrás dele. O
PrimeNG e o CDK do Angular fazem o contrário: a ordem de abertura manda, e quem
abre por último fica por cima.

A `limitless_ui` ficou com a segunda regra, e o motivo é prático: a única forma
de abrir um offcanvas com um modal no ar é a partir de dentro do modal, e aí
ninguém quer vê-lo nascer atrás — o backdrop do modal nem deixaria fechá-lo. O
offcanvas nasce em 1150, mas, se houver um bloqueante no ar na hora de abrir,
resolve o z-index por `LiOverlayStack.resolve` como qualquer overlay ancorado e
sobe por ele. Um modal aberto depois, de dentro do offcanvas, continua vindo por
cima, porque a pilha de modais começa mais alto.

O elemento que leva o z-index é a casca, `.li-offcanvas-shell`, que ganhou
`data-status` para entrar em `LiOverlayStack.blockingSelectors`. O seletor
escrito primeiro para essa lista, `.li-offcanvas[data-status="open"]`, nomeava
uma classe que o componente nunca teve — o laboratório da página **Overlay
layers** mostrou um `li-select` aberto dentro do offcanvas em 1056, embaixo
dele.

### O laboratório de combinações

A página **Overlay layers** do app de exemplo monta o mesmo kit — todos os
overlays ancorados da biblioteca mais os bloqueantes que se disparam de dentro
de um contêiner — na página, num modal, num segundo modal empilhado, num
offcanvas e num modal aberto sobre um offcanvas. Cada instância mede o que
`LiOverlayStack.resolve` devolve dali e mostra o contêiner bloqueante que a
envolve. O E2E `ui_test/e2e/overlay_layers_test.dart` faz a matriz inteira no
Chrome: abre cada overlay em cada contêiner e confere com `elementFromPoint`
que o painel é o que está por cima. A versão de unidade, com `ngtest`, é
`test/core/overlay_stacking_in_containers_test.dart`: monta os componentes de
verdade e lê o z-index que cada um escreve — cada caso ali foi um defeito visto
no laboratório primeiro.

Foi ele que revelou o resto do que entrou nesta versão: o `li-typeahead` abrindo
o popup no `ngOnInit` (com `openOnFocus`, um termo vazio já é busca), o
`li-dropdown-menu` derrubando a aba quando `options` vinha de um getter (lista
nova a cada change detection, `ngFor` recriando os itens, o observer do popper
respondendo a cada recriação com relayout) e o `li-date-range-picker` saindo da
tela dentro de um offcanvas à direita, porque o popper 1.3.0 recortava o painel
também pelos ancestrais com overflow da referência.

### O narrated loading sem cartão

`LiNarratedFullScreenLoading` ganhou `presentation`. O padrão, `card`, é o
que já existia: spinner, título, mensagem e barra num cartão com sombra. O
`plain` desenha só título, mensagem e barra direto sobre o backdrop com blur —
o visual que o SALI tinha antes de migrar para a biblioteca, em que o overlay
lê como um véu sobre a página e não como um diálogo na frente dela.

```dart
// Num ponto de chamada:
LiNarratedFullScreenLoading(
  title: 'Carregando anexo',
  messages: const ['Lendo arquivo selecionado...'],
  presentation: LiNarratedLoadingPresentation.plain,
).showOnBody();

// Ou para a aplicação inteira, do main():
LiNarratedFullScreenLoading.defaultPresentation =
    LiNarratedLoadingPresentation.plain;
```

### Rodando o E2E sobre o build release

O `webdev serve` compila com DDC e serve centenas de módulos; cada carga de
página leva segundos, e o Puppeteer abre um navegador novo por teste. O
`tool/serve_example.dart` serve o build release (`build_runner build --release`) da memória, já
comprimido:

```bash
cd example && dart run build_runner build --release --output web:build --delete-conflicting-outputs && cd ..
dart run tool/serve_example.dart --dir example/build --port 8081
RUN_EXAMPLE_E2E=true UI_EXAMPLE_BASE_URL=http://127.0.0.1:8081 dart test ui_test/e2e/ -j 1
```

## O loop de layout do datatable em `1.0.0-dev.41`

A tela **Protocolo > Acompanhamento Especial** do SALI travava com zoom em 110%: a tabela piscava sem parar, cerca de 30 redesenhos por segundo, e a página ficava inutilizável. Em 100% e em 125% não acontecia nada.

### O ciclo

O `li-datatable` com `[responsiveAutoHideColumns]="true"` mede o espaço disponível a cada desenho e esconde a coluna de menor prioridade quando as colunas não cabem. O desenho seguinte mede de novo, e é aí que o ciclo se fecha:

1. As colunas passam do espaço disponível por poucos pixels. O auto-hide esconde uma.
2. Sem essa coluna a tabela encurta. A página encurta junto e a **barra de rolagem vertical some**.
3. Sem a barra, o container ganha os ~16px que ela ocupava. Agora todas as colunas cabem.
4. O auto-hide devolve a coluna escondida. A tabela cresce, a barra volta, e o passo 1 recomeça.

Não é preciso evento nenhum para manter isso vivo: cada desenho do datatable agenda duas passagens de medição (`postRenderSync` e `responsiveAutoHideSync`), e cada medição diferente da anterior agenda outro desenho. A corrente se alimenta sozinha, frame a frame.

O ciclo só existe numa faixa estreita — quando a sobra das colunas é **menor que a largura da barra de rolagem**. Com muita sobra as colunas ficam escondidas nos dois estados; com folga, cabem nos dois. Foi por isso que só o zoom de 110% mostrou o problema: ele colocou a tela exatamente nessa faixa. Na página de exemplo, a faixa vai de 632px a 640px de container; fora dela o layout converge sozinho.

### A correção

Três camadas, da causa para a rede de segurança.

**1. Histerese no auto-hide.** O limiar deixou de ser simétrico: a coluna some assim que estoura o espaço, mas só volta quando sobram `DatatableResponsiveController.autoHideRestoreMargin` (24px). Como a barra de rolagem devolve ~16px, esse ganho sozinho não desfaz mais a decisão — e o ciclo não fecha.

```dart
// datatable_responsive_controller.dart
final fitWidth = _autoHiddenColumnKeys.isEmpty
    ? availableWidth
    : _restoreThreshold(availableWidth); // availableWidth - 24
```

A margem nunca passa de metade do container, senão num container muito estreito ela comeria o orçamento inteiro e esconderia tudo.

**2. Largura medida estável.** `getBoundingClientRect().width` oscila nas últimas casas decimais com zoom fracionário (110%, 125%), e a comparação era `!=` entre doubles — cada frame parecia um layout novo e forçava um redesenho. A largura passou a ser arredondada, e diferenças abaixo de meio pixel devolvem o valor anterior em vez de um novo, para a referência não escorregar meio pixel por frame até cruzar o limiar.

**3. Guarda de reflow.** Depois de 8 redesenhos responsivos seguidos — contados dentro de uma janela de 1s, porque um frame parado no meio de um loop não é convergência — o datatable para de medir e mantém o último layout. Só um evento de verdade religa: `resize` da janela, `data` ou `settings` novos, troca de modo grid, uma coluna ligada/desligada à mão, ou o próprio container mudando de largura. É a rede de segurança: nenhum arranjo de CSS trava mais a tela, mesmo que apareça um ciclo que a histerese não cubra.

O guarda emite `responsiveReflow.suspended`, `responsiveReflow.containerChanged` e `responsiveReflow.resumed` no stream de instrumentação (`[debugInstrumentation]="true"`), então dá para ver quando ele age.

### O container passou a ser observado

O `resize` da janela não cobre um container que muda de tamanho sozinho — uma sidebar recolhendo, um card mudando, a barra de rolagem da página aparecendo. Antes o datatable só remedia depois de um desenho, então um container que encolheu ficava com as colunas erradas até algo mais provocar um redesenho. E enquanto o guarda segurava a corrente nada era desenhado, logo nada era medido: a tabela podia ficar parada no layout errado.

Agora um `ResizeObserver` acompanha o container. Duas armadilhas apareceram no caminho, e as duas estão cobertas por teste:

**O alvo não pode ser o host.** `li-datatable` é um custom element sem `display` próprio — nem o SCSS do componente nem o `all.css` do tema declaram um —, então ele computa `inline`, e um `ResizeObserver` não reporta nada para uma caixa inline não substituída. Ele ficaria mudo. Quem é observado é o container de rolagem, que é bloco e é exatamente o elemento que a medição lê. Como o `*ngIf` troca os viewports de tabela e grid, o alvo é reconferido depois de cada desenho.

**A zona.** O `dart:html` monta o `ResizeObserver` com `convertDartClosureToJS` e **sem** `_wrapZone`, ao contrário de todos os streams de evento que ele expõe. O callback chega na zona raiz, fora do Angular, onde `markForCheck` não marca nada. Pior: `requestAnimationFrame` captura a `Zone.current` no momento em que é chamado, então um frame agendado de dentro do callback herdaria a zona errada também. A zona é capturada na criação do observer, onde ainda é a do Angular, e o trabalho é devolvido para dentro dela com `runGuarded`.

```dart
final angularZone = Zone.current;
_containerResizeObserver = ResizeObserver(
  (List<dynamic> entries, ResizeObserver observer) {
    angularZone.runGuarded(_scheduleContainerResizeSync);
  },
);
```

Mudanças só de altura são descartadas — linhas expandindo, conteúdo chegando, nada disso muda quais colunas cabem — e as entregas do observer são juntadas em uma medição por frame.

### Como as colunas passaram a ser medidas

Duas descobertas de campo mudaram a medição de largura do auto-hide.

**Medir a tabela renderizada não funciona.** Uma coluna escondida não está no layout — medi-la ali dá zero, e zero entra no cálculo como "não ocupa espaço", devolvendo a coluna cedo demais e trazendo rolagem horizontal. Já uma coluna visível, com vizinhas escondidas, estica para preencher o vão — medi-la ali infla o total, e o auto-hide passa a esconder colunas que cabiam (era o que comia uma coluna a cada troca de aba). Não existe momento em que a tabela renderizada mostre todas as colunas no tamanho mínimo delas.

A solução é a mesma do DataTables Responsive (`_resizeAuto`): clonar a tabela, devolver todas as colunas ao fluxo, e medir o clone dentro de um contêiner de 1×1px com `overflow: hidden` e `width: auto` — sem espaço para esticar, cada coluna encolhe até o mínimo que o conteúdo permite, e todas são lidas na mesma passada, no mesmo estado. Dois detalhes deram trabalho:

- Esconder uma coluna aplica **três** classes (`hide`, `datatable-mobile-hidden`, `dtr-hidden`). Remover só a primeira deixava as outras segurando o `display: none`, e a coluna media zero do mesmo jeito.
- O clone precisa perder as classes do modo colapsado (`collapsed`, `dtr-inline`): ele representa o estado com tudo visível, que por definição não é o colapsado — e mantê-las trazia junto o `nowrap` do tema, quase dobrando o total medido.

**O tema proíbe quebrar linha no celular.** O `all.css` traz, nos breakpoints dele (576/768/992px), `white-space: nowrap` para toda célula de `.datatable-scroll` — é o padrão Limitless de "no celular a tabela rola na horizontal". O modo responsivo faz o oposto: quebra, esconde por prioridade e nunca rola. Com o `nowrap` do tema valendo, cada coluna media o texto inteiro numa linha, o auto-hide concluía que quase nada cabia e desabava para uma ou duas colunas com espaço sobrando ao lado — 5 colunas em 810px viravam 2 em 710px, exatamente ao cruzar o breakpoint de 768.

Agora o container de rolagem carrega `datatable-scroll--responsive` sempre que auto-hide ou collapse estão ligados, e o stylesheet do componente restaura o `white-space: normal` ali. O `nowrap` por coluna (`DatatableCol.nowrap`) é estilo inline e não é afetado; o layout fixo com reticências continua valendo; e quem usa o datatable no padrão do tema, com rolagem horizontal, não muda nada. Medido na página de exemplo, o salto 5→2 virou 5→4→3, sem barra de rolagem horizontal em nenhuma das doze larguras varridas.

Uma nota sobre um sintoma que **não** é bug: trocar de aba (ou de página) pode deslocar as colunas alguns pixels mesmo com o mesmo cabeçalho. É o `table-layout: auto` — a distribuição de largura depende do conteúdo de todas as linhas visíveis, e conjuntos de linhas diferentes assentam diferente. Medido na mesma aba, só trocando de página: `assunto` foi de 148.1px para 142.3px.

### Os dois mecanismos responsivos, e qual mede o quê

Vale saber que são dois, porque eles respondem a perguntas diferentes:

| | pergunta | mede |
|---|---|---|
| `responsiveAutoHideColumns` | "as colunas cabem?" | o container |
| `responsiveCollapse` | "estou no mobile?" | a janela (`window.innerWidth`) |

O auto-hide sempre mediu o container, e agora é avisado por `ResizeObserver`. O collapse — o modo que faz sumir as colunas marcadas com `hideOnMobile` — decide por `window.innerWidth` contra `responsiveCollapseMaxWidth`.

A diferença aparece quando o datatable tem menos espaço do que a janela sugere: dentro de um modal estreito, numa coluna de grid, ou com a sidebar da aplicação aberta. Numa tela de 1920px com o container em 1350px, o `innerWidth` continua 1920 e o collapse não ativa, mesmo com a tabela apertada. As colunas que o auto-hide esconde continuam virando detalhe da linha normalmente — nada de informação se perde —, mas o `hideOnMobile` não é honrado.

Quem decide é a aplicação, com `responsiveCollapseByContainer`:

```html
<li-datatable
    [responsiveCollapse]="true"
    [responsiveCollapseByContainer]="true"
    [responsiveCollapseContainerMaxWidth]="991"
    [responsiveAutoHideColumns]="true">
</li-datatable>
```

Com ele ligado, o collapse passa a olhar o mesmo espaço que o auto-hide olha. O flag é opt-in de propósito: as duas leituras são legítimas — uma tela que ocupa a página inteira quer mesmo o breakpoint da janela — e trocar o padrão mudaria o layout de quem já usa a biblioteca.

### Do lado da aplicação: `scrollbar-gutter`

Vale matar a causa na origem. `scrollbar-gutter: stable` no `html` reserva o espaço da barra de rolagem para sempre, então ela aparecer ou sumir deixa de mexer na largura de tudo que está na página:

```css
html {
    scrollbar-gutter: stable;
}
```

Isso não substitui a histerese — o container muda de tamanho por outros motivos, e a biblioteca não manda no CSS de quem a usa —, mas elimina o gatilho concreto que travou a tela do SALI. É uma linha, e hoje tem suporte amplo.

### Onde ver funcionando

A página **Loop de layout** do app de exemplo (`example/lib/src/pages/datatable_layout_loop/`) replica a tela do SALI — abas, card, paginação, os mesmos inputs de responsividade — e fecha o mesmo ciclo com um controle de largura e um interruptor que simula a barra de rolagem. Os contadores mostram redesenhos por segundo, mudanças de auto-hide e quais colunas estão escondidas.

Medido nela, com o navegador em `deviceScaleFactor` 1.1 e o container em 636px: **90 redesenhos em 3s antes da correção, 0 depois**. `ui_test/e2e/datatable_layout_loop_test.dart` verifica isso no navegador de verdade.

## Datatable responsivo, colunas fixadas e menus em `1.0.0-dev.40`

O `li-datatable` já recolhia colunas em telas estreitas, mas três detalhes do modo responsivo só apareciam no uso real em celular — e um deles vinha do jeito como o tema Limitless declara suas variáveis.

### Onde fica o controle de expandir

Quando colunas são recolhidas, o datatable precisa colocar o controle de expandir (o triângulo) em alguma célula visível da linha. A regra antiga preferia a primeira coluna marcada com `responsiveAutoHideRequired` — e o `DatatableActionColumn` marca isso como `true` por padrão, justamente para que as ações nunca sumam no auto-hide.

O efeito colateral era ruim: em toda tabela montada com a coluna de ações declarativa, o controle caía **na célula de ações**. Como cada botão de ação chama `stopPropagation()` no clique, a única parte da célula que ainda abria a linha era a tirinha de padding onde o triângulo é desenhado — poucos pixels, encostados nos botões. No celular era quase impossível acertar sem disparar uma ação por engano.

A regra agora é a mesma do `inline` do DataTables: **primeira coluna visível**, pulando as que se declaram inelegíveis pelo novo `DatatableCol.responsiveControlEligible`:

```dart
/// Se a coluna pode hospedar o controle de expandir.
///
/// Colunas cheias de conteúdo interativo — a de ações acima de tudo — saem
/// dessa disputa para o controle nunca dividir área de toque com um botão.
bool responsiveControlEligible = true;
```

O `DatatableActionColumn` passa `false`. Com isso o controle cai numa célula de dados (tipicamente o número do processo), e a largura inteira dela vira área de toque. Quem quiser escolher a dedo continua com o `DatatableSettings.responsiveControlColumnKey`, que tem prioridade sobre tudo.

### `responsiveControlMode`: uma coluna só para o controle

Dividir a célula com o conteúdo resolve o caso comum, mas não todos: se a primeira coluna também tiver um link ou um badge clicável, a disputa volta. Para isso existe o `DatatableResponsiveControlMode.column`, equivalente ao `responsive.details.type: 'column'` do DataTables:

```dart
DatatableSettings(
  colsDefinitions: colunas,
  responsiveControlMode: DatatableResponsiveControlMode.column,
);
```

O datatable passa a renderizar uma coluna dedicada, **antes do checkbox de seleção**, com uma área de toque de 2.75rem (3rem no mobile) centrada na célula. A coluna só existe enquanto há algo recolhido, então no desktop a tabela mantém a largura inteira; o `colspan` da linha de detalhes e os espaçadores do virtual scroll já contam com ela.

A célula mantém o `role` nativo de `cell` — como o DataTables faz — e é alcançável por teclado (`tabindex="0"`, Enter/Espaço), com `aria-expanded` e um nome acessível vindo de dois inputs novos:

```html
<li-datatable
  [settings]="settings"
  [data]="dados"
  expandRowDetailsLabel="Mostrar os demais dados da linha"
  collapseRowDetailsLabel="Ocultar os demais dados da linha">
</li-datatable>
```

### `responsiveDetailsTrigger`: quem abre o detalhe

Por padrão só o controle abre a linha de detalhes, o que deixa o clique no resto da linha livre para o `onRowClick` da tela — abrir o registro, por exemplo. Quando a tela não usa o clique na linha para nada, dá para transformar a linha inteira em área de toque:

```dart
DatatableSettings(
  colsDefinitions: colunas,
  responsiveDetailsTrigger: DatatableResponsiveDetailsTrigger.row,
);
```

Os dois modos convivem com o `onRowClick`: em `row`, uma linha **sem** colunas recolhidas continua emitindo `onRowClick` normalmente, então o comportamento no desktop não muda — só a linha recolhida troca o clique pela expansão. O cursor de ponteiro aparece mesmo com `disableRowClick` ligado, porque expandir continua disponível.

Os dois modos são independentes: dá para usar a coluna dedicada com `control` (o controle é o único jeito de abrir, e o clique na linha fica para a tela) ou com `row` (a coluna dedicada é só um alvo mais visível, e a linha toda também abre).

### O fundo cinza atrás da coluna fixada

Uma célula fixada (`fixedPosition`) precisa de fundo opaco para tapar as colunas que passam por baixo dela na rolagem horizontal. Esse fundo era chutado assim:

```css
background-color: var(--card-bg, var(--body-bg, #fff));
```

O chute funciona dentro de um card e falha em todo o resto. O tema Limitless declara `--card-bg` **dentro da própria regra `.card`**, não no `:root`:

```css
.card {
    --card-bg: var(--white);
    /* ... */
}
```

Ou seja: a variável só existe no escopo de um `.card`. Uma tabela dentro de um `li-modal` não tem `.card` como ancestral, a cadeia cai no `--body-bg` — que é `#f1f4f9` no tema claro — e a coluna fixada pinta o cinza da página por cima do branco do modal. O mesmo vale para o `--modal-bg`, que é escopado em `.modal`, e para qualquer outra superfície que o tema resolva por variável escopada.

Por isso a correção não troca uma variável por outra: o datatable sobe do container de rolagem até o primeiro ancestral que **realmente pinta** um fundo e publica a cor em `--li-datatable-sticky-bg`, usada pelas colunas fixadas e pelo header sticky. Ler a cor pintada é o que faz isso seguir o tema em vez de adivinhar: dá `--card-bg` dentro de um card, `--modal-bg` dentro de um modal, a cor de um `.bg-light` onde ele for usado, e os valores de modo escuro de todos eles — sem o datatable precisar saber em que superfície foi solto.

> Substituído na `1.0.0-dev.54`: a cor literal que esse script gravava não acompanhava a troca de tema. A superfície agora é declarada no CSS e a cor continua uma referência ao tema; veja "Fundo das colunas fixadas do datatable na `1.0.0-dev.54`".

Para forçar uma cor específica, basta definir a variável:

```css
.minha-tela li-datatable {
    --li-datatable-sticky-bg: var(--card-bg);
}
```

### Menus que não cabem na tela

O menu de visibilidade de colunas, o de exportação e o de ações da linha são portados para o `body` quando abrem, e nada limitava a altura deles: numa tela baixa o menu passava da borda e as entradas de fora ficavam inalcançáveis — o caso relatado foi o botão "Exibir tudo" da lista de colunas parando acima do topo da janela.

Os três agora são ajustados ao espaço disponível ao lado do gatilho e rolam por dentro. O menu de ações da linha também ganhou fallback de posicionamento (estava preso em `bottom-end`, sem virar para cima) e empilhamento ciente de modal, então não abre mais atrás do modal que contém a tabela.

### Abrir um overlay agora fecha os outros

O caso relatado foi a lista de colunas e o menu de ações de uma linha ficando na tela ao mesmo tempo, mas o problema valia para **todos** os overlays da lib.

Todos detectavam clique-fora na fase de *bubble*. Um gatilho que chama `stopPropagation()` no próprio clique fica, portanto, invisível para qualquer overlay já aberto — e os dois menus do datatable fazem isso, o de ações porque o clique não pode virar clique de linha. Resultado: nada fechava nada.

A detecção passou a ser feita por um helper único, `listenOutsideClick`, que assina na fase de **captura**. A captura percorre documento → alvo antes do bubble, então o clique é visto independentemente do que o alvo faça com a propagação depois:

```dart
StreamSubscription<html.MouseEvent> listenOutsideClick(
  void Function(html.MouseEvent event) onClick,
) {
  return const html.EventStreamProvider<html.MouseEvent>('click')
      .forTarget(html.document, useCapture: true)
      .listen(onClick);
}
```

Alcança `li-select`, `li-multi-select` (pelo `liClickOutside`), `li-treeview-select`, `li-tag-filter`, `li-typeahead`, `li-dropdown-menu`, `liDropdown` e seus submenus, `li-date-picker`, `li-date-range-picker`, `li-time-picker`, `li-color-picker`, `li-popover`, `li-tooltip`, `li-simple-popover`, o popover do sweet alert e os menus do próprio datatable.

Clicar no próprio gatilho ou painel continua igual: todo handler já começava perguntando "o clique foi dentro de mim?", então rodar antes do alvo não muda o resultado — alternar pelo gatilho continua alternando, em vez de fechar e reabrir.

O ajuste de altura vale para todos os overlays da lib:

O ajuste de altura vale para todos os overlays da lib: o `constrainOverlayHeightToViewport` se auto-cancelava uma passada de layout depois de aplicar — media a altura **já limitada**, concluía que o painel cabia e removia o limite, deixando-o transbordar de novo. Isso afetava `li-color-picker`, `li-date-picker`, `li-date-range-picker` e `li-time-picker` sempre que o painel não tinha altura fixa em CSS. A altura natural agora vem do `scrollHeight` do elemento quando ele é maior, então a decisão é estável entre passadas.

### Onde ver funcionando

Na página `Dados > Datatable` do app de exemplo, no acordeão "Ações via DatatableActionColumn (Dart)", há um switch para o `responsiveControlMode` e outro para o `responsiveDetailsTrigger` — dá para estreitar a janela e alternar os dois ao vivo. O acordeão "Colunas fixadas dentro de um modal" mostra a coluna fixada sobre o fundo do modal.

## 1. O que você está construindo

O sistema alvo tem três pacotes:

```text
my_app/
  backend/
  frontend/
  core/
```

Cada pacote tem um propósito claro:

- `core`: contratos compartilhados, DTOs, helpers de serialização, filtros genéricos, objetos de resposta tabular, exceções compartilhadas e modelos reutilizáveis de baixo nível.
- `frontend`: aplicação web AngularDart usando `limitless_ui` e `essential_core`.
- `backend`: API REST com `shelf`, registro de rotas, middleware, acesso a banco, autenticação e bootstrap para produção.

Essa separação resolve um problema comum em projetos full stack: frontend e backend se desalinharem quando contratos de request e response são duplicados manualmente. Com um `core` compartilhado, os mesmos tipos podem ser reutilizados nas duas camadas.

## 2. Por que esse stack é forte

Esse stack é uma boa escolha quando você quer:

- uma única linguagem no sistema inteiro;
- contratos de request e response fortemente tipados;
- separação limpa entre transporte, lógica de domínio e persistência;
- um frontend baseado em componentes com widgets reais de negócio;
- um backend explícito e fácil de depurar, sem esconder demais o comportamento atrás de magia de framework.

O que cada peça entrega:

- `ngdart`: arquitetura de componentes no estilo Angular para Dart no navegador.
- `ngforms`: formulários e value accessors no AngularDart.
- `ngrouter`: definições de rota, navegação e guards.
- `limitless_ui`: UI reutilizável de aplicação como datatables, selects, typeahead, modais, tabs, toasts, wizards, paginação e mais.
- `essential_core`: modelos genéricos reutilizáveis como `Filters`, `DataFrame<T>` e contratos compartilhados de baixo nível.
- `shelf`: uma camada HTTP pequena e explícita.
- `shelf_router`: mapeamento organizado de rotas.
- `eloquent`: camada de queries SQL quando você quer um query builder ao estilo Laravel em Dart.
- `get_it`: injeção de dependência pragmática e registro de serviços.

O resultado é um stack que continua compreensível mesmo quando a aplicação cresce.

## 3. Estrutura de monorepo recomendada

Comece com este layout:

```text
my_app/
  backend/
    bin/
    lib/
    test/
    pubspec.yaml
  frontend/
    web/
    lib/
    test/
    build.yaml
    dart_test.yaml
    pubspec.yaml
  core/
    lib/
    test/
    pubspec.yaml
```

À medida que a aplicação crescer, evolua para:

```text
my_app/
  backend/
    bin/server.dart
    lib/src/
      shared/
        app_config.dart
        bootstrap.dart
        routes.dart
        middleware/
        di/
        extensions/
      modules/
        projects/
          projects_routes.dart
          controllers/
          repositories/
          services/
        users/
          users_routes.dart
          controllers/
          repositories/
          services/
    test/
  frontend/
    web/
      main.dart
      index.html
      style.scss
    lib/src/
      app/
      routes/
      shared/
        di/
        services/
        guards/
        components/
        pipes/
        directives/
      modules/
        dashboard/
        projects/
        users/
    test/
  core/
    lib/
      src/
        dto/
        models/
        filters/
        exceptions/
        utils/
      core.dart
    test/
```

Esse layout mapeia bem fronteiras de responsabilidade e escala com pouca fricção.

## 4. Setup dos pacotes passo a passo

Crie os três pacotes e conecte-os corretamente.

Ordem recomendada:

1. Crie primeiro `core`.
2. Adicione DTOs e filtros compartilhados.
3. Crie `backend` e faça-o depender de `core`.
4. Crie `frontend` e faça-o depender de `core`, `limitless_ui` e `essential_core`.
5. Implemente um slice vertical completo antes de expandir para mais módulos.

O primeiro slice vertical vale mais do que scaffoldar dez módulos vazios. Um slice como `projects` ou `users` força você a validar o formato dos DTOs compartilhados, o design das rotas do backend, a API do repositório, o design dos services do frontend, a integração do roteamento AngularDart, a composição de página com `limitless_ui` e a estratégia de testes.

## 5. Desenhando o pacote compartilhado `core`

O pacote `core` compartilhado é uma das decisões estruturais mais importantes dessa arquitetura.

Ele deve conter:

- DTOs que trafegam por HTTP;
- modelos de domínio leves e seguros para frontend e backend;
- contratos de serialização;
- erros tipados de API;
- filtros reutilizáveis;
- wrappers de resposta paginada ou tabular;
- utilitários que não dependam exclusivamente de navegador ou servidor.

Ele não deve conter:

- `dart:html`;
- `dart:io`;
- código direto de banco de dados;
- componentes AngularDart;
- objetos `Request` ou `Response` do `shelf`;
- configuração exclusiva do backend ou helpers exclusivos do browser.

Exemplo de `core/pubspec.yaml`:

```yaml
name: my_app_core
description: Contratos compartilhados entre frontend e backend.
version: 1.0.0

environment:
  sdk: ^3.6.0

dependencies:
  essential_core: ^1.2.0

dev_dependencies:
  test: ^1.25.9
```

Exemplo de DTO:

```dart
class ProjectDto {
  final int? id;
  final String name;
  final String status;
  final DateTime? createdAt;

  ProjectDto({
    this.id,
    required this.name,
    required this.status,
    this.createdAt,
  });

  factory ProjectDto.fromMap(Map<String, dynamic> map) {
    return ProjectDto(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      status: map['status'] as String? ?? '',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'status': status,
        'createdAt': createdAt?.toIso8601String(),
      };
}
```

Exemplo de erro tipado:

```dart
class ApiProblem {
  final int status;
  final String title;
  final String detail;

  ApiProblem({
    required this.status,
    required this.title,
    required this.detail,
  });

  factory ApiProblem.fromMap(Map<String, dynamic> map) {
    return ApiProblem(
      status: map['status'] as int? ?? 500,
      title: map['title'] as String? ?? 'Erro inesperado',
      detail: map['detail'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'status': status,
        'title': title,
        'detail': detail,
      };
}
```

Exemplo de barrel export:

```dart
library my_app_core;

export 'src/dto/project_dto.dart';
export 'src/exceptions/api_problem.dart';
```

## 6. Setup do pacote frontend

Exemplo de `frontend/pubspec.yaml`:

```yaml
name: my_app_frontend
publish_to: none

environment:
  sdk: ^3.6.0

dependencies:
  ngdart: 8.0.0-dev.4
  ngforms: 5.0.0-dev.3
  ngrouter: 4.0.0-dev.3
  limitless_ui: ^1.0.0-dev.10
  essential_core: ^1.2.0
  my_app_core:
    path: ../core

dev_dependencies:
  build_runner: ^2.4.12
  build_test: ^2.2.2
  build_web_compilers: ^4.0.11
  ngtest: ^5.0.0-dev.3
  test: ^1.25.9
  sass_builder: ^2.2.1
```

Se você estiver desenvolvendo com um checkout local do `limitless_ui`:

```yaml
dependencies:
  limitless_ui:
    path: ../limitless_ui
```

Por que essas dependências ficam assim:

- pacotes de runtime AngularDart ficam em `dependencies`;
- ferramentas de build e teste do browser ficam em `dev_dependencies`;
- `sass_builder` permanece como dependência de desenvolvimento da aplicação raiz porque o app compila o próprio Sass.

## 7. Entry point do frontend e app raiz

Entry point mínimo:

```dart
import 'package:ngdart/angular.dart';
import 'package:my_app_frontend/src/app/app_component.template.dart' as ng;

void main() {
  runApp(ng.AppComponentNgFactory);
}
```

Se você precisar de locale global, DI ou configuração de app, faça isso aqui antes do `runApp`.

Exemplo com inicialização de locale:

```dart
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:ngdart/angular.dart';
import 'package:my_app_frontend/src/app/app_component.template.dart' as ng;
import 'package:my_app_frontend/src/shared/di/di.dart';

Future<void> main() async {
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';
  runApp(ng.AppComponentNgFactory, createInjector: injector);
}
```

Componente raiz:

```dart
import 'package:ngdart/angular.dart';
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/routes/app_routes.dart';

@Component(
  selector: 'my-app',
  templateUrl: 'app_component.html',
  styleUrls: ['app_component.css'],
  directives: [coreDirectives, RouterOutlet],
  exports: [AppRoutes],
)
class AppComponent {}
```

Template:

```html
<router-outlet [routes]="AppRoutes.all"></router-outlet>
```

Isso é propositalmente pequeno. Mantenha o componente raiz fino e mova a UI real para páginas de rota ou componentes de shell.

## 8. Roteamento AngularDart para aplicações reais

Para aplicações AngularDart não triviais, use objetos `RouteDefinition` explícitos e factories geradas.

Exemplo de registro de rotas:

```dart
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/pages/dashboard/dashboard_page.template.dart'
    as dashboard_template;
import 'package:my_app_frontend/src/pages/projects/projects_page.template.dart'
    as projects_template;
import 'package:my_app_frontend/src/pages/not_found/not_found_page.template.dart'
    as not_found_template;

class AppRoutes {
  static final dashboard = RouteDefinition(
    routePath: RoutePath(path: 'dashboard'),
    component: dashboard_template.DashboardPageNgFactory,
    useAsDefault: true,
  );

  static final projects = RouteDefinition(
    routePath: RoutePath(path: 'projects'),
    component: projects_template.ProjectsPageNgFactory,
  );

  static final notFound = RouteDefinition(
    routePath: RoutePath(path: 'not-found'),
    component: not_found_template.NotFoundPageNgFactory,
  );

  static final all = <RouteDefinition>[
    dashboard,
    projects,
    notFound,
    RouteDefinition.redirect(path: '.+', redirectTo: 'not-found'),
  ];
}
```

Por que esse padrão é melhor:

- a responsabilidade das rotas fica explícita;
- factories geradas em build permanecem visíveis e depuráveis;
- aplicações grandes conseguem segmentar mapas de rota por módulo;
- o padrão funciona bem com guards e shells de rota aninhados.

## 9. Injeção de dependência no frontend

À medida que a aplicação cresce, não instancie services manualmente dentro dos componentes. Use DI do AngularDart ou um injector de aplicação.

Responsabilidades típicas da DI no frontend:

- cliente da API;
- service de autenticação;
- services por feature;
- route hooks;
- config de aplicação.

Exemplo de injector:

```dart
import 'package:ngdart/angular.dart';
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/shared/guards/auth_guard.dart';
import 'package:my_app_frontend/src/shared/services/api_client.dart';
import 'package:my_app_frontend/src/modules/projects/services/project_service.dart';

@GenerateInjector([
  ClassProvider(ApiClient),
  ClassProvider(ProjectService),
  ClassProvider(RouterHook, useClass: AuthGuard),
])
final InjectorFactory injector = self.injector$Injector;
```

## 10. Estilização e Sass no AngularDart

Componentes AngularDart devem apontar para arquivos `.css` gerados em `styleUrls`, mesmo quando a fonte real é `.scss`.

Exemplo:

```dart
@Component(
  selector: 'projects-page',
  templateUrl: 'projects_page.html',
  styleUrls: ['projects_page.css'],
)
class ProjectsPage {}
```

Arquivo real no disco:

```text
projects_page.scss
```

O AngularDart consome CSS em tempo de compilação do componente. `sass_builder` gera o CSS a partir do SCSS. Usar `.scss` diretamente em `styleUrls` é o padrão errado para esse toolchain.

Exemplo de `frontend/build.yaml`:

```yaml
targets:
  $default:
    builders:
      ngdart:
        generate_for:
          exclude:
            - "web/assets/**"
            - "web/scrollbar.css"
```

## 11. Construindo UI séria com `limitless_ui`

`limitless_ui` fica mais valioso quando você o trata como um toolkit de aplicação, e não como uma coleção solta de widgets.

Padrões comuns:

- `li-datatable` para páginas de listagem;
- `li-select`, `li-multi-select` e `li-typeahead` para formulários;
- `li-color-picker` para configurações de cor, branding e aparência;
- `li-modal` ou `li-offcanvas` para fluxos de edição;
- `li-toast` e `LiToastService` para feedback;
- `li-pagination` e `Filters` para dados paginados;
- `openChange`, `beforeOpen` e `requestDataOnOpen` para carregar listas de lookup só quando o campo é aberto, em vez de no `ngOnInit` da tela.

Ao documentar ou apresentar essa camada de UI, prefira o nome real do componente, `li-color-picker`. Ele pode ser inspirado por interações clássicas de color picker, mas a API pública e o comportamento pertencem ao `limitless_ui`.

Exemplo de componente de página:

```dart
import 'package:essential_core/essential_core.dart';
import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/modules/projects/services/project_service.dart';

@Component(
  selector: 'projects-page',
  templateUrl: 'projects_page.html',
  styleUrls: ['projects_page.css'],
  directives: [coreDirectives, LiDatatableComponent],
)
class ProjectsPage implements OnInit {
  final ProjectService _service;

  ProjectsPage(this._service);

  final Filters filters = Filters(limit: 10, offset: 0);

  late final DatatableSettings settings = DatatableSettings(
    colsDefinitions: <DatatableCol>[
      DatatableCol(key: 'name', title: 'Name', sortingBy: 'name', enableSorting: true),
      DatatableCol(key: 'status', title: 'Status', sortingBy: 'status', enableSorting: true),
    ],
  );

  DataFrame<ProjectDto> frame = DataFrame<ProjectDto>(
    data: const [],
    totalRecords: 0,
  );

  bool loading = false;
  String? errorMessage;

  @override
  Future<void> ngOnInit() async {
    await load();
  }

  Future<void> load() async {
    loading = true;
    errorMessage = null;
    try {
      frame = await _service.list(filters);
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      loading = false;
    }
  }
}
```

## 12. Design do cliente de API no frontend

Não deixe componentes chamarem `http.get` diretamente. Centralize as regras de transporte.

Seu cliente de API normalmente deve cuidar de:

- construção da URL base;
- headers de autenticação;
- decodificação de JSON;
- conversão de erros em tipos consistentes;
- requests multipart quando necessário.

Exemplo de cliente base:

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:my_app_core/my_app_core.dart';

class ApiClient {
  final String baseUrl;

  ApiClient(this.baseUrl);

  Uri uri(String path, {Map<String, dynamic>? queryParameters}) {
    return Uri.parse('$baseUrl$path').replace(
      queryParameters: queryParameters?.map(
        (k, v) => MapEntry(k, v?.toString()),
      ),
    );
  }

  Future<Map<String, String>> authHeaders() async {
    return {'Content-Type': 'application/json'};
  }

  Never _throwForError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        throw ApiProblem.fromMap(decoded);
      }
    } catch (_) {}

    throw ApiProblem(
      status: response.statusCode,
      title: 'Erro HTTP',
      detail: response.body,
    );
  }

  Future<dynamic> getJson(String path,
      {Map<String, dynamic>? queryParameters}) async {
    final response = await http.get(
      uri(path, queryParameters: queryParameters),
      headers: await authHeaders(),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    _throwForError(response);
  }
}
```

Service por feature:

```dart
import 'package:essential_core/essential_core.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/shared/services/api_client.dart';

class ProjectService {
  final ApiClient _api;

  ProjectService(this._api);

  Future<DataFrame<ProjectDto>> list(Filters filters) async {
    final json = await _api.getJson(
      '/api/projects',
      queryParameters: filters.getParams(),
    );
    return DataFrame<ProjectDto>.fromMapWithFactory(
      json,
      (map) => ProjectDto.fromMap(map),
    );
  }
}
```

## 13. Setup do pacote backend

Exemplo de `backend/pubspec.yaml`:

```yaml
name: my_app_backend
publish_to: none

environment:
  sdk: ^3.6.0

dependencies:
  shelf: ^1.4.1
  shelf_router: ^1.1.4
  shelf_cors_headers: ^0.1.5
  eloquent: ^3.4.3
  get_it: ^8.0.3
  essential_core: ^1.2.0
  my_app_core:
    path: ../core

dev_dependencies:
  test: ^1.25.9
```

`shelf` não impõe uma estrutura pesada, então você precisa definir a estrutura correta por conta própria. Quando isso é feito direito, vira vantagem.

## 14. Inicialização do backend e bootstrap multi-isolate

Essa estrutura de backend mostra a direção correta para um servidor Dart pronto para produção:

- parse de argumentos de linha de comando;
- configuração da aplicação uma vez por isolate;
- spawn de múltiplos isolates quando desejado;
- uso de `shared: true` para todos escutarem na mesma porta;
- estado compartilhado mantido fora da memória do processo.

Exemplo de `bin/server.dart`:

```dart
import 'package:args/args.dart';
import 'package:my_app_backend/src/shared/bootstrap.dart';

Future<void> main(List<String> args) async {
  final parser = ArgParser()
    ..addOption('address', abbr: 'a', defaultsTo: '0.0.0.0')
    ..addOption('port', abbr: 'p', defaultsTo: '8080')
    ..addOption('isolates', abbr: 'j', defaultsTo: '1');

  final parsed = parser.parse(args);

  await configureServer(
    parsed['address'] as String,
    int.parse(parsed['port'] as String),
    int.parse(parsed['isolates'] as String),
  );
}
```

## 15. Design do pipeline de middleware

Uma aplicação `shelf` profissional deve empurrar comportamento transversal para middleware, em vez de duplicá-lo em controllers.

Preocupações típicas de middleware:

- log de request;
- CORS;
- mapeamento de exceção para response;
- autenticação;
- injeção de conexão com banco.

Exemplo de middleware de exceção:

```dart
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:my_app_core/my_app_core.dart';

Middleware exceptionMiddleware() {
  return (innerHandler) {
    return (request) async {
      try {
        return await innerHandler(request);
      } on ApiProblem catch (e) {
        return Response(
          e.status,
          body: jsonEncode(e.toMap()),
          headers: {'content-type': 'application/json'},
        );
      } catch (e) {
        final problem = ApiProblem(
          status: 500,
          title: 'Erro interno do servidor',
          detail: e.toString(),
        );
        return Response.internalServerError(
          body: jsonEncode(problem.toMap()),
          headers: {'content-type': 'application/json'},
        );
      }
    };
  };
}
```

## 16. Modularização de rotas

Não coloque a API inteira em um único arquivo de rotas.

Layout recomendado:

```text
backend/lib/src/
  shared/
    routes.dart
  modules/
    projects/
      projects_routes.dart
      controllers/project_controller.dart
      repositories/project_repository.dart
```

Registro de rotas no topo:

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:my_app_backend/src/modules/projects/projects_routes.dart';

void registerRoutes(Router app) {
  app.get('/', (Request request) => Response.ok('my_app'));
  app.mount('/api/projects', projectsRoutes());
}
```

## 17. Injeção de dependências no backend

Usar `get_it` aqui é uma escolha pragmática e eficiente para um backend Dart modular.

Exemplo:

```dart
import 'package:eloquent/eloquent.dart';
import 'package:get_it/get_it.dart';
import 'package:my_app_backend/src/db/database_service.dart';
import 'package:my_app_backend/src/modules/projects/repositories/project_repository.dart';

final ioc = GetIt.instance;

void setupDependencies() {
  if (!ioc.isRegistered<DatabaseService>()) {
    ioc.registerSingleton(DatabaseService());
  }

  if (!ioc.isRegistered<ProjectRepository>()) {
    ioc.registerFactory<ProjectRepository>(
      () => ProjectRepository(ioc<Connection>()),
    );
  }
}
```

Regra importante em ambiente multi-isolate: cada isolate tem seu próprio estado de registro, conexões e services.

## 18. Acesso a banco com `eloquent`

`eloquent` é útil quando você quer aplicações de negócio baseadas em SQL, um query builder em vez de SQL montado à mão, fronteiras explícitas de repositório e pooling de conexão em um único lugar.

Exemplo de repositório:

```dart
import 'package:eloquent/eloquent.dart';
import 'package:my_app_core/my_app_core.dart';

class ProjectRepository {
  final Connection connection;

  ProjectRepository(this.connection);

  Future<List<ProjectDto>> findAll() async {
    final rows = await connection.table('projects').get();
    return rows
        .map((row) => ProjectDto.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }
}
```

## 19. Fluxo de request ponta a ponta

Uma forma saudável de raciocinar sobre o sistema é seguir um request completo:

1. O usuário abre `/projects` no app AngularDart.
2. O router do AngularDart ativa `ProjectsPage`.
3. `ProjectsPage` chama `ProjectService.list(filters)`.
4. `ProjectService` usa o cliente de API compartilhado.
5. O cliente envia `GET /api/projects`.
6. O pipeline `shelf` recebe a request.
7. Os middlewares são executados.
8. O router despacha para a rota da feature.
9. O controller invoca o repositório.
10. O repositório consulta o banco.
11. A response JSON volta para o browser.
12. O AngularDart faz o bind do resultado em `li-datatable`.

## 20. Estratégia de testes

Você precisa de camadas de teste diferentes para riscos diferentes.

### `core`

Teste DTOs, filtros, utilitários e erros compartilhados.

### Frontend

Teste componentes AngularDart com `ngtest`, comportamento de browser com `build_runner test` e interações de rota e formulário.

Exemplo de `frontend/dart_test.yaml`:

```yaml
platforms:
  - chrome
timeout: 2x
```

Comandos úteis de teste frontend:

```bash
dart run build_runner test -- -p chrome -j 1
```

Se você estiver trabalhando em uma biblioteca de componentes como o `limitless_ui`, mantenha separados os testes Dart puros em VM e os testes AngularDart de browser. Uma divisão prática é:

```bash
dart test test/currency_input_formatter_test.dart test/lite_xlsx_test.dart test/tine_pdf_test.dart test/treeview/treeview_settings_test.dart
dart run build_runner test -- -p chrome -j 1
```

No Windows, defina `CHROME_EXECUTABLE` com o caminho local do Chrome quando a descoberta automática do navegador falhar.

### Backend

Teste middleware, repositórios, integração rota/controller e comportamento request-to-response com um handler real de teste.

## 21. Fluxo de build e desenvolvimento

Um fluxo diário produtivo:

1. Rode o backend em um terminal.
2. Rode o build/watch ou serve do AngularDart em outro.
3. Mantenha DTOs compartilhados em `core`.
4. Adicione primeiro o contrato do backend.
5. Implemente depois o service do frontend.
6. Faça o bind da UI em seguida.
7. Adicione testes logo depois do primeiro fluxo funcional.

Comando típico do backend:

```bash
dart run bin/server.dart --address 0.0.0.0 --port 8080 --isolates 4
```

Comando típico do frontend:

```bash
dart run webdev serve web:8081 --auto refresh --hostname 0.0.0.0 -- --delete-conflicting-outputs
```

O trecho final `-- --delete-conflicting-outputs` é repassado ao `build_runner` quando os outputs gerados estiverem antigos.

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 22. Orientações para deploy em produção

Em produção:

- compile o app AngularDart para assets estáticos;
- sirva esses assets atrás de Nginx ou outro reverse proxy;
- rode a API `shelf` como processo separado;
- termine TLS no proxy;
- escale o backend com múltiplos isolates.

Não confie em estado mutável compartilhado em memória em ambiente multi-isolate.

## 23. Erros comuns a evitar

- Colocar DTOs compartilhados dentro do frontend em vez de `core`.
- Fazer chamadas HTTP brutas diretamente de componentes AngularDart.
- Construir o backend como um único arquivo plano de rotas.
- Misturar SQL, validação e formatação HTTP no mesmo método de controller.
- Tratar isolates Dart como threads com memória compartilhada.
- Referenciar `.scss` diretamente em `styleUrls` do AngularDart.
- Recriar manualmente UI que `limitless_ui` já oferece.

## 24. Blueprint mínimo para começar

Se você quiser a estrutura mínima viável que ainda escale depois, comece aqui:

```text
my_app/
  core/
    lib/
      src/dto/
      src/exceptions/
      core.dart
  backend/
    bin/server.dart
    lib/src/shared/bootstrap.dart
    lib/src/shared/routes.dart
    lib/src/shared/middleware/
    lib/src/modules/projects/
  frontend/
    web/main.dart
    web/index.html
    lib/src/app/
    lib/src/routes/
    lib/src/modules/projects/
    lib/src/shared/services/
```

## 25. Recomendação final

Se você está construindo hoje um sistema full stack sério em Dart com AngularDart, a arquitetura mais defensável é:

- `core` para contratos compartilhados;
- AngularDart + `limitless_ui` no frontend;
- `shelf` + `shelf_router` + middleware no backend;
- `eloquent` para persistência relacional estruturada quando fizer sentido;
- múltiplos isolates em produção em vez de um único isolate gigante.

Essa arquitetura é muito mais sustentável do que uma aplicação achatada em um pacote único.

## 26. Exemplo completo de CRUD de `projects` com estrutura real de arquivos

A forma mais rápida de validar o stack inteiro é implementar um módulo completo de `projects`.

Estrutura recomendada:

```text
my_app/
  core/
    lib/src/dto/project_dto.dart
    lib/core.dart
  backend/
    lib/src/modules/projects/
      projects_routes.dart
      controllers/project_controller.dart
      repositories/project_repository.dart
    test/projects/
      projects_routes_test.dart
  frontend/
    lib/src/modules/projects/
      pages/projects_page.dart
      pages/projects_page.html
      pages/projects_page.scss
      components/project_form_component.dart
      components/project_form_component.html
      components/project_form_component.scss
      services/project_service.dart
```

### DTO compartilhado

`core/lib/src/dto/project_dto.dart`

```dart
class ProjectDto {
  final int? id;
  final String name;
  final String status;
  final DateTime? createdAt;

  ProjectDto({
    this.id,
    required this.name,
    required this.status,
    this.createdAt,
  });

  factory ProjectDto.fromMap(Map<String, dynamic> map) {
    return ProjectDto(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      status: map['status'] as String? ?? 'draft',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'status': status,
        'createdAt': createdAt?.toIso8601String(),
      };
}
```

### Tabela no banco

Exemplo de tabela PostgreSQL:

```sql
create table projects (
  id bigserial primary key,
  name varchar(180) not null,
  status varchar(40) not null default 'draft',
  created_at timestamp not null default now()
);
```

### Repositório

`backend/lib/src/modules/projects/repositories/project_repository.dart`

```dart
import 'package:eloquent/eloquent.dart';
import 'package:my_app_core/my_app_core.dart';

class ProjectRepository {
  final Connection connection;

  ProjectRepository(this.connection);

  Future<DataFrame<ProjectDto>> findAll({Filters? filters}) async {
    final query = connection.table('projects');
    final totalRecords = await query.count();

    final rows = await query
        .orderBy('id', 'desc')
        .offset(filters?.offset ?? 0)
        .limit(filters?.limit ?? 10)
        .get();

    final items = rows
        .map((row) => ProjectDto.fromMap({
              'id': row['id'],
              'name': row['name'],
              'status': row['status'],
              'createdAt': row['created_at']?.toString(),
            }))
        .toList();

    return DataFrame<ProjectDto>(
      data: items,
      totalRecords: totalRecords,
    );
  }

  Future<ProjectDto?> findById(int id) async {
    final row = await connection.table('projects').where('id', id).first();
    if (row == null) return null;
    return ProjectDto.fromMap({
      'id': row['id'],
      'name': row['name'],
      'status': row['status'],
      'createdAt': row['created_at']?.toString(),
    });
  }

  Future<ProjectDto> insert(ProjectDto dto) async {
    final id = await connection.table('projects').insertGetId({
      'name': dto.name,
      'status': dto.status,
    });
    return (await findById(id as int))!;
  }

  Future<ProjectDto?> update(int id, ProjectDto dto) async {
    final affected = await connection.table('projects').where('id', id).update({
      'name': dto.name,
      'status': dto.status,
    });
    if (affected == 0) return null;
    return findById(id);
  }

  Future<bool> delete(int id) async {
    final affected = await connection.table('projects').where('id', id).delete();
    return affected > 0;
  }
}
```

### Controller

`backend/lib/src/modules/projects/controllers/project_controller.dart`

```dart
import 'dart:convert';
import 'package:get_it/get_it.dart';
import 'package:shelf/shelf.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_backend/src/modules/projects/repositories/project_repository.dart';

class ProjectController {
  final _repo = GetIt.instance<ProjectRepository>();

  Future<Response> list(Request request) async {
    final items = await _repo.findAll();
    return Response.ok(
      jsonEncode(items.toMap()),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> getById(Request request, String id) async {
    final item = await _repo.findById(int.parse(id));
    if (item == null) {
      throw ApiProblem(status: 404, title: 'Not found', detail: 'Project not found');
    }
    return Response.ok(
      jsonEncode(item.toMap()),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> create(Request request) async {
    final body = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final dto = ProjectDto.fromMap(body);
    if (dto.name.trim().isEmpty) {
      throw ApiProblem(status: 400, title: 'Validation error', detail: 'Name is required');
    }
    final created = await _repo.insert(dto);
    return Response(
      201,
      body: jsonEncode(created.toMap()),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> update(Request request, String id) async {
    final body = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final dto = ProjectDto.fromMap(body);
    final updated = await _repo.update(int.parse(id), dto);
    if (updated == null) {
      throw ApiProblem(status: 404, title: 'Not found', detail: 'Project not found');
    }
    return Response.ok(
      jsonEncode(updated.toMap()),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> delete(Request request, String id) async {
    final ok = await _repo.delete(int.parse(id));
    if (!ok) {
      throw ApiProblem(status: 404, title: 'Not found', detail: 'Project not found');
    }
    return Response.ok(
      jsonEncode({'deleted': true}),
      headers: {'content-type': 'application/json'},
    );
  }
}
```

### Rotas

`backend/lib/src/modules/projects/projects_routes.dart`

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:my_app_backend/src/modules/projects/controllers/project_controller.dart';

Handler projectsRoutes() {
  final router = Router();
  final controller = ProjectController();

  router.get('/', controller.list);
  router.get('/<id|[0-9]+>', controller.getById);
  router.post('/', controller.create);
  router.put('/<id|[0-9]+>', controller.update);
  router.delete('/<id|[0-9]+>', controller.delete);

  return router;
}
```

### Service do frontend

`frontend/lib/src/modules/projects/services/project_service.dart`

```dart
import 'package:essential_core/essential_core.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/shared/services/api_client.dart';

class ProjectService {
  final ApiClient _api;

  ProjectService(this._api);

  Future<DataFrame<ProjectDto>> list(Filters filters) async {
    final json = await _api.getJson(
      '/api/projects',
      queryParameters: filters.getParams(),
    );
    return DataFrame<ProjectDto>.fromMapWithFactory(
      json,
      (map) => ProjectDto.fromMap(map),
    );
  }

  Future<ProjectDto> create(ProjectDto dto) async {
    final json = await _api.postJson('/api/projects', dto.toMap());
    return ProjectDto.fromMap(json as Map<String, dynamic>);
  }
}
```

### Página do frontend

`frontend/lib/src/modules/projects/pages/projects_page.dart`

```dart
import 'package:essential_core/essential_core.dart';
import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/modules/projects/services/project_service.dart';

@Component(
  selector: 'projects-page',
  templateUrl: 'projects_page.html',
  styleUrls: ['projects_page.css'],
  directives: [coreDirectives, LiDatatableComponent],
)
class ProjectsPage implements OnInit {
  final ProjectService _service;

  ProjectsPage(this._service);

  final filters = Filters(limit: 10, offset: 0);
  late final DatatableSettings settings = DatatableSettings(
    colsDefinitions: <DatatableCol>[
      DatatableCol(key: 'name', title: 'Name', enableSorting: true, sortingBy: 'name'),
      DatatableCol(key: 'status', title: 'Status', enableSorting: true, sortingBy: 'status'),
    ],
  );

  DataFrame<ProjectDto> frame = DataFrame<ProjectDto>(data: const [], totalRecords: 0);
  bool loading = false;

  @override
  Future<void> ngOnInit() async {
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    try {
      frame = await _service.list(filters);
    } finally {
      loading = false;
    }
  }
}
```

### Template do frontend

`frontend/lib/src/modules/projects/pages/projects_page.html`

```html
<section class="page-header mb-3">
  <h2>Projects</h2>
</section>

<li-datatable
  [data]="frame"
  [settings]="settings"
  [dataTableFilter]="filters">
</li-datatable>
```

### Teste de rota no backend

`backend/test/projects/projects_routes_test.dart`

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';
import 'package:my_app_backend/src/modules/projects/projects_routes.dart';

void main() {
  test('monta rotas de projects', () async {
    final app = Router()..mount('/api/projects', projectsRoutes());
    final response = await app(Request('GET', Uri.parse('http://localhost/api/projects/')));
    expect(response.statusCode, isNot(404));
  });
}
```

Esse exemplo é simples de propósito, mas já é um slice vertical real: tabela, repositório, controller, rotas, service, página de UI e teste.

Observação importante: para listagens, retorne `DataFrame` já no repositório. Isso mantém paginação, `totalRecords` e compatibilidade com `li-datatable` e com `DataFrame.fromMapWithFactory(...)` no frontend.

## 27. Tutorial de autenticação JWT ponta a ponta

O setup mais limpo de JWT para esse stack é:

- frontend guarda o access token em um auth service;
- o cliente da API anexa `Authorization: Bearer <token>`;
- o backend valida o JWT em middleware;
- rotas privadas ficam montadas atrás de middleware de auth;
- route guards no AngularDart redirecionam usuários não autenticados para longe das páginas protegidas.

Em sistemas maiores, você pode adotar um ecossistema mais amplo de OIDC/auth. Para este guia, a baseline mais reaproveitável é validação direta de bearer token no `shelf`.

### Fluxo JWT

1. Usuário envia o formulário de login.
2. O frontend manda credenciais para `/api/auth/login`.
3. O backend valida as credenciais.
4. O backend assina um JWT e o retorna.
5. O frontend armazena o token.
6. O cliente da API inclui o token nas próximas requests.
7. O backend valida assinatura, expiração, issuer e audience quando necessário.
8. O middleware grava os claims no contexto da request.
9. Controllers e middleware de permissão leem os claims.

### Endpoint de login no backend

Exemplo `backend/lib/src/modules/auth/controllers/auth_controller.dart`

```dart
import 'dart:convert';
import 'package:jaguar_jwt/jaguar_jwt.dart';
import 'package:shelf/shelf.dart';

class AuthController {
  final String jwtSecret;

  AuthController(this.jwtSecret);

  Future<Response> login(Request request) async {
    final body = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final username = body['username'] as String? ?? '';
    final password = body['password'] as String? ?? '';

    if (username != 'admin' || password != '123456') {
      return Response.forbidden(
        jsonEncode({'title': 'Invalid credentials', 'detail': 'Username or password is invalid'}),
        headers: {'content-type': 'application/json'},
      );
    }

    final claimSet = JwtClaim(
      issuer: 'my_app_backend',
      subject: username,
      maxAge: const Duration(hours: 8),
      otherClaims: <String, dynamic>{
        'roles': ['admin'],
      },
    );

    final token = issueJwtHS256(claimSet, jwtSecret);

    return Response.ok(
      jsonEncode({
        'accessToken': token,
        'tokenType': 'Bearer',
        'expiresIn': 28800,
      }),
      headers: {'content-type': 'application/json'},
    );
  }
}
```

### Middleware JWT no backend

`backend/lib/src/shared/middleware/auth_middleware.dart`

```dart
import 'dart:convert';
import 'package:jaguar_jwt/jaguar_jwt.dart';
import 'package:shelf/shelf.dart';

Middleware authMiddleware(String jwtSecret) {
  return (innerHandler) {
    return (request) async {
      final authHeader = request.headers['authorization'];
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return Response(
          401,
          body: jsonEncode({'title': 'Unauthorized', 'detail': 'Missing bearer token'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final token = authHeader.substring('Bearer '.length).trim();

      try {
        final claimSet = verifyJwtHS256Signature(token, jwtSecret);
        claimSet.validate(issuer: 'my_app_backend');

        final next = request.change(context: {
          ...request.context,
          'jwt_claims': claimSet,
          'username': claimSet.subject,
        });

        return innerHandler(next);
      } catch (_) {
        return Response(
          401,
          body: jsonEncode({'title': 'Unauthorized', 'detail': 'Invalid or expired token'}),
          headers: {'content-type': 'application/json'},
        );
      }
    };
  };
}
```

### Montando rotas privadas

```dart
final privateApi = Pipeline()
    .addMiddleware(authMiddleware(jwtSecret))
    .addHandler(projectsRoutes());

app.mount('/api/projects', privateApi);
```

### Auth service no frontend

`frontend/lib/src/shared/services/auth_service.dart`

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  String? _accessToken;

  String? get accessToken => _accessToken;
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;

  Future<void> login(String baseUrl, String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Login failed');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    _accessToken = json['accessToken'] as String?;
  }

  void logout() {
    _accessToken = null;
  }
}
```

### Cliente da API com bearer token

```dart
class ApiClient {
  final String baseUrl;
  final AuthService authService;

  ApiClient(this.baseUrl, this.authService);

  Future<Map<String, String>> authHeaders() async {
    final headers = <String, String>{'content-type': 'application/json'};
    final token = authService.accessToken;
    if (token != null && token.isNotEmpty) {
      headers['authorization'] = 'Bearer $token';
    }
    return headers;
  }
}
```

### Route guard no AngularDart

```dart
import 'package:ngdart/angular.dart';
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/shared/services/auth_service.dart';

class AuthGuard extends RouterHook {
  final AuthService _authService;
  final Router _router;

  AuthGuard(this._authService, this._router);

  @override
  Future<NavigationResult> navigationPath(
    String path,
    NavigationParams? navigationParams,
  ) async {
    if (_authService.isAuthenticated) {
      return NavigationResult.allow;
    }

    _router.navigate('/login');
    return NavigationResult.block;
  }
}
```

### Notas operacionais sobre JWT

- Mantenha access tokens com vida curta.
- Se precisar de sessão longa, adicione refresh tokens.
- Nunca confie em checagem de role no frontend como autorização real.
- Valide permissão no backend mesmo que o frontend esconda botões.
- Se você migrar para OIDC depois, mantenha a mesma estrutura: auth service, rotas protegidas, middleware bearer token e claims no contexto da request.

## 28. Guia de deploy com Nginx + systemd + isolates

Este modelo de deploy segue um arranjo prático de produção. Os arquivos exatos variam por projeto, mas o modelo geral é reaproveitável:

- frontend compilado em arquivos estáticos;
- backend `shelf` rodando como serviço Linux;
- proxy reverso em Nginx;
- backend escalado com múltiplos isolates.

### Topologia de produção

```text
Browser
  -> Nginx :443
    -> /            arquivos estáticos AngularDart
    -> /api/        backend shelf em localhost:8080
```

### Comando do backend

```bash
dart run bin/server.dart --address 127.0.0.1 --port 8080 --isolates 4
```

### Exemplo de serviço systemd

`/etc/systemd/system/my_app_backend.service`

```ini
[Unit]
Description=My App Dart Backend
After=network.target

[Service]
Type=simple
User=www-data
WorkingDirectory=/var/www/dart/my_app/backend
Environment=APP_ENV=production
Environment=DB_HOST=127.0.0.1
Environment=DB_PORT=5432
Environment=DB_NAME=my_app
Environment=DB_USER=my_app
Environment=DB_PASS=change_me
Environment=JWT_SECRET=change_me
ExecStart=/usr/bin/dart run bin/server.dart --address 127.0.0.1 --port 8080 --isolates 4
Restart=always
RestartSec=5
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
```

Comandos:

```bash
sudo systemctl daemon-reload
sudo systemctl enable my_app_backend
sudo systemctl start my_app_backend
sudo systemctl status my_app_backend
```

### Exemplo de site Nginx

`/etc/nginx/sites-available/my_app.conf`

```nginx
server {
    listen 80;
    server_name myapp.example.com;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name myapp.example.com;

    ssl_certificate /etc/letsencrypt/live/myapp.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/myapp.example.com/privkey.pem;

    root /var/www/dart/my_app/frontend_build;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /api/ {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

Comandos:

```bash
sudo ln -s /etc/nginx/sites-available/my_app.conf /etc/nginx/sites-enabled/my_app.conf
sudo nginx -t
sudo systemctl reload nginx
```

### Build do frontend para deploy

Uma abordagem comum:

```bash
dart run build_runner build --release
```

Depois copie os artefatos gerados para um diretório como:

```text
/var/www/dart/my_app/frontend_build
```

### Checklist de endurecimento para produção

- Rode o backend em `127.0.0.1`, não em `0.0.0.0`, quando o Nginx for o entrypoint público.
- Mantenha a terminação TLS no Nginx.
- Guarde segredos em variáveis de ambiente ou secret store adequado.
- Habilite rotação de logs.
- Use `Restart=always` no `systemd`.
- Ajuste `LimitNOFILE` para produção.
- Monitore memória por isolate.
- Dimensione o pool de banco conforme a quantidade de isolates.

### Orientação de sizing para isolates

Uma baseline prática:

- Comece com `--isolates` próximo ao número de cores da máquina.
- Faça benchmark antes de aumentar.
- Lembre que cada isolate pode criar suas próprias conexões com banco.
- Se você rodar 4 isolates com pool de 10, o banco pode enxergar até 40 conexões abertas.

### Sequência de deploy

1. Publicar o código do backend no servidor.
2. Rodar migrations no banco.
3. Gerar build do frontend.
4. Copiar o build para o root servido pelo Nginx.
5. Atualizar o serviço `systemd`, se necessário.
6. Reiniciar o serviço do backend.
7. Recarregar o Nginx.
8. Verificar `/`, `/api/health`, login e uma página protegida.

### Checklist de verificação em produção

- `curl -I https://myapp.example.com/`
- `curl -I https://myapp.example.com/api/health`
- login funcionando
- rota protegida rejeitando acesso anônimo
- página com datatable carregando dados reais
- logs sem repetição de `500` após startup
