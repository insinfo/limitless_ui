// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/alerts/li_alert_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_alert_accessibility_test.template.dart' as ng;

@Component(
  selector: 'alert-a11y-host',
  template: '''
    <li-alert
        [variant]="variant"
        [role]="role"
        [locale]="locale"
        [closeButtonAriaLabel]="closeLabel"
        [dismissible]="true"
        iconClass="ph-info"
        iconMode="block">
      Mensagem
    </li-alert>
  ''',
  directives: [coreDirectives, LiAlertComponent],
)
class AlertA11yHostComponent {
  String variant = 'success';
  String role = '';
  String locale = 'pt_BR';
  String closeLabel = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<AlertA11yHostComponent>(ng.AlertA11yHostComponentNgFactory);

  html.Element alert(NgTestFixture<AlertA11yHostComponent> f) =>
      f.rootElement.querySelector('.alert')!;

  test('success and info are status, danger and warning are alert', () async {
    final fixture = await testBed.create();
    expect(alert(fixture).getAttribute('role'), 'status');
    await fixture.update((host) => host.variant = 'info');
    expect(alert(fixture).getAttribute('role'), 'status');
    await fixture.update((host) => host.variant = 'danger');
    expect(alert(fixture).getAttribute('role'), 'alert');
    await fixture.update((host) => host.variant = 'warning');
    expect(alert(fixture).getAttribute('role'), 'alert');
    await fixture.update((host) => host.role = 'none');
    expect(alert(fixture).getAttribute('role'), 'none');
  });

  test('close button is named in Portuguese by default', () async {
    final fixture = await testBed.create();
    expect(alert(fixture).querySelector('.btn-close')!.getAttribute('aria-label'),
        'Fechar');
    expect(alert(fixture).querySelector('.alert-icon i')!.getAttribute('aria-hidden'),
        'true');
  });

  test('close button is named in English with locale en', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.locale = 'en');
    expect(alert(fixture).querySelector('.btn-close')!.getAttribute('aria-label'),
        'Close');
    await fixture.update((host) => host.closeLabel = 'Dispensar');
    expect(alert(fixture).querySelector('.btn-close')!.getAttribute('aria-label'),
        'Dispensar');
  });
}
