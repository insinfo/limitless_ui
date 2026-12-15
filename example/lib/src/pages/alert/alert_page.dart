import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'alert-page',
  templateUrl: 'alert_page.html',
  styleUrls: ['alert_page.css'],
  directives: [
    DemoA11yCardComponent,
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiAlertComponent,
  ],
)
class AlertPageComponent {
  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('role="alert"', 'Variantes danger e warning interrompem a leitura.', 'Danger and warning variants interrupt reading.'),
    DemoA11yItem('role="status"', 'As demais variantes são anunciadas sem interromper.', 'The other variants are announced without interrupting.'),
    DemoA11yItem('aria-label', 'O botão de fechar tem nome em pt/en (Fechar/Close).', 'The close button has a pt/en name (Fechar/Close).'),
    DemoA11yItem('aria-hidden="true"', 'Ícones decorativos ficam fora da leitura.', 'Decorative icons stay out of the reading.'),
  ];

  static const List<DemoA11yKey> a11yKeys = <DemoA11yKey>[
    DemoA11yKey('Tab', 'Chega ao botão de fechar.', 'Reaches the close button.'),
    DemoA11yKey('Enter / Espaço', 'Fecha o alerta.', 'Closes the alert.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'Idioma dos textos lidos pelo leitor de tela (pt_BR padrão, en).', 'Language of the texts read by screen readers (pt_BR default, en).'),
    DemoA11yItem('role', 'Papel definido pela aplicação vence o padrão da variante.', 'A role set by the app overrides the variant default.'),
    DemoA11yItem('closeButtonAriaLabel', 'Nome do botão de fechar, quando a aplicação quer outro texto.', 'Close button name, when the app wants another text.'),
  ];

  /// Idioma do exemplo do card de acessibilidade.
  String a11yLocale = 'pt_BR';

  bool get a11yIsPt => i18n.isPortuguese;
  bool a11yVisible = true;


  AlertPageComponent(this.i18n) {
    alertEventLog = i18n.t.pages.alerts.waiting;
  }

  static const String apiSnippetTemplate = '''
<li-alert
  variant="warning"
  [solid]="true"
  iconClass="ph-warning-circle"
  [dismissible]="true">
  <strong>Atenção.</strong> __BODY__
</li-alert>''';

  final DemoI18nService i18n;
  Messages get t => i18n.t;
  bool get _isPt => i18n.isPortuguese;
  bool releaseAlertVisible = true;
  String alertEventLog = '';

  String get descriptionBody => _isPt
      ? 'O componente destaca estados rápidos, confirmações e avisos operacionais sem depender de JavaScript externo.'
      : 'The component highlights quick states, confirmations, and operational warnings without depending on external JavaScript.';

  List<String> get features => _isPt
      ? const <String>[
          'Variantes cromáticas e ícones inline ou em bloco.',
          'Modo sólido, pill, borderless e dismissible.',
          'Customização por classes auxiliares.',
        ]
      : const <String>[
          'Color variants and inline or block icons.',
          'Solid, pill, borderless, and dismissible modes.',
          'Customization through helper classes.',
        ];

  List<String> get limits => _isPt
      ? const <String>[
          'Alertas não substituem fluxos de confirmação crítica.',
          'Mensagens longas pedem composição mais estruturada.',
          'Estados simultâneos demais reduzem a hierarquia visual.',
        ]
      : const <String>[
          'Alerts do not replace critical confirmation flows.',
          'Long messages require a more structured composition.',
          'Too many simultaneous states reduce visual hierarchy.',
        ];

  String get apiIntro => _isPt
      ? 'Use alertas para mensagens curtas, estados operacionais e avisos de interface. O componente aceita configuração visual sem precisar de wrappers externos.'
      : 'Use alerts for short messages, operational states, and interface warnings. The component supports visual configuration without external wrappers.';

  List<String> get apiItems => _isPt
      ? const <String>[
          'variant define a paleta do alerta.',
          'iconClass, iconMode e iconPosition controlam a leitura visual.',
          '[solid], [dismissible], [roundedPill] e [borderless] ajustam o acabamento.',
          '(visibleChange) e (dismissed) sincronizam o estado com o componente pai.',
          'alertClass, textClass e iconContainerClass refinam a aparência sem criar nova variante.',
        ]
      : const <String>[
          'variant defines the alert palette.',
          'iconClass, iconMode, and iconPosition control visual reading.',
          '[solid], [dismissible], [roundedPill], and [borderless] adjust the finish.',
          '(visibleChange) and (dismissed) synchronize state with the parent component.',
          'alertClass, textClass, and iconContainerClass refine the appearance without creating a new variant.',
        ];

  String get apiSnippetBody =>
      _isPt ? 'Revise a operação.' : 'Review the operation.';

  String get apiSnippet =>
      apiSnippetTemplate.replaceFirst('__BODY__', apiSnippetBody);

  void restoreReleaseAlert() {
    releaseAlertVisible = true;
    alertEventLog = i18n.t.pages.alerts.restored;
  }

  void dismissReleaseAlert() {
    releaseAlertVisible = false;
    alertEventLog = i18n.t.pages.alerts.dismissed;
  }

  void handleVisibilityChange(bool visible) {
    alertEventLog =
        visible ? i18n.t.pages.alerts.visible : i18n.t.pages.alerts.hidden;
  }
}
