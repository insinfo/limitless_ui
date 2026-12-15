// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/tooltip/li_tooltip_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_tooltip_accessibility_test.template.dart' as ng;

@Component(
  selector: 'tooltip-a11y-host',
  template: '''
    <button id="described"
        aria-describedby="existing-hint"
        #directive="liTooltip"
        liTooltip="Directive tip"
        triggers="manual"
        autoClose="false"
        [animation]="false">Directive</button>
    <span id="existing-hint">Hint</span>

    <li-tooltip #wrapper text="Wrapped tip" trigger="manual" [animation]="false">
      <button id="wrapped">Wrapped</button>
    </li-tooltip>

    <li-modal #modal title-text="Modal">
      <button id="in-modal"
          #modalTip="liTooltip"
          liTooltip="Modal tip"
          triggers="manual"
          container="body"
          [animation]="false">In modal</button>
    </li-modal>
  ''',
  directives: [
    coreDirectives,
    LiTooltipDirective,
    LiTooltipComponent,
    LiModalComponent,
  ],
)
class TooltipA11yHostComponent {
  @ViewChild('directive')
  LiTooltipDirective? directive;

  @ViewChild('wrapper')
  LiTooltipComponent? wrapper;

  @ViewChild('modal')
  LiModalComponent? modal;

  @ViewChild('modalTip')
  LiTooltipDirective? modalTip;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<TooltipA11yHostComponent>(ng.TooltipA11yHostComponentNgFactory);

  Future<void> settle(NgTestFixture<TooltipA11yHostComponent> f) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await f.update((_) {});
  }

  html.Element byId(String id) => html.document.getElementById(id)!;

  test('keeps the aria-describedby the trigger already had', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.directive!.open());
    await settle(fixture);

    final ids = byId('described').getAttribute('aria-describedby')!.split(' ');
    expect(ids.first, 'existing-hint');
    expect(ids, hasLength(2));
    expect(html.document.getElementById(ids.last)!.getAttribute('role'),
        'tooltip');

    await fixture.update((host) => host.directive!.close(false));
    await settle(fixture);
    expect(byId('described').getAttribute('aria-describedby'), 'existing-hint');
  });

  test('li-tooltip describes the focusable element it wraps', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.wrapper!.show());
    await settle(fixture);

    final button = byId('wrapped');
    final tipId = button.getAttribute('aria-describedby');
    expect(tipId, isNotNull);
    expect(html.document.getElementById(tipId!)!.text, contains('Wrapped tip'));
    expect(fixture.rootElement.querySelector('li-tooltip')!
        .getAttribute('aria-describedby'), isNull);

    await fixture.update((host) => host.wrapper!.hide());
    await settle(fixture);
    expect(button.getAttribute('aria-describedby'), isNull);
  });

  test('Escape closes a tooltip even with autoClose false', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.directive!.open());
    await settle(fixture);
    expect(byId('described').getAttribute('aria-describedby'),
        contains(' '));

    await fixture.update(
        (_) => byId('described').dispatchEvent(liKeyEvent('Escape')));
    await settle(fixture);
    expect(html.document.querySelector('[data-label="li_tooltip_panel"]'),
        isNull);
  });

  test('Escape closes the tooltip without closing the modal around it',
      () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.modal!.open());
    await settle(fixture);
    await fixture.update((host) => host.modalTip!.open());
    await settle(fixture);
    expect(html.document.querySelector('[data-label="li_tooltip_panel"]'),
        isNotNull);

    await fixture.update(
        (_) => byId('in-modal').dispatchEvent(liKeyEvent('Escape')));
    await settle(fixture);
    expect(html.document.querySelector('[data-label="li_tooltip_panel"]'),
        isNull);
    expect(fixture.assertOnlyInstance.modal!.isOpen, isTrue,
        reason: 'the first Escape belongs to the tooltip');
  });
}
