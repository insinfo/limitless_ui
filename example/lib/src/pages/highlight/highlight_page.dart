import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'highlight-page',
  templateUrl: 'highlight_page.html',
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiHighlightComponent,
    DemoA11yCardComponent,
  ],
)
class HighlightPageComponent {
  HighlightPageComponent(this.i18n);

  final DemoI18nService i18n;
  Messages get t => i18n.t;

  bool get _isPt => i18n.isPortuguese;

  String selectedSnippet = 'dart';

  /// Idioma do exemplo vivo do card de acessibilidade.
  String a11yLocale = 'pt_BR';

  static const String a11yWideSnippet =
      '// Linha larga de propósito: role com as setas depois de focar o bloco com Tab.\n'
      'final resultado = await servico.carregarProcessosDoSetor(setor: setorAtual, exercicio: 2026, pagina: 1, limite: 50);';

  static const String a11yNotePt =
      'O bloco rola na horizontal; sem tabindex, quem usa só teclado não '
      'conseguia ver o fim das linhas. Os comentários passaram de #5c6370 '
      '(2,3:1) para #9198a4 (4,8:1) e as tags de #e06c75 (4,4:1) para #e5737c '
      '(4,7:1) sobre o fundo #282c34.';
  static const String a11yNoteEn =
      'The block scrolls sideways; without a tabindex, keyboard-only users '
      'could not see the end of the lines. Comments went from #5c6370 (2.3:1) '
      'to #9198a4 (4.8:1) and tags from #e06c75 (4.4:1) to #e5737c (4.7:1) on '
      'the #282c34 background.';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('tabindex="0"', 'o bloco entra no Tab para poder ser rolado.',
        'the block is in the Tab order so it can be scrolled.'),
    DemoA11yItem('role="region"', 'região nomeada, listada entre os pontos de referência.',
        'named region, listed among the landmarks.'),
    DemoA11yItem('aria-label', '"Código <linguagem>" / "<language> code".',
        '"Código <linguagem>" / "<language> code".'),
    DemoA11yItem(':focus-visible', 'contorno de foco usando --focus-ring-color.',
        'focus outline using --focus-ring-color.'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('Tab', 'Foca o bloco de código.', 'Focuses the code block.'),
    DemoA11yKey('← / →', 'Rolam o código na horizontal.', 'Scroll the code sideways.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'idioma do nome da região (pt_BR padrão; en*).',
        'language of the region name (pt_BR default; en*).'),
    DemoA11yItem('ariaLabel', 'nome próprio da região; vazio usa o texto do locale.',
        'own name of the region; empty uses the locale text.'),
  ];

  final String dartSnippet = '''@Component(
  selector: 'review-card',
  template: '<button (click)="approve()">Approve</button>',
)
class ReviewCardComponent {
  ReviewCardComponent(this.sweetAlertService);

  final SweetAlertService sweetAlertService;

  Future<void> approve() async {
    await sweetAlertService.show(
      title: 'Deploy concluído',
      message: 'A revisão pode continuar.',
      type: SweetAlertType.success,
    );
  }
}''';

  final String htmlSnippet = '''<div class="card card-body">
  <h6 class="mb-2">API</h6>
  <li-highlight
      [code]="dartSnippet"
      language="dart">
  </li-highlight>
</div>''';

  final String cssSnippet = '''.review-shell {
  display: grid;
  gap: 1rem;
  padding: 1.5rem;
  border: 1px solid #dfe3eb;
}

.review-shell__title {
  color: #1f2937;
  font-weight: 600;
}''';

  final String sqlSnippet = '''SELECT
  p.id,
  p.protocol_number,
  u.display_name AS owner_name,
  p.status,
  p.updated_at
FROM processes p
INNER JOIN users u ON u.id = p.owner_id
WHERE p.status IN ('OPEN', 'REVIEW')
  AND p.priority >= 3
ORDER BY p.updated_at DESC
LIMIT 10;''';

  final String componentSnippet = '''<li-highlight
    [code]="snippet"
    language="html">
</li-highlight>''';

  String get pageTitle => _isPt ? 'Componentes' : 'Components';
  String get pageSubtitle => 'Highlight';
  String get breadcrumb => _isPt
      ? 'Realce leve de código para documentação'
      : 'Lightweight code highlighting for documentation';
  String get intro => _isPt
      ? 'LiHighlightComponent é um bloco visual simples para documentação interna, exemplos de API e snippets de integração sem depender de bibliotecas pesadas no browser.'
      : 'LiHighlightComponent is a simple visual block for internal documentation, API examples, and integration snippets without depending on heavy browser-side libraries.';
  String get descriptionTitle => _isPt ? 'Escopo' : 'Scope';
  String get descriptionBody => _isPt
      ? 'Hoje o componente cobre Dart, HTML, CSS e SQL com um highlighter pequeno e cacheado.'
      : 'Today the component covers Dart, HTML, CSS, and SQL with a small cached highlighter.';
  String get strengthsTitle => _isPt ? 'Onde ele ajuda' : 'Where it helps';
  String get strengthsBody => _isPt
      ? 'É adequado para páginas de demo, documentação embutida e exemplos rápidos ao lado do componente real.'
      : 'It is suitable for demo pages, embedded documentation, and quick examples next to the real component.';
  String get limitsTitle => _isPt ? 'Limitações' : 'Limitations';
  String get limitsBody => _isPt
      ? 'Não é um editor nem um highlighter universal. Para dezenas de linguagens ou edição interativa, o pacote precisa de outra solução.'
      : 'It is not an editor or a universal highlighter. For dozens of languages or interactive editing, the package needs another solution.';
  String get pickerTitle =>
      _isPt ? 'Snippets disponíveis' : 'Available snippets';
  String get pickerBody => _isPt
      ? 'Troque entre os exemplos para verificar a saída visual do highlighter.'
      : 'Switch between examples to inspect the highlighter visual output.';
  String get templateTitle => _isPt ? 'Template' : 'Template';
  String get componentTitle => _isPt ? 'Componente' : 'Component';
  String get apiIntro => _isPt
      ? 'A API é deliberadamente curta: `code` recebe a string e `language` controla o parser leve disponível, incluindo aliases comuns de SQL.'
      : 'The API is intentionally short: `code` receives the string and `language` controls the available lightweight parser, including common SQL aliases.';

  String get activeSnippetTitle {
    switch (selectedSnippet) {
      case 'sql':
        return _isPt ? 'Consulta SQL' : 'SQL query';
      case 'html':
        return _isPt ? 'Template HTML' : 'HTML template';
      case 'css':
        return _isPt ? 'Bloco CSS' : 'CSS block';
      case 'dart':
      default:
        return _isPt ? 'Componente Dart' : 'Dart component';
    }
  }

  String get activeSnippetLanguage {
    switch (selectedSnippet) {
      case 'sql':
        return 'sql';
      case 'html':
        return 'html';
      case 'css':
        return 'css';
      case 'dart':
      default:
        return 'dart';
    }
  }

  String get activeSnippetCode {
    switch (selectedSnippet) {
      case 'sql':
        return sqlSnippet;
      case 'html':
        return htmlSnippet;
      case 'css':
        return cssSnippet;
      case 'dart':
      default:
        return dartSnippet;
    }
  }

  String get summaryText => _isPt
      ? 'Snippet atual: $activeSnippetTitle'
      : 'Current snippet: $activeSnippetTitle';

  void selectSnippet(String value) {
    selectedSnippet = value;
  }
}
