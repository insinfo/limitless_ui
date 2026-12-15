import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'accordion-page',
  templateUrl: 'accordion_page.html',
  styleUrls: ['accordion_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiAccordionBodyComponent,
    LiAccordionBodyTemplateDirective,
    LiAccordionButtonDirective,
    LiAccordionCollapseDirective,
    LiAccordionDirective,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiTabxHeaderDirective,
    LiCollapseDirective,
    LiAccordionComponent,
    LiAccordionHeaderDirective,
    LiAccordionHeaderHostDirective,
    LiAccordionItemComponent,
    LiAccordionItemDirective,
    LiAccordionToggleDirective,
    DemoA11yCardComponent,
    LiCollapseToggleDirective,
  ],
  pipes: [
    commonPipes,
  ],
)
class AccordionPageComponent {
  AccordionPageComponent(this.i18n);

  static const String componentApiSnippet = '''
<li-accordion [allowMultipleOpen]="true" [flush]="true" [bodyPadding]="false">
  <li-accordion-item [header]="'Dados do Requerente'" [expanded]="true">
    <div class="p-3">...conteúdo da seção...</div>
  </li-accordion-item>

  <li-accordion-item [header]="'Dados do Processo'">
    <div class="p-3">...conteúdo da seção...</div>
  </li-accordion-item>
</li-accordion>''';

  static const String itemApiSnippet = '''
<li-accordion [allowMultipleOpen]="true">
  <li-accordion-item
    [header]="'Título'"
    [expanded]="true"
    (expandedChange)="onChange(\$event)">
  </li-accordion-item>
</li-accordion>''';

  static const String directiveApiSnippet = '''
<div liAccordion [closeOthers]="true" [destroyOnHide]="true" #accordion="liAccordion">
  <div liAccordionItem="first" #first="liAccordionItem" [collapsed]="false">
    <h2 liAccordionHeader>
      <button liAccordionButton>Primeiro</button>
    </h2>
    <div liAccordionCollapse>
      <template liAccordionBody>
        <div liAccordionBody>Conteúdo do primeiro item</div>
      </template>
    </div>
  </div>
</div>''';

  static const String collapseApiSnippet = '''
<div [liCollapse]="isCollapsed">
  <div class="border rounded p-3">Conteúdo colapsável</div>
</div>''';

  final DemoI18nService i18n;

  /// Estado do item do exemplo de acessibilidade do li-accordion.
  bool a11yItemExpanded = false;

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('button[aria-expanded]', 'o cabeçalho é um botão com aria-expanded e aria-controls apontando para o painel.',
        'the header is a button with aria-expanded and aria-controls pointing to the panel.'),
    DemoA11yItem('role="region"', 'o painel do li-accordion-item é uma região nomeada pelo botão (aria-labelledby).',
        'the li-accordion-item panel is a region named by its button (aria-labelledby).'),
    DemoA11yItem('[liAccordionToggle]', 'fora de um <button> ganha role="button", tabindex="0" e aria-disabled quando desabilitado.',
        'outside a <button> it gets role="button", tabindex="0" and aria-disabled when disabled.'),
    DemoA11yItem('role="heading" + aria-level', '[liAccordionHeader] fora de h1–h6 anuncia o nível (2 por padrão).',
        '[liAccordionHeader] outside h1–h6 announces the level (2 by default).'),
    DemoA11yItem('[liCollapseToggle]', 'link ou div vira botão: role="button", tabindex quando preciso, aria-expanded e aria-controls.',
        'a link or div becomes a button: role="button", tabindex when needed, aria-expanded and aria-controls.'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('Tab', 'Vai de um cabeçalho ao próximo (e ao conteúdo aberto).',
        'Moves from one header to the next (and into the open content).'),
    DemoA11yKey('Enter / Espaço', 'Abre ou fecha a seção — também em [liAccordionToggle] e [liCollapseToggle] fora de <button>.',
        'Opens or closes the section — also on [liAccordionToggle] and [liCollapseToggle] outside a <button>.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('ariaLevel', 'no [liAccordionHeader]: nível do título quando o elemento não é h1–h6.',
        'on [liAccordionHeader]: heading level when the element is not h1–h6.'),
  ];
  Messages get t => i18n.t;

  String get initialAccordionEventLog => t.pages.accordion.idle;
  String accordionEventLog = '';
  String declarativeAccordionEventLog = '';
  bool standaloneCollapsed = true;

  void onAccordionStateChange(String label, bool expanded) {
    accordionEventLog =
        '$label: ${expanded ? t.pages.accordion.expandedState : t.pages.accordion.collapsedState}.';
  }

  void onDeclarativeAccordionEvent(String eventName, String itemId) {
    declarativeAccordionEventLog = '$itemId: $eventName.';
  }

  void toggleStandaloneCollapse() {
    standaloneCollapsed = !standaloneCollapsed;
  }
}
