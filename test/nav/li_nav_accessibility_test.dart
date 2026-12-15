// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/nav/li_nav_accessibility_test.dart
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

import 'li_nav_accessibility_test.template.dart' as ng;

@Component(
  selector: 'nav-a11y-test-host',
  template: '''
    <div>
      <ul id="manual-nav" liNav #nav="liNav" class="nav nav-tabs"
          [activeId]="activeId" (activeIdChange)="activeId = \$event">
        <li [liNavItem]="1">
          <a liNavLink>One</a>
          <template liNavContent>One content</template>
        </li>
        <li [liNavItem]="2">
          <a liNavLink>Two</a>
          <template liNavContent>Two content</template>
        </li>
        <li [liNavItem]="3">
          <a liNavLink>Three</a>
          <template liNavContent>Three content</template>
        </li>
      </ul>
      <div id="manual-outlet" [liNavOutlet]="nav"></div>
    </div>
  ''',
  directives: [coreDirectives, liNavDirectives],
)
class NavA11yHostComponent {
  Object? activeId;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<NavA11yHostComponent>(ng.NavA11yHostComponentNgFactory);

  test('space and enter activate the focused tab in manual mode', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final link1 = _link(fixture, 0);
    final link2 = _link(fixture, 1);
    final link3 = _link(fixture, 2);

    await fixture.update((_) {
      link1.focus();
      _dispatchKey(link1, 'ArrowRight');
    });
    await _settle(fixture);
    expect(host.activeId, 1, reason: 'manual mode only moves the focus');
    expect(html.document.activeElement, same(link2));

    final space = await _dispatchKeyAndSettle(fixture, link2, ' ');
    expect(host.activeId, 2, reason: 'Space activates the focused tab');
    expect(space.defaultPrevented, isTrue,
        reason: 'Space must not scroll the page');

    await fixture.update((_) {
      _dispatchKey(link2, 'ArrowRight');
    });
    await _settle(fixture);
    await _dispatchKeyAndSettle(fixture, link3, 'Enter');
    expect(host.activeId, 3, reason: 'Enter activates the focused tab');
  });

  test('roving tabindex keeps the focused tab reachable', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final link1 = _link(fixture, 0);
    final link2 = _link(fixture, 1);
    final link3 = _link(fixture, 2);

    expect(link1.getAttribute('tabindex'), isNot('-1'));
    expect(link2.getAttribute('tabindex'), '-1');

    await fixture.update((_) {
      link1.focus();
      _dispatchKey(link1, 'ArrowRight');
    });
    await _settle(fixture);

    expect(html.document.activeElement, same(link2));
    expect(link2.getAttribute('tabindex'), isNot('-1'),
        reason: 'the focused tab must stay in the tab sequence');
    expect(link1.getAttribute('tabindex'), '-1');
    expect(link3.getAttribute('tabindex'), '-1');
  });

  test('tab panel is focusable and labelled by its tab', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final pane =
        fixture.rootElement.querySelector('#manual-outlet .tab-pane')!;
    expect(pane.getAttribute('role'), 'tabpanel');
    expect(pane.getAttribute('tabindex'), '0');
    expect(pane.getAttribute('aria-labelledby'),
        _link(fixture, 0).id);
  });
}

html.Element _link(NgTestFixture<NavA11yHostComponent> fixture, int index) =>
    fixture.rootElement.querySelectorAll('#manual-nav a')[index];

Future<void> _settle(NgTestFixture<NavA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

Future<html.Event> _dispatchKeyAndSettle(
  NgTestFixture<NavA11yHostComponent> fixture,
  html.Element element,
  String key,
) async {
  late html.Event event;
  await fixture.update((_) {
    event = _dispatchKey(element, key);
  });
  await _settle(fixture);
  return event;
}

html.Event _dispatchKey(html.Element element, String key) {
  final constructor = js_util.getProperty(html.window, 'KeyboardEvent');
  final event = js_util.callConstructor(constructor, <Object>[
    'keydown',
    js_util.jsify(<String, Object>{
      'key': key,
      'bubbles': true,
      'cancelable': true,
    }),
  ]) as html.Event;
  element.dispatchEvent(event);
  return event;
}
