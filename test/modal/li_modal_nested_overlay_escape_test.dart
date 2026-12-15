// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/modal/li_modal_nested_overlay_escape_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_modal_nested_overlay_escape_test.template.dart' as ng;

/// An offcanvas opened from inside a modal: Escape pressed in the offcanvas
/// belongs to it. The modal listened on the document before the offcanvas
/// and closed first, leaving the offcanvas open over nothing.
@Component(
  selector: 'modal-nested-overlay-host',
  template: '''
    <li-modal #modal title-text="Ficha">
      <button id="in-modal" type="button">No modal</button>
      <li-offcanvas #panel title-text="Filtros" [animation]="false"
          panelClass="nested-escape-panel">
        <button id="in-panel" type="button">No painel</button>
      </li-offcanvas>
    </li-modal>
  ''',
  directives: [coreDirectives, LiModalComponent, liOffcanvasDirectives],
)
class ModalNestedOverlayHostComponent {
  @ViewChild('modal')
  LiModalComponent? modal;

  @ViewChild('panel')
  LiOffcanvasComponent? panel;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<ModalNestedOverlayHostComponent>(
      ng.ModalNestedOverlayHostComponentNgFactory);

  test('Escape no offcanvas aberto de dentro do modal fecha so o offcanvas',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    await fixture.update((host) => host.modal!.open());
    await _settle(fixture);
    await fixture.update((host) => host.panel!.open());
    await _settle(fixture);
    await _settle(fixture);

    final host = fixture.assertOnlyInstance;
    expect(host.modal!.isOpen, isTrue);
    expect(host.panel!.isOpen, isTrue);

    final inside = html.document.querySelector('#in-panel')!;
    await fixture.update((_) {
      inside.focus();
      inside.dispatchEvent(liKeyEvent('Escape'));
    });
    await _settle(fixture);

    expect(host.panel!.isOpen, isFalse, reason: 'o Escape é do offcanvas');
    expect(host.modal!.isOpen, isTrue,
        reason: 'uma tecla fecha uma camada só');
  });

  test('Escape ja tratado (defaultPrevented) nao fecha o modal', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    await fixture.update((host) => host.modal!.open());
    await _settle(fixture);

    final inside = html.document.querySelector('#in-modal')!;
    final subscription = inside.on['keydown'].listen((event) {
      event.preventDefault();
    });
    addTearDown(subscription.cancel);
    await fixture.update((_) {
      inside.focus();
      inside.dispatchEvent(liKeyEvent('Escape'));
    });
    await _settle(fixture);

    expect(fixture.assertOnlyInstance.modal!.isOpen, isTrue);
  });

  test('Escape comum continua fechando o modal', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    await fixture.update((host) => host.modal!.open());
    await _settle(fixture);

    final inside = html.document.querySelector('#in-modal')!;
    await fixture.update((_) {
      inside.focus();
      inside.dispatchEvent(liKeyEvent('Escape'));
    });
    await _settle(fixture);

    expect(fixture.assertOnlyInstance.modal!.isOpen, isFalse);
  });
}

Future<void> _settle(NgTestFixture<ModalNestedOverlayHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 60));
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 60));
  await fixture.update((_) {});
}
