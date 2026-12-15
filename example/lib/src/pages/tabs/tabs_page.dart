import 'package:limitless_ui_example/limitless_ui_example.dart';

import 'tabs_preview_component.dart';

@Component(
  selector: 'tabs-page',
  templateUrl: 'tabs_page.html',
  styleUrls: ['tabs_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiTabxHeaderDirective,
    TabsPreviewComponent,
    DemoA11yCardComponent,
  ],
)
class TabsPageComponent {
  TabsPageComponent(this.i18n);

  static const String apiSnippet = '''
<li-tabsx type="underline">
  <li-tabx header="Summary" [active]="true">
    <div class="p-3">Conteúdo</div>
  </li-tabx>

  <li-tabx header="Activity"></li-tabx>
</li-tabsx>

<li-tabsx type="solid" [justified]="true">
  <li-tabx header="Operation" [active]="true"></li-tabx>
  <li-tabx header="Monitoring"></li-tabx>
</li-tabsx>''';

  final DemoI18nService i18n;
  Messages get t => i18n.t;
  bool get isPt => i18n.isPortuguese;

  /// Liga a ativação manual no exemplo de acessibilidade.
  bool a11yManual = false;

  /// Índice da aba ativa do exemplo de acessibilidade.
  int a11yActiveIndex = 0;

  void onA11ySelect(LiTabxDirective tab) {
    a11yActiveIndex = tab.tabsx?.tabs.indexOf(tab) ?? 0;
  }

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('role="tablist"', 'na lista de abas, com aria-orientation="vertical" quando placement é left/right.',
        'on the tab list, with aria-orientation="vertical" when placement is left/right.'),
    DemoA11yItem('role="presentation"', 'no <li> de cada aba, que não é item de lista para o leitor.',
        'on the <li> of each tab, which is not a list item for the screen reader.'),
    DemoA11yItem('role="tab"', 'no link da aba, com id, aria-selected, aria-controls e aria-disabled.',
        'on the tab link, with id, aria-selected, aria-controls and aria-disabled.'),
    DemoA11yItem('tabindex', 'roving: só uma aba fica na sequência do Tab (a ativa, ou a focada na ativação manual).',
        'roving: only one tab is in the Tab sequence (the active one, or the focused one with manual activation).'),
    DemoA11yItem('role="tabpanel"', 'no li-tabx, com id, aria-labelledby apontando para a aba e tabindex="0".',
        'on li-tabx, with id, aria-labelledby pointing to the tab and tabindex="0".'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('← / →', 'Aba anterior / próxima habilitada, voltando ao início no fim (↑ / ↓ nas abas verticais).',
        'Previous / next enabled tab, wrapping at the ends (↑ / ↓ on vertical tabs).'),
    DemoA11yKey('Home / End', 'Primeira / última aba habilitada.', 'First / last enabled tab.'),
    DemoA11yKey('Enter / Espaço', 'Abre a aba focada (necessário com manualActivation).',
        'Opens the focused tab (needed with manualActivation).'),
    DemoA11yKey('Tab', 'Sai da lista de abas e entra no painel ativo.', 'Leaves the tab list and enters the active panel.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('manualActivation', 'false (padrão): a aba abre ao receber o foco; true: as setas só movem o foco.',
        'false (default): the tab opens when it gets the focus; true: the arrows only move the focus.'),
    DemoA11yItem('[disabled]', 'no li-tabx: aria-disabled="true" e a aba é pulada pelas setas.',
        'on li-tabx: aria-disabled="true" and the arrows skip the tab.'),
  ];
}
