// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/radio/li_radio_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_radio_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-radio-a11y-test-host',
  template: '''
    <li-radio-group
        #group
        legend="Turno"
        helperText="Escolha um turno"
        describedBy="turno-extra"
        [errorText]="errorText"
        [invalid]="invalid">
      <li-radio id="manha" name="turno" value="m" label="Manhã"
          helperText="Das 8h às 12h"
          [errorText]="errorText" [invalid]="invalid"
          [(ngModel)]="turno"></li-radio>
    </li-radio-group>

    <li-radio-group #unnamed ariaLabel="Prioridade">
      <li-radio name="prio" value="a" label="Alta" [(ngModel)]="prio"></li-radio>
    </li-radio-group>
    <p id="turno-extra">Texto externo</p>
  ''',
  directives: [
    coreDirectives,
    formDirectives,
    LiRadioComponent,
    LiRadioGroupComponent,
  ],
)
class RadioA11yHostComponent {
  @ViewChild('group')
  LiRadioGroupComponent? group;

  String? turno;
  String? prio;
  bool invalid = false;
  String errorText = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<RadioA11yHostComponent>(
    ng.RadioA11yHostComponentNgFactory,
  );

  test('grupo de radio e radiogroup com nome e mensagens ligadas', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final group = fixture.assertOnlyInstance.group!;
    final groups =
        fixture.rootElement.querySelectorAll('[data-label="li_radio_group"]');

    expect(groups.first.getAttribute('role'), 'radiogroup');
    expect(groups.first.querySelector('legend')?.text, contains('Turno'));
    expect(groups.last.getAttribute('role'), 'radiogroup');
    expect(groups.last.getAttribute('aria-label'), 'Prioridade');
    expect(groups.first.getAttribute('aria-describedby'),
        '${group.helperTextId} turno-extra');

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Escolha o turno';
    });

    expect(fixture.rootElement.querySelector('#${group.errorTextId}')?.text,
        contains('Escolha o turno'));
    expect(groups.first.getAttribute('aria-describedby'),
        '${group.errorTextId} ${group.helperTextId} turno-extra');
  });

  test('radio liga as proprias mensagens ao input', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final input =
        fixture.rootElement.querySelector('input#manha') as html.InputElement;

    expect(fixture.rootElement.querySelector('#manha-helper')?.text,
        contains('Das 8h às 12h'));
    expect(input.getAttribute('aria-describedby'), 'manha-helper');

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Escolha o turno';
    });

    expect(fixture.rootElement.querySelector('#manha-invalid-feedback'),
        isNotNull);
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'),
        'manha-invalid-feedback manha-helper');
  });
}
