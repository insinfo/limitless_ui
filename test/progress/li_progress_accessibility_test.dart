// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/progress/li_progress_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_progress_accessibility_test.template.dart' as ng;

@Component(
  selector: 'progress-a11y-test-host',
  template: '''
    <li-progress>
      <li-progress-bar id="plain" [value]="40" [locale]="locale"></li-progress-bar>
    </li-progress>
    <li-progress>
      <li-progress-bar id="named" [value]="3" [max]="5" ariaLabel="Upload"
          label="3 of 5 files"></li-progress-bar>
    </li-progress>
    <li-progress>
      <li-progress-bar id="valued" [value]="1" [max]="4"
          valueText="Step 1 of 4"></li-progress-bar>
    </li-progress>
  ''',
  directives: [liProgressDirectives],
)
class ProgressA11yHostComponent {
  String locale = 'pt_BR';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<ProgressA11yHostComponent>(
      ng.ProgressA11yHostComponentNgFactory);

  test('progress bar has a name in pt_BR by default and en by locale',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final bar = fixture.rootElement.querySelector('#plain')!;
    expect(bar.getAttribute('role'), 'progressbar');
    expect(bar.getAttribute('aria-label'), 'Progresso');
    expect(bar.getAttribute('aria-valuetext'), isNull);

    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    expect(bar.getAttribute('aria-label'), 'Progress');
  });

  test('ariaLabel names the bar and the visible label is the value text',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final named = fixture.rootElement.querySelector('#named')!;
    expect(named.getAttribute('aria-label'), 'Upload');
    expect(named.getAttribute('aria-valuetext'), '3 of 5 files');

    final valued = fixture.rootElement.querySelector('#valued')!;
    expect(valued.getAttribute('aria-valuetext'), 'Step 1 of 4');
  });
}

Future<void> _settle(NgTestFixture<ProgressA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
