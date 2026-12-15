import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'selection-controls-page',
  templateUrl: 'selection_controls_page.html',
  styleUrls: ['selection_controls_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    DemoA11yCardComponent,
    LiCheckboxComponent,
    LiCheckboxGroupComponent,
    LiFormDirective,
    LiHighlightComponent,
    LiRadioComponent,
    LiRadioGroupComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiToggleComponent,
  ],
)
class SelectionControlsPageComponent {
  SelectionControlsPageComponent(this.i18n);

  final DemoI18nService i18n;

  String a11yLocale = 'pt_BR';
  bool a11yInvalid = false;
  bool a11yTerms = false;
  bool a11yAlerts = true;
  String? a11yShift;
  bool a11yEmail = false;
  bool a11ySms = false;

  /// Estado atual do switch do exemplo de acessibilidade.
  String get a11ySwitchState => a11yAlerts ? 'true' : 'false';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem(
        '<input type="checkbox">',
        'li-checkbox usa o checkbox nativo: nome pelo label, estado pelo checked.',
        'li-checkbox uses the native checkbox: name from the label, state from checked.'),
    DemoA11yItem(
        'role="switch"',
        'li-toggle é um checkbox nativo com papel de switch: o leitor diz "ligado/desligado".',
        'li-toggle is a native checkbox with the switch role: the screen reader says "on/off".'),
    DemoA11yItem(
        '<fieldset> + <legend> / ariaLabel',
        'Os grupos são fieldset nomeados pela legenda ou por ariaLabel; o de radio tem role="radiogroup".',
        'The groups are fieldsets named by the legend or by ariaLabel; the radio one has role="radiogroup".'),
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
        'Tab',
        'Vai ao checkbox, ao switch e ao radio marcado do grupo.',
        'Goes to the checkbox, to the switch and to the checked radio of the group.'),
    DemoA11yKey(
        'Espaço',
        'Marca ou desmarca o checkbox e liga ou desliga o switch.',
        'Checks or clears the checkbox and turns the switch on or off.'),
    DemoA11yKey(
        '↓ / ↑ / ← / →',
        'No grupo de radio, troca a opção marcada (comportamento nativo).',
        'In the radio group, changes the checked option (native behavior).'),
  ];
  static const List<DemoA11yItem> a11yOpts = <DemoA11yItem>[
    DemoA11yItem(
        'describedBy',
        'Ids de outros elementos que descrevem o campo, somados depois da mensagem de erro e do helperText.',
        'Ids of other elements that describe the field, appended after the error message and the helperText.'),
    DemoA11yItem(
        'ariaLabel (grupos)',
        'Nome do li-checkbox-group / li-radio-group quando não há legend.',
        'Name of li-checkbox-group / li-radio-group when there is no legend.'),
    DemoA11yItem(
        'helperText, errorText',
        'Mensagens com id estável, ligadas ao input ou ao fieldset.',
        'Messages with stable ids, linked to the input or the fieldset.'),
  ];
  Messages get t => i18n.t;

  bool get isPt => i18n.isPortuguese;

  static const String checkboxSnippet = '''
<li-checkbox
    [label]="auditTrailLabel"
    [helperText]="auditTrailHelp"
    [(ngModel)]="auditTrailEnabled">
</li-checkbox>''';

  static const String radioSnippet = '''
<li-radio-group
    [legend]="radioFormLegend"
    [helperText]="radioFormHelp"
    [errorText]="radioFormError"
    [invalid]="radioFormInvalid">
  <li-radio
      name="approvalMode"
      value="manual"
      [(ngModel)]="approvalMode">
  </li-radio>
</li-radio-group>''';

  static const String toggleSnippet = '''
<li-toggle
    [label]="toggleFormLabel"
    [helperText]="toggleFormDescription"
    [errorText]="toggleFormError"
    [invalid]="toggleFormInvalid"
    [(ngModel)]="escalationToggleEnabled">
</li-toggle>''';

  static const String validationSnippet = '''
<li-checkbox
    label="Aceito os termos"
    [required]="true"
    [liMessages]="termsMessages"
    liValidationMode="submitted"
    [(ngModel)]="acceptedTerms">
</li-checkbox>

<li-radio-group
    [legend]="radioFormLegend"
    [value]="approvalMode"
    [liRules]="requiredRules"
    [liMessages]="approvalMessages"
    liValidationMode="submitted">
  ...
</li-radio-group>

<li-checkbox-group
    legend="Relatórios"
    [liRules]="reportRules"
    liValidationMode="submitted">
  <li-checkbox label="Diário" [(ngModel)]="daily"></li-checkbox>
  <li-checkbox label="Semanal" [(ngModel)]="weekly"></li-checkbox>
  <li-checkbox label="Mensal" [(ngModel)]="monthly"></li-checkbox>
</li-checkbox-group>

// Templates do AngularDart não aceitam literais de lista/mapa:
// as regras e mensagens ficam em campos do componente.
static const List<LiRule> requiredRules = <LiRule>[LiRule.required()];
static const List<LiRule> reportRules = <LiRule>[
  LiRule.minSelected(2),
  LiRule.maxSelected(3),
];
static const Map<String, String> termsMessages = <String, String>{
  'requiredTrue': 'Confirme o aceite.',
};''';

  /// Regras do grupo de relatórios: ao menos um marcado, e entre 2 e 3.
  static const List<LiRule> reportRules = <LiRule>[
    LiRule.required(),
    LiRule.minSelected(2),
    LiRule.maxSelected(3),
  ];

  final List<ReportOption> reportOptions = <ReportOption>[
    ReportOption('daily'),
    ReportOption('weekly'),
    ReportOption('monthly'),
    ReportOption('quarterly'),
  ];

  String groupValidationResult = '';

  String get validationLocale => isPt ? 'pt_BR' : 'en_US';
  String get validateLabel => isPt ? 'Validar' : 'Validate';
  String get groupValidationTitle =>
      isPt ? 'Validação do grupo' : 'Group validation';
  String get groupValidationHelp => isPt
      ? 'O grupo valida a seleção dos checkboxes projetados: obrigatório, no mínimo 2 e no máximo 3.'
      : 'The group validates the selection of the projected checkboxes: required, at least 2 and at most 3.';
  String get groupValidationLegend =>
      isPt ? 'Relatórios por e-mail' : 'E-mailed reports';
  Map<String, String> get reportMessages => isPt
      ? const <String, String>{'required': 'Escolha os relatórios.'}
      : const <String, String>{'required': 'Pick the reports.'};

  String reportLabel(ReportOption report) {
    switch (report.code) {
      case 'daily':
        return isPt ? 'Diário' : 'Daily';
      case 'weekly':
        return isPt ? 'Semanal' : 'Weekly';
      case 'monthly':
        return isPt ? 'Mensal' : 'Monthly';
      default:
        return isPt ? 'Trimestral' : 'Quarterly';
    }
  }

  Future<void> validateReports(LiFormDirective form) async {
    final valid = await form.validateAndFocusFirstInvalid();
    groupValidationResult = valid
        ? (isPt ? 'Seleção válida.' : 'Valid selection.')
        : (isPt ? 'Seleção inválida.' : 'Invalid selection.');
  }

  static const String automationHooksSnippet = '''
await clickFirstVisible(
  page,
  '[data-label="li_checkbox"][data-value="false"] [data-label="li_checkbox_input"]',
);
await clickFirstVisible(
  page,
  '[data-label="li_radio"][data-value="customers"] [data-label="li_radio_input"]',
);
await clickFirstVisible(
  page,
  '[data-label="li_toggle"][data-value="false"] [data-label="li_toggle_input"]',
);''';

  bool auditTrailEnabled = true;
  bool publicPortalEnabled = false;
  bool reviewQueueEnabled = true;
  bool smsChannelEnabled = true;
  bool emailChannelEnabled = false;
  bool pushChannelEnabled = true;
  bool reverseAuditEnabled = true;
  bool reverseClientFeedEnabled = false;
  bool reverseSlaAlertsEnabled = false;
  dynamic secondaryChecksEnabled = 'enabled';
  dynamic dangerChecksEnabled = 'disabled';
  dynamic successChecksEnabled = 'enabled';
  bool inversePinEnabled = true;
  bool inverseReadonlyEnabled = false;
  bool disabledAuditTrailEnabled = true;
  bool disabledPortalEnabled = false;
  String disabledVisibility = 'customers';
  bool disabledDigestEnabled = true;
  String disabledOnboardingState = 'paused';

  String visibility = 'team';
  String density = 'comfortable';
  String reviewFlow = 'manual';
  String contextualTone = 'secondary';
  String inverseFilter = 'internal';
  String? optionalFilter = 'active';
  String approvalMode = '';

  bool nightlyDigest = true;
  String onboardingState = 'enabled';
  String incidentEscalation = 'sms';
  bool automationMirrorEnabled = true;
  bool campaignMirrorEnabled = false;
  bool inlineSyncEnabled = true;
  bool inlineArchiveEnabled = false;
  bool toggleSecondaryEnabled = true;
  bool toggleWarningEnabled = false;
  bool toggleDarkEnabled = true;
  bool inverseMonitoringEnabled = true;
  bool inverseGuestsEnabled = false;
  bool escalationToggleEnabled = false;

  bool requiresValidationWindow = true;
  String? requiredChannel;

  String get pageTitle => isPt ? 'Forms' : 'Forms';
  String get pageSubtitle =>
      isPt ? 'Checkboxes, radios e toggles' : 'Checkboxes, radios, and toggles';
  String get breadcrumb => isPt ? 'Controles de seleção' : 'Selection controls';
  String get introTitle => isPt
      ? 'Controles de seleção no padrão Limitless'
      : 'Limitless-style selection controls';
  String get introBody => isPt
      ? 'A página combina demos visuais e cenários de formulário para mostrar como checkbox, radio e toggle podem sair do showcase e entrar em fluxos reais com validação e feedback.'
      : 'This page combines visual demos and form scenarios to show how checkbox, radio, and toggle can move from showcase samples into real flows with validation and feedback.';
  String get apiIntro => isPt
      ? 'Os três componentes compartilham o mesmo padrão: `[(ngModel)]`, estados visuais, helper text e mensagens inline quando o caso pede validação.'
      : 'All three components share the same pattern: `[(ngModel)]`, visual states, helper text, and inline messages when validation is needed.';

  String get checkboxesTitle => 'Checkboxes';
  String get checkboxesSubtitle => isPt
      ? 'Empilhados, reversos, inline, cores, bloco inverso e caso de validação'
      : 'Stacked, reversed, inline, color, inverse block, and validation scenario';
  String get radiosTitle => 'Radios';
  String get radiosSubtitle => isPt
      ? 'Padrao neutro, cores contextuais e casos de formulario mais proximos de fluxos administrativos'
      : 'Neutral defaults, contextual colors, and form cases closer to administrative flows';
  String get togglesTitle => 'Toggles';
  String get togglesSubtitle => isPt
      ? 'Booleanos, valores mapeados, bloco inverso e exemplo com feedback'
      : 'Booleans, mapped values, inverse block, and feedback example';
  String get summaryTitle => isPt ? 'Resumo' : 'Summary';
  String get mainInputsTitle => isPt ? 'Pontos principais' : 'Main points';
  String get checkboxSnippetTitle => 'Checkbox';
  String get radioSnippetTitle => 'Radio group';
  String get toggleSnippetTitle => 'Toggle';

  String get leftStackedTitle => isPt ? 'Pilha à esquerda' : 'Left stacked';
  String get rightStackedTitle => isPt ? 'Pilha à direita' : 'Right stacked';
  String get inlineTitle => 'Inline';
  String get contextualTitle =>
      isPt ? 'Cores contextuais' : 'Contextual colors';
  String get inverseBlockTitle => isPt ? 'Bloco inverso' : 'Inverse block';
  String get neutralTitle => isPt ? 'Padrão neutro' : 'Neutral defaults';
  String get mappedValuesTitle => isPt ? 'Valores mapeados' : 'Mapped values';
  String get inlineReverseTitle =>
      isPt ? 'Inline e reverso' : 'Inline and reverse';
  String get colorSwitchesTitle =>
      isPt ? 'Switches coloridos' : 'Color switches';
  String get formScenarioTitle => isPt ? 'Caso de formulário' : 'Form scenario';
  String get optionalRadioTitle => isPt ? 'Filtro opcional' : 'Optional filter';
  String get disabledStateTitle =>
      isPt ? 'Estado desabilitado' : 'Disabled state';
  String get selectionReadonlyHint => isPt
      ? 'Checkbox, radio e toggle não têm readonly nativo; para exibir o valor sem permitir edição, use disabled.'
      : 'Checkbox, radio, and toggle do not have a native readonly state; use disabled to keep the value visible without allowing edits.';
  String get radioFormCaseTitle =>
      isPt ? 'Fluxo de aprovação' : 'Approval flow';
  String get toggleFormCaseTitle =>
      isPt ? 'Escalação obrigatória' : 'Required escalation';

  String get auditTrailLabel => isPt ? 'Trilha de auditoria' : 'Audit trail';
  String get auditTrailHelp => isPt
      ? 'Mantém histórico completo das alterações.'
      : 'Keeps a full history of changes.';
  String get publicPortalLabel => isPt ? 'Portal público' : 'Public portal';
  String get publicPortalHelp => isPt
      ? 'Expõe o status para acompanhamento externo.'
      : 'Exposes status for external tracking.';
  String get reviewQueueLabel => isPt ? 'Fila de revisão' : 'Review queue';
  String get reviewQueueHelp => isPt
      ? 'Mantém uma etapa manual de aprovação.'
      : 'Keeps a manual approval step in place.';
  String get reverseAuditLabel => isPt ? 'Auditoria externa' : 'External audit';
  String get reverseClientFeedLabel => isPt ? 'Feed do cliente' : 'Client feed';
  String get reverseSlaLabel => isPt ? 'Alertas de SLA' : 'SLA alerts';
  String get smsLabel => 'SMS';
  String get emailLabel => isPt ? 'E-mail' : 'Email';
  String get pushLabel => 'Push';
  String get secondaryLabel => 'Secondary';
  String get dangerLabel => 'Danger';
  String get successLabel => 'Success';
  String get inversePinLabel =>
      isPt ? 'Fixar este card no dashboard' : 'Pin this card on the dashboard';
  String get inverseReadonlyLabel =>
      isPt ? 'Modo somente leitura' : 'Read-only mode';
  String get complianceLegend =>
      isPt ? 'Checklist de conformidade' : 'Compliance checklist';
  String get complianceHelp => isPt
      ? 'Você pode reutilizar o grupo para um erro único do bloco, sem espalhar toast manual por cada campo.'
      : 'You can reuse the group for a single block-level error instead of scattering manual toasts across each field.';
  String get complianceError => isPt
      ? 'Ative ao menos uma proteção antes de liberar o fluxo.'
      : 'Enable at least one protection before releasing the flow.';
  bool get complianceInvalid =>
      !auditTrailEnabled && !publicPortalEnabled && !reviewQueueEnabled;

  String get teamLabel => isPt ? 'Equipe interna' : 'Internal team';
  String get customersLabel => isPt ? 'Clientes' : 'Customers';
  String get publicLabel => isPt ? 'Público' : 'Public';
  String get compactLabel => isPt ? 'Compacto' : 'Compact';
  String get comfortableLabel => isPt ? 'Confortável' : 'Comfortable';
  String get spaciousLabel => isPt ? 'Espaçado' : 'Spacious';
  String get manualLabel => isPt ? 'Manual' : 'Manual';
  String get assistedLabel => isPt ? 'Assistido' : 'Assisted';
  String get automaticLabel => isPt ? 'Automático' : 'Automatic';
  String get internalLabel => isPt ? 'Interno' : 'Internal';
  String get partnersLabel => isPt ? 'Parceiros' : 'Partners';
  String get activeLabel => isPt ? 'Ativo' : 'Active';
  String get pendingLabel => isPt ? 'Pendente' : 'Pending';
  String get radioUncheckableHelp => isPt
      ? 'Aqui o rádio usa `[uncheckable]="true"` com `String?` no host.'
      : 'This radio uses `[uncheckable]="true"` with `String?` on the host.';
  String get radioFormLegend => isPt
      ? 'Como a solicitação será aprovada?'
      : 'How will this request be approved?';
  String get radioFormHelp => isPt
      ? 'Exemplo de grupo único com legenda, descrição e mensagem de erro para o conjunto.'
      : 'Example of a single group with legend, description, and one error message for the whole set.';
  String get radioFormError => isPt
      ? 'Selecione um modo de aprovação antes de continuar.'
      : 'Select an approval mode before continuing.';
  bool get radioFormInvalid => approvalMode.trim().isEmpty;

  String get digestLabel => isPt ? 'Digest noturno' : 'Nightly digest';
  String get digestHelp => isPt
      ? 'Envia um resumo automático no fim do expediente.'
      : 'Sends an automatic summary at the end of the workday.';
  String get onboardingLabel =>
      isPt ? 'Fluxo de onboarding' : 'Onboarding flow';
  String get onboardingHelp => isPt
      ? 'Usa `trueValue` e `falseValue` customizados.'
      : 'Uses custom `trueValue` and `falseValue`.';
  String get incidentLabel =>
      isPt ? 'Escalonamento crítico por SMS' : 'Critical escalation by SMS';
  String get incidentHelp => isPt
      ? 'Quando desligado, o fluxo cai para e-mail.'
      : 'When off, the flow falls back to email.';
  String get automationMirrorLabel =>
      isPt ? 'Espelhar automações' : 'Mirror automations';
  String get campaignMirrorLabel =>
      isPt ? 'Campanhas externas' : 'External campaigns';
  String get syncLabel => 'Sync';
  String get archiveLabel => isPt ? 'Arquivo' : 'Archive';
  String get warningLabel => 'Warning';
  String get darkLabel => 'Dark';
  String get inverseMonitoringLabel =>
      isPt ? 'Monitoramento ativo' : 'Active monitoring';
  String get inverseGuestsLabel =>
      isPt ? 'Convidados liberados' : 'Guests enabled';
  String get toggleFormLegend =>
      isPt ? 'Notificações de escalonamento' : 'Escalation notifications';
  String get toggleFormHelp => isPt
      ? 'Caso comum de toggle usado como decisão obrigatória em formulário administrativo.'
      : 'Common toggle case used as a required decision in an administrative form.';
  String get toggleFormError => isPt
      ? 'Ative a notificação antes de salvar o fluxo.'
      : 'Enable the notification before saving the flow.';
  String get toggleFormLabel => isPt
      ? 'Enviar notificação de escalonamento'
      : 'Send escalation notification';
  String get toggleFormDescription => isPt
      ? 'Replica o padrao da interface administrativa em campos binarios com feedback inline.'
      : 'Mirrors the administrative UI pattern for binary fields with inline feedback.';
  bool get toggleFormInvalid =>
      requiresValidationWindow && !escalationToggleEnabled;

  String get checkboxSummary {
    final enabled = <String>[];
    if (auditTrailEnabled) {
      enabled.add(isPt ? 'Auditoria' : 'Audit');
    }
    if (publicPortalEnabled) {
      enabled.add(isPt ? 'Portal público' : 'Public portal');
    }
    if (reviewQueueEnabled) {
      enabled.add(isPt ? 'Fila de revisão' : 'Review queue');
    }
    return enabled.isEmpty
        ? (isPt ? 'Nenhum recurso ativo.' : 'No enabled capability.')
        : enabled.join(', ');
  }

  String get checkboxChannelSummary {
    final enabled = <String>[];
    if (smsChannelEnabled) {
      enabled.add('SMS');
    }
    if (emailChannelEnabled) {
      enabled.add(emailLabel);
    }
    if (pushChannelEnabled) {
      enabled.add('Push');
    }
    return enabled.isEmpty
        ? (isPt ? 'Nenhum canal inline ativo.' : 'No inline channel enabled.')
        : enabled.join(', ');
  }

  String get radioSummary => isPt
      ? 'Visibilidade: ${_visibilityLabel(visibility)} | Densidade: ${_densityLabel(density)} | Aprovação: ${approvalMode.trim().isEmpty ? 'não definida' : _reviewFlowLabel(approvalMode)} | Filtro opcional: ${optionalFilter == null ? 'limpo' : _optionalFilterLabel(optionalFilter!)}'
      : 'Visibility: ${_visibilityLabel(visibility)} | Density: ${_densityLabel(density)} | Approval: ${approvalMode.trim().isEmpty ? 'not set' : _reviewFlowLabel(approvalMode)} | Optional filter: ${optionalFilter == null ? 'cleared' : _optionalFilterLabel(optionalFilter!)}';

  String get toggleSummary => isPt
      ? 'Digest: ${nightlyDigest ? 'ativo' : 'inativo'} | Onboarding: ${_onboardingStateLabel(onboardingState)} | Incidente: ${_incidentLabel(incidentEscalation)}'
      : 'Digest: ${nightlyDigest ? 'enabled' : 'disabled'} | Onboarding: ${_onboardingStateLabel(onboardingState)} | Incident: ${_incidentLabel(incidentEscalation)}';

  String _visibilityLabel(String value) {
    switch (value) {
      case 'team':
        return teamLabel;
      case 'customers':
        return customersLabel;
      case 'public':
        return publicLabel;
      default:
        return value;
    }
  }

  String _densityLabel(String value) {
    switch (value) {
      case 'compact':
        return compactLabel;
      case 'comfortable':
        return comfortableLabel;
      case 'spacious':
        return spaciousLabel;
      default:
        return value;
    }
  }

  String _reviewFlowLabel(String value) {
    switch (value) {
      case 'manual':
        return manualLabel;
      case 'assisted':
        return assistedLabel;
      case 'automatic':
        return automaticLabel;
      default:
        return value;
    }
  }

  String _optionalFilterLabel(String value) {
    switch (value) {
      case 'active':
        return activeLabel;
      case 'pending':
        return pendingLabel;
      default:
        return value;
    }
  }

  String _onboardingStateLabel(String value) {
    switch (value) {
      case 'enabled':
        return isPt ? 'habilitado' : 'enabled';
      case 'paused':
        return isPt ? 'pausado' : 'paused';
      default:
        return value;
    }
  }

  String _incidentLabel(String value) {
    switch (value) {
      case 'sms':
        return 'SMS';
      case 'email':
        return emailLabel;
      default:
        return value;
    }
  }
}

/// Opção de relatório do exemplo de validação do `li-checkbox-group`.
class ReportOption {
  ReportOption(this.code);

  final String code;
  bool checked = false;
}
