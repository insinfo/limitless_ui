// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/currency_input/li_currency_input_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_currency_input_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-currency-a11y-test-host',
  template: '''
    <li-currency-input
        #currency
        ariaLabel="Valor da causa"
        helperText="Em reais"
        describedBy="valor-extra"
        [errorText]="errorText"
        [invalid]="invalid"
        [(ngModel)]="value">
    </li-currency-input>
    <p id="valor-extra">Texto externo</p>
  ''',
  directives: [coreDirectives, formDirectives, LiCurrencyInputComponent],
)
class CurrencyA11yHostComponent {
  @ViewChild('currency')
  LiCurrencyInputComponent? currency;

  int? value;
  bool invalid = false;
  String errorText = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<CurrencyA11yHostComponent>(
    ng.CurrencyA11yHostComponentNgFactory,
  );

  test('campo monetario tem nome e liga helper e erro', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final currency = fixture.assertOnlyInstance.currency!;
    final input = fixture.rootElement.querySelector('input')!;

    expect(input.getAttribute('aria-label'), 'Valor da causa');
    expect(fixture.rootElement.querySelector('#${currency.helperTextId}')?.text,
        contains('Em reais'));
    expect(input.getAttribute('aria-describedby'),
        '${currency.helperTextId} valor-extra');

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Informe o valor';
    });

    expect(fixture.rootElement.querySelector('#${currency.errorTextId}')?.text,
        contains('Informe o valor'));
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'),
        '${currency.errorTextId} ${currency.helperTextId} valor-extra');
  });
}
