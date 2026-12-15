// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/fab/li_fab_accessibility_test.dart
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

import 'li_fab_accessibility_test.template.dart' as ng;

@Component(
  selector: 'fab-a11y-test-host',
  template: '''
    <li-fab #fab id="hover-fab" toggleMode="hover" [fixed]="false"
        [locale]="locale" [actions]="actions"></li-fab>
    <li-fab id="named-fab" label="Quick actions" [fixed]="false"
        [locale]="locale" [actions]="actions"></li-fab>
  ''',
  directives: [liFabDirectives],
)
class FabA11yHostComponent {
  @ViewChild('fab')
  LiFabComponent? fab;

  String locale = 'pt_BR';

  final List<LiFabAction> actions = const <LiFabAction>[
    LiFabAction(iconClass: 'ph-play', label: 'Run', value: 'run'),
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<FabA11yHostComponent>(ng.FabA11yHostComponentNgFactory);

  test('icon-only trigger is named by locale and controls the actions',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = _trigger(fixture, 'hover-fab');
    final menu = fixture.rootElement.querySelector('#hover-fab .fab-menu-inner')!;

    expect(trigger.getAttribute('aria-label'), 'Abrir opções');
    expect(menu.id, isNotEmpty);
    expect(trigger.getAttribute('aria-controls'), menu.id);
    expect(_trigger(fixture, 'named-fab').getAttribute('aria-label'),
        'Quick actions');

    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    expect(trigger.getAttribute('aria-label'), 'Open options');
  });

  test('hover mode opens from the keyboard and Escape closes it', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final trigger = _trigger(fixture, 'hover-fab');

    trigger.focus();
    await fixture.update((_) {
      // A keyboard activation (Enter/Space) fires a click with detail 0.
      trigger.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    expect(host.fab!.isExpanded, isTrue,
        reason: 'keyboard users cannot hover to open the menu');
    expect(trigger.getAttribute('aria-expanded'), 'true');

    final action = fixture.rootElement
        .querySelector('#hover-fab .fab-menu-inner button') as html.HtmlElement;
    action.focus();
    final escape = await _key(fixture, action, 'Escape');
    expect(escape.defaultPrevented, isTrue);
    expect(host.fab!.isExpanded, isFalse);
    expect(html.document.activeElement, same(trigger),
        reason: 'focus returns to the trigger');
  });
}

html.Element _trigger(NgTestFixture<FabA11yHostComponent> fixture, String id) =>
    fixture.rootElement.querySelector('#$id .fab-menu-btn')!;

Future<void> _settle(NgTestFixture<FabA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

Future<html.Event> _key(
  NgTestFixture<FabA11yHostComponent> fixture,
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
