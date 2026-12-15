// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/toast/li_toast_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_toast_accessibility_test.template.dart' as ng;

@Component(
  selector: 'toast-a11y-host',
  template: '''
    <button id="outside">fora</button>
    <li-toast
        #toast
        header="Aviso"
        body="Corpo"
        iconClass="ph-bell"
        [ariaLive]="ariaLive"
        [locale]="locale"
        [delay]="200"
        [autohide]="autohide"
        [startOpen]="startOpen"
        [animation]="false"
        (hidden)="hiddenCount = hiddenCount + 1">
    </li-toast>
  ''',
  directives: [coreDirectives, LiToastComponent],
)
class ToastA11yHostComponent {
  @ViewChild('toast')
  LiToastComponent? toast;

  String ariaLive = 'polite';
  String locale = 'pt_BR';
  int hiddenCount = 0;
  bool autohide = false;
  bool startOpen = true;
}

/// Opens the timed toast from outside the Angular zone, so the test bed does
/// not wait for its auto-hide timer before returning.
Future<void> _openTimed(NgTestFixture<ToastA11yHostComponent> fixture) async {
  fixture.assertOnlyInstance.toast!.show();
  await fixture.update((_) {});
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<ToastA11yHostComponent>(ng.ToastA11yHostComponentNgFactory);

  html.Element toast(NgTestFixture<ToastA11yHostComponent> f) =>
      f.rootElement.querySelector('[data-label="li_toast"]')!;

  Future<void> wait(NgTestFixture<ToastA11yHostComponent> f, int ms) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await f.update((_) {});
  }

  test('role follows aria-live without contradiction', () async {
    final fixture = await testBed.create();
    expect(toast(fixture).getAttribute('role'), 'status');
    expect(toast(fixture).getAttribute('aria-live'), 'polite');
    await fixture.update((host) => host.ariaLive = 'assertive');
    expect(toast(fixture).getAttribute('role'), 'alert');
    expect(toast(fixture).getAttribute('aria-live'), 'assertive');
    expect(
        toast(fixture)
            .querySelector('[data-label="li_toast_icon"]')!
            .getAttribute('aria-hidden'),
        'true');
  });

  test('close button is named in Portuguese by default', () async {
    final fixture = await testBed.create();
    expect(
        toast(fixture)
            .querySelector('[data-label="li_toast_close"]')!
            .getAttribute('aria-label'),
        'Fechar');
  });

  test('close button is named in English with locale en', () async {
    final fixture =
        await testBed.create(beforeChangeDetection: (host) => host.locale = 'en');
    expect(
        toast(fixture)
            .querySelector('[data-label="li_toast_close"]')!
            .getAttribute('aria-label'),
        'Close');
  });

  test('auto-hide waits while the focus is inside the toast', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.autohide = true;
      host.startOpen = false;
    });
    await _openTimed(fixture);
    final close = toast(fixture).querySelector('[data-label="li_toast_close"]')
        as html.ButtonElement;
    await fixture.update((_) => close.focus());
    await wait(fixture, 350);
    expect(fixture.assertOnlyInstance.toast!.isOpen, isTrue,
        reason: 'the timer must stop while the focus is inside');

    await fixture.update(
        (_) => (html.document.getElementById('outside') as html.ButtonElement).focus());
    await wait(fixture, 350);
    expect(fixture.assertOnlyInstance.toast!.isOpen, isFalse);
  });

  test('auto-hide waits while the pointer is over the toast', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.autohide = true;
      host.startOpen = false;
    });
    await _openTimed(fixture);
    final host = fixture.rootElement.querySelector('li-toast')!;
    await fixture.update(
        (_) => host.dispatchEvent(html.MouseEvent('mouseenter')));
    await wait(fixture, 350);
    expect(fixture.assertOnlyInstance.toast!.isOpen, isTrue);

    await fixture.update(
        (_) => host.dispatchEvent(html.MouseEvent('mouseleave')));
    await wait(fixture, 350);
    expect(fixture.assertOnlyInstance.toast!.isOpen, isFalse);
  });
}
