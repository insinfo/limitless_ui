import 'package:limitless_ui_example/limitless_ui_example.dart';
import 'package:ngrouter/ngrouter.dart';

@Component(
  selector: 'date-picker-page',
  templateUrl: 'date_picker_page.html',
  styleUrls: ['date_picker_page.css'],
  directives: [
    DemoA11yCardComponent,
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    RouterLink,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiDatePickerComponent,
    LiDatePickerTriggerDirective,
  ],
  exports: [DemoRoutePaths],
)
class DatePickerPageComponent {
  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('role="combobox" + aria-haspopup="dialog"', 'O campo anuncia que abre um diálogo; aria-expanded e aria-controls apontam o painel.', 'The field announces that it opens a dialog; aria-expanded and aria-controls point to the panel.'),
    DemoA11yItem('aria-describedby / aria-invalid', 'Mensagem de erro e texto de ajuda ligados ao campo pelos ids.', 'Error message and helper text linked to the field by their ids.'),
    DemoA11yItem('role="dialog" + aria-modal', 'O painel é um diálogo nomeado ("Escolher data"); Tab não sai dele.', 'The panel is a named dialog ("Choose date"); Tab does not leave it.'),
    DemoA11yItem('role="grid"', 'O calendário é uma grade nomeada pelo mês, anunciado numa região viva quando muda.', 'The calendar is a grid named by the month, announced in a live region when it changes.'),
    DemoA11yItem('aria-selected / aria-current="date"', 'Dia escolhido e dia de hoje; cada dia lê a data por extenso.', 'Selected day and today; each day reads the full date.'),
    DemoA11yItem('tabindex roving', 'Só o dia em foco entra na ordem do Tab.', 'Only the focused day is in the Tab order.'),
  ];

  static const List<DemoA11yKey> a11yKeys = <DemoA11yKey>[
    DemoA11yKey('Enter / Espaço / ↓', 'No campo: abre o calendário com o foco no dia escolhido.', 'On the field: opens the calendar with focus on the selected day.'),
    DemoA11yKey('← / →', 'Dia anterior / seguinte.', 'Previous / next day.'),
    DemoA11yKey('↑ / ↓', 'Mesmo dia da semana anterior / seguinte.', 'Same day of the previous / next week.'),
    DemoA11yKey('Home / End', 'Início / fim da semana.', 'Start / end of the week.'),
    DemoA11yKey('PageUp / PageDown', 'Mês anterior / seguinte (com Shift: ano).', 'Previous / next month (with Shift: year).'),
    DemoA11yKey('Esc', 'Fecha sem aplicar e devolve o foco ao campo.', 'Closes without applying and returns focus to the field.'),
    DemoA11yKey('Tab / Shift+Tab', 'Circula dentro do diálogo.', 'Cycles inside the dialog.'),
    DemoA11yKey('Enter / Espaço', 'No dia: escolhe a data e fecha.', 'On a day: selects the date and closes.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'Idioma dos nomes lidos pelo leitor de tela (pt_BR padrão, en).', 'Language of the names read by screen readers (pt_BR default, en).'),
    DemoA11yItem('inputId / ariaLabel', 'Id do campo para um <label for> externo e nome acessível quando não há rótulo visível.', 'Field id for an external <label for> and accessible name when there is no visible label.'),
    DemoA11yItem('describedBy', 'Ids extras somados ao aria-describedby, depois do erro e da ajuda.', 'Extra ids appended to aria-describedby, after the error and the help.'),
  ];

  /// Idioma do exemplo do card de acessibilidade.
  String a11yLocale = 'pt_BR';
  DateTime? a11yDate = DateTime(2026, 4, 15);

  @ViewChild('a11yPicker')
  LiDatePickerComponent? a11yPicker;

  bool get a11yIsPt => i18n.isPortuguese;

  /// Estado exibido no card: o painel está aberto?
  String get a11yExpanded => (a11yPicker?.isOpen ?? false) ? 'true' : 'false';


  DatePickerPageComponent(this.i18n);

  static const String ngModelApiSnippet = '''
<li-date-picker
  [(ngModel)]="selectedDate"
  [minDate]="minDate"
  [maxDate]="maxDate"
  [placeholder]="placeholder"
  locale="en_US">
</li-date-picker>''';

  static const String validationSnippet = '''
<li-date-picker
  [(ngModel)]="selectedDate"
  [liRules]="[LiRule.required()]"
  [liMessages]="{
    'required': 'Selecione uma data.'
  }"
  liValidationMode="submitted">
</li-date-picker>''';

  static const String userValueChangeSnippet = '''
<li-date-picker
  [(ngModel)]="selectedDate"
  (currentValueChange)="syncSelectedDate(\$event)"
  (userValueChange)="reloadAfterUserDateChange(\$event)">
</li-date-picker>''';

  static const String automationHooksSnippet = '''
await clickFirstVisible(page, '[data-label="li_dp_trigger"]');
await clickFirstVisible(page, '[data-label="li_dp_next"]');
await clickFirstVisible(
  page,
  '[data-label="li_dp_day"].available:not(.off)',
);
await clickFirstVisible(page, '[data-label="li_dp_clear_trigger"]');''';

  static const String customTriggerSnippet = '''
<li-date-picker [(ngModel)]="badgeDate">
  <template liDatePickerTrigger let-ctx>
    <span class="badge bg-primary d-inline-flex align-items-center gap-1">
      <i class="ph ph-calendar-blank"></i>
      {{ ctx.hasValue ? ctx.displayValue : ctx.placeholder }}
    </span>
  </template>
</li-date-picker>''';

  final DemoI18nService i18n;
  Messages get t => i18n.t;
  bool get _isPt => i18n.isPortuguese;
  bool get isPortuguese => i18n.isPortuguese;

  DateTime? selectedDate = DateTime(2026, 3, 20);
  DateTime? restrictedDate = DateTime(2026, 3, 18);
  DateTime? englishDate = DateTime(2026, 11, 4);
  DateTime? disabledDate = DateTime(2026, 3, 12);
  DateTime? badgeDate = DateTime(2026, 4, 17);

  /// Início do intervalo do cartão "Perto do fim da tela". Começa vazio, como
  /// na pesquisa do Ciente: um campo vazio não muda texto nenhum ao abrir, e
  /// era esse o caso em que o calendário saía cortado no topo da janela.
  DateTime? nearEndStart;

  /// Fim do intervalo do cartão "Perto do fim da tela".
  DateTime? nearEndEnd;
  final DateTime minDate = DateTime(2026, 3, 5);
  final DateTime maxDate = DateTime(2026, 3, 25);

  String get dateRangeCtaTitle =>
      _isPt ? 'Precisa selecionar um período?' : 'Need to select a date range?';

  String get dateRangeCtaBody => _isPt
      ? 'A demo dedicada do Date Range continua disponível com exemplos de início, fim e restrições.'
      : 'The dedicated Date Range demo is still available with start, end, and constrained examples.';

  String get dateRangeCtaButton =>
      _isPt ? 'Abrir demo de Date Range' : 'Open Date Range demo';

  String get selectedDateLabel {
    final value = selectedDate;
    if (value == null) {
      return t.pages.datePicker.noneSelected;
    }
    return _formatDate(value);
  }

  String get restrictedDateLabel {
    final value = restrictedDate;
    if (value == null) {
      return t.pages.datePicker.noneSelected;
    }
    return _formatDate(value);
  }

  String get englishDateLabel {
    final value = englishDate;
    if (value == null) {
      return t.pages.datePicker.noneSelected;
    }

    return _formatDate(value, english: true);
  }

  String get disabledDateLabel {
    final value = disabledDate;
    if (value == null) {
      return t.pages.datePicker.noneSelected;
    }

    return _formatDate(value);
  }

  String get badgeDateLabel {
    final value = badgeDate;
    if (value == null) {
      return t.pages.datePicker.noneSelected;
    }

    return _formatDate(value);
  }

  String _formatDate(DateTime value, {bool english = false}) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    if (english) {
      return '$month/$day/${value.year}';
    }
    return '$day/$month/${value.year}';
  }
}
