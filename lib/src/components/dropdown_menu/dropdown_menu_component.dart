import 'dart:async';
import 'dart:html' as html;
import 'dart:js_util' as js_util;
import 'dart:math';

import 'package:ngdart/angular.dart';
import 'package:popper/popper.dart';
import '../../core/overlay_positioning.dart';
import '../../core/overlay_layers.dart';
import '../../core/outside_click.dart';
import '../../core/aria.dart';
import '../../core/li_locale.dart';

/// Public directives used by the dropdown menu component.
const liDropdownMenuDirectives = <Object>[
  LiDropdownMenuComponent,
];

class LiDropdownMenuOption {
  const LiDropdownMenuOption({
    this.value = '',
    this.label = '',
    this.iconClass = '',
    this.description = '',
    this.disabled = false,
    this.divider = false,
  });

  final String value;
  final String label;
  final String iconClass;
  final String description;
  final bool disabled;
  final bool divider;

  /// Two options with the same content are the same option, wherever the
  /// instances came from — see [LiDropdownMenuComponent.options].
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiDropdownMenuOption &&
          other.value == value &&
          other.label == label &&
          other.iconClass == iconClass &&
          other.description == description &&
          other.disabled == disabled &&
          other.divider == divider;

  @override
  int get hashCode =>
      Object.hash(value, label, iconClass, description, disabled, divider);
}

@Component(
  selector: 'li-dropdown-menu',
  templateUrl: 'dropdown_menu_component.html',
  styleUrls: ['dropdown_menu_component.css'],
  directives: [coreDirectives],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiDropdownMenuComponent implements OnDestroy {
  static final List<LiDropdownMenuComponent> _openDropdownMenus =
      <LiDropdownMenuComponent>[];

  LiDropdownMenuComponent(this._changeDetectorRef) {
    final sequence = _nextSequence++;
    menuId = 'li-dropdown-menu-panel-$sequence';
    mobileTitleId = 'li-dropdown-menu-title-$sequence';
  }

  static int _nextSequence = 0;

  final ChangeDetectorRef _changeDetectorRef;

  /// Id of the menu panel, referenced by the trigger's `aria-controls`.
  late final String menuId;

  /// Id of the mobile title, which labels the mobile dialog.
  late final String mobileTitleId;

  StreamSubscription<html.Event>? _documentClickSubscription;
  StreamSubscription<html.Event>? _documentFocusInSubscription;
  void Function()? _removeEscapeListener;

  /// Set by Enter or Space on the trigger, read by the click that follows:
  /// a menu opened from the keyboard takes the focus to its first item.
  bool _keyboardOpenPending = false;
  PopperAnchoredOverlay? _overlay;

  /// Re-runs the layout when the menu or the trigger changes size while open.
  late final LiOverlayResizeWatch _resizeWatch =
      LiOverlayResizeWatch(() => _overlay?.update());
  bool _overlayRelayoutPending = false;
  bool _inlineViewportRelayoutPending = false;
  bool _openUpwardForViewport = false;
  bool _menuContentOverflows = false;
  String _viewportMaxHeight = '';
  String _menuMaxHeight = '';

  List<LiDropdownMenuOption> _options = const <LiDropdownMenuOption>[];

  /// The options, compared by content.
  ///
  /// A getter that builds the list on every change detection is a common
  /// AngularDart pattern, and it used to be lethal here: every tick handed the
  /// `ngFor` a list of new instances, the items were torn down and rebuilt,
  /// and once the menu was open the popper's mutation observer answered each
  /// rebuild with a relayout — a loop that ended with the tab crashing. A list
  /// with the same content keeps the instances the `ngFor` already has.
  @Input()
  set options(List<LiDropdownMenuOption> value) {
    if (_sameOptions(_options, value)) {
      return;
    }
    _options = value;
  }

  List<LiDropdownMenuOption> get options => _options;

  static bool _sameOptions(
    List<LiDropdownMenuOption> current,
    List<LiDropdownMenuOption> next,
  ) {
    if (identical(current, next)) {
      return true;
    }
    if (current.length != next.length) {
      return false;
    }
    for (var i = 0; i < current.length; i++) {
      if (current[i] != next[i]) {
        return false;
      }
    }
    return true;
  }

  @Input()
  String value = '';

  @Input()
  String ariaLabel = '';

  /// Language of the texts read by screen readers (`en` or `pt_BR`).
  @Input()
  String locale = 'pt_BR';

  @Input()
  String triggerLabel = '';

  @Input()
  String triggerIconClass = '';

  @Input()
  String triggerClass = 'btn btn-outline-primary btn-sm';

  @Input()
  String menuClass = 'dropdown-menu-end';

  /// Optional CSS max-height for long option lists.
  ///
  /// When set, the menu scrolls vertically instead of growing past the
  /// viewport or covering too much surrounding UI.
  @Input()
  set menuMaxHeight(String value) {
    _menuMaxHeight = value;
    _syncMenuStyleState();
  }

  String get menuMaxHeight => _menuMaxHeight;

  /// Mobile presentation for small viewports.
  ///
  /// `dropdown` keeps the normal anchored menu. `modal` shows the menu as a
  /// centered fixed dialog with a backdrop, and `sheet` shows it as a bottom
  /// sheet, when the viewport matches [mobileBreakpoint].
  @Input()
  String mobilePresentation = 'dropdown';

  /// CSS media-query width used by [mobilePresentation].
  @Input()
  String mobileBreakpoint = '575.98px';

  /// Optional title shown at the top of the mobile modal menu.
  @Input()
  String mobileMenuTitle = '';

  /// Accessible name of the close button of the mobile presentation. Empty
  /// (the default) uses "Fechar"/"Close" from [locale].
  @Input()
  String mobileCloseButtonAriaLabel = '';

  String get resolvedMobileCloseButtonAriaLabel {
    final value = mobileCloseButtonAriaLabel.trim();
    return value.isNotEmpty ? value : LiA11yTexts.of(locale).close;
  }

  /// Accessible name of the trigger: [ariaLabel] when given; otherwise, for a
  /// trigger without a visible label (icon only), "Mais opções"/"More
  /// options" from [locale]; `null` when the visible label names it.
  String? get resolvedTriggerAriaLabel {
    final value = ariaLabel.trim();
    if (value.isNotEmpty) {
      return value;
    }
    if (triggerLabel.trim().isEmpty) {
      return LiLocale.isEnglish(locale) ? 'More options' : 'Mais opções';
    }
    return null;
  }

  /// `aria-labelledby` of the mobile dialog: its visible title, if any.
  String? get resolvedMenuLabelledBy =>
      showsMobileModalHeader ? mobileTitleId : null;

  /// `aria-label` of the mobile dialog when it has no visible title.
  String? get resolvedMenuAriaLabel {
    if (!usesMobilePresentation || showsMobileModalHeader) {
      return null;
    }
    return resolvedTriggerAriaLabel ?? triggerLabel.trim();
  }

  @Input()
  TemplateRef? mobileFooterTemplate;

  @Input()
  dynamic mobileFooterContext;

  String _container = 'body';

  /// Rendering container: `inline` keeps the menu in normal DOM flow,
  /// `body` renders it in a portal anchored with Popper.
  @Input()
  set container(String value) {
    final next = value.trim().isEmpty ? 'body' : value.trim();
    if (_container == next) {
      return;
    }

    final hadBodyOverlay = usesBodyOverlay;
    final wasOpen = isOpen;
    if (isOpen) {
      closeDropdown();
    }
    if (hadBodyOverlay) {
      _disposeOverlay();
    }
    _container = next;
    _changeDetectorRef.markForCheck();
    if (wasOpen) {
      Timer.run(() {
        if (!isOpen) {
          openDropdown();
        }
      });
    }
  }

  String get container => _container;

  /// Dropdown direction: dropdown, dropup, dropstart, or dropend.
  @Input()
  String placement = 'dropdown';

  /// When `true`, inline dropdowns flip upward if the menu would overflow the
  /// viewport bottom. Body overlays already use Popper fallback placements.
  @Input()
  bool adaptToViewport = true;

  @Input()
  bool showCaret = true;

  @Input()
  bool rounded = false;

  @Input()
  bool closeOnSelect = true;

  /// When `true`, opening this dropdown closes other open `li-dropdown-menu`
  /// instances first.
  ///
  /// Set it to `false` for special compositions such as submenu-like layouts
  /// or coordinated toolbars where multiple menus may stay open at once.
  @Input()
  bool closeOtherMenusOnOpen = true;

  @ViewChild('triggerButton')
  html.ButtonElement? triggerButtonElement;

  @ViewChild('menuElement')
  html.Element? menuElement;

  @Output()
  Stream<String> get valueChange => _valueChange.stream;

  final _valueChange = StreamController<String>.broadcast();

  bool isOpen = false;
  String? resolvedMenuMaxHeight;
  String? resolvedItemsMaxHeight;
  String? resolvedItemsOverflowY;

  String get resolvedHostClasses {
    final normalizedPlacement = placement.trim().toLowerCase();
    final placementClass = _openUpwardForViewport
        ? 'dropup'
        : switch (normalizedPlacement) {
            'dropup' => 'dropup',
            'dropstart' => 'dropstart',
            'dropend' => 'dropend',
            _ => 'dropdown',
          };

    return _joinClasses(<String>[
      placementClass,
      usesMobilePresentation ? 'li-dropdown-menu--mobile-open' : '',
      isOpen ? 'show' : '',
    ]);
  }

  String get resolvedTriggerClasses {
    return _joinClasses(<String>[
      'li-dropdown-menu__trigger',
      triggerClass,
      usesNavbarTrigger ? 'li-dropdown-trigger-reset' : '',
      showCaret ? 'dropdown-toggle' : '',
      rounded ? 'rounded-pill' : '',
      triggerIconClass.trim().isNotEmpty
          ? 'd-inline-flex align-items-center'
          : '',
    ]);
  }

  String get resolvedTriggerIconClasses {
    return _joinClasses(<String>[
      triggerIconClass.trim(),
      triggerLabel.trim().isNotEmpty ? 'me-2' : '',
    ]);
  }

  String get resolvedMenuClasses {
    return _joinClasses(<String>[
      'dropdown-menu',
      'li-dropdown-menu__menu',
      usesMobileModal ? 'li-dropdown-menu__menu--mobile-modal' : '',
      usesMobileSheet ? 'li-dropdown-menu__menu--mobile-sheet' : '',
      menuClass,
      isOpen ? 'show' : '',
    ]);
  }

  String? _resolveMenuMaxHeight() {
    if (!usesMobilePresentation) {
      return null;
    }

    final viewportHeight = _viewportHeight;
    final inset = usesMobileSheet ? 24 : 32;
    final maxHeight = max(120, viewportHeight - inset).floor();
    return '${maxHeight}px';
  }

  String? _resolveItemsMaxHeight() {
    if (usesMobilePresentation) {
      return null;
    }

    final normalizedMaxHeight = _menuMaxHeight.trim();
    final resolvedMaxHeight = _viewportMaxHeight.isNotEmpty
        ? _viewportMaxHeight
        : normalizedMaxHeight;
    if (resolvedMaxHeight.isEmpty) {
      return null;
    }

    return resolvedMaxHeight;
  }

  String? _resolveItemsOverflowY(String? maxHeight) {
    if (usesMobilePresentation || maxHeight == null) {
      return null;
    }

    return _viewportMaxHeight.isNotEmpty || _menuContentOverflows
        ? 'auto'
        : 'hidden';
  }

  void _syncMenuStyleState() {
    final nextMenuMaxHeight = _resolveMenuMaxHeight();
    final nextItemsMaxHeight = _resolveItemsMaxHeight();
    final nextItemsOverflowY = _resolveItemsOverflowY(nextItemsMaxHeight);
    resolvedMenuMaxHeight = nextMenuMaxHeight;
    resolvedItemsMaxHeight = nextItemsMaxHeight;
    resolvedItemsOverflowY = nextItemsOverflowY;
  }

  bool get usesMobileModal {
    return isOpen && _shouldUseMobilePresentation('modal');
  }

  bool get usesMobileSheet {
    return isOpen && _shouldUseMobilePresentation('sheet');
  }

  bool get usesMobilePresentation => usesMobileModal || usesMobileSheet;

  bool _shouldUseMobilePresentation(String presentation) {
    if (mobilePresentation.trim().toLowerCase() != presentation) {
      return false;
    }

    final breakpoint = mobileBreakpoint.trim();
    if (breakpoint.isEmpty) {
      return false;
    }

    return html.window.matchMedia('(max-width: $breakpoint)').matches;
  }

  bool get showsMobileModalHeader =>
      usesMobilePresentation && mobileMenuTitle.trim().isNotEmpty;

  double get _viewportHeight {
    final windowHeight = html.window.innerHeight?.toDouble() ?? 0;
    final documentHeight =
        html.document.documentElement?.clientHeight.toDouble() ?? 0;
    if (windowHeight > 0 && documentHeight > 0) {
      return min(windowHeight, documentHeight);
    }
    return max(windowHeight, documentHeight);
  }

  bool get usesNavbarTrigger => triggerClass.contains('navbar-nav-link');

  bool get usesBodyOverlay => container.trim().toLowerCase() == 'body';

  bool get usesBodyDropdownOverlay => usesBodyOverlay;

  bool get _alignEnd =>
      RegExp(r'(^|\s)dropdown-menu-end(\s|$)').hasMatch(menuClass);

  String get _normalizedPlacement => placement.trim().toLowerCase();

  String get _resolvedOverlayPlacement {
    switch (_normalizedPlacement) {
      case 'dropup':
        return _alignEnd ? 'top-end' : 'top-start';
      case 'dropstart':
        return 'left-start';
      case 'dropend':
        return 'right-start';
      default:
        return _alignEnd ? 'bottom-end' : 'bottom-start';
    }
  }

  List<String> get _resolvedFallbackPlacements {
    switch (_normalizedPlacement) {
      case 'dropup':
        return _alignEnd
            ? const <String>['bottom-end', 'top-start', 'bottom-start']
            : const <String>['bottom-start', 'top-end', 'bottom-end'];
      case 'dropstart':
        return const <String>['right-start', 'bottom-start', 'top-start'];
      case 'dropend':
        return const <String>['left-start', 'bottom-end', 'top-end'];
      default:
        return _alignEnd
            ? const <String>['top-end', 'bottom-start', 'top-start']
            : const <String>['top-start', 'bottom-end', 'top-end'];
    }
  }

  bool isSelected(LiDropdownMenuOption option) => option.value == value;

  String resolvedItemClasses(LiDropdownMenuOption option) {
    return _joinClasses(<String>[
      'dropdown-item',
      option.description.isNotEmpty || option.iconClass.trim().isNotEmpty
          ? 'd-flex align-items-start'
          : '',
      isSelected(option) ? 'active' : '',
    ]);
  }

  String resolvedItemIconClasses(LiDropdownMenuOption option) {
    return _joinClasses(<String>[option.iconClass.trim(), 'me-2 mt-1']);
  }

  void toggleDropdown(html.MouseEvent event) {
    event.preventDefault();
    event.stopPropagation();
    final fromKeyboard = _keyboardOpenPending;
    _keyboardOpenPending = false;

    if (isOpen) {
      closeDropdown(restoreFocus: true);
      return;
    }

    openDropdown();
    if (fromKeyboard || usesMobilePresentation) {
      _focusItemAfterOpen(last: false);
    }
  }

  /// Keyboard of the trigger: ArrowDown/ArrowUp open the menu on the
  /// first/last item; Enter and Space open it on the first item (through the
  /// click that follows them); Tab on an open menu portaled to the body goes
  /// to its first item, which is not next to the trigger in the document.
  void onTriggerKeydown(html.KeyboardEvent event) {
    switch (event.key) {
      case 'Enter':
      case ' ':
        _keyboardOpenPending = !isOpen;
        return;
      case 'ArrowDown':
      case 'ArrowUp':
        event.preventDefault();
        final last = event.key == 'ArrowUp';
        if (!isOpen) {
          openDropdown();
          _focusItemAfterOpen(last: last);
        } else {
          _focusItem(last ? _enabledItems.length - 1 : 0);
        }
        return;
      case 'Tab':
        if (isOpen && !event.shiftKey && usesBodyDropdownOverlay) {
          final items = _menuTabbables;
          if (items.isNotEmpty) {
            event.preventDefault();
            items.first.focus();
          }
        }
        return;
    }
  }

  /// Keyboard inside the menu: ArrowDown/ArrowUp move between the enabled
  /// items (wrapping), Home/End go to the first/last one. In a menu portaled
  /// to the body, Shift+Tab on the first item goes back to the trigger and
  /// Tab on the last one closes the menu and goes on to what follows the
  /// trigger in the page.
  void onMenuKeydown(html.KeyboardEvent event) {
    final items = _enabledItems;
    final active = html.document.activeElement;
    final index = active == null ? -1 : items.indexOf(active);
    switch (event.key) {
      case 'ArrowDown':
        event.preventDefault();
        _focusItem(index < 0 || index >= items.length - 1 ? 0 : index + 1);
        return;
      case 'ArrowUp':
        event.preventDefault();
        _focusItem(index <= 0 ? items.length - 1 : index - 1);
        return;
      case 'Home':
        event.preventDefault();
        _focusItem(0);
        return;
      case 'End':
        event.preventDefault();
        _focusItem(items.length - 1);
        return;
      case 'Tab':
        if (!usesBodyDropdownOverlay || usesMobilePresentation) {
          return;
        }
        final tabbables = _menuTabbables;
        final trigger = triggerButtonElement;
        if (tabbables.isEmpty || active == null || trigger == null) {
          return;
        }
        if (event.shiftKey && identical(active, tabbables.first)) {
          event.preventDefault();
          trigger.focus();
        } else if (!event.shiftKey && identical(active, tabbables.last)) {
          event.preventDefault();
          final next = liTabbableAfter(trigger, skip: menuElement);
          closeDropdown();
          (next ?? trigger).focus();
        }
        return;
    }
  }

  List<html.Element> get _enabledItems {
    final menu = menuElement;
    if (menu == null) {
      return const <html.Element>[];
    }
    return menu
        .querySelectorAll('.li-dropdown-menu__items > .dropdown-item')
        .where((element) => !element.matches(':disabled'))
        .toList(growable: false);
  }

  List<html.Element> get _menuTabbables {
    final menu = menuElement;
    return menu == null ? const <html.Element>[] : liTabbableElements(menu);
  }

  void _focusItem(int index) {
    final items = _enabledItems;
    if (index < 0 || index >= items.length) {
      return;
    }
    // Without scrolling the page: a portaled menu may not be in place yet.
    js_util.callMethod<void>(items[index], 'focus', <Object>[
      js_util.jsify(<String, Object>{'preventScroll': true}),
    ]);
  }

  /// The items are rendered hidden until the change detection that follows
  /// the opening shows the menu.
  void _focusItemAfterOpen({required bool last}) {
    Timer.run(() {
      if (!isOpen) {
        return;
      }
      _focusItem(last ? _enabledItems.length - 1 : 0);
    });
  }

  void openDropdown() {
    if (isOpen) {
      return;
    }

    if (closeOtherMenusOnOpen) {
      _closeOtherOpenMenus();
    }

    if (usesBodyDropdownOverlay) {
      _ensureOverlay();
    }
    _bindDocumentListeners();
    isOpen = true;
    _registerAsOpenMenu();
    _syncMenuStyleState();
    if (usesBodyDropdownOverlay && !usesMobilePresentation) {
      resetOverlayViewportConstraints(floatingElement: menuElement);
      _overlay?.startAutoUpdate();
      _resizeWatch.observe(<html.Element?>[triggerButtonElement, menuElement]);
      _scheduleOverlayUpdate();
    }
    _scheduleViewportAdaptation();
    _changeDetectorRef.markForCheck();
  }

  void closeDropdown({bool restoreFocus = false}) {
    if (!isOpen) {
      return;
    }

    isOpen = false;
    _overlayRelayoutPending = false;
    _inlineViewportRelayoutPending = false;
    _openUpwardForViewport = false;
    _menuContentOverflows = false;
    _viewportMaxHeight = '';
    _syncMenuStyleState();
    _unregisterAsOpenMenu();
    if (usesBodyDropdownOverlay) {
      _overlay?.stopAutoUpdate();
    }
    _resizeWatch.disconnect();
    _unbindDocumentListeners();

    if (restoreFocus) {
      triggerButtonElement?.focus();
    }

    _changeDetectorRef.markForCheck();
  }

  void selectOption(LiDropdownMenuOption option, html.MouseEvent event) {
    event.preventDefault();
    event.stopPropagation();

    if (option.disabled || option.divider) {
      return;
    }

    _valueChange.add(option.value);

    if (closeOnSelect) {
      // An option chosen from the keyboard (or clicked, which focuses it)
      // would leave the focus on a hidden button; give it to the trigger.
      final active = html.document.activeElement;
      final focusInMenu = active != null &&
          (menuElement?.contains(active) ?? false);
      closeDropdown(restoreFocus: focusInMenu);
    }
  }

  void closeFromMobilePresentation() {
    closeDropdown(restoreFocus: true);
  }

  void _ensureOverlay() {
    if (!usesBodyOverlay) {
      return;
    }

    final reference = triggerButtonElement;
    final floating = menuElement;
    if (_overlay != null || reference == null || floating == null) {
      return;
    }

    _overlay = PopperAnchoredOverlay.attach(
      referenceElement: reference,
      floatingElement: floating,
      portalOptions: resolveModalAwarePortalOptions(
        hostClassName: 'LiDropdownMenuComponent',
        referenceElement: reference,
        baseHostZIndex: LiOverlayLayers.anchoredMenu,
        // Restore the menu element to its inline parent when the portal is
        // disposed (e.g. when `container` flips to `inline` as the PDF viewer
        // enters fullscreen). Without this the element is removed from the DOM
        // and the reopened inline menu renders nothing.
        restoreOnDispose: true,
      ),
      popperOptions: PopperOptions(
        placement: _resolvedOverlayPlacement,
        fallbackPlacements: _resolvedFallbackPlacements,
        strategy: PopperStrategy.fixed,
        padding: const PopperInsets.all(8),
        offset: const PopperOffset(mainAxis: 4),
        onLayout: _handleOverlayLayout,
      ),
    );
  }

  /// Puts the menu on the side [placement] asks for when it fits, on the other
  /// one when only that fits, otherwise on the roomier side with the menu
  /// capped and scrolling; always 4px from the trigger. The items keep their
  /// own `menuMaxHeight`: the cap goes on the menu, so it never fights the
  /// `[style.max-height]` binding of the list.
  void _handleOverlayLayout(PopperLayout layout) {
    if (usesMobilePresentation) {
      return;
    }
    placeAnchoredOverlay(
      floatingElement: menuElement,
      layout: layout,
      preferredSide:
          _resolvedOverlayPlacement.startsWith('top') ? 'top' : 'bottom',
      gap: 4,
    );
  }

  void _bindDocumentListeners() {
    _documentClickSubscription ??= listenOutsideClick((event) {
      if (!isOpen) {
        return;
      }

      final target = event.target;
      if (target is! html.Node) {
        closeDropdown();
        return;
      }

      final clickedTrigger = triggerButtonElement?.contains(target) ?? false;
      final clickedMenu = menuElement?.contains(target) ?? false;
      // Abrir outro menu é decisão de quem abre, através do
      // `closeOtherMenusOnOpen` dele — que chama `_closeOtherOpenMenus()`.
      // Fechar aqui atropelaria a composição de toolbar coordenada, em que
      // vários menus ficam abertos de propósito.
      if (!clickedTrigger && !clickedMenu && !_clickedAnotherMenuTrigger(target)) {
        closeDropdown();
      }
    });

    // Closes the menu when the focus goes elsewhere (Tab past the last item
    // of an inline menu, a click on another control), without pulling it.
    _documentFocusInSubscription ??=
        html.document.on['focusin'].listen((event) {
      final target = event.target;
      if (!isOpen || target is! html.Node) {
        return;
      }
      final inTrigger = triggerButtonElement?.contains(target) ?? false;
      final inMenu = menuElement?.contains(target) ?? false;
      if (!inTrigger && !inMenu) {
        closeDropdown();
      }
    });

    // On the window, in the capture phase: the Escape that closes the menu
    // must not reach an enclosing modal or offcanvas as well.
    _removeEscapeListener ??= liListenKeydownFirst((event) {
      if (!isOpen || event.key != 'Escape') {
        return false;
      }
      final active = html.document.activeElement;
      final focusWasHere = active == null ||
          identical(active, html.document.body) ||
          identical(active, html.document.documentElement) ||
          (triggerButtonElement?.contains(active) ?? false) ||
          (menuElement?.contains(active) ?? false);
      closeDropdown(restoreFocus: focusWasHere);
      return true;
    });
  }

  void _unbindDocumentListeners() {
    _documentClickSubscription?.cancel();
    _documentClickSubscription = null;
    _documentFocusInSubscription?.cancel();
    _documentFocusInSubscription = null;
    _removeEscapeListener?.call();
    _removeEscapeListener = null;
  }

  void _scheduleOverlayUpdate() {
    if (!usesBodyDropdownOverlay ||
        usesMobilePresentation ||
        _overlayRelayoutPending ||
        !isOpen) {
      return;
    }

    _overlayRelayoutPending = true;
    html.window.requestAnimationFrame((_) {
      _overlayRelayoutPending = false;
      if (!isOpen) {
        return;
      }

      _overlay?.update();
    });
  }

  void _scheduleViewportAdaptation() {
    if (!adaptToViewport ||
        usesMobilePresentation ||
        _inlineViewportRelayoutPending ||
        !isOpen) {
      return;
    }

    final normalizedPlacement = _normalizedPlacement;
    if (!usesBodyDropdownOverlay &&
        normalizedPlacement != 'dropdown' &&
        normalizedPlacement.isNotEmpty) {
      return;
    }

    _inlineViewportRelayoutPending = true;
    html.window.requestAnimationFrame((_) {
      _inlineViewportRelayoutPending = false;
      if (!isOpen || usesMobilePresentation) {
        return;
      }

      final trigger = triggerButtonElement;
      final menu = menuElement;
      if (trigger == null || menu == null) {
        return;
      }

      final triggerRect = trigger.getBoundingClientRect();
      final menuRect = menu.getBoundingClientRect();
      final viewportHeight = _viewportHeight;
      if (viewportHeight <= 0 || menuRect.height <= 0) {
        return;
      }

      final spaceBelow = viewportHeight - triggerRect.bottom;
      final spaceAbove = triggerRect.top;
      final shouldOpenUpward = !usesBodyDropdownOverlay &&
          menuRect.bottom > viewportHeight - 8 &&
          spaceAbove > spaceBelow;
      final availableSpace = usesBodyDropdownOverlay
          ? viewportHeight - menuRect.top
          : (shouldOpenUpward ? spaceAbove : spaceBelow);
      final availableHeight = max(80, availableSpace - 8).floor();
      // In the body the overlay layout caps the whole menu to the room on its
      // side (placeAnchoredOverlay); capping the items here as well measured
      // the menu where popper had clamped it and left it short, below the
      // trigger, with the room above unused.
      final nextMaxHeight =
          !usesBodyDropdownOverlay && menuRect.height > availableHeight
              ? '${availableHeight}px'
              : '';
      final menuItems = menu.querySelector('.li-dropdown-menu__items');
      final itemContentHeight = menu
          .querySelectorAll('.li-dropdown-menu__items > *')
          .fold<double>(0, (height, element) {
        return height + element.getBoundingClientRect().height;
      });
      final contentHeight = itemContentHeight > 0
          ? itemContentHeight.ceil()
          : menuItems is html.Element
              ? menuItems.scrollHeight
              : menu.scrollHeight;
      final contentOverflows = contentHeight > menu.clientHeight + 4;

      if (_openUpwardForViewport != shouldOpenUpward ||
          _viewportMaxHeight != nextMaxHeight ||
          _menuContentOverflows != contentOverflows) {
        _openUpwardForViewport = shouldOpenUpward;
        _viewportMaxHeight = nextMaxHeight;
        _menuContentOverflows = contentOverflows;
        _syncMenuStyleState();
        _changeDetectorRef.markForCheck();
      }
    });
  }

  /// Se o clique caiu no gatilho de outro `li-dropdown-menu` desta página.
  bool _clickedAnotherMenuTrigger(html.Node target) {
    if (target is! html.Element) {
      return false;
    }

    final trigger = target.closest('[data-label="li_dm_btn_toggle"]');
    return trigger != null && !identical(trigger, triggerButtonElement);
  }

  void _closeOtherOpenMenus() {
    for (final dropdown
        in List<LiDropdownMenuComponent>.from(_openDropdownMenus)) {
      if (!identical(dropdown, this)) {
        dropdown.closeDropdown();
      }
    }
  }

  void _registerAsOpenMenu() {
    _openDropdownMenus.remove(this);
    _openDropdownMenus.add(this);
  }

  void _unregisterAsOpenMenu() {
    _openDropdownMenus.remove(this);
  }

  void _disposeOverlay() {
    _overlayRelayoutPending = false;
    _resizeWatch.disconnect();
    resetOverlayViewportConstraints(floatingElement: menuElement);
    _overlay?.stopAutoUpdate();
    _overlay?.dispose();
    _overlay = null;
  }

  String _joinClasses(List<String> classNames) {
    return classNames
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');
  }

  @override
  void ngOnDestroy() {
    _unregisterAsOpenMenu();
    _unbindDocumentListeners();
    _disposeOverlay();
    _valueChange.close();
  }
}
