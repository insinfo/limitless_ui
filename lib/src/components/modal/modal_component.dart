import 'dart:async';
import 'dart:html';
import 'dart:js_util' as js_util;

import 'package:ngdart/angular.dart';
import '../../core/aria.dart';
import '../../core/li_locale.dart';
import '../../core/overlay_layers.dart';

/// Generic modal component for AngularDart applications.
///
/// Use the `li-modal` selector with projected content to render a reusable
/// dialog container.
@Component(
  selector: 'li-modal',
  templateUrl: 'modal_component.html',
  styleUrls: ['modal_component.css'],
  directives: [
    coreDirectives,
  ],
  encapsulation: ViewEncapsulation.none,
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiModalComponent implements OnInit, OnDestroy {
  static int get _baseZIndex => LiOverlayLayers.modal;
  static int get _zIndexStep => LiOverlayLayers.modalStep;
  static int _nextTitleId = 0;
  static final List<LiModalComponent> _openModalStack = <LiModalComponent>[];

  LiModalComponent(this.rootElement, this._changeDetectorRef);

  final Element rootElement;
  final ChangeDetectorRef _changeDetectorRef;
  final String _modalTitleId = 'li-modal-title-${_nextTitleId++}';
  bool _isOpen = false;
  int _stackZIndex = _baseZIndex;
  StreamSubscription<Event>? _escSubscription;
  StreamSubscription<Event>? _focusTrapSubscription;
  Element? _previouslyFocusedElement;

  @Input()
  bool enableHeader = true;

  /// Adds the `modal-body` class to the body container.
  @Input()
  bool enableModalBodyClass = true;

  /// Adds the internal body layout class without Bootstrap body padding.
  ///
  /// Enable this when [enableModalBodyClass] is false but projected
  /// content still needs to participate in fullscreen modal flex/scroll layout.
  @Input()
  bool enableModalBodyLayout = false;

  /// Extra classes applied to the modal body container.
  @Input()
  String bodyClass = '';

  @Input()
  bool lockBodyScroll = true;

  @Input()
  bool enableBackdrop = true;

  @Input()
  bool enableRoundedCorners = true;

  @Input()
  bool closeOnBackdropClick = true;

  @Input()
  bool enableCloseBtn = true;

  @Input()
  bool closeOnEscape = true;

  /// Keeps Tab and Shift+Tab inside the dialog while it is the topmost open
  /// modal: from the last tabbable element Tab goes back to the first, and
  /// from the first (or from the dialog itself) Shift+Tab goes to the last.
  ///
  /// `aria-modal="true"` tells screen readers to ignore the page behind, but
  /// the browser still tabs into it, so without this the keyboard user ends up
  /// on fields covered by the backdrop (WCAG 2.4.3). Focus that is outside the
  /// dialog but not lost — in a dropdown panel portaled to the body, or in a
  /// SweetAlert opened on top — is left alone.
  @Input()
  bool trapFocus = true;

  @Input()
  bool compactHeader = false;

  @Input()
  bool smallHeader = false;

  @Input()
  bool showError = false;

  @Input()
  String errorMessage = '';

  void showErrorMessage([String? errorMsg]) {
    showError = true;
    if (errorMsg != null) {
      errorMessage = errorMsg;
    }
  }

  void hideErrorMessage() {
    showError = false;
  }

  @Input()
  bool verticalCenter = false;

  @Input()

  /// When `true`, applies the scrollable dialog class
  /// (`modal-dialog-scrollable`).
  ///
  /// In dialogs that render components with their own scroll behavior such as
  /// datatables, this may interfere with the expected internal scrolling.
  bool dialogScrollable = false;

  @Input()

  /// Supported values include `default`, `modal-xs`, `modal-sm`, `large`,
  /// `xtra-large`, `xx-large`, `xxx-large`, `fluid`, and `modal-full`.
  ///
  /// The `xx-large`, `xxx-large`, and `fluid` sizes are wider intermediate
  /// steps between the classic `modal-xl` width and the fullscreen shell.
  String size = 'default';

  @Input()
  String headerColor = 'primary';

  @Input()
  String? customWidth;

  @Input()
  String? customHeight;

  @Input()
  String? ariaLabel;

  @Input()
  String? ariaLabelledBy;

  /// Language of the texts written for screen readers: English when it
  /// starts with `en`, Brazilian Portuguese otherwise.
  @Input()
  String locale = 'pt_BR';

  /// Accessible name of the close button of the header, which shows only an
  /// `×`. Blank uses the text of [locale] (`Fechar` / `Close`).
  @Input()
  String closeButtonAriaLabel = '';

  /// [closeButtonAriaLabel] when set, otherwise the text of [locale].
  String get resolvedCloseButtonAriaLabel {
    final own = closeButtonAriaLabel.trim();
    return own.isNotEmpty ? own : LiA11yTexts.of(locale).close;
  }

  @Input('title-text')
  String titleText = '';

  @Input('start-open')
  bool startOpen = false;

  @Input()
  bool enableShadow = false;

  @Input()
  bool fullScreenOnMobile = false;

  /// When `true`, `size="modal-full"` also removes rounded modal chrome so
  /// the dialog behaves like a fullscreen shell instead of a floating card.
  @Input()
  bool fullScreenShell = false;

  /// When `true`, the projected body content is only rendered while the modal
  /// is open.
  ///
  /// Use this for heavy content that should not be created eagerly in the DOM.
  @Input()
  bool lazyContent = false;

  @Input()
  TemplateRef? contentTemplate;

  @Input()
  dynamic contentTemplateContext;

  @Input()
  String contentHostClass = '';

  @ViewChild('modalRootElement')
  DivElement? modalRootElement;

  @ViewChild('modalContent')
  DivElement? modalContent;

  @ViewChild('modalHeader')
  DivElement? modalHeader;

  @ViewChild('modalBody')
  DivElement? modalBody;

  @ViewChild('modalTitleElement')
  HtmlElement? modalTitleElement;

  @override
  void ngOnInit() {
    document.body?.append(rootElement);

    rootElement.addEventListener('mousedown', _handleRootMouseDown);

    if (startOpen) {
      Future<void>.microtask(open);
    }
  }

  void stopPropagation(event) {
    event.stopPropagation();
  }

  void _handleRootMouseDown(Event event) {
    if (!closeOnBackdropClick || !_isTopmostModal) {
      return;
    }

    final target = event.target;
    if (!identical(target, modalRootElement)) {
      return;
    }

    if (event is MouseEvent && _isScrollbarInteraction(event, target)) {
      return;
    }

    close();
  }

  bool _isScrollbarInteraction(MouseEvent event, EventTarget? target) {
    if (target is! Element) {
      return false;
    }

    final rect = target.getBoundingClientRect();
    final offsetX = event.client.x - rect.left;
    final offsetY = event.client.y - rect.top;
    final style = target.getComputedStyle();
    final hasVerticalScrollbar = target.scrollHeight > target.clientHeight ||
        target.offsetWidth > target.clientWidth ||
        style.overflowY == 'auto' ||
        style.overflowY == 'scroll';
    final hasHorizontalScrollbar = target.scrollWidth > target.clientWidth ||
        target.offsetHeight > target.clientHeight ||
        style.overflowX == 'auto' ||
        style.overflowX == 'scroll';

    return hasVerticalScrollbar && offsetX >= target.clientWidth ||
        hasHorizontalScrollbar && offsetY >= target.clientHeight;
  }

  DivElement backdropDiv = DivElement();

  bool get shouldRenderContent => !lazyContent || _isOpen;

  bool get hasTitleText => titleText.trim().isNotEmpty;

  String? get resolvedCustomWidth {
    final value = customWidth?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  String? get resolvedCustomHeight {
    final value = customHeight?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  bool get hasCustomWidth => resolvedCustomWidth != null;

  bool get hasCustomHeight => resolvedCustomHeight != null;

  bool get usesFullScreenShell => size == 'modal-full' && fullScreenShell;

  String get modalTitleId => _modalTitleId;

  String get modalAutomationValue => _modalTitleId;

  bool get _isTopmostModal =>
      _openModalStack.isNotEmpty && identical(_openModalStack.last, this);

  String? get resolvedAriaLabelledBy {
    final customValue = ariaLabelledBy?.trim();
    if (customValue != null && customValue.isNotEmpty) {
      return customValue;
    }

    return hasTitleText ? modalTitleId : null;
  }

  String? get resolvedAriaLabel {
    final customValue = ariaLabel?.trim();
    if (customValue != null && customValue.isNotEmpty) {
      return customValue;
    }

    return resolvedAriaLabelledBy == null && hasTitleText
        ? titleText.trim()
        : null;
  }

  String get resolvedBodyClass {
    final useInternalBodyLayout =
        !enableModalBodyClass && enableModalBodyLayout;
    final hasExtraBodyClass = bodyClass.trim().isNotEmpty;
    final usePositionContext =
        enableModalBodyClass || useInternalBodyLayout || hasExtraBodyClass;

    return _joinClasses(<String>[
      enableModalBodyClass ? 'modal-body' : '',
      useInternalBodyLayout ? 'li-modal-body' : '',
      usePositionContext ? 'position-relative' : '',
      bodyClass,
    ]);
  }

  String _joinClasses(List<String> values) {
    return values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');
  }

  bool _isEscapeKey(KeyboardEvent event) {
    return event.key == 'Escape' || event.keyCode == KeyCode.ESC;
  }

  void _bindEscapeListener() {
    _escSubscription?.cancel();
    // `document.on['keydown']` instead of the typed `onKeyDown`, which casts
    // every event and throws on a synthetic `Event('keydown')`.
    _escSubscription = document.on['keydown'].listen((Event rawEvent) {
      if (rawEvent is! KeyboardEvent) {
        return;
      }
      final event = rawEvent;
      if (!_isEscapeKey(event) || !_isTopmostModal || !closeOnEscape) {
        return;
      }

      // An Escape that another layer already handled, or that was pressed
      // inside another dialog (an offcanvas opened from this modal, which is
      // portaled to the body and listens on the document after the modal),
      // belongs to that layer: one key press closes one layer.
      if (event.defaultPrevented || _isInsideAnotherDialog(event)) {
        return;
      }

      if (!closeOnBackdropClick) {
        return;
      }

      event.preventDefault();
      close();
    });
  }

  bool _isInsideAnotherDialog(Event event) {
    final target = event.target;
    if (target is! Element) {
      return false;
    }
    final dialog = target.closest(
        '[role="dialog"], [role="alertdialog"], [aria-modal="true"]');
    return dialog != null && !identical(dialog, modalRootElement);
  }

  void _unbindEscapeListener() {
    _escSubscription?.cancel();
    _escSubscription = null;
  }

  void _bindFocusTrap() {
    _focusTrapSubscription?.cancel();
    // `document.on['keydown']` instead of `document.onKeyDown`: the typed
    // stream casts every event to `KeyboardEvent` on delivery, and a
    // synthetic `Event('keydown')` (autofill, extensions) would throw there.
    _focusTrapSubscription = document.on['keydown'].listen(_handleFocusTrapKey);
  }

  void _unbindFocusTrap() {
    _focusTrapSubscription?.cancel();
    _focusTrapSubscription = null;
  }

  void _handleFocusTrapKey(Event event) {
    if (event is! KeyboardEvent ||
        (event.key != 'Tab' && event.keyCode != KeyCode.TAB) ||
        event.defaultPrevented ||
        event.altKey ||
        event.ctrlKey ||
        event.metaKey ||
        !trapFocus ||
        !_isOpen ||
        !_isTopmostModal) {
      return;
    }

    final modalElement = modalRootElement;
    if (modalElement == null) {
      return;
    }

    final active = document.activeElement;
    final focusLost = active == null ||
        identical(active, document.body) ||
        identical(active, document.documentElement);
    final focusInside = active != null && modalElement.contains(active);
    if (!focusInside && !focusLost) {
      return;
    }

    final tabbables = liTabbableElements(modalElement);
    if (tabbables.isEmpty) {
      event.preventDefault();
      modalElement.focus();
      return;
    }

    if (!focusInside) {
      event.preventDefault();
      (event.shiftKey ? tabbables.last : tabbables.first).focus();
      return;
    }

    if (event.shiftKey) {
      if (!tabbables.any((element) => _precedes(element, active))) {
        event.preventDefault();
        tabbables.last.focus();
      }
      return;
    }

    if (!tabbables.any((element) => _precedes(active, element))) {
      event.preventDefault();
      tabbables.first.focus();
    }
  }

  /// Whether [a] comes before [b] in document order (an ancestor comes before
  /// its descendants).
  /// `dart:html` has no `compareDocumentPosition`, so it is called through
  /// JS interop; `4` is `Node.DOCUMENT_POSITION_FOLLOWING`.
  static bool _precedes(Node a, Node b) =>
      !identical(a, b) &&
      (js_util.callMethod<int>(a, 'compareDocumentPosition', <Object>[b]) &
              4) !=
          0;

  void _rememberFocus() {
    _previouslyFocusedElement = document.activeElement;
  }

  void _restoreFocus() {
    final previousElement = _previouslyFocusedElement;
    if (previousElement is HtmlElement &&
        document.body?.contains(previousElement) == true) {
      previousElement.focus();
    }
    _previouslyFocusedElement = null;
  }

  /// Moves the focus into the dialog, unless its content already took it
  /// (`li-datatable-select`'s `autofocusSearch`, a field focused by the
  /// application on open): the microtask may run after the content was
  /// rendered and focused, and must not steal the focus back to the dialog
  /// root.
  void _focusModal() {
    Future<void>.microtask(() {
      final modalElement = modalRootElement;
      if (!_isOpen || modalElement == null) {
        return;
      }
      if (modalElement.contains(document.activeElement)) {
        return;
      }
      modalElement.focus();
    });
  }

  static void _syncBodyScrollLock() {
    final shouldLock = _openModalStack.any((modal) => modal.lockBodyScroll);
    if (shouldLock) {
      document.body?.classes.add('modal-open');
      return;
    }

    document.body?.classes.remove('modal-open');
  }

  void _applyStackZIndex(int zIndex) {
    _stackZIndex = zIndex;
    modalRootElement?.style.zIndex = '$zIndex';
    backdropDiv.style.zIndex = '${zIndex - 1}';
  }

  static void _reflowOpenModalStack() {
    for (var index = 0; index < _openModalStack.length; index++) {
      final modal = _openModalStack[index];
      modal._applyStackZIndex(_baseZIndex + (index * _zIndexStep));
    }
    _syncBodyScrollLock();
  }

  void _pushToModalStack() {
    _openModalStack.remove(this);
    _openModalStack.add(this);
    _reflowOpenModalStack();
  }

  void _removeFromModalStack() {
    _openModalStack.remove(this);
    _reflowOpenModalStack();
  }

  /// Opens the modal.
  void open() {
    if (isOpen) {
      return;
    }

    _rememberFocus();
    _isOpen = true;
    _pushToModalStack();
    _changeDetectorRef.markForCheck();

    backdropDiv.remove();
    backdropDiv = DivElement()
      ..classes.add('li-modal-backdrop')
      ..setAttribute('data-label', 'li_mdl_backdrop')
      ..setAttribute('data-value', modalAutomationValue)
      ..setAttribute('data-open', 'true')
      ..style.position = 'fixed'
      ..style.top = '0'
      ..style.left = '0'
      ..style.width = '100vw'
      ..style.height = '100vh'
      ..style.backgroundColor = '#000'
      ..style.opacity = '.5';

    _applyStackZIndex(_stackZIndex);

    if (enableBackdrop) {
      document.body?.append(backdropDiv);
    }

    modalRootElement?.style.display = 'block';
    modalRootElement?.attributes['data-status'] = 'open';
    modalRootElement?.attributes['data-open'] = 'true';
    _syncBodyScrollLock();
    _bindEscapeListener();
    _bindFocusTrap();
    _focusModal();
    _onOpenCtrl.add(null);
  }

  bool get isOpen => _isOpen;

  final _onOpenCtrl = StreamController<void>.broadcast();

  /// Emitted after the modal opens, mirroring [onClose].
  ///
  /// With [lazyContent] the projected content only exists once the modal is
  /// open, so this is the earliest point a consumer can load data for it.
  @Output('open')
  Stream<void> get onOpen => _onOpenCtrl.stream;

  final _onCloseCtrl = StreamController<void>.broadcast();

  @Output('close')
  Stream<void> get onClose => _onCloseCtrl.stream;

  /// Closes the modal.
  void close() {
    if (!isOpen) {
      return;
    }

    _isOpen = false;
    _unbindEscapeListener();
    _unbindFocusTrap();
    _removeFromModalStack();
    backdropDiv.remove();
    modalRootElement?.style.display = 'none';
    modalRootElement?.attributes['data-status'] = 'close';
    modalRootElement?.attributes['data-open'] = 'false';
    showError = false;
    _changeDetectorRef.markForCheck();
    _restoreFocus();
    _onCloseCtrl.add(null);
  }

  @override
  void ngOnDestroy() {
    _unbindEscapeListener();
    _unbindFocusTrap();
    _removeFromModalStack();
    rootElement.remove();
    backdropDiv.remove();
    _onOpenCtrl.close();
    _onCloseCtrl.close();
  }
}
