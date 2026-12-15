// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/multi_select/li_multi_select_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_multi_select_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-multi-select-a11y-test-host',
  template: '''
    <li-multi-select
        #multi
        [dataSource]="options"
        labelKey="label"
        valueKey="id"
        helperText="Marque os canais"
        describedBy="canais-extra"
        [errorText]="errorText"
        [invalid]="invalid"
        [showClearButton]="true"
        [(ngModel)]="selected">
    </li-multi-select>
    <p id="canais-extra">Texto externo</p>
  ''',
  directives: [coreDirectives, formDirectives, LiMultiSelectComponent],
)
class MultiSelectA11yHostComponent {
  @ViewChild('multi')
  LiMultiSelectComponent? multi;

  List<dynamic> selected = <dynamic>[];
  bool invalid = false;
  String errorText = '';

  final List<Map<String, dynamic>> options = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'email', 'label': 'E-mail'},
    <String, dynamic>{'id': 'push', 'label': 'Push'},
    <String, dynamic>{'id': 'sms', 'label': 'SMS'},
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<MultiSelectA11yHostComponent>(
    ng.MultiSelectA11yHostComponentNgFactory,
  );

  html.Element trigger(NgTestFixture fixture) =>
      fixture.rootElement.querySelector('[data-label="li_ms_toggle"]')!;

  Future<html.KeyboardEvent> press(NgTestFixture fixture, String key) async {
    final event = _keydown(key);
    await fixture.update((_) => trigger(fixture).dispatchEvent(event));
    return event;
  }

  test('liga helper, erro e describedBy ao combobox com ids estaveis',
      () async {
    final fixture = await testBed.create();
    await fixture.update();
    final multi = fixture.assertOnlyInstance.multi!;

    expect(fixture.rootElement.querySelector('#${multi.helperTextId}')?.text,
        contains('Marque os canais'));
    expect(trigger(fixture).getAttribute('aria-describedby'),
        '${multi.helperTextId} canais-extra');

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Escolha um canal';
    });

    expect(fixture.rootElement.querySelector('#${multi.errorTextId}')?.text,
        contains('Escolha um canal'));
    expect(trigger(fixture).getAttribute('aria-invalid'), 'true');
    expect(trigger(fixture).getAttribute('aria-describedby'),
        '${multi.errorTextId} ${multi.helperTextId} canais-extra');
  });

  test('setas destacam opcoes e Espaco marca sem fechar o painel', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final host = fixture.assertOnlyInstance;
    final multi = host.multi!;

    final open = await press(fixture, 'ArrowDown');
    expect(open.defaultPrevented, isTrue);
    expect(multi.dropdownOpen, isTrue);
    expect(trigger(fixture).getAttribute('aria-activedescendant'),
        multi.optionId(0));

    await press(fixture, 'ArrowDown');
    expect(trigger(fixture).getAttribute('aria-activedescendant'),
        multi.optionId(1));
    // The panel is portalled to the body while open.
    final option = html.document.querySelector('#${multi.optionId(1)}')!;
    expect(option.classes, contains('dropdown-item-hover'));

    await press(fixture, ' ');
    expect(host.selected, <dynamic>['push']);
    expect(option.getAttribute('aria-selected'), 'true');
    expect(multi.dropdownOpen, isTrue,
        reason: 'na lista multisseleção o painel continua aberto');

    await press(fixture, 'End');
    expect(trigger(fixture).getAttribute('aria-activedescendant'),
        multi.optionId(2));
    await press(fixture, 'Enter');
    expect(host.selected, <dynamic>['push', 'sms']);

    await press(fixture, 'Home');
    await press(fixture, 'ArrowUp');
    expect(trigger(fixture).getAttribute('aria-activedescendant'),
        multi.optionId(0),
        reason: 'para no começo, sem dar a volta');

    await press(fixture, 'Escape');
    expect(multi.dropdownOpen, isFalse);
    expect(trigger(fixture).getAttribute('aria-activedescendant'), isNull);
  });

  test('Delete limpa a selecao e o checkbox interno fica fora da arvore',
      () async {
    final fixture = await testBed.create();
    await fixture.update((h) => h.selected = <dynamic>['email']);
    await fixture.update();
    final host = fixture.assertOnlyInstance;

    final check =
        fixture.rootElement.querySelector('[data-label="li_ms_check_0"]')!;
    expect(check.getAttribute('aria-hidden'), 'true',
        reason: 'a opção já expõe aria-selected');

    await press(fixture, 'Delete');
    expect(host.selected, isEmpty);
  });
}

html.KeyboardEvent _keydown(String key) => js_util.callConstructor(
      js_util.getProperty(html.window, 'KeyboardEvent'),
      <Object>[
        'keydown',
        js_util.jsify(<String, Object>{
          'key': key,
          'bubbles': true,
          'cancelable': true,
        }),
      ],
    ) as html.KeyboardEvent;
