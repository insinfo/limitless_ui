// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/page_header/li_page_header_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_page_header_accessibility_test.template.dart' as ng;

@Component(
  selector: 'page-header-a11y-test-host',
  template: '''
    <li-pg-header id="default-header" title="Page" [locale]="locale"
        [breadcrumbItems]="items"></li-pg-header>
    <li-pg-header id="custom-header" title="Page" [locale]="locale"
        breadcrumbAriaLabel="Path" homeAriaLabel="Dashboard"
        [breadcrumbItems]="items"></li-pg-header>
  ''',
  directives: [coreDirectives, liPageHeaderDirectives],
)
class PageHeaderA11yHostComponent {
  String locale = 'pt_BR';

  final List<LiPageHeaderBreadcrumbItem> items =
      const <LiPageHeaderBreadcrumbItem>[
    LiPageHeaderBreadcrumbItem(label: 'Section', href: '#section'),
    LiPageHeaderBreadcrumbItem(label: 'Page', active: true),
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<PageHeaderA11yHostComponent>(
      ng.PageHeaderA11yHostComponentNgFactory);

  test('breadcrumb and home link names follow pt_BR by default', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final header = fixture.rootElement.querySelector('#default-header')!;
    final nav = header.querySelector('nav.li-breadcrumb')!;
    final home = header.querySelector('a[liBreadcrumbItem]')!;

    expect(nav.getAttribute('aria-label'), 'Trilha de navegação');
    expect(home.getAttribute('aria-label'), 'Início');
    expect(home.querySelector('i')!.getAttribute('aria-hidden'), 'true');
  });

  test('breadcrumb and home link names follow locale en', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final header = fixture.rootElement.querySelector('#default-header')!;

    expect(header.querySelector('nav.li-breadcrumb')!.getAttribute('aria-label'),
        'Breadcrumb');
    expect(header.querySelector('a[liBreadcrumbItem]')!.getAttribute('aria-label'),
        'Home');
  });

  test('texts set by the application win', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final header = fixture.rootElement.querySelector('#custom-header')!;

    expect(header.querySelector('nav.li-breadcrumb')!.getAttribute('aria-label'),
        'Path');
    expect(header.querySelector('a[liBreadcrumbItem]')!.getAttribute('aria-label'),
        'Dashboard');
  });
}

Future<void> _settle(NgTestFixture<PageHeaderA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
