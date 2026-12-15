// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/modal/li_modal_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_modal_accessibility_test.template.dart' as ng;

/// The close button of the header shows only an `×`: without an
/// `aria-label` screen readers announce "button" and nothing else
/// (WCAG 4.1.2).
@Component(
  selector: 'modal-accessibility-host',
  template: '''
    <li-modal #ptModal title-text="Português" [start-open]="true"></li-modal>
    <li-modal #enModal title-text="English" locale="en_US" [start-open]="true"></li-modal>
    <li-modal #ownModal title-text="Own" locale="en"
        closeButtonAriaLabel="Fechar ficha" [start-open]="true"></li-modal>
  ''',
  directives: [coreDirectives, LiModalComponent],
)
class ModalAccessibilityHostComponent {}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<ModalAccessibilityHostComponent>(
    ng.ModalAccessibilityHostComponentNgFactory,
  );

  String? closeLabelOf(String title) => html.document.body!
      .querySelectorAll('[data-label="li_mdl_close"]')
      .firstWhere((button) =>
          button.closest('.modal-content')!.text!.contains(title))
      .getAttribute('aria-label');

  test('close button is named in Portuguese by default', () async {
    final fixture = await testBed.create();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await fixture.update((_) {});

    expect(closeLabelOf('Português'), 'Fechar');
  });

  test('close button follows locale en', () async {
    final fixture = await testBed.create();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await fixture.update((_) {});

    expect(closeLabelOf('English'), 'Close');
  });

  test('closeButtonAriaLabel wins over locale', () async {
    final fixture = await testBed.create();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await fixture.update((_) {});

    expect(closeLabelOf('Own'), 'Fechar ficha');
  });
}
