// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/modal/li_modal_focus_trap_test.dart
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

import 'li_modal_focus_trap_test.template.dart' as ng;

/// Tab and Shift+Tab must stay inside an open `li-modal` (WCAG 2.4.3): the
/// modal moves itself to the end of the body, so without the trap Tab from
/// its last element leaves the page and Shift+Tab from the first lands on the
/// fields covered by the backdrop.
@Component(
  selector: 'modal-focus-trap-host',
  template: '''
    <button id="before" type="button">Before</button>
    <button id="open-trap" type="button" (click)="trapModal?.open()">Open</button>

    <li-modal #trapModal title-text="Trap">
      <input id="trap-input" type="text">
      <button id="trap-hidden" type="button" style="display: none">Hidden</button>
      <button id="trap-disabled" type="button" disabled>Disabled</button>
      <span id="trap-skipped" tabindex="-1">Not tabbable</span>
      <a id="trap-last" href="#trap">Last</a>
    </li-modal>

    <li-modal #emptyModal title-text="Empty" [enableCloseBtn]="false">
      <p>No focusable element here.</p>
    </li-modal>

    <li-modal #freeModal title-text="Free" [trapFocus]="false">
      <button id="free-only" type="button">Only</button>
    </li-modal>

    <button id="after" type="button">After</button>
  ''',
  directives: [coreDirectives, LiModalComponent],
)
class ModalFocusTrapHostComponent {
  @ViewChild('trapModal')
  LiModalComponent? trapModal;

  @ViewChild('emptyModal')
  LiModalComponent? emptyModal;

  @ViewChild('freeModal')
  LiModalComponent? freeModal;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<ModalFocusTrapHostComponent>(
    ng.ModalFocusTrapHostComponentNgFactory,
  );

  html.Element byId(String id) => html.document.body!.querySelector('#$id')!;

  html.Element trapCloseButton() => html.document.body!
      .querySelectorAll('[data-label="li_mdl_close"]')
      .firstWhere((button) =>
          button.closest('.modal-content')!.text!.contains('Trap'));

  Future<NgTestFixture<ModalFocusTrapHostComponent>> openTrap() async {
    final fixture = await testBed.create();
    await _settle(fixture);
    await fixture.update((_) => byId('open-trap').click());
    await _settle(fixture);
    expect(fixture.assertOnlyInstance.trapModal!.isOpen, isTrue);
    return fixture;
  }

  test('Tab on the last element goes back to the first one', () async {
    final fixture = await openTrap();
    byId('trap-last').focus();

    final event = _tab();
    await _settle(fixture);

    expect(js_util.getProperty<bool>(event, 'defaultPrevented'), isTrue);
    expect(html.document.activeElement, same(trapCloseButton()),
        reason: 'the close button of the header is the first tabbable');
  });

  test('Shift+Tab on the first element goes to the last one', () async {
    final fixture = await openTrap();
    trapCloseButton().focus();

    final event = _tab(shift: true);
    await _settle(fixture);

    expect(js_util.getProperty<bool>(event, 'defaultPrevented'), isTrue);
    expect(html.document.activeElement, same(byId('trap-last')),
        reason: 'hidden, disabled and tabindex=-1 elements are skipped');
  });

  test('Shift+Tab from the dialog root right after opening goes to the last',
      () async {
    final fixture = await openTrap();
    final root = html.document.body!
        .querySelectorAll('[role="dialog"]')
        .firstWhere((dialog) => dialog.contains(byId('trap-input')));
    expect(html.document.activeElement, same(root),
        reason: 'li-modal focuses its root on open');

    _tab(shift: true);
    await _settle(fixture);

    expect(html.document.activeElement, same(byId('trap-last')));
  });

  test('Tab between inner elements is left to the browser', () async {
    final fixture = await openTrap();
    byId('trap-input').focus();

    final forward = _tab();
    final backward = _tab(shift: true);
    await _settle(fixture);

    expect(js_util.getProperty<bool>(forward, 'defaultPrevented'), isFalse);
    expect(js_util.getProperty<bool>(backward, 'defaultPrevented'), isFalse);
    expect(html.document.activeElement, same(byId('trap-input')));
  });

  test('Tab with the focus lost on the body comes back into the dialog',
      () async {
    final fixture = await openTrap();
    (html.document.activeElement as html.HtmlElement?)?.blur();
    expect(html.document.activeElement, same(html.document.body));

    _tab();
    await _settle(fixture);

    expect(html.document.activeElement, same(trapCloseButton()));
  });

  test('focus in an element outside the dialog is left alone', () async {
    final fixture = await openTrap();
    // Stands for a dropdown panel portaled to the body or a SweetAlert on top.
    final portaled = html.ButtonElement()..text = 'portaled';
    html.document.body!.append(portaled);
    addTearDown(portaled.remove);
    portaled.focus();

    final event = _tab();
    await _settle(fixture);

    expect(js_util.getProperty<bool>(event, 'defaultPrevented'), isFalse);
    expect(html.document.activeElement, same(portaled));
  });

  test('a dialog without tabbable elements keeps the focus on itself',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    await fixture.update((host) => host.emptyModal!.open());
    await _settle(fixture);

    final event = _tab();
    await _settle(fixture);

    expect(js_util.getProperty<bool>(event, 'defaultPrevented'), isTrue);
    expect(html.document.activeElement!.getAttribute('role'), 'dialog');
  });

  test('trapFocus false leaves Tab to the browser', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    await fixture.update((host) => host.freeModal!.open());
    await _settle(fixture);
    byId('free-only').focus();

    final event = _tab();
    await _settle(fixture);

    expect(js_util.getProperty<bool>(event, 'defaultPrevented'), isFalse);
  });

  test('closing releases the trap and gives the focus back to the opener',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final opener = byId('open-trap');
    opener.focus();
    await fixture.update((_) => opener.click());
    await _settle(fixture);
    await fixture.update((host) => host.trapModal!.close());
    await _settle(fixture);

    expect(html.document.activeElement, same(opener));
    byId('after').focus();
    final event = _tab();
    await _settle(fixture);
    expect(js_util.getProperty<bool>(event, 'defaultPrevented'), isFalse);
  });
}

Future<void> _settle<T>(NgTestFixture<T> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

/// Dispatches a cancelable Tab keydown on the focused element and returns the
/// JS event, so the test can read `defaultPrevented`.
Object _tab({bool shift = false}) {
  final target = html.document.activeElement ?? html.document.body!;
  final event = js_util.callConstructor<Object>(
    js_util.getProperty(html.window, 'KeyboardEvent'),
    <Object?>[
      'keydown',
      js_util.jsify(<String, Object?>{
        'key': 'Tab',
        'code': 'Tab',
        'shiftKey': shift,
        'bubbles': true,
        'cancelable': true,
      }),
    ],
  );
  js_util.callMethod<Object?>(target, 'dispatchEvent', <Object?>[event]);
  return event;
}
