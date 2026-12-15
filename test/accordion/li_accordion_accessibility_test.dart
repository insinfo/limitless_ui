// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/accordion/li_accordion_accessibility_test.dart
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

import 'li_accordion_accessibility_test.template.dart' as ng;

@Component(
  selector: 'accordion-a11y-test-host',
  template: '''
    <li-accordion id="component-accordion">
      <li-accordion-item header="Component item">
        <p>Component body</p>
      </li-accordion-item>
    </li-accordion>

    <div liAccordion [animation]="false">
      <div liAccordionItem="div-item" #divItem="liAccordionItem">
        <div id="div-header" liAccordionHeader>
          <div liAccordionToggle>Div toggle</div>
        </div>
        <div liAccordionCollapse>
          <div liAccordionBody>Div body</div>
        </div>
      </div>
      <div liAccordionItem="disabled-item" [disabled]="true">
        <h3 id="h3-header" liAccordionHeader>
          <span liAccordionToggle>Disabled toggle</span>
        </h3>
        <div liAccordionCollapse>
          <div liAccordionBody>Disabled body</div>
        </div>
      </div>
      <div liAccordionItem="level-item">
        <div id="level-header" liAccordionHeader [ariaLevel]="4">
          <button liAccordionToggle type="button">Native</button>
        </div>
        <div liAccordionCollapse>
          <div liAccordionBody>Level body</div>
        </div>
      </div>
    </div>
  ''',
  directives: [coreDirectives, liAccordionDirectives],
)
class AccordionA11yHostComponent {
  @ViewChild('divItem')
  LiAccordionItemDirective? divItem;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<AccordionA11yHostComponent>(
      ng.AccordionA11yHostComponentNgFactory);

  test('component item panel is a region labelled by its button', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final button =
        fixture.rootElement.querySelector('#component-accordion button')!;
    final panel = fixture.rootElement
        .querySelector('#component-accordion [data-label="li_accordion_panel"]')!;

    expect(button.id, isNotEmpty);
    expect(panel.getAttribute('role'), 'region');
    expect(panel.getAttribute('aria-labelledby'), button.id);
    expect(button.getAttribute('aria-controls'), panel.id);
  });

  test('non-button toggle gets button semantics and keyboard', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final toggle = fixture.rootElement.querySelector('#div-item [data-label="li_accordion_toggle"]')!;

    expect(toggle.getAttribute('role'), 'button');
    expect(toggle.getAttribute('tabindex'), '0');
    expect(toggle.getAttribute('aria-disabled'), isNull);
    expect(host.divItem!.collapsed, isTrue);

    final enter = await _key(fixture, toggle, 'Enter');
    expect(host.divItem!.collapsed, isFalse, reason: 'Enter toggles');
    expect(enter.defaultPrevented, isTrue);

    final space = await _key(fixture, toggle, ' ');
    expect(host.divItem!.collapsed, isTrue, reason: 'Space toggles');
    expect(space.defaultPrevented, isTrue);
  });

  test('disabled non-button toggle is announced and leaves the tab order',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#disabled-item [data-label="li_accordion_toggle"]')!;

    expect(toggle.getAttribute('aria-disabled'), 'true');
    expect(toggle.getAttribute('tabindex'), '-1');
  });

  test('native button toggle keeps its own semantics', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#level-item [data-label="li_accordion_toggle"]')!;

    expect(toggle.getAttribute('role'), isNull);
    expect(toggle.getAttribute('tabindex'), isNull);
  });

  test('header host exposes a heading level', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final divHeader = fixture.rootElement.querySelector('#div-header')!;
    final h3Header = fixture.rootElement.querySelector('#h3-header')!;
    final levelHeader = fixture.rootElement.querySelector('#level-header')!;

    expect(divHeader.getAttribute('role'), 'heading');
    expect(divHeader.getAttribute('aria-level'), '2');
    expect(h3Header.getAttribute('aria-level'), isNull,
        reason: 'a native heading keeps its own level');
    expect(levelHeader.getAttribute('aria-level'), '4');
  });
}

Future<void> _settle(NgTestFixture<AccordionA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

Future<html.Event> _key(
  NgTestFixture<AccordionA11yHostComponent> fixture,
  html.Element element,
  String key,
) async {
  late html.Event event;
  await fixture.update((_) {
    final constructor = js_util.getProperty(html.window, 'KeyboardEvent');
    event = js_util.callConstructor(constructor, <Object>[
      'keydown',
      js_util.jsify(<String, Object>{
        'key': key,
        'bubbles': true,
        'cancelable': true,
      }),
    ]) as html.Event;
    element.dispatchEvent(event);
  });
  await _settle(fixture);
  return event;
}
