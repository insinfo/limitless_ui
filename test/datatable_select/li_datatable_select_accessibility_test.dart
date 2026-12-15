// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/datatable_select/li_datatable_select_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'package:essential_core/essential_core.dart';
import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_datatable_select_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-datatable-select-a11y-test-host',
  template: '''
    <li-datatable-select
      #select
      helperText="Escolha uma pessoa"
      describedBy="pessoa-extra"
      [errorText]="errorText"
      [invalid]="invalid"
      [settings]="settings"
      [dataTableFilter]="filter"
      [data]="data"
      [itemLabelBuilder]="personLabel"
      [itemValueBuilder]="personValue">
    </li-datatable-select>
    <p id="pessoa-extra">Texto externo</p>
  ''',
  directives: [coreDirectives, formDirectives, LiDatatableSelectComponent],
)
class DatatableSelectA11yHostComponent {
  @ViewChild('select')
  LiDatatableSelectComponent? select;

  bool invalid = false;
  String errorText = '';
  Filters filter = Filters(limit: 5, offset: 0);

  DataFrame<Map<String, dynamic>> data = DataFrame<Map<String, dynamic>>(
    items: <Map<String, dynamic>>[
      <String, dynamic>{'id': 1, 'name': 'Ana'},
    ],
    totalRecords: 1,
  );

  DatatableSettings settings = DatatableSettings(
    colsDefinitions: <DatatableCol>[DatatableCol(key: 'name', title: 'Nome')],
  );

  String personLabel(dynamic instance) =>
      (instance as Map<String, dynamic>)['name'] as String;

  dynamic personValue(dynamic instance) =>
      (instance as Map<String, dynamic>)['id'];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<DatatableSelectA11yHostComponent>(
    ng.DatatableSelectA11yHostComponentNgFactory,
  );

  test('liga helper, erro e describedBy ao gatilho', () async {
    final fixture = await testBed.create();
    await fixture.update();
    final select = fixture.assertOnlyInstance.select!;
    final trigger =
        fixture.rootElement.querySelector('[data-label="li_dts_toggle"]')!;

    expect(fixture.rootElement.querySelector('#${select.helperTextId}')?.text,
        contains('Escolha uma pessoa'));
    expect(trigger.getAttribute('aria-describedby'),
        '${select.helperTextId} pessoa-extra');

    await fixture.update((h) {
      h.invalid = true;
      h.errorText = 'Escolha alguém';
    });

    expect(fixture.rootElement.querySelector('#${select.errorTextId}')?.text,
        contains('Escolha alguém'));
    expect(trigger.getAttribute('aria-invalid'), 'true');
    expect(trigger.getAttribute('aria-describedby'),
        '${select.errorTextId} ${select.helperTextId} pessoa-extra');
  });
}
