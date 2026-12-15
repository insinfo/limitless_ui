// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/simple_popover/li_simple_popover_accessibility_test.dart

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';

void main() {
  late html.ButtonElement alvo;

  setUp(() {
    alvo = html.ButtonElement()
      ..text = 'Salvar'
      ..setAttribute('aria-describedby', 'dica-existente')
      ..style.margin = '200px';
    html.document.body!.append(alvo);
  });

  tearDown(() {
    // Escape closes whatever is still open.
    html.document.dispatchEvent(liKeyEvent('Escape'));
    LiLocale.defaultLocale = 'pt_BR';
    alvo.remove();
  });

  html.Element? popover() =>
      html.document.querySelector('#simple-popover-root');

  test('is an alert linked to the target without losing its description',
      () {
    LiSimplePopover.showWarning(alvo, 'Preencha o nome.', timeout: null);

    final root = popover()!;
    expect(root.getAttribute('role'), 'alert');
    expect(root.getAttribute('aria-atomic'), 'true');
    expect(root.querySelector('.popover-arrow')!.getAttribute('aria-hidden'),
        'true');
    expect(alvo.getAttribute('aria-describedby'),
        'dica-existente simple-popover-root');

    root.click();
    expect(popover(), isNull);
    expect(alvo.getAttribute('aria-describedby'), 'dica-existente');
  });

  test('title follows LiLocale.defaultLocale: Portuguese by default', () {
    LiSimplePopover.showWarning(alvo, 'Mensagem', timeout: null);
    expect(popover()!.querySelector('.popover-header')!.text, 'Atenção');
  });

  test('title follows LiLocale.defaultLocale: English with en', () {
    LiLocale.defaultLocale = 'en_US';
    LiSimplePopover.showWarning(alvo, 'Message', timeout: null);
    expect(popover()!.querySelector('.popover-header')!.text, 'Warning');
  });

  test('a null timeout keeps it open; Escape closes it', () async {
    LiSimplePopover.showWarning(alvo, 'Mensagem', timeout: null);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(popover(), isNotNull);

    html.document.dispatchEvent(liKeyEvent('Escape'));
    expect(popover(), isNull);
    expect(alvo.getAttribute('aria-describedby'), 'dica-existente');
  });

  test('the countdown stops while the pointer is over it', () async {
    LiSimplePopover.showWarning(alvo, 'Mensagem',
        timeout: const Duration(milliseconds: 150));
    popover()!.dispatchEvent(html.MouseEvent('mouseenter'));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(popover(), isNotNull);

    popover()!.dispatchEvent(html.MouseEvent('mouseleave'));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(popover(), isNull);
  });

  test('a new popover closes the previous one and its description', () {
    final outro = html.ButtonElement()..text = 'Outro';
    html.document.body!.append(outro);
    addTearDown(outro.remove);

    LiSimplePopover.showWarning(alvo, 'Primeiro', timeout: null);
    LiSimplePopover.showWarning(outro, 'Segundo', timeout: null);

    expect(html.document.querySelectorAll('#simple-popover-root'),
        hasLength(1));
    expect(alvo.getAttribute('aria-describedby'), 'dica-existente');
    expect(outro.getAttribute('aria-describedby'), 'simple-popover-root');
  });
}
