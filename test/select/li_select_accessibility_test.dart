// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/select/li_select_accessibility_test.dart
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

import 'li_select_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-select-a11y-test-host',
  template: '''
    <li-select
        #select
        [dataSource]="options"
        labelKey="label"
        valueKey="id"
        helperText="Escolha uma cidade"
        describedBy="cidade-extra"
        [errorText]="errorText"
        [invalid]="invalid"
        [showClearButton]="true"
        [(ngModel)]="selected">
    </li-select>
    <p id="cidade-extra">Texto externo</p>
  ''',
  directives: [coreDirectives, formDirectives, LiSelectComponent],
)
class SelectA11yHostComponent {
  @ViewChild('select')
  LiSelectComponent? select;

  String? selected = 'b';
  bool invalid = false;
  String errorText = '';

  final List<Map<String, dynamic>> options = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'a', 'label': 'Araraquara'},
    <String, dynamic>{'id': 'b', 'label': 'Bauru'},
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<SelectA11yHostComponent>(
    ng.SelectA11yHostComponentNgFactory,
  );

  html.Element trigger(NgTestFixture fixture) =>
      fixture.rootElement.querySelector('[data-label="li_select_toggle"]')!;

  test('liga helper, erro e describedBy ao combobox com ids estaveis',
      () async {
    final fixture = await testBed.create();
    await fixture.update();
    final host = fixture.assertOnlyInstance;
    final select = host.select!;

    final helper = fixture.rootElement.querySelector('#${select.helperTextId}');
    expect(helper, isNotNull, reason: 'o helper precisa de id');
    expect(helper!.text, contains('Escolha uma cidade'));
    expect(trigger(fixture).getAttribute('aria-describedby'),
        '${select.helperTextId} cidade-extra');
    expect(trigger(fixture).getAttribute('aria-invalid'), isNull);

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Informe a cidade';
    });

    final error = fixture.rootElement.querySelector('#${select.errorTextId}');
    expect(error, isNotNull);
    expect(error!.text, contains('Informe a cidade'));
    expect(trigger(fixture).getAttribute('aria-invalid'), 'true');
    expect(trigger(fixture).getAttribute('aria-describedby'),
        '${select.errorTextId} ${select.helperTextId} cidade-extra');
  });

  test('ids das mensagens sao unicos por instancia', () async {
    final first = await testBed.create();
    final firstId = first.assertOnlyInstance.select!.helperTextId;
    await first.dispose();
    final second = await testBed.create();
    expect(second.assertOnlyInstance.select!.helperTextId, isNot(firstId));
  });

  test('Delete no combobox fechado limpa a selecao do botao de limpar',
      () async {
    final fixture = await testBed.create();
    await fixture.update();
    final host = fixture.assertOnlyInstance;
    expect(host.selected, 'b');

    final event = _keydown('Delete');
    await fixture.update((_) => trigger(fixture).dispatchEvent(event));

    expect(host.selected, isNull,
        reason: 'o botão de limpar fica dentro do combobox e não recebe foco; '
            'Delete é o caminho pelo teclado');
    expect(event.defaultPrevented, isTrue);
  });

  test('campo de busca expoe a opcao destacada por aria-activedescendant',
      () async {
    final fixture = await testBed.create();
    await fixture.update();
    final host = fixture.assertOnlyInstance;

    await fixture.update((_) => host.select!.openDropdown());
    // The panel is portalled to the body while open.
    final search =
        html.document.querySelector('[data-label="li_select_search"]')!;
    expect(search.getAttribute('aria-controls'), host.select!.listboxId);
    expect(search.getAttribute('aria-autocomplete'), 'list');

    await fixture.update((_) => search.dispatchEvent(_keydown('ArrowDown')));
    expect(search.getAttribute('aria-activedescendant'),
        host.select!.activeDescendantId);
    expect(search.getAttribute('aria-activedescendant'), isNotNull);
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
