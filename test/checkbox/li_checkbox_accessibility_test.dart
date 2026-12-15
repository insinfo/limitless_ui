// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/checkbox/li_checkbox_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_checkbox_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-checkbox-a11y-test-host',
  template: '''
    <li-checkbox
        id="aceite"
        label="Aceito os termos"
        helperText="Leia antes de aceitar"
        describedBy="aceite-extra"
        [errorText]="errorText"
        [invalid]="invalid"
        [(ngModel)]="accepted">
    </li-checkbox>

    <li-checkbox-group
        #group
        ariaLabel="Canais"
        helperText="Marque ao menos um"
        [errorText]="errorText"
        [invalid]="invalid">
      <li-checkbox label="E-mail" [(ngModel)]="email"></li-checkbox>
    </li-checkbox-group>
    <p id="aceite-extra">Texto externo</p>
  ''',
  directives: [
    coreDirectives,
    formDirectives,
    LiCheckboxComponent,
    LiCheckboxGroupComponent,
  ],
)
class CheckboxA11yHostComponent {
  @ViewChild('group')
  LiCheckboxGroupComponent? group;

  bool accepted = false;
  bool email = false;
  bool invalid = false;
  String errorText = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<CheckboxA11yHostComponent>(
    ng.CheckboxA11yHostComponentNgFactory,
  );

  test('checkbox liga helper, erro e describedBy ao input', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final input =
        fixture.rootElement.querySelector('input#aceite') as html.InputElement;

    expect(fixture.rootElement.querySelector('#aceite-helper')?.text,
        contains('Leia antes de aceitar'));
    expect(
        input.getAttribute('aria-describedby'), 'aceite-helper aceite-extra');
    expect(input.getAttribute('aria-invalid'), isNull);

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Aceite os termos';
    });

    expect(fixture.rootElement.querySelector('#aceite-invalid-feedback')?.text,
        contains('Aceite os termos'));
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'),
        'aceite-invalid-feedback aceite-helper aceite-extra');
  });

  test('grupo de checkbox tem nome e liga as proprias mensagens', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final group = fixture.assertOnlyInstance.group!;
    final fieldset =
        fixture.rootElement.querySelector('[data-label="li_checkbox_group"]')!;

    expect(fieldset.getAttribute('aria-label'), 'Canais');
    expect(fixture.rootElement.querySelector('#${group.helperTextId}')?.text,
        contains('Marque ao menos um'));
    expect(fieldset.getAttribute('aria-describedby'), group.helperTextId);

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Escolha um canal';
    });

    expect(fixture.rootElement.querySelector('#${group.errorTextId}')?.text,
        contains('Escolha um canal'));
    expect(fieldset.getAttribute('aria-describedby'),
        '${group.errorTextId} ${group.helperTextId}');
  });
}
