// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/typeahead/li_typeahead_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_typeahead_accessibility_test.template.dart' as ng;

@Component(
  selector: 'typeahead-a11y-test-host',
  template: '''
    <li-typeahead
        #typeahead
        container="inline"
        ariaLabel="Estado"
        describedBy="estado-extra"
        [locale]="locale"
        [dataSource]="states"
        [debounceMs]="0"
        [minLength]="1"
        [validationErrorText]="validationErrorText"
        [invalid]="invalid"
        [(ngModel)]="selected">
    </li-typeahead>
    <p id="estado-extra">Texto externo</p>
  ''',
  directives: [coreDirectives, formDirectives, LiTypeaheadComponent],
)
class TypeaheadA11yHostComponent {
  @ViewChild('typeahead')
  LiTypeaheadComponent? typeahead;

  String locale = 'pt_BR';
  dynamic selected;
  bool invalid = false;
  String validationErrorText = '';
  final List<String> states = <String>['Alabama', 'Alaska', 'Arizona'];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<TypeaheadA11yHostComponent>(
    ng.TypeaheadA11yHostComponentNgFactory,
  );

  html.InputElement inputOf(NgTestFixture fixture) =>
      fixture.rootElement.querySelector('[data-label="li_ta_input"]')
          as html.InputElement;

  String liveOf(NgTestFixture fixture) =>
      (fixture.rootElement.querySelector('[data-label="li_ta_live"]')?.text ??
              '')
          .trim();

  Future<void> type(NgTestFixture fixture, String text) async {
    await fixture.update((_) {
      final input = inputOf(fixture);
      input.focus();
      input.value = text;
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await fixture.update();
  }

  test('combobox com nome, aria-autocomplete e mensagens ligadas', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final typeahead = fixture.assertOnlyInstance.typeahead!;
    final input = inputOf(fixture);

    expect(input.getAttribute('role'), 'combobox');
    expect(input.getAttribute('aria-label'), 'Estado');
    expect(input.getAttribute('aria-autocomplete'), 'list');
    expect(input.getAttribute('aria-describedby'), 'estado-extra');

    await fixture.update((h) {
      h.invalid = true;
      h.validationErrorText = 'Escolha um estado';
    });

    expect(fixture.rootElement.querySelector('#${typeahead.errorTextId}')?.text,
        contains('Escolha um estado'));
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'),
        '${typeahead.errorTextId} estado-extra');
  });

  test('anuncia a contagem de resultados e nenhum resultado em portugues',
      () async {
    final fixture = await testBed.create();
    await fixture.update();
    final live =
        fixture.rootElement.querySelector('[data-label="li_ta_live"]')!;
    expect(live.getAttribute('role'), 'status');

    await type(fixture, 'ala');
    expect(liveOf(fixture), '2 resultados');
    expect(inputOf(fixture).getAttribute('aria-expanded'), 'true');
    final options = fixture.rootElement.querySelectorAll('[role="option"]');
    expect(options.first.getAttribute('tabindex'), '-1',
        reason: 'as opções não entram no Tab; o foco fica no campo');

    await type(fixture, 'xyz');
    expect(liveOf(fixture), 'Nenhum resultado');
  });

  test('anuncia a contagem de resultados em ingles com locale en', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.locale = 'en');
    await fixture.update();

    await type(fixture, 'ariz');
    expect(liveOf(fixture), '1 result');

    await type(fixture, 'xyz');
    expect(liveOf(fixture), 'No results');
  });
}
