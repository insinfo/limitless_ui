// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/offcanvas/li_offcanvas_accessibility_test.dart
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

import 'li_offcanvas_accessibility_test.template.dart' as ng;

@Component(
  selector: 'offcanvas-a11y-test-host',
  template: '''
    <button id="outside-button" type="button">Outside</button>
    <li-offcanvas #modalPanel title-text="Filters" [animation]="false"
        [locale]="locale" panelClass="a11y-modal-panel">
      <button id="first-inside" type="button">First</button>
      <button id="last-inside" type="button">Last</button>
      <div id="inner-dialog" role="dialog" aria-modal="true">
        <button id="inner-dialog-button" type="button">Inner</button>
      </div>
    </li-offcanvas>
    <li-offcanvas #plainPanel title-text="Plain" [animation]="false"
        [enableBackdrop]="false" ariaLabelledBy="external-label"
        closeButtonAriaLabel="Dismiss panel" panelClass="a11y-plain-panel">
      <button id="plain-inside" type="button">Plain</button>
    </li-offcanvas>
  ''',
  directives: [coreDirectives, liOffcanvasDirectives],
)
class OffcanvasA11yHostComponent {
  @ViewChild('modalPanel')
  LiOffcanvasComponent? modalPanel;

  @ViewChild('plainPanel')
  LiOffcanvasComponent? plainPanel;

  String locale = 'pt_BR';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<OffcanvasA11yHostComponent>(
      ng.OffcanvasA11yHostComponentNgFactory);

  test('dialog is labelled by the default title and close button is pt_BR',
      () async {
    final fixture = await testBed.create();
    await _open(fixture, (host) => host.modalPanel!);
    final panel = html.document.querySelector('.a11y-modal-panel')!;
    final title = panel.querySelector('.offcanvas-title')!;
    final close = panel.querySelector('.btn-close')!;

    expect(title.id, isNotEmpty);
    expect(panel.getAttribute('aria-labelledby'), title.id);
    expect(panel.getAttribute('aria-modal'), 'true');
    expect(close.getAttribute('aria-label'), 'Fechar');
  });

  test('close button follows locale en', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _open(fixture, (host) => host.modalPanel!);
    final close =
        html.document.querySelector('.a11y-modal-panel .btn-close')!;
    expect(close.getAttribute('aria-label'), 'Close');
  });

  test('explicit label inputs win over the defaults', () async {
    final fixture = await testBed.create();
    await _open(fixture, (host) => host.plainPanel!);
    final panel = html.document.querySelector('.a11y-plain-panel')!;
    expect(panel.getAttribute('aria-labelledby'), 'external-label');
    expect(panel.querySelector('.btn-close')!.getAttribute('aria-label'),
        'Dismiss panel');
  });

  test('Tab is trapped inside the panel when it has a backdrop', () async {
    final fixture = await testBed.create();
    await _open(fixture, (host) => host.modalPanel!);
    final panel = html.document.querySelector('.a11y-modal-panel')!;
    final close = panel.querySelector('.btn-close') as html.HtmlElement;
    final last =
        html.document.querySelector('#inner-dialog-button') as html.HtmlElement;

    last.focus();
    final forward = await _key(fixture, last, 'Tab');
    expect(forward.defaultPrevented, isTrue);
    expect(html.document.activeElement, same(close),
        reason: 'Tab on the last element wraps to the first');

    final backward = await _key(fixture, close, 'Tab', shift: true);
    expect(backward.defaultPrevented, isTrue);
    expect(html.document.activeElement, same(last),
        reason: 'Shift+Tab on the first element wraps to the last');
  });

  test('Tab is not trapped without a backdrop', () async {
    final fixture = await testBed.create();
    await _open(fixture, (host) => host.plainPanel!);
    final inside =
        html.document.querySelector('#plain-inside') as html.HtmlElement;
    inside.focus();
    final event = await _key(fixture, inside, 'Tab');
    expect(event.defaultPrevented, isFalse);
  });

  test('Escape handled elsewhere does not close the offcanvas', () async {
    final fixture = await testBed.create();
    await _open(fixture, (host) => host.modalPanel!);
    final host = fixture.assertOnlyInstance;
    final inner =
        html.document.querySelector('#inner-dialog-button') as html.HtmlElement;
    final first =
        html.document.querySelector('#first-inside') as html.HtmlElement;

    inner.focus();
    await _key(fixture, inner, 'Escape');
    expect(host.modalPanel!.isOpen, isTrue,
        reason: 'Escape inside a nested dialog belongs to that dialog');

    first.focus();
    final subscription = first.on['keydown'].listen((event) {
      event.preventDefault();
    });
    await _key(fixture, first, 'Escape');
    await subscription.cancel();
    expect(host.modalPanel!.isOpen, isTrue,
        reason: 'an Escape already handled must be ignored');

    await _key(fixture, first, 'Escape');
    expect(host.modalPanel!.isOpen, isFalse);
  });
}

Future<void> _settle(NgTestFixture<OffcanvasA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 30));
  await fixture.update((_) {});
}

Future<void> _open(
  NgTestFixture<OffcanvasA11yHostComponent> fixture,
  LiOffcanvasComponent Function(OffcanvasA11yHostComponent host) pick,
) async {
  await _settle(fixture);
  await fixture.update((host) => pick(host).open());
  await _settle(fixture);
  await _settle(fixture);
}

Future<html.Event> _key(
  NgTestFixture<OffcanvasA11yHostComponent> fixture,
  html.Element element,
  String key, {
  bool shift = false,
}) async {
  late html.Event event;
  await fixture.update((_) {
    final constructor = js_util.getProperty(html.window, 'KeyboardEvent');
    event = js_util.callConstructor(constructor, <Object>[
      'keydown',
      js_util.jsify(<String, Object>{
        'key': key,
        'shiftKey': shift,
        'bubbles': true,
        'cancelable': true,
      }),
    ]) as html.Event;
    element.dispatchEvent(event);
  });
  await _settle(fixture);
  return event;
}
