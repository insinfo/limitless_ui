import 'package:limitless_ui_example/limitless_ui_example.dart';
import 'package:ngrouter/ngrouter.dart';

/// Uma linha da tabela-resumo: componente, padrão APG, teclado e página.
class DemoA11yResumo {
  const DemoA11yResumo(
    this.componente,
    this.padraoPt,
    this.padraoEn,
    this.tecladoPt,
    this.tecladoEn,
    this.caminho,
  );

  /// Seletor ou nome do componente: `li-select`, `liDropdown`.
  final String componente;
  final String padraoPt;
  final String padraoEn;
  final String tecladoPt;
  final String tecladoEn;

  /// Caminho da página do componente no exemplo, sem a barra inicial.
  final String caminho;

  String get url => '/$caminho';
}

/// Um padrão comum da biblioteca, com o título e o texto nos dois idiomas.
class DemoA11yPadrao {
  const DemoA11yPadrao(this.tituloPt, this.tituloEn, this.textoPt, this.textoEn);

  final String tituloPt;
  final String tituloEn;
  final String textoPt;
  final String textoEn;
}

/// Visão geral de acessibilidade: normas, padrões comuns, idioma dos textos
/// de leitor de tela e a tabela-resumo por componente.
///
/// A demonstração de idioma troca `LiLocale.defaultLocale` de verdade, para
/// ouvir o `SweetAlert` e o `LiSimpleLoading` nos dois idiomas; ao sair da
/// página o valor anterior é restaurado.
@Component(
  selector: 'accessibility-page',
  templateUrl: 'accessibility_page.html',
  styleUrls: ['accessibility_page.css'],
  directives: [
    coreDirectives,
    RouterLink,
    DemoPageBreadcrumbComponent,
    LiPaginationComponent,
  ],
)
class AccessibilityPageComponent implements OnDestroy {
  AccessibilityPageComponent(this.i18n) : _localeAnterior = LiLocale.defaultLocale;

  final DemoI18nService i18n;
  final String _localeAnterior;

  bool get isPt => i18n.isPortuguese;

  /// Idioma escolhido na demonstração; espelha `LiLocale.defaultLocale`.
  String get localeGlobal => LiLocale.defaultLocale;

  bool get globalEmIngles => LiLocale.isEnglish();

  LiA11yTexts get textos => LiA11yTexts.of();

  /// Página atual do `li-pagination` da demonstração de `locale`.
  int paginaDemo = 2;

  void usarLocaleGlobal(String locale) {
    LiLocale.defaultLocale = locale;
  }

  void abrirAlertaDemo() {
    SweetAlert.show(
      title: globalEmIngles ? 'Language test' : 'Teste de idioma',
      message: globalEmIngles
          ? 'Move to the × button: it is read as "Close".'
          : 'Vá até o botão ×: ele é lido como "Fechar".',
      showCloseButton: true,
    );
  }

  void mostrarCortinaDemo() {
    final loading = LiSimpleLoading();
    loading.show();
    Future<void>.delayed(const Duration(seconds: 2), loading.hide);
  }

  @override
  void ngOnDestroy() {
    LiLocale.defaultLocale = _localeAnterior;
  }

  static const List<DemoA11yPadrao> padroes = <DemoA11yPadrao>[
    DemoA11yPadrao(
      'Nome e descrição ligados por id',
      'Name and description linked by id',
      'Mensagens de erro, de sucesso e de ajuda dos campos têm id estável e entram no aria-describedby do controle enquanto estão na tela, antes dos ids da entrada describedBy; aria-invalid acompanha o erro. Internamente, liJoinDescribedBy, liAddDescribedBy e liRemoveDescribedBy (lib/src/core/aria.dart) somam ids sem apagar os que a página já tinha.',
      'Error, valid and helper messages of the fields have stable ids and join the control\'s aria-describedby while on screen, before the ids of the describedBy input; aria-invalid follows the error. Internally, liJoinDescribedBy, liAddDescribedBy and liRemoveDescribedBy (lib/src/core/aria.dart) add ids without erasing the ones the page already had.',
    ),
    DemoA11yPadrao(
      'Foco preso só onde é modal',
      'Focus trapped only where it is modal',
      'li-modal, li-offcanvas com backdrop, SweetAlert, LiSimpleDialog e os painéis dos pickers prendem Tab e Shift+Tab (liTabbableElements) e devolvem o foco a quem abriu. Popover, tooltip e menus não prendem: fecham quando o foco sai.',
      'li-modal, li-offcanvas with a backdrop, SweetAlert, LiSimpleDialog and the picker panels trap Tab and Shift+Tab (liTabbableElements) and give the focus back to the opener. Popovers, tooltips and menus do not trap: they close when the focus leaves.',
    ),
    DemoA11yPadrao(
      'Esc fecha uma camada só',
      'Escape closes one layer only',
      'Overlays escutam o Esc no window, em captura (liListenKeydownFirst), e respeitam defaultPrevented: um Esc num menu, tooltip ou offcanvas aberto dentro de um modal fecha só ele.',
      'Overlays listen to Escape on the window, in the capture phase (liListenKeydownFirst), and honour defaultPrevented: Escape in a menu, tooltip or offcanvas opened inside a modal closes only that one.',
    ),
    DemoA11yPadrao(
      'Regiões vivas',
      'Live regions',
      'Cortina de carregamento, toasts, LiTargetAlert, popovers de recusa, datatable (carregando, sem registros), typeahead e tag filter (contagem de resultados) e file upload (arquivo adicionado, recusado, removido) anunciam por role="status" (educado) ou role="alert" (urgente: erro e aviso).',
      'The loading curtain, toasts, LiTargetAlert, refusal popovers, the datatable (loading, no records), typeahead and tag filter (result count) and file upload (file added, rejected, removed) announce through role="status" (polite) or role="alert" (urgent: errors and warnings).',
    ),
    DemoA11yPadrao(
      'Foco visível e alvo de toque',
      'Visible focus and target size',
      'Onde a biblioteca removia o outline, o foco por teclado (:focus-visible) passa a desenhar o anel do tema (--focus-ring-color, --focus-ring-box-shadow). Controles próprios pequenos (handle do slider) ganham área de toque de 24×24 px sem mudar o desenho.',
      'Where the library removed the outline, keyboard focus (:focus-visible) now draws the theme ring (--focus-ring-color, --focus-ring-box-shadow). Small custom controls (the slider handle) get a 24×24 px hit area without changing the drawing.',
    ),
    DemoA11yPadrao(
      'Movimento',
      'Motion',
      'O li-carousel com autoPlay mostra um botão Pausar/Reproduzir, pausa ao receber foco e, com prefers-reduced-motion, começa parado e sem transição (WCAG 2.2.2). Toasts que somem sozinhos pausam com o mouse em cima ou o foco dentro (WCAG 2.2.1).',
      'li-carousel with autoPlay shows a Pause/Play button, pauses on focus and, with prefers-reduced-motion, starts paused and without transitions (WCAG 2.2.2). Toasts that disappear on their own pause while hovered or focused (WCAG 2.2.1).',
    ),
  ];

  static const List<DemoA11yResumo> resumo = <DemoA11yResumo>[
    DemoA11yResumo('li-input, li-password-input', 'Campo com rótulo e descrição', 'Field with label and description', 'Tab; botão do olho com Enter/Espaço', 'Tab; eye button with Enter/Space', 'inputs'),
    DemoA11yResumo('li-select', 'Select-only combobox', 'Select-only combobox', 'Setas, Home/End, digitar, Enter/Espaço/F4/Alt+↓ abrem, Esc, Delete limpa', 'Arrows, Home/End, type-ahead, Enter/Space/F4/Alt+↓ open, Escape, Delete clears', 'select'),
    DemoA11yResumo('li-multi-select', 'Combobox + listbox múltipla', 'Combobox + multi-select listbox', 'Setas, Home/End, Espaço/Enter marcam, Esc/Tab fecham, Delete limpa', 'Arrows, Home/End, Space/Enter toggle, Escape/Tab close, Delete clears', 'multi-select'),
    DemoA11yResumo('li-checkbox, li-radio-group, li-toggle', 'Checkbox, Radio group, Switch', 'Checkbox, Radio group, Switch', 'Espaço; setas no grupo de rádio', 'Space; arrows in the radio group', 'selection-controls'),
    DemoA11yResumo('li-typeahead', 'Combobox com autocompletar', 'Autocomplete combobox', 'Setas, Enter escolhe, Esc fecha', 'Arrows, Enter picks, Escape closes', 'typeahead'),
    DemoA11yResumo('li-currency-input', 'Campo de texto', 'Text field', 'Tab', 'Tab', 'currency'),
    DemoA11yResumo('li-slider', 'Slider (multi-thumb)', 'Slider (multi-thumb)', 'Setas, PageUp/PageDown, Home/End', 'Arrows, PageUp/PageDown, Home/End', 'slider'),
    DemoA11yResumo('li-rating', 'Slider', 'Slider', 'Setas, Home/End', 'Arrows, Home/End', 'rating'),
    DemoA11yResumo('li-datatable', 'Table com ordenação', 'Sortable table', 'Tab nos cabeçalhos ordenáveis, Enter/Espaço ordenam; Espaço nos checkboxes', 'Tab to sortable headers, Enter/Space sort; Space on the checkboxes', 'datatable'),
    DemoA11yResumo('li-datatable-select', 'Combobox que abre diálogo', 'Combobox opening a dialog', 'Enter/Espaço abrem, Esc fecha', 'Enter/Space open, Escape closes', 'datatable-select'),
    DemoA11yResumo('li-date-picker, li-date-range-picker', 'Date picker dialog', 'Date picker dialog', 'Setas (dia/semana), Home/End, PageUp/PageDown (mês; Shift = ano), Enter, Esc', 'Arrows (day/week), Home/End, PageUp/PageDown (month; Shift = year), Enter, Escape', 'date-picker'),
    DemoA11yResumo('li-time-picker', 'Spinbutton', 'Spinbutton', 'Setas ±1, PageUp/PageDown ±3 h / ±5 min, Home/End', 'Arrows ±1, PageUp/PageDown ±3 h / ±5 min, Home/End', 'time-picker'),
    DemoA11yResumo('li-color-picker', 'Diálogo com sliders', 'Dialog with sliders', 'Setas ±1, PageUp/PageDown ±10, Home/End; Enter/Espaço nas amostras', 'Arrows ±1, PageUp/PageDown ±10, Home/End; Enter/Space on swatches', 'color-picker'),
    DemoA11yResumo('li-file-upload', 'Botão + região viva', 'Button + live region', 'Enter/Espaço na área de soltar vazia; Tab nos botões de cada arquivo', 'Enter/Space on the empty drop area; Tab to each file\'s buttons', 'file-upload'),
    DemoA11yResumo('li-tag-filter, li-tag-manager, li-tag-editor', 'Combobox + listbox; checkbox', 'Combobox + listbox; checkbox', 'Setas, Home/End, Enter alterna, Backspace/Delete removem', 'Arrows, Home/End, Enter toggles, Backspace/Delete remove', 'work-queue'),
    DemoA11yResumo('li-tabs (li-tabsx), liNav', 'Tabs', 'Tabs', 'Setas, Home/End, Enter/Espaço (ativação manual)', 'Arrows, Home/End, Enter/Space (manual activation)', 'tabs'),
    DemoA11yResumo('li-accordion, liCollapseToggle', 'Accordion, Disclosure', 'Accordion, Disclosure', 'Enter/Espaço', 'Enter/Space', 'accordion'),
    DemoA11yResumo('li-treeview, li-treeview-select', 'Tree view', 'Tree view', 'Setas, Home/End, Enter/Espaço, *', 'Arrows, Home/End, Enter/Space, *', 'treeview'),
    DemoA11yResumo('li-modal', 'Dialog (modal)', 'Dialog (modal)', 'Tab preso, Esc fecha', 'Tab trapped, Escape closes', 'modal'),
    DemoA11yResumo('li-offcanvas', 'Dialog (modal com backdrop)', 'Dialog (modal with backdrop)', 'Tab preso com backdrop, Esc fecha o do topo', 'Tab trapped with a backdrop, Escape closes the topmost', 'offcanvas'),
    DemoA11yResumo('liDropdown, li-dropdown-menu', 'Disclosure (botão que mostra lista)', 'Disclosure (button showing a list)', 'Enter/Espaço/↓ abrem, setas, Home/End, Tab, Esc devolve o foco', 'Enter/Space/↓ open, arrows, Home/End, Tab, Escape returns focus', 'dropdown'),
    DemoA11yResumo('li-pagination', 'Navigation landmark', 'Navigation landmark', 'Tab, Enter', 'Tab, Enter', 'pagination'),
    DemoA11yResumo('li-breadcrumb, li-page-header', 'Breadcrumb', 'Breadcrumb', 'Tab, Enter', 'Tab, Enter', 'breadcrumbs'),
    DemoA11yResumo('li-carousel', 'Carousel (com controle de rotação)', 'Carousel (with rotation control)', 'Setas, Home/End, botão Pausar/Reproduzir', 'Arrows, Home/End, Pause/Play button', 'carousel'),
    DemoA11yResumo('li-wizard', 'Lista de etapas + status', 'Step list + status', 'Tab, Enter nas etapas alcançáveis', 'Tab, Enter on reachable steps', 'wizard'),
    DemoA11yResumo('li-fab', 'Disclosure', 'Disclosure', 'Enter/Espaço, Esc fecha', 'Enter/Space, Escape closes', 'fab'),
    DemoA11yResumo('li-button, li-button-toggle-group', 'Button, Toggle button', 'Button, Toggle button', 'Enter/Espaço', 'Enter/Space', 'button'),
    DemoA11yResumo('li-progress-bar', 'Progressbar', 'Progressbar', '—', '—', 'progress'),
    DemoA11yResumo('li-timeline', 'Lista', 'List', '—', '—', 'timeline'),
    DemoA11yResumo('liScrollspy', 'Navegação com aria-current', 'Navigation with aria-current', 'Tab, Enter', 'Tab, Enter', 'scrollspy'),
    DemoA11yResumo('li-alert, li-toast, notification toast', 'Alert, Status', 'Alert, Status', 'Tab até o botão Fechar', 'Tab to the Close button', 'alerts'),
    DemoA11yResumo('LiTargetAlert', 'Alert sobre área inerte', 'Alert over an inert area', 'Tab nos botões do painel', 'Tab to the panel buttons', 'target-alert'),
    DemoA11yResumo('liTooltip, li-popover', 'Tooltip; Dialog não modal', 'Tooltip; Non-modal dialog', 'Foco mostra, Esc fecha', 'Focus shows, Escape closes', 'tooltip'),
    DemoA11yResumo('SweetAlert, SweetAlertPopover', 'Alert dialog; Alert', 'Alert dialog; Alert', 'Tab preso, Enter confirma, Esc fecha o de cima', 'Tab trapped, Enter confirms, Escape closes the topmost', 'sweet-alert'),
    DemoA11yResumo('LiSimpleLoading, LiSimpleDialog, LiSimplePopover', 'Status; Alert dialog; Alert', 'Status; Alert dialog; Alert', 'Tab preso no diálogo, Esc', 'Tab trapped in the dialog, Escape', 'helpers'),
    DemoA11yResumo('li-pdf-viewer', 'Região rolável nomeada', 'Named scrollable region', 'PageUp/PageDown e setas trocam página', 'PageUp/PageDown and arrows change page', 'pdf-viewer'),
    DemoA11yResumo('li-quill-text-editor', 'Toolbar + textbox multilinha', 'Toolbar + multiline textbox', 'Tab na toolbar e depois no texto', 'Tab through the toolbar, then into the text', 'quill-text-editor'),
    DemoA11yResumo('li-highlight', 'Região rolável nomeada', 'Named scrollable region', 'Tab, setas rolam', 'Tab, arrows scroll', 'highlight'),
    DemoA11yResumo('liEditableText, liOnlyNumber, máscaras', 'Textbox; campo numérico', 'Textbox; numeric field', 'Enter confirma; Esc confirma ou cancela (opção)', 'Enter confirms; Escape confirms or cancels (option)', 'inputs'),
  ];
}
