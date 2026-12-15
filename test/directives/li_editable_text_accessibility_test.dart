// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/directives/li_editable_text_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_editable_text_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-editable-text-a11y-host',
  template: '''
    <span id="editable" [liEditableText]="editable"
        [liEditableTextMaxLength]="maxLength"
        [liEditableTextCancelOnEscape]="cancelOnEscape"
        (liEditableTextSubmit)="submits.add(\$event)"
        (liEditableTextCancel)="cancels = cancels + 1">abc</span>
  ''',
  directives: [coreDirectives, LiEditableTextDirective],
)
class EditableTextA11yHostComponent {
  bool editable = true;
  int? maxLength;
  bool cancelOnEscape = false;
  final List<String> submits = <String>[];
  int cancels = 0;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<EditableTextA11yHostComponent>(
    ng.EditableTextA11yHostComponentNgFactory,
  );

  test('editable element is exposed as a single-line textbox', () async {
    final fixture = await testBed.create();
    final element = fixture.rootElement.querySelector('#editable')!;
    expect(element.getAttribute('role'), 'textbox');
    expect(element.getAttribute('aria-multiline'), 'false');

    await fixture.update((host) => host.editable = false);
    expect(element.getAttribute('role'), isNull,
        reason: 'texto que não se edita volta a ser só texto');
  });

  test('maxLength does not trap Tab or shortcuts', () async {
    final fixture =
        await testBed.create(beforeChangeDetection: (host) => host.maxLength = 3);
    final element = fixture.rootElement.querySelector('#editable')!;

    final tab = liKeyEvent('Tab');
    element.dispatchEvent(tab);
    expect(tab.defaultPrevented, isFalse,
        reason: 'no limite de caracteres, Tab ainda precisa sair do campo');

    final selectAll = _ctrlKey('a');
    element.dispatchEvent(selectAll);
    expect(selectAll.defaultPrevented, isFalse,
        reason: 'atalhos com Ctrl continuam valendo no limite');

    final letter = liKeyEvent('x');
    element.dispatchEvent(letter);
    expect(letter.defaultPrevented, isTrue,
        reason: 'caractere novo além do limite é recusado');
  });

  test('Escape can cancel the edit instead of submitting', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.cancelOnEscape = true);
    final element =
        fixture.rootElement.querySelector('#editable') as html.HtmlElement;
    element.dispatchEvent(html.Event('focus'));
    element.innerText = 'changed';
    element.dispatchEvent(html.Event('input'));

    await fixture.update((_) => element.dispatchEvent(liKeyEvent('Escape')));
    expect(element.innerText, 'abc',
        reason: 'Esc desfaz a edição e volta ao texto anterior');
    expect(fixture.assertOnlyInstance.cancels, 1);
    expect(fixture.assertOnlyInstance.submits, isEmpty);
  });
}

html.KeyboardEvent _ctrlKey(String key) {
  return js_util.callConstructor(
    js_util.getProperty(html.window, 'KeyboardEvent'),
    <Object>[
      'keydown',
      js_util.jsify(<String, Object>{
        'key': key,
        'ctrlKey': true,
        'bubbles': true,
        'cancelable': true,
      }),
    ],
  ) as html.KeyboardEvent;
}
