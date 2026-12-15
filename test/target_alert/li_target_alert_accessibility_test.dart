// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/target_alert/li_target_alert_accessibility_test.dart

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:test/test.dart';

void main() {
  late html.Element alvo;
  late html.ButtonElement botaoDoAlvo;
  late LiTargetAlert alerta;

  setUp(() {
    botaoDoAlvo = html.ButtonElement()..text = 'Salvar';
    alvo = html.DivElement()
      ..style.position = 'relative'
      ..style.height = '300px'
      ..append(html.DivElement()..append(botaoDoAlvo));
    html.document.body!.append(alvo);
    alerta = LiTargetAlert();
  });

  tearDown(() {
    alerta.hide();
    alvo.remove();
  });

  html.Element painel() =>
      html.document.querySelector('.li-target-alert-panel')!;

  test('announces the title and message through role=alert', () {
    alerta.show(target: alvo, title: 'Falhou', message: 'Tente de novo');

    final announcement = painel().querySelector('[role="alert"]')!;
    expect(announcement.text, contains('Falhou'));
    expect(announcement.text, contains('Tente de novo'));
    expect(announcement.querySelector('button'), isNull,
        reason: 'buttons are not part of the announcement');
    expect(painel().getAttribute('role'), 'group');
    final title = html.document
        .getElementById(painel().getAttribute('aria-labelledby')!)!;
    expect(title.text, 'Falhou');
  });

  test('icons are hidden from assistive technologies', () {
    alerta.show(
        target: alvo,
        onRetry: () {},
        onAction: () {},
        actionLabel: 'Abrir mapeamentos');

    final icons = painel().querySelectorAll('i').toList();
    expect(icons, hasLength(3));
    for (final icon in icons) {
      expect(icon.closest('[aria-hidden="true"]'), isNotNull);
    }
  });

  test('covered content is inert while the panel is open', () {
    alerta.show(target: alvo);

    expect(botaoDoAlvo.closest('[inert]'), isNotNull);
    expect(painel().closest('[inert]'), isNull);

    alerta.hide();
    expect(botaoDoAlvo.closest('[inert]'), isNull);
  });

  test('takes the focus from covered content and gives it back on close',
      () {
    botaoDoAlvo.focus();
    alerta.show(target: alvo, closeLabel: 'Fechar');

    expect(html.document.activeElement, painel());

    final close = painel()
        .querySelectorAll('button')
        .firstWhere((b) => b.text == 'Fechar') as html.ButtonElement;
    close.focus();
    close.click();

    expect(html.document.querySelector('.li-target-alert-panel'), isNull);
    expect(html.document.activeElement, botaoDoAlvo);
  });

  test('does not steal the focus from outside the target', () {
    final fora = html.ButtonElement()..text = 'fora';
    html.document.body!.append(fora);
    addTearDown(fora.remove);
    fora.focus();

    alerta.show(target: alvo);
    expect(html.document.activeElement, fora);
  });
}
