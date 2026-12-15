// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/button/li_button_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_button_accessibility_test.template.dart' as ng;

@Component(
  selector: 'button-a11y-test-host',
  template: '''
    <li-button id="icon-text" [iconOnly]="true" iconClass="ph-trash">Excluir</li-button>
    <li-button id="icon-label" [iconOnly]="true" iconClass="ph-gear"
        ariaLabel="Settings"></li-button>
    <li-button id="loading" [loading]="loading" [locale]="locale">Salvar</li-button>
  ''',
  directives: [liButtonDirectives],
)
class ButtonA11yHostComponent {
  bool loading = true;
  String locale = 'pt_BR';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<ButtonA11yHostComponent>(ng.ButtonA11yHostComponentNgFactory);

  test('icon-only button keeps the projected text as its name', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final button = fixture.rootElement.querySelector('#icon-text button')!;
    final text = button.querySelector('span:not([class*="btn-labeled"])')!;

    expect(text.classes.contains('d-none'), isFalse,
        reason: 'display:none removes the text from the accessible name');
    expect(text.classes.contains('visually-hidden'), isTrue);
    expect(text.text!.trim(), 'Excluir');
    expect(button.querySelector('i')!.getAttribute('aria-hidden'), 'true');
  });

  test('ariaLabel names the button', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final button = fixture.rootElement.querySelector('#icon-label button')!;
    expect(button.getAttribute('aria-label'), 'Settings');
  });

  test('loading state sets aria-busy and speaks the locale text', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final button = fixture.rootElement.querySelector('#loading button')!;
    expect(button.getAttribute('aria-busy'), 'true');
    expect(button.querySelector('.visually-hidden')!.text, contains('Carregando'));

    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    expect(button.querySelector('.visually-hidden')!.text, contains('Loading'));

    await fixture.update((host) => host.loading = false);
    await _settle(fixture);
    expect(button.getAttribute('aria-busy'), isNull);
  });
}

Future<void> _settle(NgTestFixture<ButtonA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
