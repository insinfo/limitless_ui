// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/sweet_alert/li_sweet_alert_accessibility_test.dart

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';

void main() {
  setUp(_reset);
  tearDown(_reset);

  test('dialog names only existing elements and is not a live region',
      () async {
    final future = SweetAlert.show(message: 'Saved.');
    await _settle();
    final popup = _popups().single;
    expect(popup.getAttribute('aria-live'), isNull,
        reason: 'role=dialog com aria-live=assertive relê tudo a cada mudança');
    final labelledBy = popup.getAttribute('aria-labelledby');
    if (labelledBy != null) {
      expect(html.document.getElementById(labelledBy), isNotNull,
          reason: 'aria-labelledby não pode apontar para id inexistente');
    }
    final describedBy = popup.getAttribute('aria-describedby');
    expect(describedBy, isNotNull);
    expect(html.document.getElementById(describedBy!)!.text, contains('Saved.'));
    SweetAlert.dismissAll();
    await future.timeout(const Duration(milliseconds: 200), onTimeout: () {
      return SweetAlertResult<void>.dismissed(
          SweetAlertDismissReason.programmatic);
    });

    final titled = SweetAlert.show(title: 'Done', message: 'Saved.');
    await _settle();
    final titledPopup = _popups().single;
    final titleId = titledPopup.getAttribute('aria-labelledby');
    expect(html.document.getElementById(titleId!)!.text, 'Done');
    SweetAlert.dismissAll();
    await titled.timeout(const Duration(milliseconds: 200), onTimeout: () {
      return SweetAlertResult<void>.dismissed(
          SweetAlertDismissReason.programmatic);
    });
  });

  test('icon glyphs are hidden from screen readers', () async {
    SweetAlert.show(title: 'Warning', type: SweetAlertType.warning);
    await _settle();
    final icon = _popups().single.querySelector('[data-label="li_sa_icon"]')!;
    expect(icon.getAttribute('aria-hidden'), 'true');
  });

  test('Tab is trapped in the modal and focus returns to the opener',
      () async {
    final opener = html.ButtonElement()..text = 'Open';
    html.document.body!.append(opener);
    opener.focus();

    final future = SweetAlert.confirm(
      title: 'Delete?',
      confirmButtonText: 'Yes',
      cancelButtonText: 'No',
    );
    await _settle();
    final popup = _popups().single;
    final cancel = popup.querySelector('.swal2-cancel') as html.ButtonElement;
    final buttons = popup.querySelectorAll('.swal2-actions button').toList();
    final first = buttons.first as html.ButtonElement;
    final last = buttons.last as html.ButtonElement;

    last.focus();
    last.dispatchEvent(liKeyEvent('Tab'));
    expect(html.document.activeElement, same(first),
        reason: 'Tab no último foco do diálogo volta ao primeiro');

    first.focus();
    first.dispatchEvent(liKeyEvent('Tab', shift: true));
    expect(html.document.activeElement, same(last),
        reason: 'Shift+Tab no primeiro vai ao último');

    cancel.click();
    await future;
    await _settle();
    expect(html.document.activeElement, same(opener),
        reason: 'ao fechar, o foco volta a quem abriu o diálogo');
    opener.remove();
  });

  test('Enter on the input confirms even when Escape is not allowed',
      () async {
    final future = SweetAlert.prompt(
      title: 'Name',
      allowEscapeKey: false,
    );
    await _settle();
    final input =
        _popups().single.querySelector('input') as html.InputElement;
    input.value = 'Ana';
    input.dispatchEvent(liKeyEvent('Enter'));
    final result = await future.timeout(const Duration(seconds: 1),
        onTimeout: () => SweetAlertResult<String>.dismissed(
            SweetAlertDismissReason.programmatic));
    expect(result.isConfirmed, isTrue,
        reason: 'Enter no campo confirma independentemente de allowEscapeKey');
    expect(result.value, 'Ana');
  });

  test('Escape closes only the topmost alert and does not reach the page',
      () async {
    var pageHeardEscape = false;
    final sub = html.document.onKeyDown.listen((event) {
      if (event.key == 'Escape') pageHeardEscape = true;
    });

    final bottom = SweetAlert.show(title: 'Bottom');
    await _settle();
    final top = SweetAlert.show(title: 'Top');
    await _settle();

    html.document.activeElement!.dispatchEvent(liKeyEvent('Escape'));
    final topResult = await top;
    await _settle();
    expect(topResult.dismissReason, SweetAlertDismissReason.escape);
    expect(_popups(), hasLength(1),
        reason: 'Esc fecha só o diálogo de cima, não toda a pilha');
    expect(_popups().single.text, contains('Bottom'));
    expect(pageHeardEscape, isFalse,
        reason: 'Esc tratado pelo diálogo não pode fechar um li-modal atrás');

    html.document.body!.dispatchEvent(liKeyEvent('Escape'));
    await bottom;
    await sub.cancel();
  });

  test('validation error is announced and tied to the input', () async {
    SweetAlert.prompt(
      title: 'Name',
      inputValidator: (value) => value.isEmpty ? 'Enter a name.' : null,
    );
    await _settle();
    final popup = _popups().single;
    final input = popup.querySelector('input') as html.InputElement;
    (popup.querySelector('.swal2-confirm') as html.ButtonElement).click();
    await _settle();

    final message = popup.querySelector('[data-label="li_sa_validation"]')!;
    expect(message.getAttribute('role'), 'alert');
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby') ?? '', contains(message.id));
    expect(message.id, isNotEmpty);

    input.value = 'Ana';
    (popup.querySelector('.swal2-confirm') as html.ButtonElement).click();
    await _settle();
    expect(input.getAttribute('aria-invalid'), isNull);
  });

  test('inputLabel names the field and radios form a named group', () async {
    SweetAlert.prompt(title: 'Reason', inputLabel: 'Correction reason');
    await _settle();
    final input = _popups().single.querySelector('input') as html.InputElement;
    expect(input.getAttribute('aria-label'), 'Correction reason');
    SweetAlert.dismissAll();

    SweetAlert.prompt(title: 'Name');
    await _settle();
    final unlabelled =
        _popups().single.querySelector('input') as html.InputElement;
    final labelledBy = unlabelled.getAttribute('aria-labelledby');
    expect(labelledBy, isNotNull,
        reason: 'sem inputLabel, o campo é nomeado pelo título');
    expect(html.document.getElementById(labelledBy!)!.text, 'Name');
    SweetAlert.dismissAll();

    SweetAlert.prompt(
      title: 'Size',
      inputType: SweetAlertInputType.radio,
      inputOptions: const <String, String>{'s': 'Small', 'l': 'Large'},
    );
    await _settle();
    SweetAlert.prompt(
      title: 'Color',
      inputType: SweetAlertInputType.radio,
      inputOptions: const <String, String>{'r': 'Red', 'b': 'Blue'},
    );
    await _settle();
    final groups = _popups()
        .map((popup) => popup.querySelector('[data-label="li_sa_input"]')!)
        .toList();
    expect(groups.first.getAttribute('role'), 'radiogroup');
    expect(groups.first.getAttribute('aria-labelledby'), isNotNull);
    final firstName =
        (groups.first.querySelector('input') as html.InputElement).name;
    final secondName =
        (groups.last.querySelector('input') as html.InputElement).name;
    expect(firstName, isNot(secondName),
        reason: 'grupos de rádio de diálogos empilhados não podem se misturar');
  });
}

List<html.Element> _popups() =>
    html.document.querySelectorAll('.swal2-popup').toList();

void _reset() {
  SweetAlert.dismissAll();
  html.document.body?.classes.removeAll(
    const <String>['swal2-shown', 'swal2-height-auto', 'swal2-toast-shown'],
  );
}

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 40));
