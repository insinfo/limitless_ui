// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/scrollspy/li_scrollspy_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_scrollspy_accessibility_test.template.dart' as ng;

@Component(
  selector: 'scrollspy-a11y-test-host',
  template: '''
    <nav [liScrollSpyMenu]="spy">
      <a id="item-one" href="#one" liScrollSpyItem="one">One</a>
      <a id="item-two" href="#two" liScrollSpyItem="two">Two</a>
    </nav>
    <div style="height:120px;overflow-y:auto;" liScrollSpy #spy="liScrollSpy"
        scrollBehavior="auto">
      <section style="height:100px;margin-bottom:80px;" liScrollSpyFragment="one">One</section>
      <section style="height:100px;margin-bottom:80px;" liScrollSpyFragment="two">Two</section>
    </div>
  ''',
  directives: [
    LiScrollSpyDirective,
    LiScrollSpyFragmentDirective,
    LiScrollSpyItemDirective,
    LiScrollSpyMenuDirective,
  ],
)
class ScrollspyA11yHostComponent {}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<ScrollspyA11yHostComponent>(
      ng.ScrollspyA11yHostComponentNgFactory);

  test('the active menu item carries aria-current', () async {
    final fixture = await testBed.create();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await fixture.update((_) {});
    final one = fixture.rootElement.querySelector('#item-one')!;
    final two = fixture.rootElement.querySelector('#item-two')!;

    expect(one.classes.contains('active'), isTrue);
    expect(one.getAttribute('aria-current'), 'true');
    expect(two.getAttribute('aria-current'), isNull);
  });
}
