import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'rating-page',
  templateUrl: 'rating_page.html',
  styleUrls: ['rating_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    DemoA11yCardComponent,
    LiHighlightComponent,
    LiRatingComponent,
    LiTabsComponent,
    LiTabxDirective,
  ],
)
class RatingPageComponent {
  RatingPageComponent(this.i18n);

  final DemoI18nService i18n;

  String a11yLocale = 'pt_BR';
  num a11yScore = 3;

  /// `aria-valuetext` atual do exemplo de acessibilidade.
  String get a11yValueText => a11yLocale.toLowerCase().startsWith('en')
      ? '$a11yScore of 5 stars'
      : '$a11yScore de 5 estrelas';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem(
        'role="slider"',
        'A avaliação inteira é um slider com aria-valuenow, aria-valuemin e aria-valuemax.',
        'The whole rating is a slider with aria-valuenow, aria-valuemin and aria-valuemax.'),
    DemoA11yItem(
        'aria-valuetext',
        '"3 de 5 estrelas" / "3 of 5 stars".',
        '"3 de 5 estrelas" / "3 of 5 stars".'),
    DemoA11yItem(
        'aria-hidden="true"',
        'As estrelas (botões internos) ficam fora da árvore e do Tab.',
        'The stars (inner buttons) stay out of the tree and of the Tab order.'),
    DemoA11yItem(
        ':focus-visible',
        'Anel de foco do tema no lugar do outline removido.',
        'Theme focus ring in place of the removed outline.'),
  ];
  static const List<DemoA11yKey> a11yKeys = <DemoA11yKey>[
    DemoA11yKey(
        '← / → / ↓ / ↑',
        'Diminui / aumenta uma estrela.',
        'Decreases / increases one star.'),
    DemoA11yKey(
        'Home / End',
        'Zero / máximo.',
        'Zero / maximum.'),
  ];
  static const List<DemoA11yItem> a11yOpts = <DemoA11yItem>[
    DemoA11yItem(
        'locale',
        'Idioma dos textos de leitor de tela (pt_BR por padrão; en usa inglês).',
        'Language of the screen reader texts (pt_BR by default; en uses English).'),
    DemoA11yItem(
        'ariaLabel',
        'Nome da avaliação; vazio usa "Avaliação" / "Rating".',
        'Name of the rating; empty uses "Avaliação" / "Rating".'),
  ];
  Messages get t => i18n.t;
  bool get _isPt => i18n.isPortuguese;

  static const String interactiveSnippet = '''
<li-rating
    [(ngModel)]="productRating"
    (hover)="hoverPreview = \$event"
    (leave)="hoverPreview = 0">
</li-rating>''';

  static const String readonlySnippet = '''
<li-rating
    [rate]="readonlyRating"
    [readonly]="true">
</li-rating>

<li-rating
    [rate]="disabledRating"
    [disabled]="true">
</li-rating>''';

  static const String userValueChangeSnippet = '''
<li-rating
    [(ngModel)]="productRating"
    (currentValueChange)="syncRating(\$event)"
    (userValueChange)="submitUserRating(\$event)">
</li-rating>''';

  static const String automationHooksSnippet = '''
await clickFirstVisible(page, '[data-label="li_rate_star_4"]');
await waitForAttributeMatching(
  page,
  '[data-label="li_rate"]',
  'data-value',
  (value) => value == '4',
);''';

  num productRating = 4;
  num serviceRating = 2;
  num readonlyRating = 3.5;
  num disabledRating = 4;
  num hoverPreview = 0;

  String get pageTitle => _isPt ? 'Forms' : 'Forms';
  String get pageSubtitle => 'Rating';
  String get breadcrumb => _isPt ? 'Classificação por estrelas' : 'Star rating';
  String get introTitle => _isPt
      ? 'Avaliação com ngModel e estados do componente'
      : 'Rating with ngModel and component states';
  String get introBody => _isPt
      ? 'O li-rating cobre seleção por clique, navegação por teclado, preview em hover, leitura parcial e modo resetável.'
      : 'li-rating covers click selection, keyboard navigation, hover preview, partial reading, and resettable mode.';
  String get apiIntro => _isPt
      ? 'A API é curta: o valor pode ser ligado em `[(ngModel)]` ou em `[rate]`, com flags para readonly, disabled, resettable e tamanho.'
      : 'The API is short: the value can be bound through `[(ngModel)]` or `[rate]`, with flags for readonly, disabled, resettable, and size.';
  String get mainInputsTitle => _isPt ? 'Entradas principais' : 'Main inputs';
  String get interactiveSnippetTitle =>
      _isPt ? 'Interativo com hover' : 'Interactive with hover';
  String get readonlySnippetTitle =>
      _isPt ? 'Readonly e disabled' : 'Readonly and disabled';
  String get interactiveTitle => _isPt ? 'Interativo' : 'Interactive';
  String get productLabel => _isPt ? 'Avaliação do produto' : 'Product rating';
  String get currentValueLabel => _isPt ? 'Valor atual' : 'Current value';
  String get resettableTitle =>
      _isPt ? 'Resetável e tamanhos' : 'Resettable and sizes';
  String get serviceLabel => _isPt ? 'Atendimento' : 'Service';
  String get sizesLabel => _isPt ? 'Tamanhos' : 'Sizes';
  String get serviceValueLabel => _isPt ? 'Atendimento' : 'Service';
  String get resettableHelp => _isPt
      ? 'Clique na estrela atual para zerar quando resettable estiver ativo.'
      : 'Click the current star to reset when resettable is active.';
  String get readonlyTitle =>
      _isPt ? 'Somente leitura e desabilitado' : 'Readonly and disabled';
  String get readonlyLabel =>
      _isPt ? 'Média consolidada' : 'Consolidated average';
  String get readonlyHelp => _isPt
      ? 'Exemplo com preenchimento parcial inicial.'
      : 'Example with an initial partial fill.';
  String get disabledLabel => _isPt ? 'Campo bloqueado' : 'Locked field';
  String get disabledHelp => _isPt
      ? 'Mantém o valor visível, mas sem interação.'
      : 'Keeps the value visible, but without interaction.';

  String get hoverLabel => hoverPreview <= 0
      ? (_isPt ? 'Passe o mouse nas estrelas.' : 'Hover the stars.')
      : (_isPt ? 'Preview: $hoverPreview' : 'Preview: $hoverPreview');
}
