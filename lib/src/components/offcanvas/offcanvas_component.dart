import 'dart:async';
import 'dart:html' as html;

import 'package:ngdart/angular.dart';

import '../../core/aria.dart';
import '../../core/li_locale.dart';
import '../../core/overlay_layers.dart';
import '../../core/overlay_positioning.dart';

const liOffcanvasDirectives = <Object>[
  LiOffcanvasComponent,
  LiOffcanvasHeaderDirective,
  LiOffcanvasFooterDirective,
];

enum LiOffcanvasDismissReason {
  backdrop,
  escape,
  programmatic,
}

typedef LiOffcanvasBeforeDismiss = FutureOr<bool> Function(
  LiOffcanvasDismissReason reason,
);

class LiOffcanvasRef {
  LiOffcanvasRef._(this._component, this.id);

  final LiOffcanvasComponent _component;
  final String? id;

  bool get isOpen => _component.isOpen;

  Stream<void> get opened => _component.onOpen;

  Stream<void> get closed => _component.onClose;

  Stream<void> get shown => _component.onShown;

  Stream<void> get hidden => _component.onHidden;

  Stream<LiOffcanvasDismissReason> get dismissed => _component.onDismiss;

  void open() => _component.open();

  void close() => _component.close();

  Future<void> dismiss([
    LiOffcanvasDismissReason reason = LiOffcanvasDismissReason.programmatic,
  ]) {
    return _component.dismiss(reason);
  }

  void toggle() => _component.toggle();
}

@Injectable()
class LiOffcanvasService {
  static final Map<String, LiOffcanvasComponent> _componentsById =
      <String, LiOffcanvasComponent>{};
  static final Map<LiOffcanvasComponent, LiOffcanvasRef> _refsByComponent =
      <LiOffcanvasComponent, LiOffcanvasRef>{};

  LiOffcanvasRef open(Object target) {
    final offcanvasRef = ref(target);
    offcanvasRef.open();
    return offcanvasRef;
  }

  LiOffcanvasRef ref(Object target) {
    if (target is LiOffcanvasRef) {
      return target;
    }

    if (target is LiOffcanvasComponent) {
      return _refForComponent(target);
    }

    if (target is String) {
      final component = _componentsById[target];
      if (component == null) {
        throw StateError('No li-offcanvas registered with id "$target".');
      }
      return _refForComponent(component);
    }

    throw ArgumentError.value(
      target,
      'target',
      'Use a String offcanvasId, LiOffcanvasComponent, or LiOffcanvasRef.',
    );
  }

  bool has(String id) => _componentsById.containsKey(id);

  static void registerComponent(String id, LiOffcanvasComponent component) {
    _componentsById[id] = component;
  }

  static void unregisterComponent(String id, LiOffcanvasComponent component) {
    final registered = _componentsById[id];
    if (identical(registered, component)) {
      _componentsById.remove(id);
    }
  }

  static LiOffcanvasRef _refForComponent(LiOffcanvasComponent component) {
    return _refsByComponent.putIfAbsent(
      component,
      () => LiOffcanvasRef._(component, component.offcanvasId),
    );
  }

  static void unregisterRef(LiOffcanvasComponent component) {
    _refsByComponent.remove(component);
  }
}

@Directive(selector: '[liOffcanvasHeader]')
class LiOffcanvasHeaderDirective {}

@Directive(selector: '[liOffcanvasFooter]')
class LiOffcanvasFooterDirective {}

@Component(
  selector: 'li-offcanvas',
  templateUrl: 'offcanvas_component.html',
  styleUrls: ['offcanvas_component.css'],
  directives: [coreDirectives],
  encapsulation: ViewEncapsulation.none,
)
class LiOffcanvasComponent
    implements OnInit, AfterChanges, AfterViewChecked, OnDestroy {
  LiOffcanvasComponent(this.rootElement, this._changeDetectorRef)
      : _generatedId = 'li-offcanvas-${_nextSequence++}';

  static const Duration _transitionDuration = Duration(milliseconds: 300);

  static int _nextSequence = 0;

  /// Offcanvases currently open, oldest first: only the last one answers
  /// Escape and traps Tab.
  static final List<LiOffcanvasComponent> _openStack =
      <LiOffcanvasComponent>[];

  final String _generatedId;

  static int _bodyScrollLockCount = 0;
  static String? _previousBodyOverflow;

  final html.Element rootElement;
  final ChangeDetectorRef _changeDetectorRef;

  final _onOpenCtrl = StreamController<void>.broadcast();
  final _onCloseCtrl = StreamController<void>.broadcast();
  final _onShownCtrl = StreamController<void>.broadcast();
  final _onHiddenCtrl = StreamController<void>.broadcast();
  final _onDismissCtrl = StreamController<LiOffcanvasDismissReason>.broadcast();

  StreamSubscription<html.Event>? _keydownSubscription;
  Timer? _shownTimer;
  Timer? _hiddenTimer;
  html.Element? _previouslyFocusedElement;

  /// Inline z-index of the shell while it has to sit above a blocking
  /// container that was already on screen when it opened; `null` leaves the
  /// stylesheet's [LiOverlayLayers.offcanvas] in charge.
  ///
  /// The base puts the offcanvas under a modal — an offcanvas is navigation,
  /// a modal is a task — but the only way to open one while a modal is up is
  /// from inside that modal, and then it is meant to be seen. So it follows
  /// the rule every anchored overlay follows: resolved at open time, above
  /// whatever is blocking at that moment. A modal opened afterwards from
  /// inside it still lands on top, because the modal stack starts higher.
  String? shellZIndex;
  bool _lockedBodyScroll = false;
  bool _pendingFocus = false;
  String? _registeredOffcanvasId;

  @Input()
  bool enableHeader = true;

  @Input()
  bool enableBodyWrapper = true;

  @Input()
  bool enableDefaultBodyClass = true;

  @Input()
  bool enableBackdrop = true;

  @Input()
  bool closeOnBackdropClick = true;

  @Input()
  bool enableCloseBtn = true;

  @Input()
  bool keyboard = true;

  @Input()
  bool scroll = false;

  @Input()
  bool animation = true;

  @Input()
  bool lazyContent = false;

  @Input('start-open')
  bool startOpen = false;

  @Input('title-text')
  String titleText = '';

  /// Language of the texts written for screen readers: English when it
  /// starts with `en`, Brazilian Portuguese otherwise.
  @Input()
  String locale = 'pt_BR';

  /// Accessible name of the close button of the default header, which shows
  /// only an `×`. Blank uses the text of [locale] (`Fechar` / `Close`).
  @Input()
  String closeButtonAriaLabel = '';

  /// Keeps Tab and Shift+Tab inside the panel while it is open with a
  /// backdrop (`aria-modal="true"`), as a modal dialog requires. Has no
  /// effect without the backdrop, when the page behind stays usable.
  @Input()
  bool trapFocus = true;

  @Input()
  String? offcanvasId;

  @Input()
  String position = 'end';

  @Input()
  String size = '';

  @Input()
  String? panelClass;

  @Input()
  String? backdropClass;

  @Input()
  String? headerClass;

  @Input()
  String? bodyClass;

  @Input()
  String? ariaLabelledBy;

  @Input()
  String? ariaDescribedBy;

  @Input()
  LiOffcanvasBeforeDismiss? beforeDismiss;

  bool isOpen = false;
  bool isRendered = false;

  @ContentChild(LiOffcanvasHeaderDirective)
  LiOffcanvasHeaderDirective? customHeader;

  @ViewChild('panel')
  html.DivElement? panelElement;

  bool get hasCustomHeader => customHeader != null;

  /// [closeButtonAriaLabel] when set, otherwise the text of [locale].
  String get resolvedCloseButtonAriaLabel {
    final own = closeButtonAriaLabel.trim();
    return own.isNotEmpty ? own : LiA11yTexts.of(locale).close;
  }

  /// Id of the `h5.offcanvas-title` of the default header.
  String get titleId {
    final own = offcanvasId?.trim();
    final base = (own == null || own.isEmpty) ? _generatedId : own;
    return '$base-title';
  }

  /// [ariaLabelledBy] when set; otherwise the title of the default header,
  /// so the dialog is announced by its title. A custom header
  /// (`[liOffcanvasHeader]`) names the dialog through [ariaLabelledBy].
  String? get resolvedAriaLabelledBy {
    final own = ariaLabelledBy?.trim();
    if (own != null && own.isNotEmpty) {
      return own;
    }
    if (!hasCustomHeader && enableHeader && titleText.trim().isNotEmpty) {
      return titleId;
    }
    return null;
  }

  bool get shouldRenderContent => !lazyContent || isRendered;

  String get panelClasses {
    final classes = <String>['offcanvas', _positionClass];
    final sizeClass = _sizeClass;
    if (sizeClass != null) {
      classes.add(sizeClass);
    }
    if (isOpen) {
      classes.add('show');
    }
    if (!animation) {
      classes.add('li-offcanvas-no-animation');
    }
    final extraClasses = panelClass?.trim();
    if (extraClasses != null && extraClasses.isNotEmpty) {
      classes.addAll(extraClasses.split(RegExp(r'\s+')));
    }
    return classes.join(' ');
  }

  String get backdropClasses {
    final classes = <String>['li-offcanvas-backdrop'];
    if (animation) {
      classes.add('fade');
    }
    if (isOpen) {
      classes.add('show');
    }
    final extraClasses = backdropClass?.trim();
    if (extraClasses != null && extraClasses.isNotEmpty) {
      classes.addAll(extraClasses.split(RegExp(r'\s+')));
    }
    return classes.join(' ');
  }

  String get defaultHeaderClasses {
    final classes = <String>['offcanvas-header'];
    final extraClasses = headerClass?.trim();
    if (extraClasses != null && extraClasses.isNotEmpty) {
      classes.addAll(extraClasses.split(RegExp(r'\s+')));
    }
    return classes.join(' ');
  }

  String get defaultBodyClasses {
    final classes = <String>[];
    if (enableDefaultBodyClass) {
      classes.add('offcanvas-body');
    }
    final extraClasses = bodyClass?.trim();
    if (extraClasses != null && extraClasses.isNotEmpty) {
      classes.addAll(extraClasses.split(RegExp(r'\s+')));
    }
    return classes.join(' ');
  }

  Duration get _effectiveTransitionDuration =>
      animation ? _transitionDuration : Duration.zero;

  String get _positionClass {
    switch (position) {
      case 'start':
        return 'offcanvas-start';
      case 'top':
        return 'offcanvas-top';
      case 'bottom':
        return 'offcanvas-bottom';
      case 'end':
      default:
        return 'offcanvas-end';
    }
  }

  String? get _sizeClass {
    final normalizedSize = size.trim();
    if (normalizedSize.isEmpty) {
      return null;
    }
    return 'li-offcanvas-size-$normalizedSize';
  }

  @Output('open')
  Stream<void> get onOpen => _onOpenCtrl.stream;

  @Output('close')
  Stream<void> get onClose => _onCloseCtrl.stream;

  @Output('shown')
  Stream<void> get onShown => _onShownCtrl.stream;

  @Output('hidden')
  Stream<void> get onHidden => _onHiddenCtrl.stream;

  @Output('dismiss')
  Stream<LiOffcanvasDismissReason> get onDismiss => _onDismissCtrl.stream;

  @override
  void ngOnInit() {
    html.document.body?.append(rootElement);
    _syncServiceRegistration();

    if (startOpen) {
      Future<void>.microtask(open);
    }
  }

  @override
  void ngAfterChanges() {
    _syncServiceRegistration();
  }

  @override
  void ngAfterViewChecked() {
    if (!_pendingFocus || !isOpen) {
      return;
    }

    _pendingFocus = false;
    Future<void>.microtask(_focusPanel);
  }

  void open() {
    if (isOpen) {
      return;
    }

    _hiddenTimer?.cancel();
    _previouslyFocusedElement = html.document.activeElement;
    shellZIndex = _resolveShellZIndex();
    isRendered = true;
    isOpen = true;
    _pendingFocus = true;
    _openStack
      ..remove(this)
      ..add(this);
    _lockBodyScrollIfNeeded();
    _bindKeyboardListener();
    _changeDetectorRef.markForCheck();
    _onOpenCtrl.add(null);
    _shownTimer?.cancel();
    _shownTimer = Timer(_effectiveTransitionDuration, () {
      if (isOpen) {
        _onShownCtrl.add(null);
      }
    });
  }

  void toggle() {
    if (isOpen) {
      close();
      return;
    }
    open();
  }

  String? _resolveShellZIndex() {
    // The host is appended to the body, so it is never inside the container
    // it was opened from; the element that had focus — the trigger, usually —
    // is what tells whether a modal, dialog or alert owns this offcanvas.
    final reference = _previouslyFocusedElement ?? rootElement;
    final resolved = LiOverlayStack.resolve(
      referenceElement: reference,
      baseZIndex: LiOverlayLayers.offcanvas,
    );
    return resolved > LiOverlayLayers.offcanvas ? '$resolved' : null;
  }

  void close() {
    _hide();
    _onCloseCtrl.add(null);
  }

  Future<void> dismiss([
    LiOffcanvasDismissReason reason = LiOffcanvasDismissReason.programmatic,
  ]) async {
    if (!await _canDismiss(reason)) {
      return;
    }
    _hide();
    _onDismissCtrl.add(reason);
  }

  void stopPropagation(html.Event event) {
    event.stopPropagation();
  }

  void onBackdropMouseDown(html.MouseEvent event) {
    if (!enableBackdrop || !closeOnBackdropClick) {
      return;
    }
    event.stopPropagation();
    dismiss(LiOffcanvasDismissReason.backdrop);
  }

  Future<bool> _canDismiss(LiOffcanvasDismissReason reason) async {
    final dismissGuard = beforeDismiss;
    if (dismissGuard == null) {
      return true;
    }

    final result = dismissGuard(reason);
    if (result is Future<bool>) {
      return await result;
    }

    return result;
  }

  void _hide() {
    if (!isRendered || !isOpen) {
      return;
    }

    _shownTimer?.cancel();
    _pendingFocus = false;
    isOpen = false;
    _openStack.remove(this);
    _unbindKeyboardListener();
    _changeDetectorRef.markForCheck();

    _hiddenTimer?.cancel();
    _hiddenTimer = Timer(_effectiveTransitionDuration, () {
      isRendered = false;
      _unlockBodyScrollIfNeeded();
      _restoreFocus();
      _changeDetectorRef.markForCheck();
      _onHiddenCtrl.add(null);
    });
  }

  bool get _isTopmost =>
      _openStack.isNotEmpty && identical(_openStack.last, this);

  void _bindKeyboardListener() {
    _keydownSubscription?.cancel();
    // `document.on['keydown']` instead of `document.onKeyDown`: the typed
    // stream casts every event to `KeyboardEvent` on delivery, and a
    // synthetic `Event('keydown')` (autofill, extensions) would throw there.
    _keydownSubscription =
        html.document.on['keydown'].listen(_handleDocumentKeydown);
  }

  void _handleDocumentKeydown(html.Event event) {
    if (event is! html.KeyboardEvent || !isOpen || !_isTopmost) {
      return;
    }
    if (event.key == 'Tab' || event.keyCode == html.KeyCode.TAB) {
      _handleFocusTrapKey(event);
      return;
    }
    if (event.key != 'Escape' && event.keyCode != html.KeyCode.ESC) {
      return;
    }
    // An Escape that another layer already handled, or that was pressed
    // inside a dialog opened over this panel (a modal opened from inside it,
    // for instance), belongs to that layer: one key press closes one layer.
    if (!keyboard || event.defaultPrevented || _isInsideAnotherDialog(event)) {
      return;
    }
    event.preventDefault();
    dismiss(LiOffcanvasDismissReason.escape);
  }

  bool _isInsideAnotherDialog(html.Event event) {
    final target = event.target;
    if (target is! html.Element) {
      return false;
    }
    final dialog = target.closest(
        '[role="dialog"], [role="alertdialog"], [aria-modal="true"]');
    return dialog != null && !identical(dialog, panelElement);
  }

  void _handleFocusTrapKey(html.KeyboardEvent event) {
    final panel = panelElement;
    if (panel == null ||
        !trapFocus ||
        !enableBackdrop ||
        event.defaultPrevented ||
        event.altKey ||
        event.ctrlKey ||
        event.metaKey) {
      return;
    }

    final active = html.document.activeElement;
    final focusLost = active == null ||
        identical(active, html.document.body) ||
        identical(active, html.document.documentElement);
    final focusInside = active != null && panel.contains(active);
    if (!focusInside && !focusLost) {
      return;
    }

    final tabbables = liTabbableElements(panel);
    if (tabbables.isEmpty) {
      event.preventDefault();
      panel.focus();
      return;
    }

    if (!focusInside) {
      event.preventDefault();
      (event.shiftKey ? tabbables.last : tabbables.first).focus();
      return;
    }

    final first = tabbables.first;
    final last = tabbables.last;
    if (event.shiftKey) {
      if (identical(active, first) || identical(active, panel)) {
        event.preventDefault();
        last.focus();
      }
      return;
    }
    if (identical(active, last)) {
      event.preventDefault();
      first.focus();
    }
  }

  void _unbindKeyboardListener() {
    _keydownSubscription?.cancel();
    _keydownSubscription = null;
  }

  void _focusPanel() {
    final panel = panelElement;
    if (panel == null || !isOpen) {
      return;
    }

    final focusTarget = panel.querySelector(
            '[liOffcanvasAutofocus], [ngbAutofocus], [autofocus]') ??
        _firstFocusable(panel) ??
        panel;

    if (focusTarget is html.HtmlElement) {
      focusTarget.focus();
    }
  }

  html.HtmlElement? _firstFocusable(html.Element root) {
    const selector =
        'a[href], button:not([disabled]), textarea:not([disabled]), '
        'input:not([disabled]), select:not([disabled]), '
        '[tabindex]:not([tabindex="-1"])';

    for (final candidate in root.querySelectorAll(selector)) {
      if (candidate is! html.HtmlElement) {
        continue;
      }
      if (candidate.hidden || candidate.tabIndex == -1) {
        continue;
      }
      return candidate;
    }

    return null;
  }

  void _restoreFocus() {
    final previous = _previouslyFocusedElement;
    _previouslyFocusedElement = null;
    if (previous is html.HtmlElement && previous.isConnected == true) {
      previous.focus();
    }
  }

  void _lockBodyScrollIfNeeded() {
    if (scroll || _lockedBodyScroll) {
      return;
    }

    final body = html.document.body;
    if (body == null) {
      return;
    }

    if (_bodyScrollLockCount == 0) {
      _previousBodyOverflow = body.style.overflow;
      body.classes.add('offcanvas-open');
      body.style.overflow = 'hidden';
    }

    _bodyScrollLockCount++;
    _lockedBodyScroll = true;
  }

  void _unlockBodyScrollIfNeeded() {
    if (!_lockedBodyScroll) {
      return;
    }

    final body = html.document.body;
    _bodyScrollLockCount = (_bodyScrollLockCount - 1).clamp(0, 1 << 20);

    if (body != null && _bodyScrollLockCount == 0) {
      body.classes.remove('offcanvas-open');
      body.style.overflow = _previousBodyOverflow ?? '';
      _previousBodyOverflow = null;
    }

    _lockedBodyScroll = false;
  }

  @override
  void ngOnDestroy() {
    _shownTimer?.cancel();
    _hiddenTimer?.cancel();
    _openStack.remove(this);
    _unbindKeyboardListener();
    _unlockBodyScrollIfNeeded();
    final registeredId = _registeredOffcanvasId;
    if (registeredId != null) {
      LiOffcanvasService.unregisterComponent(registeredId, this);
      _registeredOffcanvasId = null;
    }
    LiOffcanvasService.unregisterRef(this);
    rootElement.remove();
    _onOpenCtrl.close();
    _onCloseCtrl.close();
    _onShownCtrl.close();
    _onHiddenCtrl.close();
    _onDismissCtrl.close();
  }

  void _syncServiceRegistration() {
    final normalizedId = offcanvasId?.trim();
    final nextId =
        (normalizedId == null || normalizedId.isEmpty) ? null : normalizedId;
    if (_registeredOffcanvasId == nextId) {
      return;
    }

    final previousId = _registeredOffcanvasId;
    if (previousId != null) {
      LiOffcanvasService.unregisterComponent(previousId, this);
    }

    if (nextId != null) {
      LiOffcanvasService.registerComponent(nextId, this);
    }

    _registeredOffcanvasId = nextId;
  }
}
