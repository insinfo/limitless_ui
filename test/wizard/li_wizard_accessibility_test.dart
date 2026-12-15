// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/wizard/li_wizard_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_wizard_accessibility_test.template.dart' as ng;

@Component(
  selector: 'wizard-a11y-test-host',
  template: '''
    <li-wizard #wizard [locale]="locale">
      <li-wizard-step title="Account">Account body</li-wizard-step>
      <li-wizard-step title="Profile" [error]="profileError">Profile body</li-wizard-step>
      <li-wizard-step title="Review">Review body</li-wizard-step>
      <li-wizard-step title="Done">Done body</li-wizard-step>
    </li-wizard>
  ''',
  directives: [coreDirectives, liWizardDirectives],
)
class WizardA11yHostComponent {
  @ViewChild('wizard')
  LiWizardComponent? wizard;

  String locale = 'pt_BR';
  bool profileError = false;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<WizardA11yHostComponent>(ng.WizardA11yHostComponentNgFactory);

  test('steps list is named and locked steps leave the tab order', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final list = fixture.rootElement.querySelector('.steps ul')!;
    final links = _links(fixture);

    expect(list.getAttribute('aria-label'), 'Etapas');
    expect(links[0].getAttribute('tabindex'), isNull);
    expect(links[1].getAttribute('tabindex'), isNull,
        reason: 'the next step of a linear wizard can be opened');
    expect(links[2].getAttribute('tabindex'), '-1',
        reason: 'a step that cannot be opened is not a tab stop');
    expect(links[2].getAttribute('aria-disabled'), 'true');
    expect(links[3].getAttribute('tabindex'), '-1');
  });

  test('done and error states are spoken and step changes announced',
      () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.profileError = true);
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final status = fixture.rootElement.querySelector('[role="status"]')!;
    expect(status.text!.trim(), isEmpty,
        reason: 'nothing is announced before the user changes the step');

    await fixture.update((_) => host.wizard!.goNext());
    await _settle(fixture);

    final links = _links(fixture);
    expect(links[0].text, contains('concluída'));
    expect(links[1].text, contains('com erro'));
    expect(status.text!.trim(), 'Etapa 2 de 4: Profile');
  });

  test('screen reader texts follow locale en', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;

    await fixture.update((_) => host.wizard!.goNext());
    await _settle(fixture);

    expect(
        fixture.rootElement
            .querySelector('.steps ul')!
            .getAttribute('aria-label'),
        'Steps');
    expect(_links(fixture)[0].text, contains('completed'));
    expect(
        fixture.rootElement.querySelector('[role="status"]')!.text!.trim(),
        'Step 2 of 4: Profile');
  });
}

List<html.Element> _links(NgTestFixture<WizardA11yHostComponent> fixture) =>
    fixture.rootElement.querySelectorAll('.steps ul > li > a');

Future<void> _settle(NgTestFixture<WizardA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
