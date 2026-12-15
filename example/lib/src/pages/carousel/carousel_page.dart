import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'carousel-page',
  templateUrl: 'carousel_page.html',
  styleUrls: ['carousel_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiCarouselComponent,
    LiCarouselCaptionComponent,
    LiCarouselItemComponent,
    DemoA11yCardComponent,
  ],
)
class CarouselPageComponent {
  CarouselPageComponent(this.i18n);

  static const String standardSnippet = '''
<li-carousel
    [showIndicators]="true"
    [showControls]="true"
    [autoPlay]="true"
    [intervalMs]="4500">
  <li-carousel-item indicatorLabel="Slide 1">
    <img src="assets/images/carousel/slide-01.jpg" class="d-block w-100">
  </li-carousel-item>
</li-carousel>''';

  static const String gridSnippet = '''
<li-carousel
    [gridMode]="true"
    [showIndicators]="true"
    [showControls]="true">
  <li-carousel-item indicatorLabel="Grupo 1">
    <div class="row">...</div>
  </li-carousel-item>
</li-carousel>''';

  static const String transitionSnippet = '''
<li-carousel
    transition="zoom"
    [showIndicators]="true"
    [showControls]="true"
    [autoPlay]="false">
</li-carousel>''';

  final DemoI18nService i18n;

  /// Idioma dos textos de leitor de tela do exemplo de acessibilidade.
  String a11yLocale = 'pt_BR';

  /// Índice do slide ativo do exemplo de acessibilidade.
  int a11ySlide = 0;

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('role="region" + aria-roledescription', '"carrossel" / "carousel", com aria-label (ariaLabel).',
        '"carrossel" / "carousel", with aria-label (ariaLabel).'),
    DemoA11yItem('role="group" + aria-roledescription="slide"', 'cada slide, nomeado "Slide N de M" / "Slide N of M".',
        'each slide, named "Slide N de M" / "Slide N of M".'),
    DemoA11yItem('aria-pressed', 'no botão pausar: true enquanto a rotação está parada.',
        'on the pause button: true while the rotation is stopped.'),
    DemoA11yItem('aria-live', '"off" enquanto gira sozinho; "polite" parado, para anunciar a troca pedida.',
        '"off" while rotating by itself; "polite" when stopped, to announce the requested change.'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('← / →', 'Slide anterior / próximo (com o foco no carrossel).', 'Previous / next slide (with the focus on the carousel).'),
    DemoA11yKey('Home / End', 'Primeiro / último slide.', 'First / last slide.'),
    DemoA11yKey('Tab', 'Quando o foco entra no carrossel, a rotação automática para; só o botão a retoma.',
        'Focus entering the carousel stops the automatic rotation; only the button resumes it.'),
    DemoA11yKey('Enter / Espaço', 'No botão pausar: pausa ou retoma.', 'On the pause button: pauses or resumes.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'idioma dos textos de leitor de tela (pt_BR padrão; en*).', 'language of the screen reader texts (pt_BR default; en*).'),
    DemoA11yItem('ariaLabel', 'nome da região; prefira dizer do que tratam os slides.', 'name of the region; prefer saying what the slides are about.'),
    DemoA11yItem('previousLabel, nextLabel', 'vazios usam "Slide anterior" / "Previous slide" etc.', 'blank uses "Slide anterior" / "Previous slide" etc.'),
    DemoA11yItem('showRotationControl', 'true (padrão): mostra o botão pausar/reproduzir enquanto autoPlay está ligado (WCAG 2.2.2).',
        'true (default): shows the pause/play button while autoPlay is on (WCAG 2.2.2).'),
    DemoA11yItem('respectReducedMotion', 'true (padrão): com prefers-reduced-motion o autoPlay começa pausado.',
        'true (default): with prefers-reduced-motion autoPlay starts paused.'),
  ];
  Messages get t => i18n.t;
  bool get _isPt => i18n.isPortuguese;

  String get overviewIntro => _isPt
      ? 'A página do carousel reúne modos padrão, grid e transições adicionais, mantendo a mesma API do componente base.'
      : 'The carousel page brings together default mode, grid mode, and additional transitions while keeping the same base component API.';
  String get apiIntro => _isPt
      ? 'A API principal combina itens projetados, controles, indicadores, autoplay, grid mode e transições nomeadas.'
      : 'The main API combines projected items, controls, indicators, autoplay, grid mode, and named transitions.';
  String get mainInputsTitle => _isPt ? 'Pontos principais' : 'Main points';
  String get standardSnippetTitle => _isPt ? 'Uso padrão' : 'Standard usage';
  String get gridSnippetTitle => _isPt ? 'Modo grid' : 'Grid mode';
  String get transitionSnippetTitle => _isPt ? 'Transições' : 'Transitions';
}
