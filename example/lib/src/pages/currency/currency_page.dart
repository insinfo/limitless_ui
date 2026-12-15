import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'currency-page',
  templateUrl: 'currency_page.html',
  styleUrls: ['currency_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    formDirectives,
    DemoA11yCardComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    LiCurrencyInputComponent,
  ],
)
class CurrencyPageComponent {
  CurrencyPageComponent(this.i18n);

  static const String apiSnippet = '''
<li-currency-input
  [(ngModel)]="amountMinorUnits"
  currencyCode="BRL"
  [locale]="validationLocale"
  [liRules]="currencyRules"
  liValidationMode="submittedOrTouchedOrDirty"
  helperText="Participa do mesmo fluxo declarativo do liForm.">
</li-currency-input>''';

  static final List<LiRule> _currencyRulesPt = <LiRule>[
    LiRule.custom(
      (value) {
        if (value is int && value > 0) {
          return null;
        }
        return 'Informe um valor monetário maior que zero.';
      },
      code: 'currencyAmount',
    ),
  ];

  static final List<LiRule> _currencyRulesEn = <LiRule>[
    LiRule.custom(
      (value) {
        if (value is int && value > 0) {
          return null;
        }
        return 'Provide a monetary amount greater than zero.';
      },
      code: 'currencyAmount',
    ),
  ];

  final DemoI18nService i18n;

  String a11yLocale = 'pt_BR';
  int? a11yAmount;
  bool a11yInvalid = false;

  @ViewChild('a11yCurrency')
  LiCurrencyInputComponent? a11yCurrency;

  /// `aria-describedby` atual do exemplo de acessibilidade.
  String get a11yDescribedBy => a11yCurrency?.resolvedDescribedBy ?? '-';

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem(
        'aria-label',
        'Nome do campo pela entrada ariaLabel, para telas sem <label> visível.',
        'Name of the field from the ariaLabel input, for pages without a visible <label>.'),
    DemoA11yItem(
        'inputmode="decimal"',
        'Teclado numérico no celular.',
        'Numeric keyboard on phones.'),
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
        'Entra no campo; o valor é formatado ao sair.',
        'Enters the field; the value is formatted on leave.'),
    DemoA11yKey(
        '0-9 / , / .',
        'Digita o valor.',
        'Types the value.'),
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
        'ariaLabel',
        'Nome acessível do campo.',
        'Accessible name of the field.'),
  ];
  Messages get t => i18n.t;

  bool get isPt => i18n.isPortuguese;

  String get validationLocale => isPt ? 'pt_BR' : 'en_US';

  List<LiRule> get currencyRules => isPt ? _currencyRulesPt : _currencyRulesEn;

  int? amountMinorUnits = 154250;
  int? amountMinorUnitsUsd = 98765;
  int? amountMinorUnitsEur = 73540;

  String get amountMinorUnitsLabel =>
      amountMinorUnits == null ? 'null' : '$amountMinorUnits';

  String get amountMinorUnitsUsdLabel =>
      amountMinorUnitsUsd == null ? 'null' : '$amountMinorUnitsUsd';

  String get amountMinorUnitsEurLabel =>
      amountMinorUnitsEur == null ? 'null' : '$amountMinorUnitsEur';
}
