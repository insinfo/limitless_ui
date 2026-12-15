// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/pagination/li_pagination_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_pagination_accessibility_test.template.dart' as ng;

@Component(
  selector: 'pagination-a11y-test-host',
  template: '''
    <li-pagination id="default-pagination" [collectionSize]="50" [page]="2"
        [boundaryLinks]="true" [locale]="locale"></li-pagination>
    <li-pagination id="custom-pagination" [collectionSize]="30" [page]="1"
        aria-label="Results pages" previousAriaLabel="Back"
        [locale]="locale"></li-pagination>
  ''',
  directives: [coreDirectives, LiPaginationComponent],
)
class PaginationA11yHostComponent {
  String locale = 'pt_BR';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<PaginationA11yHostComponent>(
      ng.PaginationA11yHostComponentNgFactory);

  test('default texts follow pt_BR', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final root = fixture.rootElement.querySelector('#default-pagination')!;

    expect(root.querySelector('nav')!.getAttribute('aria-label'), 'Paginação');
    expect(_label(root, 'li_pagination_first'), 'Primeira página');
    expect(_label(root, 'li_pagination_previous'), 'Página anterior');
    expect(_label(root, 'li_pagination_next'), 'Próxima página');
    expect(_label(root, 'li_pagination_last'), 'Última página');

    final current = root.querySelector('[aria-current="page"]')!;
    expect(current.text!.trim(), '2');
    expect(current.getAttribute('aria-label'), 'Página 2');
    final pages = root.querySelectorAll('[data-label="li_pagination_page"]');
    expect(pages.first.getAttribute('aria-label'), 'Página 1');
  });

  test('default texts follow locale en', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final root = fixture.rootElement.querySelector('#default-pagination')!;

    expect(root.querySelector('nav')!.getAttribute('aria-label'), 'Pagination');
    expect(_label(root, 'li_pagination_first'), 'First page');
    expect(_label(root, 'li_pagination_previous'), 'Previous page');
    expect(_label(root, 'li_pagination_next'), 'Next page');
    expect(_label(root, 'li_pagination_last'), 'Last page');
    expect(root.querySelector('[aria-current="page"]')!.getAttribute('aria-label'),
        'Page 2');
  });

  test('texts set by the application win', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final root = fixture.rootElement.querySelector('#custom-pagination')!;

    expect(root.querySelector('nav')!.getAttribute('aria-label'),
        'Results pages');
    expect(_label(root, 'li_pagination_previous'), 'Back');
    expect(_label(root, 'li_pagination_next'), 'Próxima página');
  });
}

String? _label(html.Element root, String dataLabel) =>
    root.querySelector('[data-label="$dataLabel"]')?.getAttribute('aria-label');

Future<void> _settle(NgTestFixture<PaginationA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
