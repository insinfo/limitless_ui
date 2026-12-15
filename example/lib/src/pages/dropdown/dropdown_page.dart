import 'package:limitless_ui_example/limitless_ui_example.dart';

class DropdownOrgDemoEntry {
  const DropdownOrgDemoEntry(this.name, this.id);

  final String name;
  final String id;
}

@Component(
  selector: 'dropdown-page',
  templateUrl: 'dropdown_page.html',
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiDropdownDirective,
    LiDropdownAnchorDirective,
    LiDropdownToggleDirective,
    LiDropdownMenuDirective,
    LiDropdownMenuComponent,
    LiDropdownSubmenuDirective,
    LiDropdownSubmenuToggleDirective,
    LiDropdownSubmenuMenuDirective,
    LiDropdownItemDirective,
    LiDropdownButtonItemDirective,
    LiDropdownMenuPositionDirective,
    DemoA11yCardComponent,
  ],
)
class DropdownPageComponent {
  DropdownPageComponent(this.i18n) {
    dropdownState = waitingState;
  }

  static const String basicApiSnippet = '''
<div liDropdown>
  <button liDropdownToggle>Actions</button>
  <div liDropdownMenu>
    <button liDropdownItem>View details</button>
    <button liDropdownItem>Archive</button>
  </div>
</div>''';

  static const String bodyApiSnippet = '''
<div liDropdown autoClose="inside" container="body">
  <button liDropdownToggle>Open on body</button>
  <div liDropdownMenu>
    <button liDropdownItem>Item 1</button>
    <button liDropdownItem [disabled]="true">Disabled</button>
  </div>
</div>''';

  static const String manualApiSnippet = '''
<div liDropdown #drop="liDropdown" [autoClose]="false">
  <button liDropdownAnchor>Anchor only</button>
  <button type="button" (click)="drop.toggle()">Toggle by API</button>
  <div liDropdownMenu>
    <button liDropdownItem (click)="drop.close()">Close</button>
  </div>
</div>''';

  static const String compactMenuApiSnippet = '''
<li-dropdown-menu
  [options]="primaryOptions"
  triggerLabel="Filters"
  triggerIconClass="ph-funnel"
  container="inline"
  [adaptToViewport]="true"
  [closeOtherMenusOnOpen]="false"
  (valueChange)="onCompactMenuAction(\$event)">
</li-dropdown-menu>

<li-dropdown-menu
  [options]="secondaryOptions"
  triggerLabel="Columns"
  triggerIconClass="ph-sliders-horizontal"
  container="inline"
  [closeOtherMenusOnOpen]="false"
  (valueChange)="onCompactMenuAction(\$event)">
</li-dropdown-menu>''';

  static const String mobileMenuApiSnippet = '''
<li-dropdown-menu
  [options]="longActionOptions"
  triggerLabel="Mobile modal"
  triggerIconClass="ph-list"
  mobilePresentation="modal"
  mobileBreakpoint="575.98px"
  mobileMenuTitle="Choose an option"
  menuMaxHeight="22rem"
  (valueChange)="onCompactMenuAction(\$event)">
</li-dropdown-menu>

<li-dropdown-menu
  [options]="longActionOptions"
  triggerLabel="Bottom sheet"
  triggerIconClass="ph-rows"
  mobilePresentation="sheet"
  mobileBreakpoint="575.98px"
  mobileMenuTitle="Choose an option"
  menuMaxHeight="70vh"
  (valueChange)="onCompactMenuAction(\$event)">
</li-dropdown-menu>''';

  static const String submenuApiSnippet = '''
<div liDropdown>
  <button liDropdownToggle>Conta</button>
  <div class="dropdown-menu-end" liDropdownMenu>
    <button liDropdownItem>Seu CGM: 140050</button>

    <div liDropdownSubmenu #themeSubmenu="liDropdownSubmenu" placement="start">
      <button liDropdownItem liDropdownSubmenuToggle>
        Tema
      </button>

      <div liDropdownSubmenuMenu>
        <button liDropdownItem>Tema claro</button>
        <button liDropdownItem>Tema escuro</button>
      </div>
    </div>
  </div>
</div>''';

  static const String navbarNoCaretApiSnippet = '''
<div liDropdown class="nav-item">
  <a class="nav-link" href="" liDropdownToggle liDropdownShowCaret="false">
    Conta
  </a>

  <div class="dropdown-menu-end" liDropdownMenu>
    <button liDropdownItem>Perfil</button>
    <button liDropdownItem>Cobranca</button>
  </div>
</div>''';

  static const String edgeNavbarApiSnippet = '''
<div class="d-flex justify-content-end rounded-3 border px-3 py-2">
  <div liDropdown
       placement="bottom-start bottom-end top-start top-end"
       display="dynamic"
       container="body"
       dropdownClass="org-switcher-dropdown-wrapper">
    <button type="button"
            class="navbar-nav-link rounded-pill cursor-pointer p-0 border-0 bg-transparent"
            liDropdownToggle
            liDropdownShowCaret="false">
      <span class="badge bg-yellow text-black d-inline-flex align-items-center gap-1"
            style="max-width: 11.25rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">
        <span style="min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;">Gerência de Sistemas e Soluções Tecnológicas</span>
        <span>-</span>
        <span>1235</span>
      </span>
    </button>

    <div class="dropdown-menu" liDropdownMenu
         style="width: max-content; min-width: 18rem; max-width: min(34rem, calc(100vw - 1rem));">
      <button type="button" liDropdownItem
              style="display: flex; align-items: baseline; gap: 0.25rem; max-width: 100%; white-space: normal; line-height: 1.25;">
        <span style="min-width: 0; overflow-wrap: anywhere;">Secretaria de Desenvolvimento e Assistência Social</span>
        <span style="flex: 0 0 auto;">- 574</span>
      </button>
    </div>
  </div>
</div>''';

  static const String automationHooksSnippet = '''
await clickFirstVisible(page, '[aria-label="compact-filters"]');
await clickFirstVisible(
  page,
  '[data-label="li_dm_item"][data-value="pending"]',
);
await waitForAttributeMatching(
  page,
  '[data-label="li_dd_compact_state"]',
  'data-value',
  (value) => value != null && value.contains('pending'),
);''';

  final DemoI18nService i18n;
  bool get _isPt => i18n.isPortuguese;

  /// Idioma do exemplo vivo do card de acessibilidade.
  String a11yLocale = 'pt_BR';
  String a11yLastAction = '-';

  /// Mostra que o foco voltou ao gatilho depois de ativar um item (dev.52).
  String a11yLastFocus = '-';
  String a11yMenuValue = 'all';

  /// Zera o indicador de foco: se ele voltar a "liDropdownToggle" depois do
  /// clique ou do Enter, o foco foi devolvido ao gatilho.
  void onA11yAction(String action) {
    a11yLastAction = action;
    a11yLastFocus = '-';
  }

  static const List<LiDropdownMenuOption> a11yMenuOptions =
      <LiDropdownMenuOption>[
    LiDropdownMenuOption(value: 'all', label: 'Todos / All'),
    LiDropdownMenuOption(value: 'mine', label: 'Meus / Mine'),
    LiDropdownMenuOption(
        value: 'archived', label: 'Arquivados / Archived', disabled: true),
  ];

  static const String a11yNotePt =
      'Nenhum dos três usa role="menu": são listas de botões mostradas por um '
      'botão (disclosure). As setas são um atalho a mais; Tab percorre os '
      'itens, inclusive quando o menu é levado para o fim do body.';
  static const String a11yNoteEn =
      'None of the three uses role="menu": they are lists of buttons shown by '
      'a button (disclosure). The arrows are an extra shortcut; Tab walks '
      'through the items, even when the menu is moved to the end of the body.';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('aria-expanded', 'no gatilho: "true" com o menu aberto.',
        'on the toggle: "true" while the menu is open.'),
    DemoA11yItem('aria-controls', 'no gatilho: id do menu (gerado se faltar).',
        'on the toggle: id of the menu (generated when missing).'),
    DemoA11yItem('aria-disabled="true"',
        'em item desabilitado que não é <button> (link, div).',
        'on a disabled item that is not a <button> (link, div).'),
    DemoA11yItem('aria-label',
        'li-dropdown-menu só com ícone: "Mais opções" / "More options".',
        'icon-only li-dropdown-menu: "Mais opções" / "More options".'),
    DemoA11yItem('aria-current="true"',
        'li-dropdown-menu: na opção escolhida (value).',
        'li-dropdown-menu: on the chosen option (value).'),
    DemoA11yItem('role="dialog"',
        'li-dropdown-menu em mobilePresentation modal/sheet, rotulado pelo título.',
        'li-dropdown-menu in modal/sheet mobilePresentation, labelled by the title.'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('Enter / Espaço', 'Abre; li-dropdown-menu e liDropdownMenuPosition levam o foco ao primeiro item.',
        'Opens; li-dropdown-menu and liDropdownMenuPosition move the focus to the first item.'),
    DemoA11yKey('↓ / ↑', 'Abre no primeiro/último item e anda entre os itens.',
        'Opens on the first/last item and moves between the items.'),
    DemoA11yKey('Home / End', 'Primeiro / último item.', 'First / last item.'),
    DemoA11yKey('Tab', 'Percorre os itens; do último segue para depois do gatilho e fecha.',
        'Walks through the items; from the last one goes past the toggle and closes.'),
    DemoA11yKey('Shift+Tab', 'No primeiro item volta ao gatilho.',
        'On the first item goes back to the toggle.'),
    DemoA11yKey('Esc', 'Fecha e devolve o foco ao gatilho, sem fechar o modal em volta.',
        'Closes and gives the focus back to the toggle, without closing the enclosing modal.'),
    DemoA11yKey('Enter no item', 'Ativa o item e devolve o foco ao gatilho (dev.52).',
        'Activates the item and gives the focus back to the toggle (dev.52).'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'li-dropdown-menu: idioma dos textos de leitor de tela (pt_BR padrão; en*).',
        'li-dropdown-menu: language of the screen reader texts (pt_BR default; en*).'),
    DemoA11yItem('ariaLabel', 'li-dropdown-menu: nome do gatilho; vazio sem rótulo visível usa o locale.',
        'li-dropdown-menu: name of the trigger; empty without a visible label uses the locale.'),
    DemoA11yItem('mobileCloseButtonAriaLabel', 'li-dropdown-menu: agora vazio por padrão = "Fechar"/"Close".',
        'li-dropdown-menu: now empty by default = "Fechar"/"Close".'),
    DemoA11yItem('[attr.aria-label]', 'liDropdownToggle só com ícone: dê o nome no próprio botão.',
        'icon-only liDropdownToggle: name the button itself.'),
  ];

  static const List<LiDropdownMenuOption> _longActionOptionsPt =
      <LiDropdownMenuOption>[
    LiDropdownMenuOption(
      value: 'open',
      label: 'Abrir documento',
      iconClass: 'ph-file-text',
    ),
    LiDropdownMenuOption(
      value: 'sign',
      label: 'Assinar',
      iconClass: 'ph-signature',
    ),
    LiDropdownMenuOption(
      value: 'review',
      label: 'Enviar para revisão',
      iconClass: 'ph-eye',
    ),
    LiDropdownMenuOption(
      value: 'route',
      label: 'Encaminhar',
      iconClass: 'ph-share-fat',
    ),
    LiDropdownMenuOption(
      value: 'favorite',
      label: 'Favoritar',
      iconClass: 'ph-star',
    ),
    LiDropdownMenuOption(
      value: 'download',
      label: 'Baixar',
      iconClass: 'ph-download',
    ),
    LiDropdownMenuOption(
      value: 'print',
      label: 'Imprimir',
      iconClass: 'ph-printer',
    ),
    LiDropdownMenuOption(
      value: 'history',
      label: 'Ver histórico',
      iconClass: 'ph-clock-counter-clockwise',
    ),
    LiDropdownMenuOption(
      value: 'archive',
      label: 'Arquivar',
      iconClass: 'ph-archive',
    ),
    LiDropdownMenuOption(
      value: 'delete',
      label: 'Excluir',
      iconClass: 'ph-trash',
    ),
  ];

  static const List<LiDropdownMenuOption> _longActionOptionsEn =
      <LiDropdownMenuOption>[
    LiDropdownMenuOption(
      value: 'open',
      label: 'Open document',
      iconClass: 'ph-file-text',
    ),
    LiDropdownMenuOption(
      value: 'sign',
      label: 'Sign',
      iconClass: 'ph-signature',
    ),
    LiDropdownMenuOption(
      value: 'review',
      label: 'Send to review',
      iconClass: 'ph-eye',
    ),
    LiDropdownMenuOption(
      value: 'route',
      label: 'Route',
      iconClass: 'ph-share-fat',
    ),
    LiDropdownMenuOption(
      value: 'favorite',
      label: 'Favorite',
      iconClass: 'ph-star',
    ),
    LiDropdownMenuOption(
      value: 'download',
      label: 'Download',
      iconClass: 'ph-download',
    ),
    LiDropdownMenuOption(
      value: 'print',
      label: 'Print',
      iconClass: 'ph-printer',
    ),
    LiDropdownMenuOption(
      value: 'history',
      label: 'View history',
      iconClass: 'ph-clock-counter-clockwise',
    ),
    LiDropdownMenuOption(
      value: 'archive',
      label: 'Archive',
      iconClass: 'ph-archive',
    ),
    LiDropdownMenuOption(
      value: 'delete',
      label: 'Delete',
      iconClass: 'ph-trash',
    ),
  ];

  static const List<DropdownOrgDemoEntry> _orgDemoEntriesPt =
      <DropdownOrgDemoEntry>[
    DropdownOrgDemoEntry(
      'Secretaria de Desenvolvimento e Assistência Social',
      '574',
    ),
    DropdownOrgDemoEntry(
      'Departamento de Gerenciamento de Registros e Desenvolvimento de Pessoal',
      '637',
    ),
    DropdownOrgDemoEntry(
      'Núcleo de Baixas',
      '1191',
    ),
    DropdownOrgDemoEntry(
      'Gerência de Sistemas e Soluções Tecnológicas',
      '1235',
    ),
  ];

  static const List<DropdownOrgDemoEntry> _orgDemoEntriesEn =
      <DropdownOrgDemoEntry>[
    DropdownOrgDemoEntry(
      'Department of Social Development and Assistance',
      '574',
    ),
    DropdownOrgDemoEntry(
      'Department of Records Management and Staff Development',
      '637',
    ),
    DropdownOrgDemoEntry(
      'Clearance Unit',
      '1191',
    ),
    DropdownOrgDemoEntry(
      'Systems and Technology Solutions Management',
      '1235',
    ),
  ];

  String dropdownState = '';
  String compactMenuState = '';
  String submenuState = '';
  String selectedSubmenuTheme = 'light';
  bool showDemoStatusBar = true;

  List<LiDropdownMenuOption> get primaryCompactMenuOptions => _isPt
      ? const <LiDropdownMenuOption>[
          LiDropdownMenuOption(
            value: 'pending',
            label: 'Pendentes',
            description: 'Atalha o recorte principal',
            iconClass: 'ph-clock-countdown',
          ),
          LiDropdownMenuOption(
            value: 'review',
            label: 'Em revisão',
            description: 'Fluxos aguardando decisão',
            iconClass: 'ph-eye',
          ),
        ]
      : const <LiDropdownMenuOption>[
          LiDropdownMenuOption(
            value: 'pending',
            label: 'Pending',
            description: 'Shortcuts the main filter slice',
            iconClass: 'ph-clock-countdown',
          ),
          LiDropdownMenuOption(
            value: 'review',
            label: 'In review',
            description: 'Flows waiting for a decision',
            iconClass: 'ph-eye',
          ),
        ];

  List<LiDropdownMenuOption> get secondaryCompactMenuOptions => _isPt
      ? const <LiDropdownMenuOption>[
          LiDropdownMenuOption(
            value: 'owner',
            label: 'Responsável',
            description: 'Mostra a coluna de ownership',
            iconClass: 'ph-user-circle',
          ),
          LiDropdownMenuOption(
            value: 'deadline',
            label: 'Prazo',
            description: 'Mantém o SLA visível',
            iconClass: 'ph-calendar-blank',
          ),
        ]
      : const <LiDropdownMenuOption>[
          LiDropdownMenuOption(
            value: 'owner',
            label: 'Owner',
            description: 'Keeps the ownership column visible',
            iconClass: 'ph-user-circle',
          ),
          LiDropdownMenuOption(
            value: 'deadline',
            label: 'Deadline',
            description: 'Keeps the SLA visible',
            iconClass: 'ph-calendar-blank',
          ),
        ];

  List<LiDropdownMenuOption> get longActionOptions =>
      _isPt ? _longActionOptionsPt : _longActionOptionsEn;

  List<DropdownOrgDemoEntry> get orgDemoEntries =>
      _isPt ? _orgDemoEntriesPt : _orgDemoEntriesEn;

  String get pageTitle => _isPt ? 'Componentes' : 'Components';
  String get pageSubtitle => 'Dropdown';
  String get breadcrumb => _isPt
      ? 'Toggle, menu, itens e navegação por teclado'
      : 'Toggle, menu, items, and keyboard navigation';
  String get overviewIntro => _isPt
      ? 'O dropdown declarativo cobre abertura controlada, fechamento interno ou externo, navegação por setas, Home, End e suporte a container="body".'
      : 'The declarative dropdown covers controlled opening, inside or outside closing, arrow navigation, Home, End, and container="body" support.';
  String get descriptionBody => _isPt
      ? 'Use liDropdown no host, liDropdownToggle no gatilho, liDropdownMenu no menu e liDropdownItem nos itens focáveis.'
      : 'Use liDropdown on the host, liDropdownToggle on the trigger, liDropdownMenu on the menu, and liDropdownItem on focusable items.';
  List<String> get features => _isPt
      ? const <String>[
          'open(), close() e toggle() via API.',
          'autoClose com modos true, false, inside e outside.',
          'Posicionamento com Popper e fallback para navbar estática.',
        ]
      : const <String>[
          'open(), close(), and toggle() through the API.',
          'autoClose with true, false, inside, and outside modes.',
          'Positioning with Popper and fallback for static navbar usage.',
        ];
  List<String> get limits => _isPt
      ? const <String>[
          'O demo foca o comportamento estrutural do dropdown.',
          'Itens desabilitados saem da navegação por teclado.',
          'Menus muito complexos ainda podem pedir componentização própria.',
        ]
      : const <String>[
          'The demo focuses on the dropdown structural behavior.',
          'Disabled items are removed from keyboard navigation.',
          'Very complex menus may still require their own componentization.',
        ];
  String get defaultTitle => _isPt ? 'Dropdown padrão' : 'Default dropdown';
  String get defaultBody => _isPt
      ? 'Abertura simples com foco por teclado nos itens do menu.'
      : 'Simple opening with keyboard focus on menu items.';
  String get actionsButton => _isPt ? 'Ações' : 'Actions';
  String get viewDetailsLabel => _isPt ? 'Ver detalhes' : 'View details';
  String get duplicateLabel => _isPt ? 'Duplicar' : 'Duplicate';
  String get disabledActionLabel =>
      _isPt ? 'Ação desabilitada' : 'Disabled action';
  String get archiveLabel => _isPt ? 'Arquivar' : 'Archive';
  String get manualTitle =>
      _isPt ? 'Gatilhos manuais e customizados' : 'Manual and custom triggers';
  String get manualBody => _isPt
      ? 'A âncora visual pode ser separada do fluxo de toggle quando você quer controlar a abertura por API.'
      : 'The visual anchor can be separated from the toggle flow when you want to control opening through the API.';
  String get anchorOnlyLabel => _isPt ? 'Somente âncora' : 'Anchor only';
  String get toggleByApiLabel => _isPt ? 'Alternar por API' : 'Toggle by API';
  String get closeFromItemLabel =>
      _isPt ? 'Fechar pelo item' : 'Close from item';
  String get persistentMenuLabel =>
      _isPt ? 'Menu persistente' : 'Persistent menu';
  String get insideTitle => 'autoClose inside';
  String get insideBody => _isPt
      ? 'O menu abaixo ignora clique externo e só fecha quando o clique acontece dentro do próprio menu.'
      : 'The menu below ignores outside clicks and closes only when the click happens inside the menu itself.';
  String get insideCloseLabel => _isPt ? 'Fechar por dentro' : 'Inside close';
  String get saveLabel => _isPt ? 'Salvar' : 'Save';
  String get publishLabel => _isPt ? 'Publicar' : 'Publish';
  String get containerBodyTitle => _isPt ? 'Container body' : 'Container body';
  String get containerBodyText => _isPt
      ? 'Quando existe clipping local, o menu pode ser anexado diretamente ao body.'
      : 'When there is local clipping, the menu can be attached directly to the body.';
  String get openOnBodyLabel => _isPt ? 'Abrir no body' : 'Open on body';
  String get escapesClippingLabel =>
      _isPt ? 'Escapa do clipping local' : 'Escapes local clipping';
  String get usefulInCardsLabel =>
      _isPt ? 'Útil em cards e grids' : 'Useful in cards and grids';
  String get dropupTitle => 'Dropup';
  String get dropupBody => _isPt
      ? 'A primeira placement começando por top troca a classe do host para dropup.'
      : 'The first placement starting with top switches the host class to dropup.';
  String get dropupMenuLabel => _isPt ? 'Menu dropup' : 'Dropup menu';
  String get topAlignedLabel => _isPt ? 'Alinhado ao topo' : 'Top aligned';
  String get goodForFootersLabel =>
      _isPt ? 'Bom para rodapés compactos' : 'Good for tight footers';
  String get navbarTitle =>
      _isPt ? 'Exibição estática em navbar' : 'Static display in navbar';
  String get navbarBody => _isPt
      ? 'Dentro de navbar, o display padrão vira estático para preservar o comportamento responsivo. Use liDropdownShowCaret="false" quando quiser remover a seta padrão do toggle.'
      : 'Inside a navbar, the default display becomes static to preserve responsive behavior. Use liDropdownShowCaret="false" when you want to remove the default toggle caret.';
  String get compactMenuTitle =>
      _isPt ? 'li-dropdown-menu coexistindo' : 'Coexisting li-dropdown-menu';
  String get compactMenuBody => _isPt
      ? 'Por padrão, abrir um li-dropdown-menu fecha os demais. Aqui a flag closeOtherMenusOnOpen=false fica explícita para casos especiais, como filtros e colunas que precisam permanecer abertos ao mesmo tempo.'
      : 'By default, opening one li-dropdown-menu closes the others. Here closeOtherMenusOnOpen=false is explicit for special cases, such as filters and columns that must remain open at the same time.';
  String get compactMenuUseCase => _isPt
      ? 'Use isso com parcimônia: faz sentido para barras densas, submenus compostos e controles coordenados. Para headers comuns, mantenha o padrão.'
      : 'Use it sparingly: it makes sense for dense toolbars, composed submenus, and coordinated controls. For regular headers, keep the default behavior.';
  String get filtersMenuLabel => _isPt ? 'Filtros' : 'Filters';
  String get columnsMenuLabel => _isPt ? 'Colunas' : 'Columns';
  String get compactMenuStateTitle =>
      _isPt ? 'Última ação dos menus compactos' : 'Last compact menu action';
  String get compactMenuWaitingState => _isPt
      ? 'Menus compactos: aguardando interação'
      : 'Compact menus: waiting for interaction';
  String get mobileMenuTitle => _isPt
      ? 'Apresentação mobile do li-dropdown-menu'
      : 'li-dropdown-menu mobile presentation';
  String get mobileMenuBody => _isPt
      ? 'Quando o viewport fica estreito, o menu pode trocar o dropdown ancorado por modal centralizado ou bottom sheet. Neste demo o breakpoint é alto para visualizar o comportamento também no desktop.'
      : 'When the viewport gets narrow, the menu can swap the anchored dropdown for a centered modal or a bottom sheet. This demo uses a high breakpoint so the behavior is visible on desktop too.';
  String get mobileModalLabel => _isPt ? 'Modal mobile' : 'Mobile modal';
  String get mobileSheetLabel => _isPt ? 'Bottom sheet' : 'Bottom sheet';
  String get mobileMenuSelectionTitle =>
      _isPt ? 'Escolha uma ação' : 'Choose an action';
  String get navbarDropdownLabel =>
      _isPt ? 'Dropdown da navbar' : 'Navbar dropdown';
  String get edgeNavbarTitle =>
      _isPt ? 'Overlay na borda da navbar' : 'Navbar edge overlay';
  String get edgeNavbarBody => _isPt
      ? 'Este cenário replica um trigger compacto alinhado à direita, com badge truncado e menu longo anexado ao body. Neste demo, o dropdown prefere bottom-start para começar embaixo pela borda esquerda do trigger quando há espaço, mas ainda pode adaptar o placement para caber no viewport.'
      : 'This scenario mirrors a compact right-aligned trigger with a truncated badge and a long body-attached menu. In this demo, the dropdown prefers bottom-start so it begins below the trigger left edge when there is enough space, while still adapting the placement to fit the viewport.';
  String get edgeNavbarCurrentOrgName => _isPt
      ? 'Gerência de Sistemas e Soluções Tecnológicas'
      : 'Systems and Technology Solutions Management';
  String get edgeNavbarStateTitle =>
      _isPt ? 'Estado do switcher de setor' : 'Org switcher state';
  String get edgeNavbarWaitingState => _isPt
      ? 'Switcher: aguardando interação'
      : 'Switcher: waiting for interaction';
  String get edgeNavbarOpenedState => _isPt
      ? 'Switcher: menu aberto em overlay body.'
      : 'Switcher: menu open in body overlay.';
  String get edgeNavbarClosedState =>
      _isPt ? 'Switcher: menu fechado.' : 'Switcher: menu closed.';
  String get profileLabel => _isPt ? 'Perfil' : 'Profile';
  String get billingLabel => _isPt ? 'Cobrança' : 'Billing';
  String get submenuTitle =>
      _isPt ? 'Menu de usuário com submenu' : 'User menu with submenu';
  String get submenuBody => _isPt
      ? 'Este exemplo reproduz um menu de conta com submenu lateral usando as diretivas de submenu sobre a API declarativa de liDropdown.'
      : 'This example reproduces an account menu with a side submenu using the submenu directives on top of the declarative liDropdown API.';
  String get accountMenuLabel => _isPt ? 'Conta do usuário' : 'User account';
  String get demoUserName => 'Isaque Neves Sant\'Ana';
  String get userCgmLabel => _isPt ? 'Seu CGM: 140050' : 'Your CGM: 140050';
  String get loggedAsLabel => _isPt
      ? 'Logado como: Portal Integrado'
      : 'Logged in as: Integrated Portal';
  String get toggleStatusBarLabel =>
      _isPt ? 'Exibir Status bar' : 'Show status bar';
  String get themeMenuLabel => _isPt ? 'Tema' : 'Theme';
  String get lightThemeLabel => _isPt ? 'Tema claro' : 'Light theme';
  String get mediumThemeLabel => _isPt ? 'Tema médio' : 'Medium theme';
  String get darkThemeLabel => _isPt ? 'Tema escuro' : 'Dark theme';
  String get pinkThemeLabel => _isPt ? 'Tema rosa' : 'Pink theme';
  String get sessionIsolationLabel => _isPt
      ? 'Obs.: abas no mesmo perfil compartilham sessão. Para usuários diferentes simultâneos, use perfis separados ou janela anônima.'
      : 'Note: tabs in the same browser profile share the session. For simultaneous different users, use separate profiles or an incognito window.';
  String get signOutLabel => _isPt ? 'Sair' : 'Sign out';
  String get submenuStateTitle =>
      _isPt ? 'Estado do menu de usuário' : 'User menu state';
  String get submenuStateSummary {
    final themeLabel = switch (selectedSubmenuTheme) {
      'medium' => mediumThemeLabel,
      'dark' => darkThemeLabel,
      'pink' => pinkThemeLabel,
      _ => lightThemeLabel,
    };

    if (_isPt) {
      return 'Tema ativo: $themeLabel. Status bar: '
          '${showDemoStatusBar ? 'visível' : 'oculta'}. '
          '${submenuState.isEmpty ? 'Aguardando interação.' : submenuState}';
    }

    return 'Active theme: $themeLabel. Status bar: '
        '${showDemoStatusBar ? 'visible' : 'hidden'}. '
        '${submenuState.isEmpty ? 'Waiting for interaction.' : submenuState}';
  }

  String get currentStateTitle => _isPt ? 'Estado atual' : 'Current state';
  String get apiIntro => _isPt
      ? 'A API pública separa claramente host, âncora, toggle, menu, item navegável e agora também submenu reutilizável.'
      : 'The public API clearly separates host, anchor, toggle, menu, navigable item, and now also a reusable submenu layer.';
  List<String> get apiItems => _isPt
      ? const <String>[
          'liDropdown controla estado aberto, autoClose, placement e container.',
          'liDropdownAnchor fornece a âncora visual sem alternar o estado por clique.',
          'liDropdownToggle alterna o menu por clique e por teclado.',
          'liDropdownShowCaret permite ocultar a classe dropdown-toggle (e o caret ::after do tema) em gatilhos de avatar/navbar.',
          'liDropdownMenu recebe classes de menu e delega a navegação por teclado.',
          'liDropdownItem marca itens focáveis e retira itens desabilitados da rotação.',
          'liDropdownSubmenu, liDropdownSubmenuToggle e liDropdownSubmenuMenu permitem submenus reaproveitáveis sem fechar o dropdown pai ao acionar o toggle do submenu.',
          'Em overlays com container="body", o dropdown recalcula o posicionamento após o menu realmente ficar visível, evitando desalinhamento em gatilhos compactos da navbar com conteúdo longo.',
          'li-dropdown-menu usa listas de opções prontas, fecha outras instâncias por padrão, adapta a viewport por padrão, aceita menuMaxHeight e pode abrir como modal ou bottom sheet no mobile.',
        ]
      : const <String>[
          'liDropdown controls open state, autoClose, placement, and container.',
          'liDropdownAnchor provides the visual anchor without toggling the state on click.',
          'liDropdownToggle toggles the menu by click and keyboard.',
          'liDropdownShowCaret lets you hide the dropdown-toggle class (and the theme caret ::after) on avatar/navbar triggers.',
          'liDropdownMenu receives menu classes and delegates keyboard navigation.',
          'liDropdownItem marks focusable items and removes disabled items from rotation.',
          'liDropdownSubmenu, liDropdownSubmenuToggle, and liDropdownSubmenuMenu provide reusable submenus without collapsing the parent dropdown when the submenu toggle is activated.',
          'For body overlays, the dropdown recalculates positioning after the menu is actually visible, avoiding misalignment on compact navbar triggers with long content.',
          'li-dropdown-menu uses ready-made option lists, closes other instances by default, adapts to the viewport by default, accepts menuMaxHeight, and can open as a mobile modal or bottom sheet.',
        ];
  String get waitingState => _isPt
      ? 'Dropdown: aguardando interação'
      : 'Dropdown: waiting for interaction';
  String get openedState =>
      _isPt ? 'Dropdown: menu aberto' : 'Dropdown: menu open';
  String get closedState =>
      _isPt ? 'Dropdown: menu fechado' : 'Dropdown: menu closed';

  void onOpenChange(bool open) {
    dropdownState = open ? openedState : closedState;
  }

  void onOrgDemoOpenChange(bool open) {
    dropdownState = open ? edgeNavbarOpenedState : edgeNavbarClosedState;
  }

  void onCompactMenuAction(String value) {
    compactMenuState = _isPt
        ? 'Menus compactos: ação "$value" disparada.'
        : 'Compact menus: "$value" action fired.';
  }

  void toggleDemoStatusBar() {
    showDemoStatusBar = !showDemoStatusBar;
    submenuState = _isPt
        ? 'Status bar ${showDemoStatusBar ? 'ativada' : 'desativada'}.'
        : 'Status bar ${showDemoStatusBar ? 'enabled' : 'disabled'}.';
  }

  void onDemoThemeSelected(String value) {
    selectedSubmenuTheme = value;
    submenuState = _isPt
        ? 'Tema "$value" selecionado no submenu.'
        : 'Theme "$value" selected from the submenu.';
  }

  void onDemoSignOut() {
    submenuState =
        _isPt ? 'Ação de saída disparada.' : 'Sign out action triggered.';
  }
}
