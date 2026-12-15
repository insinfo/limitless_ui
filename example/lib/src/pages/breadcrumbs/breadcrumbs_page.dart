import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'breadcrumbs-page',
  templateUrl: 'breadcrumbs_page.html',
  styleUrls: ['breadcrumbs_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiHighlightComponent,
    LiPageHeaderComponent,
    LiPageHeaderBreadcrumbItemDirective,
    LiTabsComponent,
    LiTabxDirective,
    liBreadcrumbDirectives,
    DemoA11yCardComponent,
  ],
)
class BreadcrumbsPageComponent {
  BreadcrumbsPageComponent(this.i18n);

  static const String apiSnippet = '''
<li-breadcrumb divider="dash" helperText="You are here:">
  <a liBreadcrumbItem href="#home">Home</a>
  <a liBreadcrumbItem href="#components">Components</a>
  <span liBreadcrumbItem [active]="true">Breadcrumbs</span>

  <div liBreadcrumbEnd class="d-flex gap-2">
    <button class="btn btn-sm btn-light">Duplicate</button>
    <button class="btn btn-sm btn-primary">Publish</button>
  </div>
</li-breadcrumb>''';

  final DemoI18nService i18n;

  /// Idioma dos textos de leitor de tela do exemplo de acessibilidade.
  String a11yLocale = 'pt_BR';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('nav[aria-label]', 'landmark "Trilha de navegação" / "Breadcrumb".', 'landmark "Trilha de navegação" / "Breadcrumb".'),
    DemoA11yItem('aria-current="page"', 'no item ativo.', 'on the active item.'),
    DemoA11yItem('::before / ""', 'o separador do tema fica dentro do link e não entra mais no nome dele.',
        'the theme divider sits inside the link and is no longer part of its name.'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('Tab', 'Percorre os links da trilha.', 'Goes through the trail links.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'idioma do nome do landmark (pt_BR padrão; en*).', 'language of the landmark name (pt_BR default; en*).'),
    DemoA11yItem('aria-label', 'vazio usa o texto do locale; o valor da aplicação vence.', 'blank uses the locale text; the application value wins.'),
  ];
  Messages get t => i18n.t;
  bool get isPt => i18n.isPortuguese;

  String get pageTitle => isPt ? 'Navegação' : 'Navigation';
  String get pageSubtitle => 'Breadcrumbs';
  String get breadcrumb => isPt
      ? 'Layouts, divisores, ações laterais e superfícies no estilo Limitless'
      : 'Layouts, dividers, side actions, and Limitless-style surfaces';
  String get homeLabel => 'Home';
  String get componentsLabel => isPt ? 'Componentes' : 'Components';
  String get breadcrumbsLabel => 'Breadcrumbs';
  String get currentLabel => isPt ? 'Atual' : 'Current';
  String get locationLabel => isPt ? 'Localização' : 'Location';
  String get supportLabel => isPt ? 'Suporte' : 'Support';
  String get settingsLabel => isPt ? 'Configurações' : 'Settings';
  String get menuLabel => 'Menu';
}
