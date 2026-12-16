import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'multi-select-page',
  templateUrl: 'multi_select_page.html',
  styleUrls: ['multi_select_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    DemoA11yCardComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiMultiOptionComponent,
    LiMultiSelectComponent,
  ],
)
class MultiSelectPageComponent {
  MultiSelectPageComponent(this.i18n);

  static const String apiSnippet = '''
<li-multi-select
  [dataSource]="channelOptions"
  labelKey="label"
  valueKey="id"
  [(ngModel)]="selectedChannels">
</li-multi-select>''';

  static const String notesSnippet = '''
// Bom: opções criadas uma única vez
late final List<Map<String, dynamic>> channelOptions;

// O ngModel muda, mas o dataSource continua estável
List<dynamic> selectedChannels = <dynamic>['email', 'push'];''';

  static const String compareWithSnippet = '''
<li-multi-select
  [dataSource]="people"
  labelKey="name"
  [compareWith]="comparePersonById"
  [(ngModel)]="selectedPeople">
</li-multi-select>''';

  static const String modelChangeSnippet = '''
<li-multi-select
  [dataSource]="people"
  labelKey="name"
  valueKey="id"
  [(ngModel)]="selectedPeopleIds"
  (modelChange)="onSelectedPeopleModelsChange(\$event)">
</li-multi-select>''';

  static const String userValueChangeSnippet = '''
<li-multi-select
  [dataSource]="channelOptions"
  labelKey="label"
  valueKey="id"
  [(ngModel)]="selectedChannels"
  (currentValueChange)="syncSelectedChannels(\$event)"
  (userValueChange)="reloadAfterUserChannelChange(\$event)">
</li-multi-select>''';

  static const String automationHooksSnippet = '''
await clickFirstVisible(page, '[data-label="li_ms_toggle"]');
await clickFirstVisible(
  page,
  '[data-label^="li_ms_item_"][data-value="sms"]',
);
await waitForAttributeMatching(
  page,
  '[data-label="li_ms"]',
  'data-value',
  (value) => (value ?? '').split(',').contains('sms'),
);''';

  static const String validationSnippet = '''
<li-multi-select
  [dataSource]="channelOptions"
  labelKey="label"
  valueKey="id"
  [liRules]="[
    LiRule.custom((value) =>
      value is Iterable && value.length >= 2
        ? null
        : 'Selecione ao menos 2 canais.')
  ]"
  liValidationMode="submitted"
  [(ngModel)]="selectedChannels">
</li-multi-select>''';

  static const String nameAutofillSnippet = '''
<!-- label for + inputId -->
<label class="form-label" for="canais">Canais</label>
<li-multi-select inputId="canais"
  [dataSource]="canais" labelKey="label" valueKey="id"
  [(ngModel)]="canaisEscolhidos">
</li-multi-select>

<!-- ariaLabelledBy + autocomplete: o município preenchido
     pelo navegador é acrescentado à seleção -->
<span id="municipios-rotulo">Municípios atendidos</span>
<li-multi-select ariaLabelledBy="municipios-rotulo"
  autocomplete="address-level2"
  [dataSource]="municipios" labelKey="label" valueKey="id"
  [(ngModel)]="municipiosAtendidos">
</li-multi-select>

<!-- ariaLabel: só quando não há texto visível -->
<li-multi-select ariaLabel="Filtrar por canal"
  [dataSource]="canais" labelKey="label" valueKey="id"
  [(ngModel)]="filtroCanais">
</li-multi-select>''';

  final DemoI18nService i18n;

  List<dynamic> nameChannels = <dynamic>['email'];
  List<dynamic> nameCities = <dynamic>[];
  List<dynamic> nameFilter = <dynamic>[];

  /// Municípios do exemplo de `autocomplete="address-level2"`.
  static const List<Map<String, dynamic>> cityOptions = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'Belo Horizonte', 'label': 'Belo Horizonte'},
    <String, dynamic>{'id': 'Niterói', 'label': 'Niterói'},
    <String, dynamic>{'id': 'Rio das Ostras', 'label': 'Rio das Ostras'},
    <String, dynamic>{'id': 'Rio de Janeiro', 'label': 'Rio de Janeiro'},
    <String, dynamic>{'id': 'São Paulo', 'label': 'São Paulo'},
    <String, dynamic>{'id': 'Vitória', 'label': 'Vitória'},
  ];

  String a11yLocale = 'pt_BR';
  List<dynamic> a11yChannels = <dynamic>['email'];
  bool a11yInvalid = false;
  static const List<Map<String, dynamic>> a11yChannelOptions = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'email', 'label': 'E-mail'},
    <String, dynamic>{'id': 'push', 'label': 'Push'},
    <String, dynamic>{'id': 'sms', 'label': 'SMS'},
  ];

  @ViewChild('a11yMulti')
  LiMultiSelectComponent? a11yMulti;

  /// `aria-activedescendant` atual do exemplo de acessibilidade.
  String get a11yActiveDescendant => a11yMulti?.activeDescendantId ?? '-';

  /// `aria-describedby` atual do exemplo de acessibilidade.
  String get a11yDescribedBy => a11yMulti?.resolvedDescribedBy ?? '-';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem(
        'role="combobox" + aria-expanded + aria-controls',
        'O gatilho é um combobox que controla a listbox do painel.',
        'The trigger is a combobox that controls the listbox of the panel.'),
    DemoA11yItem(
        'aria-multiselectable="true"',
        'A listbox aceita várias opções; cada option expõe aria-selected.',
        'The listbox takes several options; each option exposes aria-selected.'),
    DemoA11yItem(
        'aria-activedescendant',
        'Opção destacada pelo teclado; o foco fica no gatilho.',
        'Option highlighted by the keyboard; the focus stays on the trigger.'),
    DemoA11yItem(
        'aria-hidden="true"',
        'O checkbox desenhado dentro de cada opção fica fora da árvore de acessibilidade.',
        'The checkbox drawn inside each option stays out of the accessibility tree.'),
    DemoA11yItem(
        'aria-describedby',
        'Aponta para a mensagem de erro e o helperText enquanto estão na tela (ids estáveis), e depois para describedBy.',
        'Points at the error message and the helperText while they are on screen (stable ids), then at describedBy.'),
    DemoA11yItem(
        'aria-invalid="true"',
        'Marca o campo enquanto o erro está visível.',
        'Marks the field while the error is visible.'),
  ];
  static const List<DemoA11yKey> a11yKeys = <DemoA11yKey>[
    DemoA11yKey(
        '↓ / ↑',
        'Fechado: abre e destaca a primeira/última opção. Aberto: move o destaque.',
        'Closed: opens and highlights the first/last option. Open: moves the highlight.'),
    DemoA11yKey(
        'Espaço / Enter',
        'Marca ou desmarca a opção destacada sem fechar o painel.',
        'Selects or clears the highlighted option without closing the panel.'),
    DemoA11yKey(
        'Home / End',
        'Primeira / última opção.',
        'First / last option.'),
    DemoA11yKey(
        'Delete / Backspace',
        'Limpa a seleção quando showClearButton está ligado.',
        'Clears the selection when showClearButton is on.'),
    DemoA11yKey(
        'Esc / Tab',
        'Fecha o painel.',
        'Closes the panel.'),
  ];
  static const List<DemoA11yItem> a11yOpts = <DemoA11yItem>[
    DemoA11yItem(
        'locale',
        'Idioma dos textos de leitor de tela (pt_BR por padrão; en usa inglês).',
        'Language of the screen reader texts (pt_BR by default; en uses English).'),
    DemoA11yItem(
        'describedBy',
        'Ids de outros elementos que descrevem o campo, somados depois da mensagem de erro e do helperText.',
        'Ids of other elements that describe the field, appended after the error message and the helperText.'),
    DemoA11yItem(
        'inputId (dev.53)',
        'Id do elemento combobox, para um <label for> da página nomeá-lo; o componente também aponta o combobox e a listbox para esse label por aria-labelledby.',
        'Id of the combobox element, so a <label for> of the page names it; the component also points the combobox and the listbox at that label through aria-labelledby.'),
    DemoA11yItem(
        'ariaLabelledBy (dev.53)',
        'Ids dos elementos que nomeiam o campo (aria-labelledby do combobox e da listbox). Vence ariaLabel e o label for.',
        'Ids of the elements that name the field (aria-labelledby of the combobox and the listbox). Wins over ariaLabel and the label for.'),
    DemoA11yItem(
        'ariaLabel (dev.53)',
        'Nome do campo quando não há texto visível (aria-label do combobox e da listbox).',
        'Name of the field when there is no visible text (aria-label of the combobox and the listbox).'),
    DemoA11yItem(
        'autocomplete (dev.53)',
        'Token de preenchimento automático aplicado a um select nativo oculto; o valor que o navegador preenche é acrescentado à seleção.',
        'Autofill token applied to a hidden native select; the value the browser fills is added to the selection.'),
  ];
  Messages get t => i18n.t;

  List<Map<String, dynamic>>? _channelOptionsPt;
  List<Map<String, dynamic>>? _channelOptionsEn;
  List<Map<String, dynamic>>? _projectedOptionsPt;
  List<Map<String, dynamic>>? _projectedOptionsEn;

  List<Map<String, dynamic>> get channelOptions {
    if (i18n.isPortuguese) {
      return _channelOptionsPt ??= _buildChannelOptions();
    }
    return _channelOptionsEn ??= _buildChannelOptions();
  }

  List<Map<String, dynamic>> get projectedOptions {
    if (i18n.isPortuguese) {
      return _projectedOptionsPt ??= _buildProjectedOptions();
    }
    return _projectedOptionsEn ??= _buildProjectedOptions();
  }

  List<dynamic> selectedChannels = <dynamic>['email', 'push'];
  List<dynamic> projectedChannels = <dynamic>['portal', 'api'];
  List<dynamic> selectedChannelModels = <dynamic>[];

  String get selectedChannelsLabel => selectedChannels
      .map((dynamic id) => _labelFor(id.toString(), channelOptions))
      .join(', ');

  String get projectedChannelsLabel => projectedChannels
      .map((dynamic id) => _labelFor(id.toString(), projectedOptions))
      .join(', ');

  String get selectedChannelModelsLabel {
    if (selectedChannelModels.isEmpty) {
      return selectedChannelsLabel;
    }
    return selectedChannelModels
        .map((dynamic item) => (item as Map<String, dynamic>)['label'])
        .join(', ');
  }

  List<Map<String, dynamic>> _buildChannelOptions() => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'email',
          'label': t.pages.multiSelect.optionEmail
        },
        <String, dynamic>{
          'id': 'push',
          'label': t.pages.multiSelect.optionPush
        },
        <String, dynamic>{'id': 'sms', 'label': t.pages.multiSelect.optionSms},
        <String, dynamic>{
          'id': 'webhook',
          'label': t.pages.multiSelect.optionWebhook
        },
      ];

  List<Map<String, dynamic>> _buildProjectedOptions() => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'portal',
          'label': t.pages.multiSelect.optionPortal
        },
        <String, dynamic>{'id': 'api', 'label': t.pages.multiSelect.optionApi},
        <String, dynamic>{
          'id': 'batch',
          'label': t.pages.multiSelect.optionBatch
        },
      ];

  String _labelFor(String id, List<Map<String, dynamic>> source) {
    for (final item in source) {
      if (item['id'] == id) {
        return item['label'] as String;
      }
    }
    return id;
  }

  void onChannelModelsChange(List<dynamic> models) {
    selectedChannelModels = models;
  }
}
