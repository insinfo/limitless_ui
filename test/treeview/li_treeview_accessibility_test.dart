// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/treeview/li_treeview_accessibility_test.dart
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

import 'li_treeview_accessibility_test.template.dart' as ng;

@Component(
  selector: 'treeview-a11y-test-host',
  template: '''
    <li-treeview [data]="data"></li-treeview>
  ''',
  directives: [coreDirectives, LiTreeViewComponent],
)
class TreeviewA11yHostComponent {
  final List<Map<String, dynamic>> data = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'a',
      'label': 'Alpha',
      'nodes': <Map<String, dynamic>>[
        <String, dynamic>{'id': 'a1', 'label': 'Alpha 1'},
        <String, dynamic>{'id': 'a2', 'label': 'Alpha 2'},
      ],
    },
    <String, dynamic>{
      'id': 'b',
      'label': 'Beta',
      'nodes': <Map<String, dynamic>>[
        <String, dynamic>{'id': 'b1', 'label': 'Beta 1'},
      ],
    },
    <String, dynamic>{'id': 'c', 'label': 'Gamma'},
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<TreeviewA11yHostComponent>(
      ng.TreeviewA11yHostComponentNgFactory);

  test('tree items expose level, expansion, selection and roving tabindex',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final tree = fixture.rootElement.querySelector('[role="tree"]')!;
    final alpha = _item(fixture, 'a');
    final gamma = _item(fixture, 'c');

    expect(tree.getAttribute('tabindex'), isNull,
        reason: 'the focus goes to the tree items, not to the container');
    expect(alpha.getAttribute('aria-level'), '1');
    expect(alpha.getAttribute('aria-expanded'), 'false');
    expect(alpha.getAttribute('aria-selected'), 'false');
    expect(gamma.getAttribute('aria-expanded'), isNull,
        reason: 'a leaf is neither expanded nor collapsed');
    expect(alpha.getAttribute('tabindex'), '0');
    expect(gamma.getAttribute('tabindex'), '-1');
    expect(_item(fixture, 'a1').getAttribute('aria-level'), '2');
    expect(
        alpha
            .querySelector('[data-label="li_treeview_node_expander"]')!
            .getAttribute('aria-hidden'),
        'true');
  });

  test('arrows, Home, End, Space and asterisk follow the tree pattern',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final alpha = _item(fixture, 'a');

    alpha.focus();
    await _key(fixture, alpha, 'ArrowRight');
    expect(alpha.getAttribute('aria-expanded'), 'true',
        reason: 'Right expands a closed parent');
    expect(html.document.activeElement, same(alpha));

    await _key(fixture, alpha, 'ArrowRight');
    final alpha1 = _item(fixture, 'a1');
    expect(html.document.activeElement, same(alpha1),
        reason: 'Right on an open parent moves to the first child');
    expect(alpha1.getAttribute('tabindex'), '0');
    expect(alpha.getAttribute('tabindex'), '-1');

    await _key(fixture, alpha1, 'ArrowDown');
    expect(html.document.activeElement, same(_item(fixture, 'a2')));

    await _key(fixture, _item(fixture, 'a2'), 'ArrowDown');
    expect(html.document.activeElement, same(_item(fixture, 'b')),
        reason: 'Down skips nothing visible and enters the next root');

    await _key(fixture, _item(fixture, 'b'), 'ArrowUp');
    await _key(fixture, _item(fixture, 'a2'), 'ArrowLeft');
    expect(html.document.activeElement, same(alpha),
        reason: 'Left on a child moves to its parent');

    await _key(fixture, alpha, 'ArrowLeft');
    expect(alpha.getAttribute('aria-expanded'), 'false',
        reason: 'Left collapses an open parent');

    await _key(fixture, alpha, 'End');
    expect(html.document.activeElement, same(_item(fixture, 'c')));

    await _key(fixture, _item(fixture, 'c'), 'Home');
    expect(html.document.activeElement, same(alpha));

    final space = await _key(fixture, alpha, ' ');
    expect(space.defaultPrevented, isTrue);
    expect(alpha.getAttribute('aria-selected'), 'true');

    await _key(fixture, alpha, '*');
    expect(alpha.getAttribute('aria-expanded'), 'true');
    expect(_item(fixture, 'b').getAttribute('aria-expanded'), 'true',
        reason: '* expands every sibling of the focused node');
  });
}

html.Element _item(NgTestFixture<TreeviewA11yHostComponent> fixture, String id) =>
    fixture.rootElement.querySelector(
        'li[data-label="li_treeview_node_item"][data-value="$id"]')!;

Future<void> _settle(NgTestFixture<TreeviewA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

Future<html.Event> _key(
  NgTestFixture<TreeviewA11yHostComponent> fixture,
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
