// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/simple_dialog/li_simple_dialog_accessibility_test.dart

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';

void main() {
  late html.ButtonElement opener;

  setUp(() {
    opener = html.ButtonElement()..text = 'Abrir';
    html.document.body!.append(opener);
    opener.focus();
  });

  tearDown(() {
    LiLocale.defaultLocale = 'pt_BR';
    for (final root
        in html.document.querySelectorAll('.li-simple-dialog-root').toList()) {
      root.remove();
    }
    opener.remove();
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 80));

  html.Element modal() => html.document.querySelector('.li-simple-dialog__modal')!;

  void press(html.Element target, String key, {bool shift = false}) {
    target.dispatchEvent(liKeyEvent(key, shift: shift));
  }

  test('alert has one role, a name from its title and a description',
      () async {
    LiSimpleDialogComponent.showAlert('Arquivo salvo', title: 'Pronto');
    await settle();

    final dialog = modal();
    expect(dialog.getAttribute('role'), 'alertdialog');
    expect(dialog.outerHtml!.split('role=').length - 1, 1,
        reason: 'the role attribute appears once');
    final title =
        html.document.getElementById(dialog.getAttribute('aria-labelledby')!)!;
    expect(title.text, 'Pronto');
    final body =
        html.document.getElementById(dialog.getAttribute('aria-describedby')!)!;
    expect(body.text, contains('Arquivo salvo'));
    expect(html.document.activeElement,
        dialog.querySelector('button.BtnOk'));
  });

  test('detail toggle is a button with aria-expanded', () async {
    LiSimpleDialogComponent.showAlert('Falhou', subMessage: 'Stack trace');
    await settle();

    final toggle = modal().querySelector('[data-label="li_sd_detail_toggle"]')!;
    expect(toggle.tagName, 'BUTTON');
    expect(toggle.getAttribute('aria-expanded'), 'false');
    final detail =
        html.document.getElementById(toggle.getAttribute('aria-controls')!)!;
    expect(detail.style.display, 'none');
    toggle.click();
    expect(toggle.getAttribute('aria-expanded'), 'true');
    expect(detail.style.display, 'block');
    expect(toggle.text, contains('Detalhe'));
  });

  test('Escape cancels the confirm and gives the focus back', () async {
    final future = LiSimpleDialogComponent.showConfirm('Excluir?');
    await settle();

    expect(html.document.activeElement, modal().querySelector('button.BtnCancel'));
    press(html.document.activeElement!, 'Escape');
    expect(await future, isFalse);
    expect(html.document.querySelector('.li-simple-dialog-root'), isNull);
    expect(html.document.activeElement, opener);
  });

  test('Tab stays inside the dialog', () async {
    final future = LiSimpleDialogComponent.showConfirm('Excluir?');
    await settle();

    final ok = modal().querySelector('button.BtnOk') as html.HtmlElement;
    final cancel = modal().querySelector('button.BtnCancel') as html.HtmlElement;
    ok.focus();
    press(ok, 'Tab');
    expect(html.document.activeElement, cancel);
    press(cancel, 'Tab', shift: true);
    expect(html.document.activeElement, ok);

    ok.click();
    expect(await future, isTrue);
  });

  test('prompt names the field by the message and links the validation',
      () async {
    final future = LiSimpleDialogComponent.showPrompt(
      'Informe o motivo',
      inputValidator: (value) => value.isEmpty ? 'Obrigatório' : null,
    );
    await settle();

    final input = modal().querySelector('[data-label="li_sd_input"]')!;
    final label =
        html.document.getElementById(input.getAttribute('aria-labelledby')!)!;
    expect(label.text, 'Informe o motivo');

    (modal().querySelector('button.BtnOk') as html.ButtonElement).click();
    await settle();
    final validation = modal().querySelector('[data-label="li_sd_validation"]')!;
    expect(validation.getAttribute('role'), 'alert');
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'), validation.id);

    press(input, 'Escape');
    expect(await future, isNull);
  });

  test('default texts follow LiLocale.defaultLocale (English)', () async {
    LiLocale.defaultLocale = 'en';
    final future = LiSimpleDialogComponent.showConfirm('Delete?');
    await settle();

    expect(modal().querySelector('.modal-title')!.text, 'Confirm');
    expect(modal().querySelector('button.BtnCancel')!.text!.trim(), 'Cancel');
    expect(modal().querySelector('button.BtnOk')!.text!.trim(), 'Yes');
    press(modal(), 'Escape');
    expect(await future, isFalse);
  });

  test('default texts are Portuguese by default', () async {
    final future = LiSimpleDialogComponent.showConfirm('Excluir?');
    await settle();

    expect(modal().querySelector('.modal-title')!.text, 'Confirmar');
    expect(modal().querySelector('button.BtnOk')!.text!.trim(), 'Sim');
    press(modal(), 'Escape');
    expect(await future, isFalse);
  });
}
