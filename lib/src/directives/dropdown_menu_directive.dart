import 'dart:async';
import 'dart:html';

import 'package:ngdart/angular.dart';
import 'package:popper/popper.dart';
import '../core/overlay_layers.dart';

import '../core/aria.dart';
import '../core/outside_click.dart';
import '../core/overlay_positioning.dart';

@Directive(selector: '[liDropdownMenuPosition]')
class LiDropdownMenuPositionDirective implements AfterContentInit, OnDestroy {
  final Element rootElement;
  Element? _triggerElement;
  Element? _menuElement;
  PopperAnchoredOverlay? _overlay;

  /// Re-runs the layout when the menu or the trigger changes size while open.
  late final LiOverlayResizeWatch _resizeWatch =
      LiOverlayResizeWatch(() => _overlay?.update());
  void Function()? _removeEscapeListener;
  StreamSubscription<Event>? _documentFocusInSS;
  StreamSubscription<Event>? _triggerKeyDownSS;
  StreamSubscription<Event>? _menuKeyDownSS;
  bool _overlayRelayoutPending = false;

  /// Set by Enter or Space on the trigger and read by the click that follows:
  /// a menu opened from the keyboard takes the focus to its first control.
  bool _keyboardOpenPending = false;

  static int _nextId = 0;

  @Input('liDropdownMenuPosition')
  String xPlacement = 'bottom-end';

  @Input()
  String liDropdownMenuPositionContainer = 'body';

  StreamSubscription? globalBodyClickSS;

  LiDropdownMenuPositionDirective(this.rootElement);

  bool get _usesBodyOverlay =>
      liDropdownMenuPositionContainer.trim().toLowerCase() == 'body';

  List<String> get _fallbackPlacements {
    switch (xPlacement.trim().toLowerCase()) {
      case 'bottom-start':
        return const <String>['top-start', 'bottom-end', 'top-end'];
      case 'top-start':
        return const <String>['bottom-start', 'top-end', 'bottom-end'];
      case 'top-end':
        return const <String>['bottom-end', 'top-start', 'bottom-start'];
      case 'left-start':
      case 'start':
      case 'dropstart':
        return const <String>['right-start', 'bottom-start', 'top-start'];
      case 'right-start':
      case 'end':
      case 'dropend':
        return const <String>['left-start', 'bottom-end', 'top-end'];
      case 'bottom-end':
      default:
        return const <String>['top-end', 'bottom-start', 'top-start'];
    }
  }

  @override
  void ngAfterContentInit() {
    _triggerElement = rootElement.querySelector('.li-dropdown-trigger');
    _menuElement = rootElement.querySelector('.dropdown-menu');
    rootElement.onClick.listen(onRootClick);

    globalBodyClickSS = listenOutsideClick(onBodyClick);
    final menu = _menuElement;
    if (menu != null) {
      if (menu.id.isEmpty) {
        menu.id = 'li-dropdown-menu-position-${_nextId++}';
      }
      _triggerElement?.setAttribute('aria-controls', menu.id);
      // `on['keydown']` instead of the typed `onKeyDown`, which casts every
      // event and throws on a synthetic `Event('keydown')`.
      _menuKeyDownSS = menu.on['keydown'].listen(_onMenuKeyDown);
    }
    _triggerKeyDownSS = _triggerElement?.on['keydown'].listen(_onTriggerKeyDown);
    _setExpanded(false);
  }

  bool get _isOpen => rootElement.classes.contains('show');

  /// Enter and Space open the menu through the click that follows them, on
  /// its first control; ArrowDown opens it there directly. Tab on an open
  /// menu portaled to the body goes to its first control, which is not next
  /// to the trigger in the document.
  void _onTriggerKeyDown(Event event) {
    if (event is! KeyboardEvent) {
      return;
    }
    switch (event.key) {
      case 'Enter':
      case ' ':
        _keyboardOpenPending = !_isOpen;
        return;
      case 'ArrowDown':
        event.preventDefault();
        if (!_isOpen) {
          toogle();
        }
        _focusFirstControl();
        return;
      case 'Tab':
        if (_isOpen && !event.shiftKey && _usesBodyOverlay) {
          final tabbables = _menuTabbables;
          if (tabbables.isNotEmpty) {
            event.preventDefault();
            tabbables.first.focus();
          }
        }
        return;
    }
  }

  /// In a menu portaled to the body, Shift+Tab on the first control goes
  /// back to the trigger and Tab on the last one closes the menu and goes on
  /// to what follows the trigger in the page.
  void _onMenuKeyDown(Event event) {
    if (event is! KeyboardEvent ||
        event.key != 'Tab' ||
        !_isOpen ||
        !_usesBodyOverlay) {
      return;
    }
    final tabbables = _menuTabbables;
    final trigger = _triggerElement;
    final active = document.activeElement;
    if (tabbables.isEmpty || trigger == null || active == null) {
      return;
    }
    if (event.shiftKey && identical(active, tabbables.first)) {
      event.preventDefault();
      trigger.focus();
    } else if (!event.shiftKey && identical(active, tabbables.last)) {
      event.preventDefault();
      final next = liTabbableAfter(trigger, skip: _menuElement);
      hide();
      (next ?? trigger).focus();
    }
  }

  List<Element> get _menuTabbables {
    final menu = _menuElement;
    return menu == null ? const <Element>[] : liTabbableElements(menu);
  }

  void _focusFirstControl() {
    final tabbables = _menuTabbables;
    if (tabbables.isNotEmpty) {
      tabbables.first.focus();
    }
  }

  void onRootClick(MouseEvent event) {
    final target = event.target;
    if (target is! Element) {
      return;
    }

    if (_triggerElement != null && _triggerElement!.contains(target)) {
      event.preventDefault();
      event.stopPropagation();
      final fromKeyboard = _keyboardOpenPending;
      _keyboardOpenPending = false;
      toogle();
      if (fromKeyboard && _isOpen) {
        _focusFirstControl();
      }
      return;
    }

    if (target.closest('.li-dropdown-close') != null) {
      hide();
    }
  }

  void toogle() {
    final shouldOpen = !rootElement.classes.contains('show');
    rootElement.classes.toggle('show', shouldOpen);
    final dropdownMenu = _menuElement;
    if (dropdownMenu != null) {
      dropdownMenu.classes.toggle('show', shouldOpen);
      _setExpanded(shouldOpen);
      if (!shouldOpen) {
        _unbindOpenListeners();
        _overlayRelayoutPending = false;
        _overlay?.stopAutoUpdate();
        _resizeWatch.disconnect();
        resetOverlayViewportConstraints(floatingElement: dropdownMenu);
        return;
      }

      _bindOpenListeners();
      if (_usesBodyOverlay) {
        _ensureOverlay();
        _overlay?.startAutoUpdate();
        _resizeWatch.observe(<Element?>[_triggerElement, dropdownMenu]);
        _scheduleOverlayUpdate();
      } else {
        dropdownMenu.style.removeProperty('top');
        dropdownMenu.style.removeProperty('left');
      }
    }
  }

  void hide() {
    rootElement.classes.remove('show');
    final dropdownMenu = _menuElement;
    if (dropdownMenu != null) {
      dropdownMenu.classes.remove('show');
      resetOverlayViewportConstraints(floatingElement: dropdownMenu);
      if (!_usesBodyOverlay) {
        dropdownMenu.style.removeProperty('top');
        dropdownMenu.style.removeProperty('left');
      }
    }
    _overlayRelayoutPending = false;
    _overlay?.stopAutoUpdate();
    _resizeWatch.disconnect();
    _unbindOpenListeners();
    _setExpanded(false);
  }

  /// While open: closes when the focus goes elsewhere (without pulling it
  /// back) and on Escape, listened to on the window in the capture phase so
  /// the key does not also close an enclosing modal or offcanvas.
  void _bindOpenListeners() {
    _documentFocusInSS ??= document.on['focusin'].listen((event) {
      final target = event.target;
      if (!_isOpen || target is! Node) {
        return;
      }
      if (rootElement.contains(target) ||
          (_menuElement?.contains(target) ?? false)) {
        return;
      }
      hide();
    });
    _removeEscapeListener ??= liListenKeydownFirst((event) {
      if (!_isOpen || event.key != 'Escape') {
        return false;
      }
      onDocumentKeyDown(event);
      return true;
    });
  }

  void _unbindOpenListeners() {
    _documentFocusInSS?.cancel();
    _documentFocusInSS = null;
    _removeEscapeListener?.call();
    _removeEscapeListener = null;
  }

  void onBodyClick(MouseEvent event) {
    final target = event.target;
    if (target is! Element) {
      hide();
      return;
    }

    final clickedTrigger = _triggerElement?.contains(target) ?? false;
    final clickedMenu = _menuElement?.contains(target) ?? false;
    final clickedCloseAction = target.closest('.li-dropdown-close') != null;

    if (clickedMenu && clickedCloseAction) {
      hide();
      return;
    }

    if (!clickedTrigger && !clickedMenu) {
      hide();
    }
  }

  void onDocumentKeyDown(KeyboardEvent event) {
    if (!rootElement.classes.contains('show')) {
      return;
    }

    if (event.key == 'Escape') {
      event.preventDefault();
      final active = document.activeElement;
      final focusWasHere = active == null ||
          identical(active, document.body) ||
          rootElement.contains(active) ||
          (_menuElement?.contains(active) ?? false);
      hide();
      if (focusWasHere) {
        _triggerElement?.focus();
      }
    }
  }

  void _ensureOverlay() {
    final reference = _triggerElement;
    final floating = _menuElement;
    if (!_usesBodyOverlay ||
        _overlay != null ||
        reference == null ||
        floating == null) {
      return;
    }

    _overlay = PopperAnchoredOverlay.attach(
      referenceElement: reference,
      floatingElement: floating,
      portalOptions: resolveModalAwarePortalOptions(
        hostClassName: 'LiDropdownMenuPositionDirective',
        referenceElement: reference,
        baseHostZIndex: LiOverlayLayers.anchoredMenu,
      ),
      popperOptions: PopperOptions(
        placement: xPlacement,
        fallbackPlacements: _fallbackPlacements,
        strategy: PopperStrategy.fixed,
        padding: const PopperInsets.all(8),
        offset: const PopperOffset(mainAxis: 4),
        onLayout: _handleOverlayLayout,
      ),
    );
  }

  /// Puts the menu on the side [xPlacement] asks for when it fits, on the
  /// other one when only that fits, otherwise on the roomier side capped and
  /// scrolling; always 4px from the trigger.
  void _handleOverlayLayout(PopperLayout layout) {
    placeAnchoredOverlay(
      floatingElement: _menuElement,
      layout: layout,
      preferredSide:
          xPlacement.trim().toLowerCase().startsWith('top') ? 'top' : 'bottom',
      gap: 4,
    );
  }

  void _scheduleOverlayUpdate() {
    if (!_usesBodyOverlay ||
        _overlayRelayoutPending ||
        !rootElement.classes.contains('show')) {
      return;
    }

    _overlayRelayoutPending = true;
    window.requestAnimationFrame((_) {
      _overlayRelayoutPending = false;
      if (!rootElement.classes.contains('show')) {
        return;
      }

      _overlay?.update();
    });
  }

  void _setExpanded(bool expanded) {
    _triggerElement?.setAttribute('aria-expanded', expanded ? 'true' : 'false');
  }

  @override
  void ngOnDestroy() {
    globalBodyClickSS?.cancel();
    _unbindOpenListeners();
    _triggerKeyDownSS?.cancel();
    _menuKeyDownSS?.cancel();
    _resizeWatch.disconnect();
    _overlay?.stopAutoUpdate();
    _overlay?.dispose();
  }
}
