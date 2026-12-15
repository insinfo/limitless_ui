// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/token_field/li_token_field_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_token_field_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-token-field-a11y-test-host',
  template: '''
    <li-token-field
        ariaLabel="Processos"
        describedBy="processos-extra"
        [locale]="locale"
        [(ngModel)]="tokens">
    </li-token-field>
    <p id="processos-extra">Separe por vírgula</p>
  ''',
  directives: [coreDirectives, formDirectives, LiTokenFieldComponent],
)
class TokenFieldA11yHostComponent {
  String locale = 'pt_BR';
  List<String> tokens = <String>['123/2024'];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<TokenFieldA11yHostComponent>(
    ng.TokenFieldA11yHostComponentNgFactory,
  );

  test('botao de remover tem nome e o campo tem rotulo em portugues', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final remove =
        fixture.rootElement.querySelector('[data-label="li_token_remove_0"]')!;
    final input =
        fixture.rootElement.querySelector('[data-label="li_token_input"]')!;
    final menu =
        fixture.rootElement.querySelector('[data-label="li_dm_btn_toggle"]');

    expect(remove.getAttribute('aria-label'), 'Remover 123/2024');
    expect(remove.querySelector('[aria-hidden="true"]')?.text?.trim(), '×');
    expect(input.getAttribute('aria-label'), 'Processos');
    expect(input.getAttribute('aria-describedby'), 'processos-extra');
    expect(menu?.getAttribute('aria-label'), 'Abrir opções');
  });

  test('botao de remover tem nome em ingles com locale en', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.locale = 'en');
    await fixture.update();
    expect(
        fixture.rootElement
            .querySelector('[data-label="li_token_remove_0"]')!
            .getAttribute('aria-label'),
        'Remove 123/2024');
    expect(
        fixture.rootElement
            .querySelector('[data-label="li_dm_btn_toggle"]')
            ?.getAttribute('aria-label'),
        'Open options');
  });
}
