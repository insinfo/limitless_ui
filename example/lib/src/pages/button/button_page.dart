import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'button-page',
  templateUrl: 'button_page.html',
  styleUrls: ['button_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiButtonComponent,
    DemoA11yCardComponent,
  ],
)
class ButtonPageComponent {
  ButtonPageComponent(this.i18n);

  final DemoI18nService i18n;

  /// Idioma dos textos de leitor de tela do exemplo de acessibilidade.
  String a11yLocale = 'pt_BR';

  /// Liga o estado de carregamento do exemplo de acessibilidade.
  bool a11yLoading = false;

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('.visually-hidden', 'com iconOnly, o texto projetado continua sendo o nome do botão (antes era d-none).',
        'with iconOnly, the projected text is still the button name (it used to be d-none).'),
    DemoA11yItem('aria-label', 'entrada ariaLabel para botão sem texto.', 'ariaLabel input for a button without text.'),
    DemoA11yItem('aria-busy', 'true durante loading, com "Carregando" / "Loading" para o leitor.',
        'true while loading, with "Carregando" / "Loading" for screen readers.'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('Enter / Espaço', 'Aciona o botão.', 'Activates the button.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('ariaLabel', 'nome do botão; prefira texto projetado.', 'name of the button; prefer projected text.'),
    DemoA11yItem('locale', 'idioma do texto de carregamento (pt_BR padrão; en*).', 'language of the loading text (pt_BR default; en*).'),
  ];
  Messages get t => i18n.t;
}
