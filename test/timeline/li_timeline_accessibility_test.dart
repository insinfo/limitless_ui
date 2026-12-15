// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/timeline/li_timeline_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_timeline_accessibility_test.template.dart' as ng;

@Component(
  selector: 'timeline-a11y-test-host',
  template: '''
    <li-timeline>
      <li-timeline-date>Today</li-timeline-date>
      <li-timeline-item id="with-image" title="Created" iconImageUrl="data:image/gif;base64,R0lGODlhAQABAAAAACw="></li-timeline-item>
      <li-timeline-item id="with-alt" title="Signed" iconImageAlt="Signature"
          iconImageUrl="data:image/gif;base64,R0lGODlhAQABAAAAACw="></li-timeline-item>
    </li-timeline>
  ''',
  directives: [liTimelineDirectives],
)
class TimelineA11yHostComponent {}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<TimelineA11yHostComponent>(
      ng.TimelineA11yHostComponentNgFactory);

  test('timeline is a list of items', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final container = fixture.rootElement.querySelector('.timeline-container')!;
    expect(container.getAttribute('role'), 'list');
    for (final child in container.children) {
      expect(child.getAttribute('role'), 'listitem',
          reason: '${child.tagName} must be a list item');
    }
  });

  test('icon image is decorative unless iconImageAlt is set', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final decorative = fixture.rootElement.querySelector('#with-image img')!;
    final described = fixture.rootElement.querySelector('#with-alt img')!;
    expect(decorative.getAttribute('alt'), '',
        reason: 'the title is already read next to the icon');
    expect(described.getAttribute('alt'), 'Signature');
  });
}

Future<void> _settle(NgTestFixture<TimelineA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
