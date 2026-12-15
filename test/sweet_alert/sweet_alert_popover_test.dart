// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/sweet_alert/sweet_alert_popover_test.dart
@TestOn('browser')
@Timeout(Duration(seconds: 30))
library;

import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:test/test.dart';

/// Veio do SALI junto com o componente, em 11/09/2026: a biblioteca tinha o
/// `SweetAlertPopover` mas nao cobria o `showPopover`.
void main() {
  tearDown(() {
    html.document.querySelector('#popover441630')?.remove();
    html.document.body!.classes.removeAll(<String>[
      'swal2-toast-shown',
      'swal2-shown',
    ]);
  });

  test('exibe e fecha por clique no popover', () async {
    final target = html.ButtonElement()
      ..text = 'target'
      ..style.position = 'fixed'
      ..style.left = '40px'
      ..style.top = '40px';
    html.document.body!.append(target);

    SweetAlertPopover.showPopover(
      target,
      'Mensagem',
      title: 'Titulo',
      timeout: null,
    );

    await Future<void>.delayed(const Duration(milliseconds: 50));

    final popover = html.document.querySelector('#popover441630');
    expect(popover, isNotNull);
    expect(popover!.text, contains('Titulo'));
    expect(popover.text, contains('Mensagem'));

    popover.click();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(html.document.querySelector('#popover441630'), isNull);
    target.remove();
  });

  test('popover is an assertive alert described on the target', () async {
    final target = _createTarget()..setAttribute('aria-describedby', 'hint');

    SweetAlertPopover.showPopover(target, 'Marque ao menos um item.',
        timeout: null);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final popover = html.document.querySelector('#popover441630')!;
    expect(popover.getAttribute('role'), 'alert');
    expect(popover.getAttribute('aria-live'), 'assertive');
    expect(popover.getAttribute('aria-atomic'), 'true');
    expect(target.getAttribute('aria-describedby'), 'hint popover441630',
        reason: 'the ids the target already had must be kept');

    popover.click();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(target.getAttribute('aria-describedby'), 'hint');
    target.remove();
  });

  test('role status makes the popover a polite live region', () async {
    final target = _createTarget();

    SweetAlertPopover.showPopover(target, 'Nota', timeout: null,
        role: 'status');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final popover = html.document.querySelector('#popover441630')!;
    expect(popover.getAttribute('role'), 'status');
    expect(popover.getAttribute('aria-live'), 'polite');
    expect(target.getAttribute('aria-describedby'), 'popover441630');

    popover.click();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(target.getAttribute('aria-describedby'), isNull);
    target.remove();
  });

  test('Escape removes the popover and its aria-describedby', () async {
    final target = _createTarget();

    SweetAlertPopover.showPopover(target, 'Mensagem', timeout: null);
    // The Escape and outside-click listeners are armed after 250 ms.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(target.getAttribute('aria-describedby'), 'popover441630');

    html.document.dispatchEvent(_escapeKeyDown());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(html.document.querySelector('#popover441630'), isNull);
    expect(target.getAttribute('aria-describedby'), isNull);
    target.remove();
  });

  test('outside click removes the popover and its aria-describedby',
      () async {
    final target = _createTarget();
    final outside = html.ButtonElement()..text = 'outside';
    html.document.body!.append(outside);

    SweetAlertPopover.showPopover(target, 'Mensagem', timeout: null);
    await Future<void>.delayed(const Duration(milliseconds: 300));

    outside.click();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(html.document.querySelector('#popover441630'), isNull);
    expect(target.getAttribute('aria-describedby'), isNull);
    target.remove();
    outside.remove();
  });

  test('timeout removes the popover and its aria-describedby', () async {
    final target = _createTarget();

    SweetAlertPopover.showPopover(target, 'Mensagem',
        timeout: const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(target.getAttribute('aria-describedby'), 'popover441630');

    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(html.document.querySelector('#popover441630'), isNull);
    expect(target.getAttribute('aria-describedby'), isNull);
    target.remove();
  });

  test('timeout null keeps the popover open and described', () async {
    final target = _createTarget();

    SweetAlertPopover.showPopover(target, 'Mensagem', timeout: null);
    await Future<void>.delayed(const Duration(milliseconds: 3200));

    expect(html.document.querySelector('#popover441630'), isNotNull);
    expect(target.getAttribute('aria-describedby'), 'popover441630');

    html.document.querySelector('#popover441630')!.click();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    target.remove();
  });

  test('a new popover takes the description away from the previous target',
      () async {
    final first = _createTarget();
    final second = _createTarget(top: 120);

    SweetAlertPopover.showPopover(first, 'Primeiro', timeout: null);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    SweetAlertPopover.showPopover(second, 'Segundo', timeout: null);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(html.document.querySelectorAll('#popover441630'), hasLength(1));
    expect(html.document.querySelector('#popover441630')!.text,
        contains('Segundo'));
    expect(first.getAttribute('aria-describedby'), isNull);
    expect(first.getAttribute('data-popover'), isNull);
    expect(second.getAttribute('aria-describedby'), 'popover441630');
    expect(html.document.body!.classes.contains('swal2-shown'), isTrue);

    html.document.querySelector('#popover441630')!.click();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(second.getAttribute('aria-describedby'), isNull);
    first.remove();
    second.remove();
  });
}

html.ButtonElement _createTarget({int top = 40}) {
  final target = html.ButtonElement()
    ..text = 'target'
    ..style.position = 'fixed'
    ..style.left = '40px'
    ..style.top = '${top}px';
  html.document.body!.append(target);
  return target;
}

/// A keydown with `keyCode` 27, which `showPopover` checks; the `dart:html`
/// constructor cannot set `keyCode`.
html.Event _escapeKeyDown() {
  const helper = '__liPopoverEscapeKeyDown';
  if (!js.context.hasProperty(helper)) {
    final script = html.ScriptElement()
      ..text = '''
window['$helper'] = function() {
  var event = new KeyboardEvent('keydown', {key: 'Escape', bubbles: true});
  Object.defineProperty(event, 'keyCode', {get: function() { return 27; }});
  return event;
};
''';
    html.document.body!.append(script);
  }
  return js.context.callMethod(helper) as html.Event;
}
