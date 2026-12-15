// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/rating/li_rating_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_rating_accessibility_test.template.dart' as ng;

@Component(
  selector: 'rating-a11y-test-host',
  template: '''
    <li-rating [locale]="locale" [(ngModel)]="score" [max]="5"></li-rating>
  ''',
  directives: [coreDirectives, formDirectives, LiRatingComponent],
)
class RatingA11yHostComponent {
  String locale = 'pt_BR';
  num score = 3;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<RatingA11yHostComponent>(
    ng.RatingA11yHostComponentNgFactory,
  );

  test('slider de avaliacao com nome e valor por extenso em portugues',
      () async {
    final fixture = await testBed.create();
    await fixture.update();
    final slider = fixture.rootElement.querySelector('[role="slider"]')!;

    expect(slider.getAttribute('aria-label'), 'Avaliação');
    expect(slider.getAttribute('aria-valuenow'), '3');
    expect(slider.getAttribute('aria-valuetext'), '3 de 5 estrelas');

    final stars = slider.querySelectorAll('button');
    expect(stars, hasLength(5));
    for (final star in stars) {
      expect(star.getAttribute('aria-hidden'), 'true',
          reason: 'as estrelas são decorativas dentro do role=slider');
      expect(star.getAttribute('tabindex'), '-1');
      expect(star.getAttribute('aria-label'), isNull);
    }
  });

  test('slider de avaliacao em ingles com locale en', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.locale = 'en');
    await fixture.update();
    final slider = fixture.rootElement.querySelector('[role="slider"]')!;

    expect(slider.getAttribute('aria-label'), 'Rating');
    expect(slider.getAttribute('aria-valuetext'), '3 of 5 stars');
  });
}
