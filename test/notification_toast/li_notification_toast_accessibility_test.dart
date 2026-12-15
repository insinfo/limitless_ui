// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/notification_toast/li_notification_toast_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngrouter/ngrouter.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'package:limitless_ui/src/components/notification_toast/notification_toast.template.dart'
    as ng;

class NavigationCall {
  NavigationCall(this.path, this.navigationParams);

  final String path;
  final NavigationParams? navigationParams;
}

class FakeRouter implements Router {
  final List<NavigationCall> calls = <NavigationCall>[];

  final StreamController<String> _navigationStartController =
      StreamController<String>.broadcast();
  final StreamController<RouterState> _routeResolvedController =
      StreamController<RouterState>.broadcast();
  final StreamController<RouterState> _routeActivatedController =
      StreamController<RouterState>.broadcast();

  @override
  RouterState? get current => null;

  @override
  Stream<String> get onNavigationStart => _navigationStartController.stream;

  @override
  Stream<RouterState> get onRouteResolved => _routeResolvedController.stream;

  @override
  Stream<RouterState> get onRouteActivated => _routeActivatedController.stream;

  @override
  Stream<RouterState> get stream => _routeActivatedController.stream;

  @override
  Future<NavigationResult> navigate(
    String path, [
    NavigationParams? navigationParams,
  ]) async {
    calls.add(NavigationCall(path, navigationParams));
    return NavigationResult.success;
  }

  @override
  Future<NavigationResult> navigateByUrl(
    String url, {
    bool reload = false,
    bool replace = false,
  }) async {
    calls.add(
      NavigationCall(
        url,
        NavigationParams(reload: reload, replace: replace),
      ),
    );
    return NavigationResult.success;
  }

  @override
  void registerRootOutlet(RouterOutlet routerOutlet) {}

  @override
  void unregisterRootOutlet(RouterOutlet routerOutlet) {}

  void dispose() {
    _navigationStartController.close();
    _routeResolvedController.close();
    _routeActivatedController.close();
  }
}

void main() {
  late NgTestBed<LiNotificationOutletComponent> testBed;
  late FakeRouter router;
  late LiNotificationToastService service;

  setUp(() {
    router = FakeRouter();
    service = LiNotificationToastService();
    testBed = NgTestBed<LiNotificationOutletComponent>(
      ng.LiNotificationOutletComponentNgFactory,
      rootInjector: (Injector parent) => Injector.map(
        <Object, Object>{Router: router},
        parent,
      ),
    );
  });

  tearDown(() async {
    LiLocale.defaultLocale = 'pt_BR';
    service.dispose();
    router.dispose();
    await disposeAnyRunningTest();
  });

  Future<void> settle(NgTestFixture<LiNotificationOutletComponent> f) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await f.update((_) {});
  }

  test('errors and warnings are alert, the other types are status', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (c) => c.service = service);
    service.notify('Salvo', type: LiNotificationToastColor.success,
        durationSeconds: 30);
    service.notify('Falhou', type: LiNotificationToastColor.danger,
        durationSeconds: 30);
    await settle(fixture);

    final items = fixture.rootElement
        .querySelectorAll('[data-label="li_ntf_item"]')
        .toList();
    expect(items, hasLength(2));
    // The newest toast comes first.
    expect(items[0].getAttribute('role'), 'alert');
    expect(items[1].getAttribute('role'), 'status');
    expect(items[0].getAttribute('aria-live'), isNull,
        reason: 'the role already implies the politeness');
  });

  test('close button follows LiLocale.defaultLocale (pt_BR by default)',
      () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (c) => c.service = service);
    service.notify('Salvo', durationSeconds: 30);
    await settle(fixture);
    expect(
        fixture.rootElement.querySelector('.btn-close')!.getAttribute('aria-label'),
        'Fechar');
  });

  test('close button is in English with locale en', () async {
    final fixture = await testBed.create(beforeChangeDetection: (c) {
      c.service = service;
      c.locale = 'en';
    });
    service.notify('Saved', durationSeconds: 30);
    await settle(fixture);
    expect(
        fixture.rootElement.querySelector('.btn-close')!.getAttribute('aria-label'),
        'Close');
  });

  test('countdown stops while hovered or focused and resumes after', () async {
    final fixture = await testBed.create(
        beforeChangeDetection: (c) => c.service = service);
    service.notify('Salvo', durationSeconds: 0);
    await settle(fixture);
    final item =
        fixture.rootElement.querySelector('[data-label="li_ntf_item"]')!;

    await fixture.update(
        (_) => item.dispatchEvent(html.MouseEvent('mouseenter')));
    await Future<void>.delayed(const Duration(milliseconds: 700));
    await fixture.update((_) {});
    expect(service.toasts, hasLength(1),
        reason: 'a hovered toast must not disappear');
    expect(service.toasts.single.paused, isTrue);
    expect(
        item.querySelector('.elapsed')!.style.animationPlayState, 'paused');

    // Leaving restarts the countdown (at least one second); the test bed
    // waits for that timer, so the toast is gone when update returns.
    await fixture.update(
        (_) => item.dispatchEvent(html.MouseEvent('mouseleave')));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await fixture.update((_) {});
    expect(service.toasts, isEmpty);
  });
}
