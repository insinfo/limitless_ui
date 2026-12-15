// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/input/li_input_password_toggle_locale_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_input_password_toggle_locale_test.template.dart' as ng;

@Component(
  selector: 'password-toggle-locale-test-host',
  template: '''
    <li-input id="senha-input" type="password" [passwordToggle]="true"
        [locale]="locale" [(ngModel)]="password"></li-input>
    <li-password-input id="senha-password" [locale]="locale"
        [(ngModel)]="secret"></li-password-input>
  ''',
  directives: [
    coreDirectives,
    formDirectives,
    LiInputComponent,
    LiPasswordInputComponent,
  ],
)
class PasswordToggleLocaleHostComponent {
  String locale = 'pt_BR';
  String password = '';
  String secret = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<PasswordToggleLocaleHostComponent>(
    ng.PasswordToggleLocaleHostComponentNgFactory,
  );

  List<html.Element> togglesOf(NgTestFixture fixture) => fixture.rootElement
      .querySelectorAll('.li-input__password-toggle')
      .toList();

  test('botao de mostrar senha tem nome em portugues por padrao', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final toggles = togglesOf(fixture);
    expect(toggles, hasLength(2));
    for (final toggle in toggles) {
      expect(toggle.getAttribute('aria-label'), 'Mostrar senha');
    }

    await fixture.update((_) => toggles.first.click());
    expect(
        togglesOf(fixture).first.getAttribute('aria-label'), 'Ocultar senha');
  });

  test('botao de mostrar senha segue o locale en', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.locale = 'en');
    await fixture.update();
    final toggles = togglesOf(fixture);
    for (final toggle in toggles) {
      expect(toggle.getAttribute('aria-label'), 'Show password',
          reason: 'o texto padrão vinha fixo em português');
    }

    await fixture.update((_) => toggles.last.click());
    expect(togglesOf(fixture).last.getAttribute('aria-label'), 'Hide password');
  });
}
