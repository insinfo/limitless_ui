// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/directives/li_only_number_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_only_number_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-only-number-a11y-host',
  template: '''
    <input id="digits" type="text" [liOnlyNumber]="enabled">
  ''',
  directives: [coreDirectives, LiOnlyNumberDirective],
)
class OnlyNumberA11yHostComponent {
  bool enabled = true;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<OnlyNumberA11yHostComponent>(
    ng.OnlyNumberA11yHostComponentNgFactory,
  );

  test('asks mobile keyboards for digits', () async {
    final fixture = await testBed.create();
    final input = fixture.rootElement.querySelector('#digits')!;
    expect(input.getAttribute('inputmode'), 'numeric');
  });

  test('pasting a formatted number keeps its digits', () async {
    final fixture = await testBed.create();
    final input =
        fixture.rootElement.querySelector('#digits') as html.InputElement;
    var inputEvents = 0;
    input.onInput.listen((_) => inputEvents++);
    input.focus();
    input.dispatchEvent(_paste('123.456.789-09'));
    expect(input.value, '12345678909',
        reason: 'colar CPF com máscara não pode ser recusado por inteiro');
    expect(inputEvents, 1, reason: 'o modelo precisa saber do valor colado');
  });

  test('liOnlyNumber=false lets any key through', () async {
    final fixture =
        await testBed.create(beforeChangeDetection: (host) => host.enabled = false);
    final input = fixture.rootElement.querySelector('#digits')!;
    final letter = _keypress('a');
    input.dispatchEvent(letter);
    expect(letter.defaultPrevented, isFalse,
        reason: 'a entrada liOnlyNumber vale também quando chega falsa');
    final paste = _paste('abc');
    input.dispatchEvent(paste);
    expect(paste.defaultPrevented, isFalse);
  });

  test('enabled directive refuses letters and keeps digits', () async {
    final fixture = await testBed.create();
    final input = fixture.rootElement.querySelector('#digits')!;
    final letter = _keypress('a');
    input.dispatchEvent(letter);
    expect(letter.defaultPrevented, isTrue);
    final digit = _keypress('7');
    input.dispatchEvent(digit);
    expect(digit.defaultPrevented, isFalse);
  });
}

html.KeyboardEvent _keypress(String key) {
  final code = key.codeUnitAt(0);
  return js_util.callConstructor(
    js_util.getProperty(html.window, 'KeyboardEvent'),
    <Object>[
      'keypress',
      js_util.jsify(<String, Object>{
        'key': key,
        'keyCode': code,
        'charCode': code,
        'which': code,
        'bubbles': true,
        'cancelable': true,
      }),
    ],
  ) as html.KeyboardEvent;
}

html.Event _paste(String text) {
  final transfer =
      js_util.callConstructor(js_util.getProperty(html.window, 'DataTransfer'),
          const <Object>[]);
  js_util.callMethod(transfer, 'setData', <Object>['text/plain', text]);
  final Object init = js_util.jsify(<String, Object>{
    'bubbles': true,
    'cancelable': true,
  }) as Object;
  js_util.setProperty(init, 'clipboardData', transfer);
  return js_util.callConstructor(
    js_util.getProperty(html.window, 'ClipboardEvent'),
    <Object>['paste', init],
  ) as html.Event;
}
