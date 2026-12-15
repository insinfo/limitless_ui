// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/dynamic_tabs/li_tabs_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_tabs_accessibility_test.template.dart' as ng;

@Component(
  selector: 'tabs-a11y-test-host',
  template: '''
    <li-tabsx id="h-tabs" [manualActivation]="manual">
      <li-tabx header="Alpha"><p>Alpha body</p></li-tabx>
      <li-tabx header="Beta" [disabled]="true"><p>Beta body</p></li-tabx>
      <li-tabx header="Gamma"><p>Gamma body</p></li-tabx>
      <li-tabx header="Delta"><p>Delta body</p></li-tabx>
    </li-tabsx>
    <li-tabsx id="v-tabs" placement="left">
      <li-tabx header="One"><p>One body</p></li-tabx>
      <li-tabx header="Two"><p>Two body</p></li-tabx>
    </li-tabsx>
  ''',
  directives: [coreDirectives, esDynamicTabsDirectives],
)
class TabsA11yHostComponent {
  bool manual = false;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<TabsA11yHostComponent>(ng.TabsA11yHostComponentNgFactory);

  test('renders the tabs pattern roles and relationships', () async {
    final fixture = await testBed.create();
    await _settle(fixture);

    final list = fixture.rootElement.querySelector('#h-tabs ul')!;
    expect(list.getAttribute('role'), 'tablist');
    expect(list.getAttribute('aria-orientation'), isNull);
    expect(list.querySelector('li')!.getAttribute('role'), 'presentation');

    final tabs = _tabs(fixture, 'h-tabs');
    final panels = fixture.rootElement.querySelectorAll('#h-tabs li-tabx');
    expect(tabs, hasLength(4));
    for (var i = 0; i < tabs.length; i++) {
      final tab = tabs[i];
      final panel = panels[i];
      expect(tab.getAttribute('role'), 'tab');
      expect(tab.id, isNotEmpty);
      expect(panel.id, isNotEmpty);
      expect(tab.getAttribute('aria-controls'), panel.id);
      expect(panel.getAttribute('role'), 'tabpanel');
      expect(panel.getAttribute('aria-labelledby'), tab.id);
      expect(panel.getAttribute('tabindex'), '0');
    }
    expect(tabs[0].getAttribute('aria-selected'), 'true');
    expect(tabs[2].getAttribute('aria-selected'), 'false');
    expect(tabs[1].getAttribute('aria-disabled'), 'true');
    expect(tabs[0].getAttribute('aria-disabled'), isNull);
    expect(tabs[0].getAttribute('tabindex'), '0');
    expect(tabs[1].getAttribute('tabindex'), '-1');
    expect(tabs[2].getAttribute('tabindex'), '-1');

    final vertical = fixture.rootElement.querySelector('#v-tabs ul')!;
    expect(vertical.getAttribute('aria-orientation'), 'vertical');
  });

  test('arrows, Home and End move and activate, skipping disabled tabs',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final tabs = _tabs(fixture, 'h-tabs');

    tabs[0].focus();
    await _key(fixture, tabs[0], 'ArrowRight');
    expect(html.document.activeElement, same(tabs[2]),
        reason: 'the disabled tab is skipped');
    expect(tabs[2].getAttribute('aria-selected'), 'true');
    expect(tabs[2].getAttribute('tabindex'), '0');
    expect(tabs[0].getAttribute('tabindex'), '-1');

    await _key(fixture, tabs[2], 'ArrowDown');
    expect(html.document.activeElement, same(tabs[2]),
        reason: 'vertical arrows do nothing in a horizontal tab list');

    await _key(fixture, tabs[2], 'End');
    expect(html.document.activeElement, same(tabs[3]));
    expect(tabs[3].getAttribute('aria-selected'), 'true');

    await _key(fixture, tabs[3], 'ArrowRight');
    expect(html.document.activeElement, same(tabs[0]), reason: 'wraps');

    await _key(fixture, tabs[0], 'ArrowLeft');
    expect(html.document.activeElement, same(tabs[3]));

    await _key(fixture, tabs[3], 'Home');
    expect(html.document.activeElement, same(tabs[0]));
    expect(tabs[0].getAttribute('aria-selected'), 'true');
  });

  test('vertical tabs move with up and down arrows', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final tabs = _tabs(fixture, 'v-tabs');

    tabs[0].focus();
    await _key(fixture, tabs[0], 'ArrowDown');
    expect(html.document.activeElement, same(tabs[1]));
    expect(tabs[1].getAttribute('aria-selected'), 'true');

    await _key(fixture, tabs[1], 'ArrowUp');
    expect(html.document.activeElement, same(tabs[0]));
  });

  test('manual activation moves focus and activates with Enter or Space',
      () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.manual = true);
    await _settle(fixture);
    final tabs = _tabs(fixture, 'h-tabs');

    tabs[0].focus();
    await _key(fixture, tabs[0], 'ArrowRight');
    expect(html.document.activeElement, same(tabs[2]));
    expect(tabs[2].getAttribute('aria-selected'), 'false');
    expect(tabs[0].getAttribute('aria-selected'), 'true');
    expect(tabs[2].getAttribute('tabindex'), '0',
        reason: 'the focused tab keeps the tab stop');
    expect(tabs[0].getAttribute('tabindex'), '-1');

    final space = await _key(fixture, tabs[2], ' ');
    expect(space.defaultPrevented, isTrue);
    expect(tabs[2].getAttribute('aria-selected'), 'true');

    await _key(fixture, tabs[2], 'ArrowRight');
    await _key(fixture, tabs[3], 'Enter');
    expect(tabs[3].getAttribute('aria-selected'), 'true');
  });
}

List<html.Element> _tabs(
  NgTestFixture<TabsA11yHostComponent> fixture,
  String id,
) =>
    fixture.rootElement.querySelectorAll('#$id > ul > li > a');

Future<void> _settle(NgTestFixture<TabsA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

Future<html.Event> _key(
  NgTestFixture<TabsA11yHostComponent> fixture,
  html.Element element,
  String key,
) async {
  late html.Event event;
  await fixture.update((_) {
    final constructor = js_util.getProperty(html.window, 'KeyboardEvent');
    event = js_util.callConstructor(constructor, <Object>[
      'keydown',
      js_util.jsify(<String, Object>{
        'key': key,
        'bubbles': true,
        'cancelable': true,
      }),
    ]) as html.Event;
    element.dispatchEvent(event);
  });
  await _settle(fixture);
  return event;
}
