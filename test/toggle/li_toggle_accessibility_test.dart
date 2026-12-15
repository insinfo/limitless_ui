// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/toggle/li_toggle_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_toggle_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-toggle-a11y-test-host',
  template: '''
    <li-toggle
        id="avisos"
        label="Receber avisos"
        helperText="Por e-mail"
        describedBy="avisos-extra"
        [errorText]="errorText"
        [invalid]="invalid"
        [(ngModel)]="enabled">
    </li-toggle>
    <p id="avisos-extra">Texto externo</p>
  ''',
  directives: [coreDirectives, formDirectives, LiToggleComponent],
)
class ToggleA11yHostComponent {
  bool enabled = false;
  bool invalid = false;
  String errorText = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<ToggleA11yHostComponent>(
    ng.ToggleA11yHostComponentNgFactory,
  );

  test('toggle e um switch nativo com mensagens ligadas', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final input =
        fixture.rootElement.querySelector('input#avisos') as html.InputElement;

    expect(input.getAttribute('role'), 'switch');
    expect(input.type, 'checkbox',
        reason: 'o estado ligado/desligado vem do checked nativo');
    expect(
        input.getAttribute('aria-describedby'), 'avisos-helper avisos-extra');

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Obrigatório';
    });

    expect(fixture.rootElement.querySelector('#avisos-invalid-feedback')?.text,
        contains('Obrigatório'));
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'),
        'avisos-invalid-feedback avisos-helper avisos-extra');
  });
}
