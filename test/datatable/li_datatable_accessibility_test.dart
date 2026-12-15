// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/datatable/li_datatable_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html';
import 'dart:js_util' as js_util;

import 'package:essential_core/essential_core.dart';
import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_datatable_accessibility_test.template.dart' as ng;

@Component(
  selector: 'test-host',
  template: '''
    <li-datatable
      [dataTableFilter]="filter"
      [data]="data"
      [settings]="settings"
      [searchInFields]="searchInFields"
      [showExportMenu]="true"
      [locale]="locale"
      [searchButtonTitle]="searchButtonTitle"
      (dataRequest)="onDataRequest(\$event)">
    </li-datatable>
  ''',
  directives: [coreDirectives, LiDataTableComponent],
)
class A11yHostComponent {
  Filters filter = Filters(limit: 10, offset: 0);

  DataFrame<Map<String, dynamic>> data = DataFrame<Map<String, dynamic>>(
    items: <Map<String, dynamic>>[
      <String, dynamic>{'nome': 'Ana', 'idade': 30},
      <String, dynamic>{'nome': 'Bruno', 'idade': 40},
    ],
    totalRecords: 2,
  );

  DatatableSettings settings = DatatableSettings(
    colsDefinitions: <DatatableCol>[
      DatatableCol(
        key: 'nome',
        title: 'Nome',
        sortingBy: 'nome',
        enableSorting: true,
        defaultSortDirection: 'asc',
      ),
      DatatableCol(key: 'idade', title: 'Idade'),
    ],
  );

  List<DatatableSearchField> searchInFields = <DatatableSearchField>[
    DatatableSearchField(label: 'Nome', field: 'nome', operator: 'like'),
  ];

  String locale = 'pt_BR';
  String searchButtonTitle = '';
  Filters? lastDataRequest;

  @ViewChild(LiDataTableComponent)
  LiDataTableComponent? table;

  void onDataRequest(Filters filters) {
    lastDataRequest = Filters()..fillFromFilters(filters);
  }
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<A11yHostComponent>(
    ng.A11yHostComponentNgFactory,
  );

  Future<NgTestFixture<A11yHostComponent>> create({
    String locale = 'pt_BR',
    bool empty = false,
  }) async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.locale = locale;
      if (empty) {
        host.data = DataFrame<Map<String, dynamic>>(
          items: <Map<String, dynamic>>[],
          totalRecords: 0,
        );
      }
    });
    await _settle(fixture);
    return fixture;
  }

  CheckboxInputElement selectAllOf(NgTestFixture<A11yHostComponent> f) =>
      f.rootElement.querySelector('thead .datatable-first-col input')
          as CheckboxInputElement;

  List<CheckboxInputElement> rowChecksOf(NgTestFixture<A11yHostComponent> f) =>
      f.rootElement
          .querySelectorAll('tbody .datatable-first-col input')
          .cast<CheckboxInputElement>()
          .toList();

  TableCellElement headerOf(NgTestFixture<A11yHostComponent> f, String key) =>
      f.rootElement.querySelector('thead th[data-key="$key"]')
          as TableCellElement;

  String statusTextOf(NgTestFixture<A11yHostComponent> f) =>
      (f.rootElement.querySelector('[data-label="li_dt_live"]')?.text ?? '')
          .trim();

  test('checkboxes de selecao entram no Tab e tem nome em portugues', () async {
    final fixture = await create();
    final selectAll = selectAllOf(fixture);
    final rowChecks = rowChecksOf(fixture);

    expect(selectAll.getAttribute('tabindex'), isNull,
        reason: 'o checkbox precisa ser alcançável pelo Tab');
    expect(selectAll.tabIndex, 0);
    expect(selectAll.getAttribute('aria-label'), 'Selecionar todas as linhas');
    expect(rowChecks, hasLength(2));
    expect(rowChecks.first.getAttribute('tabindex'), isNull);
    expect(rowChecks.first.getAttribute('aria-label'), 'Selecionar linha 1');
    expect(rowChecks.last.getAttribute('aria-label'), 'Selecionar linha 2');
  });

  test('checkboxes de selecao tem nome em ingles com locale en', () async {
    final fixture = await create(locale: 'en');
    expect(selectAllOf(fixture).getAttribute('aria-label'), 'Select all rows');
    expect(
        rowChecksOf(fixture).first.getAttribute('aria-label'), 'Select row 1');
  });

  test('selecionar todos fica indeterminado com selecao parcial', () async {
    final fixture = await create();

    await fixture.update((_) => rowChecksOf(fixture).first.click());
    expect(selectAllOf(fixture).indeterminate, isTrue,
        reason: 'uma linha de duas marcada deixa o estado misto');
    expect(selectAllOf(fixture).checked, isFalse);

    await fixture.update((_) => rowChecksOf(fixture).last.click());
    expect(selectAllOf(fixture).indeterminate, isFalse);
    expect(selectAllOf(fixture).checked, isTrue);

    await fixture.update((_) => selectAllOf(fixture).click());
    expect(selectAllOf(fixture).indeterminate, isFalse);
    expect(selectAllOf(fixture).checked, isFalse);
  });

  test('cabecalho ordenavel ordena com Enter e Espaco e expoe aria-sort',
      () async {
    final fixture = await create();
    final host = fixture.assertOnlyInstance;
    final sortable = headerOf(fixture, 'nome');
    final plain = headerOf(fixture, 'idade');

    expect(sortable.getAttribute('tabindex'), '0');
    expect(sortable.getAttribute('aria-sort'), 'none');
    expect(plain.getAttribute('tabindex'), isNull,
        reason: 'coluna sem ordenação não deve parar o Tab');
    expect(plain.getAttribute('aria-sort'), isNull);

    await fixture.update((_) {
      sortable.dispatchEvent(_keyboardEvent('keydown', 'Enter'));
    });
    expect(host.lastDataRequest?.orderBy, 'nome');
    expect(host.lastDataRequest?.orderDir, 'asc');
    expect(sortable.getAttribute('aria-sort'), 'ascending');

    final space = _keyboardEvent('keydown', ' ');
    await fixture.update((_) => sortable.dispatchEvent(space));
    expect(space.defaultPrevented, isTrue,
        reason: 'Espaço não pode rolar a página');
    expect(host.lastDataRequest?.orderDir, 'desc');
    expect(sortable.getAttribute('aria-sort'), 'descending');

    host.lastDataRequest = null;
    await fixture.update((_) {
      plain.dispatchEvent(_keyboardEvent('keydown', 'Enter'));
    });
    expect(host.lastDataRequest, isNull);
  });

  test('regiao viva anuncia nenhum registro e carregando em portugues',
      () async {
    final fixture = await create(empty: true);
    final live = fixture.rootElement.querySelector('[data-label="li_dt_live"]');
    expect(live, isNotNull);
    expect(live!.getAttribute('role'), 'status');
    expect(statusTextOf(fixture), 'Nenhum registro encontrado');

    await fixture.update((host) => host.table!.onRequestData());
    expect(statusTextOf(fixture), 'Carregando');
  });

  test('regiao viva anuncia em ingles com locale en', () async {
    final fixture = await create(locale: 'en', empty: true);
    expect(statusTextOf(fixture), 'No records found');

    await fixture.update((host) => host.table!.onRequestData());
    expect(statusTextOf(fixture), 'Loading');
  });

  test('busca, selects e botoes so de icone tem nome em portugues', () async {
    final fixture = await create();
    final root = fixture.rootElement;

    expect(
        root
            .querySelector('[data-label="li_dt_search"]')!
            .getAttribute('aria-label'),
        'Pesquisar');
    expect(
        root
            .querySelector('[data-label="li_dt_search_field"]')!
            .getAttribute('aria-label'),
        'Campo de busca');
    expect(
        root
            .querySelector('[data-label="li_dt_page_size"]')!
            .getAttribute('aria-label'),
        'Itens por página');
    expect(
        root
            .querySelector('[data-label="li_dt_search_btn"]')!
            .getAttribute('aria-label'),
        'Clique para buscar');
    expect(
        root
            .querySelector('[data-label="li_dt_export_btn"]')!
            .getAttribute('aria-label'),
        'Exportar para PDF/Excel');
    expect(
        root
            .querySelector('[data-label="li_dt_cols_btn"]')!
            .getAttribute('aria-label'),
        'Clique para exibir ou ocultar uma coluna');
    expect(
        root
            .querySelector('li-pagination nav, li-pagination [role]')
            ?.getAttribute('aria-label'),
        'Paginação');
  });

  test('busca, selects e botoes so de icone tem nome em ingles', () async {
    final fixture = await create(locale: 'en');
    final root = fixture.rootElement;

    expect(
        root
            .querySelector('[data-label="li_dt_search"]')!
            .getAttribute('aria-label'),
        'Search');
    expect(
        root
            .querySelector('[data-label="li_dt_search_field"]')!
            .getAttribute('aria-label'),
        'Search field');
    expect(
        root
            .querySelector('[data-label="li_dt_page_size"]')!
            .getAttribute('aria-label'),
        'Rows per page');
    expect(
        root
            .querySelector('[data-label="li_dt_search_btn"]')!
            .getAttribute('aria-label'),
        'Search');
    expect(
        root
            .querySelector('[data-label="li_dt_export_btn"]')!
            .getAttribute('aria-label'),
        'Export to PDF or Excel');
    expect(
        root
            .querySelector('[data-label="li_dt_cols_btn"]')!
            .getAttribute('aria-label'),
        'Show or hide columns');
    expect(
        root
            .querySelector('[data-label="li_dt_view_btn"]')!
            .getAttribute('aria-label'),
        'Switch between list and grid');
    expect(
        root
            .querySelector('li-pagination nav, li-pagination [role]')
            ?.getAttribute('aria-label'),
        'Pagination');
  });

  test('texto passado pela aplicacao vence o texto do locale', () async {
    final fixture = await create(locale: 'en');
    await fixture.update((host) {
      host.searchButtonTitle = 'Buscar agora';
    });
    expect(
        fixture.rootElement
            .querySelector('[data-label="li_dt_search_btn"]')!
            .getAttribute('aria-label'),
        'Buscar agora');
  });

  test('paginacao interna segue o locale da tabela (ingles)', () async {
    final fixture = await create(locale: 'en');
    final pageLinks = fixture.rootElement
        .querySelectorAll('[data-label="li_dt_page"] [aria-label]')
        .map((element) => element.getAttribute('aria-label'))
        .toList();
    expect(pageLinks, contains(LiA11yTexts.en.goToPage(1)),
        reason: 'o li-pagination interno precisa receber o locale');
  });

  test('paginacao interna segue o locale da tabela (pt_BR)', () async {
    final fixture = await create();
    final pageLinks = fixture.rootElement
        .querySelectorAll('[data-label="li_dt_page"] [aria-label]')
        .map((element) => element.getAttribute('aria-label'))
        .toList();
    expect(pageLinks, contains(LiA11yTexts.ptBr.goToPage(1)));
  });
}

KeyboardEvent _keyboardEvent(String type, String key) {
  return js_util.callConstructor(
    js_util.getProperty(window, 'KeyboardEvent'),
    <Object>[
      type,
      js_util.jsify(
          <String, Object>{'key': key, 'bubbles': true, 'cancelable': true}),
    ],
  ) as KeyboardEvent;
}

Future<void> _settle(NgTestFixture<A11yHostComponent> fixture) async {
  for (var i = 0; i < 3; i++) {
    await window.animationFrame;
  }
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
