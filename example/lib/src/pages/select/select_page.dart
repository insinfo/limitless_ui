import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'select-page',
  templateUrl: 'select_page.html',
  styleUrls: ['select_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    DemoA11yCardComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiOptionComponent,
    LiSelectComponent,
    LiSelectTriggerDirective,
  ],
)
class SelectPageComponent {
  SelectPageComponent(this.i18n);

  static const String apiSnippet = '''
<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  disabledKey="disabled"
  [(ngModel)]="selectedStatus">
</li-select>''';

  static const String notesSnippet = '''
// Bom: lista estável criada uma vez
late final List<Map<String, dynamic>> statusOptions;

// Evite: getter que recria a lista a cada change detection
// List<Map<String, dynamic>> get statusOptions => [...];''';

  static const String compareWithSnippet = '''
<li-select
  [dataSource]="users"
  labelKey="name"
  [compareWith]="compareUserById"
  [(ngModel)]="selectedUser">
</li-select>''';

  static const String modelChangeSnippet = '''
<li-select
  [dataSource]="classificacoes"
  labelKey="nom_classificacao"
  valueKey="cod_classificacao"
  [(ngModel)]="filtros.codClassificacao"
  (modelChange)="onClassificacaoModelChange(\$event)">
</li-select>''';

  static const String programmaticSyncSnippet = '''
@ViewChild('selectClassificacao')
LiSelectComponent? selectClassificacao;

@ViewChild('selectAssunto')
LiSelectComponent? selectAssunto;

void syncLoadedProcess(Processo processo) {
  selectClassificacao?.setSelectedItemByValue(
    processo.codClassificacao,
    isCloseDropDown: false,
    isCallNgModelChange: false,
    isCallCurrentValueChange: false,
  );
}

void clearDependentSubject() {
  selectAssunto?.clearSelectedItem(
    isCallNgModelChange: false,
    isCallCurrentValueChange: false,
  );
}''';

  static const String userValueChangeSnippet = '''
<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  [(ngModel)]="selectedStatus"
  (currentValueChange)="syncSelectedStatus(\$event)"
  (userValueChange)="reloadStatusDependents(\$event)">
</li-select>''';

  static const String customTriggerSnippet = '''
<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  [(ngModel)]="badgeStatus">
  <template liSelectTrigger let-ctx>
    <span class="badge bg-primary d-inline-flex align-items-center gap-1">
      <i class="ph ph-tag"></i>
      {{ ctx.hasSelection ? ctx.displayValue : ctx.placeholder }}
    </span>
  </template>
</li-select>''';

  static const String searchDisabledSnippet = '''
<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  [searchable]="false"
  [(ngModel)]="noSearchStatus">
</li-select>

<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  [searchable]="false"
  [(ngModel)]="badgeNoSearchStatus">
  <template liSelectTrigger let-ctx>
    <span class="badge bg-success d-inline-flex align-items-center gap-1">
      <i class="ph ph-check-circle"></i>
      {{ ctx.displayValue }}
    </span>
  </template>
</li-select>''';

  static const String automationHooksSnippet = '''
await clickFirstVisible(page, '[data-label="li_select_toggle"]');
await clickFirstVisible(
  page,
  '[data-label^="li_select_item_"][data-value="approved"]',
);
await waitForAttributeMatching(
  page,
  '[data-label="li_select"]',
  'data-value',
  (value) => value == 'approved',
);''';

  static const String disabledReadonlySnippet = '''
<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  [disabled]="true"
  [(ngModel)]="disabledStatus">
</li-select>

<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  [readonly]="true"
  [(ngModel)]="readonlyStatus">
</li-select>''';

  static const String validationSnippet = '''
<li-select
  [dataSource]="statusOptions"
  labelKey="label"
  valueKey="id"
  [liRules]="[LiRule.required()]"
  [liMessages]="{
    'required': 'Escolha um status.'
  }"
  liValidationMode="submitted"
  [(ngModel)]="selectedStatus">
</li-select>''';

  final DemoI18nService i18n;

  String a11yLocale = 'pt_BR';
  String? a11yCity = 'bau';
  bool a11yInvalid = false;
  static const List<Map<String, dynamic>> a11yCities = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'ara', 'label': 'Araraquara'},
    <String, dynamic>{'id': 'bau', 'label': 'Bauru'},
    <String, dynamic>{'id': 'cam', 'label': 'Campinas'},
  ];

  @ViewChild('a11ySelect')
  LiSelectComponent? a11ySelect;

  /// `aria-describedby` atual do exemplo de acessibilidade.
  String get a11yDescribedBy => a11ySelect?.resolvedDescribedBy ?? '-';

  /// `aria-activedescendant` atual do exemplo de acessibilidade.
  String get a11yActiveDescendant => a11ySelect?.activeDescendantId ?? '-';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem(
        'role="combobox" + aria-expanded + aria-controls',
        'O gatilho é um combobox que controla a listbox do painel.',
        'The trigger is a combobox that controls the listbox of the panel.'),
    DemoA11yItem(
        'aria-activedescendant',
        'Opção destacada pelo teclado, no gatilho e também no campo de busca do painel.',
        'Option highlighted by the keyboard, on the trigger and also on the search field of the panel.'),
    DemoA11yItem(
        'role="listbox" / role="option" + aria-selected',
        'Lista de opções com a selecionada marcada.',
        'Option list with the selected one marked.'),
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
        'Fechado: troca o valor como o select nativo. Aberto: move o destaque.',
        'Closed: changes the value like the native select. Open: moves the highlight.'),
    DemoA11yKey(
        'Enter / F4 / Alt+↓',
        'Abre o painel; aberto, Enter escolhe a opção destacada.',
        'Opens the panel; when open, Enter picks the highlighted option.'),
    DemoA11yKey(
        'Home / End',
        'Primeira / última opção.',
        'First / last option.'),
    DemoA11yKey(
        'Delete / Backspace',
        'Limpa a seleção quando showClearButton está ligado (o botão de limpar fica dentro do combobox).',
        'Clears the selection when showClearButton is on (the clear button sits inside the combobox).'),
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
        'helperText, errorText',
        'Mensagens com id estável, ligadas ao combobox.',
        'Messages with stable ids, linked to the combobox.'),
  ];
  Messages get t => i18n.t;
  bool get isPortuguese => i18n.isPortuguese;

  List<Map<String, dynamic>>? _statusOptionsPt;
  List<Map<String, dynamic>>? _statusOptionsEn;
  List<Map<String, dynamic>>? _projectedOptionsPt;
  List<Map<String, dynamic>>? _projectedOptionsEn;

  List<Map<String, dynamic>> get statusOptions {
    if (i18n.isPortuguese) {
      return _statusOptionsPt ??= _buildStatusOptions();
    }
    return _statusOptionsEn ??= _buildStatusOptions();
  }

  List<Map<String, dynamic>> get projectedOptions {
    if (i18n.isPortuguese) {
      return _projectedOptionsPt ??= _buildProjectedOptions();
    }
    return _projectedOptionsEn ??= _buildProjectedOptions();
  }

  String selectedStatus = 'review';
  String badgeStatus = 'approved';
  String noSearchStatus = 'draft';
  String badgeNoSearchStatus = 'review';
  String projectedStatus = 'priority';
  String disabledStatus = 'approved';
  String? disabledEmptyStatus;
  String readonlyStatus = 'review';
  String toggleStatus = 'draft';

  /// `editable`, `readonly` ou `disabled`.
  String toggleState = 'readonly';
  Map<String, dynamic>? selectedStatusModel;

  String get selectedStatusLabel => _labelFor(selectedStatus, statusOptions);

  String get badgeStatusLabel => _labelFor(badgeStatus, statusOptions);

  String get noSearchStatusLabel => _labelFor(noSearchStatus, statusOptions);

  String get badgeNoSearchStatusLabel =>
      _labelFor(badgeNoSearchStatus, statusOptions);

  String get selectedStatusModelLabel =>
      (selectedStatusModel?['label'] as String?) ?? selectedStatusLabel;

  String get projectedStatusLabel =>
      _labelFor(projectedStatus, projectedOptions);

  void onStatusModelChange(dynamic model) {
    selectedStatusModel = model is Map<String, dynamic> ? model : null;
  }

  List<Map<String, dynamic>> _buildStatusOptions() => <Map<String, dynamic>>[
        <String, dynamic>{'id': 'draft', 'label': t.pages.select.optionDraft},
        <String, dynamic>{'id': 'review', 'label': t.pages.select.optionReview},
        <String, dynamic>{
          'id': 'approved',
          'label': t.pages.select.optionApproved
        },
        <String, dynamic>{
          'id': 'archived',
          'label': t.pages.select.optionArchived,
          'disabled': true,
        },
      ];

  List<Map<String, dynamic>> _buildProjectedOptions() => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'priority',
          'label': t.pages.select.optionPriority
        },
        <String, dynamic>{
          'id': 'backlog',
          'label': t.pages.select.optionBacklog
        },
        <String, dynamic>{
          'id': 'archived',
          'label': t.pages.select.optionArchived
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
}
