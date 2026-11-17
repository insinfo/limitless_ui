// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/datatable_select/li_datatable_select_focus_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:essential_core/essential_core.dart';
import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_datatable_select_focus_test.template.dart' as ng;

class Person {
  const Person(this.id, this.name);

  final int id;
  final String name;
}

@Component(
  selector: 'li-datatable-select-focus-test-host',
  template: '''
    <li-datatable-select
      #auto
      [autofocusSearch]="true"
      [settings]="settings"
      [dataTableFilter]="filter"
      [data]="data"
      [searchInFields]="searchFields"
      [itemLabelBuilder]="personLabel"
      [itemValueBuilder]="personValue">
    </li-datatable-select>

    <li-datatable-select
      #manual
      [settings]="settings"
      [dataTableFilter]="filter"
      [data]="data"
      [searchInFields]="searchFields"
      [itemLabelBuilder]="personLabel"
      [itemValueBuilder]="personValue"
      (openChange)="onManualOpenChange(\$event)">
    </li-datatable-select>
  ''',
  directives: [coreDirectives, formDirectives, LiDatatableSelectComponent],
)
class DatatableSelectFocusHostComponent {
  @ViewChild('auto')
  LiDatatableSelectComponent? auto;

  @ViewChild('manual')
  LiDatatableSelectComponent? manual;

  bool focusManualOnOpen = false;

  Filters filter = Filters(limit: 5, offset: 0);

  final List<DatatableSearchField> searchFields = <DatatableSearchField>[
    DatatableSearchField(field: 'name', operator: 'like', label: 'Nome'),
  ];

  DataFrame<Person> data = DataFrame<Person>(
    items: const <Person>[
      Person(1, 'Ana Souza'),
      Person(2, 'Maria Silva'),
    ],
    totalRecords: 2,
  );

  DatatableSettings settings = DatatableSettings(
    colsDefinitions: <DatatableCol>[
      DatatableCol(
        key: 'name',
        title: 'Nome',
        customRenderString: (Map<String, dynamic> _, dynamic row) =>
            (row as Person).name,
      ),
    ],
  );

  void onManualOpenChange(bool open) {
    if (open && focusManualOnOpen) {
      manual!.setInputSearchFocus();
    }
  }

  String personLabel(dynamic instance) => (instance as Person).name;

  dynamic personValue(dynamic instance) => (instance as Person).id;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<DatatableSelectFocusHostComponent>(
    ng.DatatableSelectFocusHostComponentNgFactory,
  );

  bool searchFieldFocused() {
    final active = html.document.activeElement;
    return active is html.InputElement &&
        active.classes.contains('data-table-search-field');
  }

  test('autofocusSearch focuses the search field on every open', () async {
    final fixture = await testBed.create();
    final host = fixture.assertOnlyInstance;

    await fixture.update((_) => host.auto!.openModal());
    expect(searchFieldFocused(), isTrue);

    await fixture.update((_) => host.auto!.closeModal());
    expect(searchFieldFocused(), isFalse);

    await fixture.update((_) => host.auto!.openModal());
    expect(searchFieldFocused(), isTrue);

    await fixture.update((_) => host.auto!.closeModal());
  });

  test('without autofocusSearch the search field is not focused', () async {
    final fixture = await testBed.create();
    final host = fixture.assertOnlyInstance;

    await fixture.update((_) => host.manual!.openModal());
    expect(searchFieldFocused(), isFalse);

    await fixture.update((_) => host.manual!.closeModal());
  });

  test('setInputSearchFocus works with the modal open', () async {
    final fixture = await testBed.create();
    final host = fixture.assertOnlyInstance;

    await fixture.update((_) => host.manual!.openModal());
    await fixture.update((_) => host.manual!.setInputSearchFocus());
    expect(searchFieldFocused(), isTrue);

    await fixture.update((_) => host.manual!.closeModal());
  });

  test('setInputSearchFocus from openChange waits for the lazy datatable',
      () async {
    final fixture = await testBed.create();
    final host = fixture.assertOnlyInstance;

    await fixture.update((h) => h.focusManualOnOpen = true);
    await fixture.update((_) => host.manual!.openModal());
    expect(searchFieldFocused(), isTrue);

    await fixture.update((_) => host.manual!.closeModal());
  });

  test('a pending request is dropped when the modal closes', () async {
    final fixture = await testBed.create();
    final host = fixture.assertOnlyInstance;

    // Called while closed: kept for the next open.
    await fixture.update((_) => host.manual!.setInputSearchFocus());
    await fixture.update((_) => host.manual!.openModal());
    expect(searchFieldFocused(), isTrue);

    await fixture.update((_) => host.manual!.closeModal());
    await fixture.update((_) => host.manual!.openModal());
    expect(searchFieldFocused(), isFalse);

    await fixture.update((_) => host.manual!.closeModal());
  });
}
