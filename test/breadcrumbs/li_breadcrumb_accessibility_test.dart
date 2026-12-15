// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/breadcrumbs/li_breadcrumb_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_breadcrumb_accessibility_test.template.dart' as ng;

@Component(
  selector: 'breadcrumb-a11y-test-host',
  template: '''
    <li-breadcrumb id="default-crumb" [locale]="locale">
      <a id="crumb-home" liBreadcrumbItem href="#home">Home</a>
      <a id="crumb-docs" liBreadcrumbItem href="#docs">Docs</a>
      <span liBreadcrumbItem [active]="true">Current</span>
    </li-breadcrumb>
    <li-breadcrumb id="custom-crumb" aria-label="You are here"
        [locale]="locale">
      <span liBreadcrumbItem [active]="true">Only</span>
    </li-breadcrumb>
  ''',
  directives: [coreDirectives, liBreadcrumbDirectives],
)
class BreadcrumbA11yHostComponent {
  String locale = 'pt_BR';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<BreadcrumbA11yHostComponent>(
      ng.BreadcrumbA11yHostComponentNgFactory);

  test('landmark name follows pt_BR by default', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final nav = fixture.rootElement.querySelector('#default-crumb nav')!;
    expect(nav.getAttribute('aria-label'), 'Trilha de navegação');
  });

  test('landmark name follows locale en', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final nav = fixture.rootElement.querySelector('#default-crumb nav')!;
    expect(nav.getAttribute('aria-label'), 'Breadcrumb');
  });

  test('aria-label set by the application wins', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final nav = fixture.rootElement.querySelector('#custom-crumb nav')!;
    expect(nav.getAttribute('aria-label'), 'You are here');
  });

  test('the divider drawn inside the link has no text alternative', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final docs = fixture.rootElement.querySelector('#crumb-docs')!;
    final content = docs.getComputedStyle('::before').content;
    expect(content, contains('/ ""'),
        reason: 'the separator is generated inside the <a> and would be '
            'read as part of the link name');
    // Keep the element referenced so the analyzer sees html in use.
    expect(docs, isA<html.AnchorElement>());
  });
}

Future<void> _settle(NgTestFixture<BreadcrumbA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
