import 'package:limitless_ui_example/limitless_ui_example.dart';
import 'package:ngrouter/ngrouter.dart';

@Component(
  selector: 'color-picker-page',
  templateUrl: 'color_picker_page.html',
  styleUrls: ['color_picker_page.css'],
  directives: [
    DemoA11yCardComponent,
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    LiHighlightComponent,
    LiColorPickerComponent,
    LiTabsComponent,
    LiTabxDirective,
    RouterLink,
  ],
  exports: [DemoRoutePaths],
)
class ColorPickerPageComponent {
  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('aria-haspopup="dialog" + aria-expanded', 'O botão diz que abre um diálogo e se ele está aberto; aria-controls aponta o painel.', 'The button says it opens a dialog and whether it is open; aria-controls points to the panel.'),
    DemoA11yItem('role="dialog"', 'O painel é um diálogo nomeado; modal só na apresentação móvel.', 'The panel is a named dialog; modal only in the mobile presentation.'),
    DemoA11yItem('role="button" + aria-pressed', 'Cada amostra da paleta é um botão com o código da cor e diz se é a cor atual.', 'Each palette swatch is a button with the color code and says whether it is the current color.'),
    DemoA11yItem('role="slider"', 'Matiz (0–359°), opacidade (0–100%) e a área de saturação/brilho são controles deslizantes.', 'Hue (0–359°), opacity (0–100%) and the saturation/brightness area are sliders.'),
    DemoA11yItem('aria-label', 'Campo de texto ("Código da cor") e "Limpar" têm nome.', 'Text field ("Color code") and "Clear" have a name.'),
  ];

  static const List<DemoA11yKey> a11yKeys = <DemoA11yKey>[
    DemoA11yKey('Enter / Espaço', 'No botão: abre, com o foco na cor atual. Na amostra: escolhe.', 'On the button: opens, with focus on the current color. On a swatch: picks it.'),
    DemoA11yKey('← → ↑ ↓', 'Nos controles deslizantes: ±1. Na área: ←/→ saturação, ↑/↓ brilho.', 'On the sliders: ±1. On the area: ←/→ saturation, ↑/↓ brightness.'),
    DemoA11yKey('PageUp / PageDown', '±10.', '±10.'),
    DemoA11yKey('Home / End', 'Mínimo / máximo.', 'Minimum / maximum.'),
    DemoA11yKey('Esc', 'Cancela, fecha e devolve o foco ao botão, sem fechar um li-modal atrás.', 'Cancels, closes and returns focus to the button, without closing a li-modal behind.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'Idioma dos nomes lidos (pt_BR padrão, en).', 'Language of the spoken names (pt_BR default, en).'),
    DemoA11yItem('describedBy / helperText / errorText', 'Ligados ao botão por aria-describedby.', 'Linked to the button through aria-describedby.'),
  ];

  /// Idioma do exemplo do card de acessibilidade.
  String a11yLocale = 'pt_BR';
  String? a11yColor = '#20bf7e';
  static const List<String> a11yPalette = <String>['#20bf7e', '#2196f3', '#f44336', '#ff9800'];

  @ViewChild('a11yPicker')
  LiColorPickerComponent? a11yPicker;

  bool get a11yIsPt => i18n.isPortuguese;

  String get a11yExpanded => (a11yPicker?.isOpen ?? false) ? 'true' : 'false';


  ColorPickerPageComponent(this.i18n);

  final DemoI18nService i18n;
  Messages get t => i18n.t;

  bool get isPt => i18n.isPortuguese;

  static const String basicUsageSnippet = '''
<li-color-picker
    [(ngModel)]="basicColor">
</li-color-picker>''';

  static const String paletteSnippet = '''
<li-color-picker
    [(ngModel)]="paletteColor"
    [showPalette]="true"
    [showSelectionPalette]="true"
    [palette]="limitlessPalette">
</li-color-picker>''';

  static const String eventsSnippet = '''
<li-color-picker
    [(ngModel)]="eventColor"
    [showAlpha]="true"
    [showPalette]="true"
    [showInput]="true"
    (pickerChange)="onPickerEvent('change', \$event)"
    (pickerHide)="onPickerEvent('hide', \$event)">
</li-color-picker>''';

  static const String automationHooksSnippet = '''
await clickFirstVisible(page, '[data-label="li_cp_trigger"]');
await clickVisibleAt(page, '[data-label="li_cp_swatch"]', 4);
await clickFirstVisible(page, '[data-label="li_cp_choose"]');
await waitForAttributeMatching(
  page,
  '[data-label="li_cp"]',
  'data-value',
  (value) => value != null && value.isNotEmpty,
);''';

  String? basicColor = '#20BF7E';
  String? customButtonsColor = '#20BF7E';
  String? emptyColor;
  String? hideButtonsColor = '#20BF7E';
  String? disabledColor = '#20BF7E';
  String? clickoutColor = '#20BF7E';
  String? initialColor = '#E63E3E';
  String? alphaColor = '#E63E3ECC';
  String? inputInitialColor = '#E63E3E';
  String? inputColor = '#E63E3E';
  String? clearSelectionColor = '#E63E3E';
  String? fullColor = '#E63E3ECC';
  String? paletteColor = '#27ADCA';
  String? paletteOnlyColor = '#27ADCA';
  String? selectionPaletteColor = '#27ADCA';
  String? paletteHideColor = '#27ADCA';
  String? hexColor = '#F75D1C';
  String? rgbColor = 'rgb(247, 93, 28)';
  String? nameColor = 'orangered';
  String? eventColor = '#45818E';
  String? flatColor = '#45818E';
  String? flatInputColor = '#45818E';
  String? flatPaletteColor = '#45818E';
  String? flatInitialColor = '#45818E';

  bool pickerEnabled = false;

  final List<String> limitlessPalette = const <String>[
    '#000000',
    '#444444',
    '#666666',
    '#999999',
    '#CCCCCC',
    '#EEEEEE',
    '#F3F3F3',
    '#FFFFFF',
    '#FF0000',
    '#FF9900',
    '#FFFF00',
    '#00FF00',
    '#00FFFF',
    '#0000FF',
    '#9900FF',
    '#FF00FF',
    '#F4CCCC',
    '#FCE5CD',
    '#FFF2CC',
    '#D9EAD3',
    '#D0E0E3',
    '#CFE2F3',
    '#D9D2E9',
    '#EAD1DC',
    '#EA9999',
    '#F9CB9C',
    '#FFE599',
    '#B6D7A8',
    '#A2C4C9',
    '#9FC5E8',
    '#B4A7D6',
    '#D5A6BD',
    '#E06666',
    '#F6B26B',
    '#FFD966',
    '#93C47D',
    '#76A5AF',
    '#6FA8DC',
    '#8E7CC3',
    '#C27BA0',
    '#CC0000',
    '#E69138',
    '#F1C232',
    '#6AA84F',
    '#45818E',
    '#3D85C6',
    '#674EA7',
    '#A64D79',
    '#990000',
    '#B45F06',
    '#BF9000',
    '#38761D',
    '#134F5C',
    '#0B5394',
    '#351C75',
    '#741B47',
    '#660000',
    '#783F04',
    '#7F6000',
    '#274E13',
    '#0C343D',
    '#073763',
    '#20124D',
    '#4C1130',
  ];

  final Map<String, String> eventResults = <String, String>{
    'change': '-',
    'hide': '-',
    'dragstart': '-',
    'move': '-',
    'show': '-',
    'dragstop': '-',
  };

  String get title => isPt ? 'Seletores - ' : 'Pickers - ';
  String get subtitle => isPt ? 'Cor' : 'Color';
  String get breadcrumb => isPt ? 'Seletor de cores' : 'Color picker';
  String get overviewIntro => isPt
      ? 'A página reúne os principais modos do color picker: uso básico, botões customizados, paletas, formatos, eventos e flat mode.'
      : 'This page brings together the main color picker modes: basic usage, custom buttons, palettes, formats, events, and flat mode.';
  String get apiIntro => isPt
      ? 'A API principal fica concentrada em `[(ngModel)]`, recursos visuais opcionais e eventos do picker.'
      : 'The main API is centered around `[(ngModel)]`, optional visual features, and picker events.';
  String get mainInputsTitle => isPt ? 'Entradas principais' : 'Main inputs';
  String get snippetsTitle => isPt ? 'Snippets rápidos' : 'Quick snippets';
  String get basicSnippetTitle => isPt ? 'Uso básico' : 'Basic usage';
  String get paletteSnippetTitle =>
      isPt ? 'Paleta e seleção' : 'Palette and selection';
  String get eventsSnippetTitle => isPt ? 'Eventos' : 'Events';

  String get enableLabel => isPt ? 'Habilitar' : 'Enable';

  String get emptyLabel => isPt ? 'Sem cor selecionada' : 'No color selected';

  String formatValue(String? value) =>
      value == null || value.isEmpty ? emptyLabel : value;

  void onPickerEvent(String key, LiColorPickerEvent event) {
    final value =
        event.value == null || event.value!.isEmpty ? emptyLabel : event.value!;
    eventResults[key] = '${event.source}: $value';
  }
}
