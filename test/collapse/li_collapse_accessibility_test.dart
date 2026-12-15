// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/collapse/li_collapse_accessibility_test.dart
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

import 'li_collapse_accessibility_test.template.dart' as ng;

@Component(
  selector: 'collapse-a11y-test-host',
  template: '''
    <a id="link-toggle" href="#link-panel" liCollapseToggle
        [liCollapseToggleAnimation]="false">Link toggle</a>
    <div id="link-panel">Link panel</div>

    <div id="div-toggle" liCollapseToggle="#div-panel"
        [liCollapseToggleAnimation]="false">Div toggle</div>
    <div id="div-panel">Div panel</div>

    <button id="button-toggle" type="button" liCollapseToggle="#button-panel"
        [liCollapseToggleAnimation]="false">Button toggle</button>
    <div id="button-panel">Button panel</div>
  ''',
  directives: [coreDirectives, liCollapseDirectives],
)
class CollapseA11yHostComponent {}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<CollapseA11yHostComponent>(
      ng.CollapseA11yHostComponentNgFactory);

  test('link toggle is exposed as a button and keeps aria state', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#link-toggle')!;

    expect(toggle.getAttribute('role'), 'button');
    expect(toggle.getAttribute('aria-expanded'), 'false');
    expect(toggle.getAttribute('aria-controls'), 'link-panel');

    final space = await _key(fixture, toggle, ' ');
    expect(space.defaultPrevented, isTrue);
    expect(toggle.getAttribute('aria-expanded'), 'true',
        reason: 'Space toggles a link that acts as a button');
  });

  test('div toggle becomes focusable and reacts to Enter and Space',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#div-toggle')!;
    final panel = fixture.rootElement.querySelector('#div-panel')!;

    expect(toggle.getAttribute('role'), 'button');
    expect(toggle.getAttribute('tabindex'), '0');
    expect(toggle.getAttribute('aria-controls'), 'div-panel');

    await _key(fixture, toggle, 'Enter');
    expect(toggle.getAttribute('aria-expanded'), 'true');
    expect(panel.classes.contains('show'), isTrue);

    await _key(fixture, toggle, ' ');
    expect(toggle.getAttribute('aria-expanded'), 'false');
    expect(panel.classes.contains('show'), isFalse);
  });

  test('native button toggle keeps its own semantics', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#button-toggle')!;

    expect(toggle.getAttribute('role'), isNull);
    expect(toggle.getAttribute('tabindex'), isNull);
    expect(toggle.getAttribute('aria-expanded'), 'false');
  });
}

Future<void> _settle(NgTestFixture<CollapseA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

Future<html.Event> _key(
  NgTestFixture<CollapseA11yHostComponent> fixture,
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
