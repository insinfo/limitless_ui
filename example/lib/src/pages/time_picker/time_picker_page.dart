import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'time-picker-page',
  templateUrl: 'time_picker_page.html',
  styleUrls: ['time_picker_page.css'],
  directives: [
    DemoA11yCardComponent,
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiTimePickerComponent,
    LiTimePickerTriggerDirective,
  ],
)
class TimePickerPageComponent {
  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('role="combobox" + aria-haspopup="dialog"', 'O campo anuncia que abre um diálogo; aria-expanded e aria-controls apontam o painel.', 'The field announces that it opens a dialog; aria-expanded and aria-controls point to the panel.'),
    DemoA11yItem('aria-describedby / aria-invalid', 'Mensagem de erro e texto de ajuda ligados ao campo pelos ids.', 'Error message and helper text linked to the field by their ids.'),
    DemoA11yItem('role="dialog" + aria-labelledby', 'O painel é um diálogo nomeado pelo título; Tab não sai dele.', 'The panel is a dialog named by its title; Tab does not leave it.'),
    DemoA11yItem('role="spinbutton"', 'Horas e minutos com aria-valuenow, aria-valuemin, aria-valuemax e aria-valuetext (com AM/PM).', 'Hours and minutes with aria-valuenow, aria-valuemin, aria-valuemax and aria-valuetext (with AM/PM).'),
    DemoA11yItem('aria-pressed', 'Botões AM/PM dizem qual período está ativo.', 'AM/PM buttons say which one is active.'),
    DemoA11yItem('aria-hidden (relógio)', 'O mostrador é atalho de mouse; o teclado usa os spinbuttons.', 'The dial is a pointer shortcut; the keyboard uses the spin buttons.'),
  ];

  static const List<DemoA11yKey> a11yKeys = <DemoA11yKey>[
    DemoA11yKey('Enter / Espaço / ↓', 'No campo: abre com o foco nas horas.', 'On the field: opens with focus on the hours.'),
    DemoA11yKey('↑ / ↓', 'Soma / subtrai uma hora ou um minuto.', 'Adds / subtracts one hour or one minute.'),
    DemoA11yKey('PageUp / PageDown', 'Três horas ou cinco minutos.', 'Three hours or five minutes.'),
    DemoA11yKey('Home / End', 'Valor mínimo / máximo.', 'Minimum / maximum value.'),
    DemoA11yKey('Esc', 'Fecha sem aplicar e devolve o foco ao campo.', 'Closes without applying and returns focus to the field.'),
    DemoA11yKey('Tab / Shift+Tab', 'Circula dentro do diálogo.', 'Cycles inside the dialog.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'Idioma dos nomes lidos pelo leitor de tela (pt_BR padrão, en).', 'Language of the names read by screen readers (pt_BR default, en).'),
    DemoA11yItem('inputId / ariaLabel', 'Id do campo para um <label for> externo e nome acessível quando não há rótulo visível.', 'Field id for an external <label for> and accessible name when there is no visible label.'),
    DemoA11yItem('describedBy', 'Ids extras somados ao aria-describedby, depois do erro e da ajuda.', 'Extra ids appended to aria-describedby, after the error and the help.'),
  ];

  /// Idioma do exemplo do card de acessibilidade.
  String a11yLocale = 'pt_BR';
  Duration? a11yTime = const Duration(hours: 18, minutes: 30);

  @ViewChild('a11yPicker')
  LiTimePickerComponent? a11yPicker;

  bool get a11yIsPt => i18n.isPortuguese;

  /// Estado exibido no card: o painel está aberto?
  String get a11yExpanded => (a11yPicker?.isOpen ?? false) ? 'true' : 'false';


  TimePickerPageComponent(this.i18n);

  static const String validationSnippet = '''
<li-time-picker
  [(ngModel)]="selectedTime"
  [liRules]="[LiRule.required()]"
  [liMessages]="{
    'required': 'Selecione um horario.'
  }"
  liValidationMode="submitted">
</li-time-picker>''';

  static const String userValueChangeSnippet = '''
<li-time-picker
  [(ngModel)]="selectedTime"
  (currentValueChange)="syncSelectedTime(\$event)"
  (userValueChange)="reloadAfterUserTimeChange(\$event)">
</li-time-picker>''';

  static const String customTriggerSnippet = '''
<li-time-picker [(ngModel)]="badgeTime" [use24Hour]="true">
  <template liTimePickerTrigger let-ctx>
    <span class="badge bg-teal d-inline-flex align-items-center gap-1">
      <i class="ph ph-clock"></i>
      {{ ctx.hasValue ? ctx.displayValue : ctx.placeholder }}
    </span>
  </template>
</li-time-picker>''';

  static const String automationHooksSnippet = '''
await clickFirstVisible(page, '[data-label="li_tp_trigger"]');
await clickFirstVisible(
  page,
  '[data-label="li_tp_dial_label"][data-value="10"]',
);
await clickFirstVisible(page, '[data-label="li_tp_apply"]');
await waitForAttributeMatching(
  page,
  '[data-label="li_tp"]',
  'data-value',
  (value) => value != null && value.isNotEmpty,
);''';

  final DemoI18nService i18n;
  Messages get t => i18n.t;
  bool get isPortuguese => i18n.isPortuguese;

  Duration? selectedTime = const Duration(hours: 10, minutes: 48);
  Duration? selectedTime24h = const Duration(hours: 18, minutes: 30);
  Duration? reviewTime = const Duration(hours: 12, minutes: 0);
  Duration? disabledTime = const Duration(hours: 21, minutes: 15);
  Duration? badgeTime = const Duration(hours: 14, minutes: 15);

  String get selectedTimeLabel => _formatTime(selectedTime);
  String get selectedTime24hLabel => _formatTime24(selectedTime24h);

  String get reviewTimeLabel => _formatTime(reviewTime);

  String get disabledTimeLabel => _formatTime(disabledTime);

  String get badgeTimeLabel => _formatTime24(badgeTime);

  String _formatTime(Duration? value) {
    if (value == null) {
      return t.pages.timePicker.noneSelected;
    }

    final totalMinutes = value.inMinutes % (24 * 60);
    final normalizedMinutes =
        totalMinutes < 0 ? totalMinutes + (24 * 60) : totalMinutes;
    final hour24 = normalizedMinutes ~/ 60;
    final minute = normalizedMinutes % 60;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final hourText = hour12.toString().padLeft(2, '0');
    final minuteText = minute.toString().padLeft(2, '0');
    return '$hourText:$minuteText $period';
  }

  String _formatTime24(Duration? value) {
    if (value == null) {
      return t.pages.timePicker.noneSelected;
    }

    final totalMinutes = value.inMinutes % (24 * 60);
    final normalizedMinutes =
        totalMinutes < 0 ? totalMinutes + (24 * 60) : totalMinutes;
    final hour24 = normalizedMinutes ~/ 60;
    final minute = normalizedMinutes % 60;
    final hourText = hour24.toString().padLeft(2, '0');
    final minuteText = minute.toString().padLeft(2, '0');
    return '$hourText:$minuteText';
  }
}
