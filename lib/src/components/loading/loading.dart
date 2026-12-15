import 'dart:async';
import 'dart:html';
import 'dart:math' as math;

import '../../core/li_locale.dart';
import '../../core/overlay_layers.dart';

String _resolveLoadingOverlayColor() {
  final theme = document.documentElement?.attributes['data-color-theme'];
  return theme == 'dark' ? 'rgb(15 23 42 / 72%)' : 'rgb(248 250 252 / 78%)';
}

class LiSimpleLoading {
  /// Creates a loading curtain. Create one per load, in the scope of its
  /// `show`/`hide` pair.
  ///
  /// [label] is the text screen readers announce while the curtain is up;
  /// `null` or blank uses [defaultLabel] or the text of
  /// [LiLocale.defaultLocale].
  LiSimpleLoading({this.label});

  /// Text announced by screen readers while a curtain is up, when the
  /// instance has no [label] of its own.
  ///
  /// `null` (the default) follows [LiLocale.defaultLocale]: `Loading` in
  /// English, `Carregando` in Portuguese. Set it once, from `main()`, to use
  /// another text everywhere:
  ///
  /// ```dart
  /// LiSimpleLoading.defaultLabel = 'Please wait';
  /// ```
  static String? defaultLabel;

  /// Delay between mounting the curtain and writing [resolvedLabel] into it.
  ///
  /// Screen readers announce changes inside a live region that already
  /// exists; a region inserted with its text already in place is often not
  /// read at all. The curtain therefore goes in with an empty label and the
  /// text follows after this delay. A load shorter than it is not announced,
  /// which also spares the user a word for every quick request.
  static Duration labelDelay = const Duration(milliseconds: 100);

  /// Text screen readers announce for this instance; see [resolvedLabel].
  final String? label;

  /// [label] when it is not blank, otherwise [defaultLabel], otherwise the
  /// text of [LiLocale.defaultLocale].
  String get resolvedLabel {
    final own = label?.trim() ?? '';
    if (own.isNotEmpty) return own;
    final global = defaultLabel?.trim() ?? '';
    if (global.isNotEmpty) return global;
    return LiA11yTexts.of().loading;
  }

  /// Stacking order of a full-screen overlay (`show` with no target).
  ///
  /// Mutable so an application can align the library with a stacking scale it
  /// already has, from `main()`, without touching call sites:
  ///
  /// ```dart
  /// LiSimpleLoading.defaultBodyZIndex = 500000;
  /// ```
  static int defaultBodyZIndex = LiOverlayLayers.loadingBody;

  /// Stacking order of an overlay scoped to a target element.
  ///
  /// Lower than [defaultBodyZIndex] because it only has to cover its own
  /// container, not the whole page. Mutable for the same reason.
  static int defaultTargetZIndex = LiOverlayLayers.loadingTarget;

  /// When true, showing over an overlay that is already visible trips an
  /// assertion instead of silently re-arming it.
  ///
  /// Off by default: re-showing is legitimate — two overlapping loads on the
  /// same table both call `show`, and the second one simply re-arms the same
  /// overlay. Turn it on from `main()` in a codebase whose convention is that
  /// every `show` is paired with its own `hide`, and the violation surfaces in
  /// development. Assertions are stripped from release builds, so the
  /// bookkeeping below still runs there.
  static bool debugAssertSingleShow = false;

  /// Overlays that are currently mounted, across every instance.
  ///
  /// It exists for one reason: so a dialog can take the curtain out of its way
  /// before showing up. The curtain sits above everything on purpose — that is
  /// its job, to block interaction while an operation runs — which means a
  /// dialog raised while it is up is born *underneath* it: unreadable, and
  /// unable to receive a click. With `await`, that is not cosmetic, it is a
  /// dead screen: the `finally` that would hide the curtain only runs after the
  /// operator answers, and they cannot answer what they cannot see.
  ///
  /// Relying on every call site to remember `hide()` before speaking does not
  /// work, because forgetting raises no error — it just freezes the page.
  static final Set<LiSimpleLoading> _mounted = <LiSimpleLoading>{};

  /// Hides every mounted overlay and returns how many were hidden.
  ///
  /// Called by the library's own dialogs before they render. [hide] is
  /// idempotent, so the `finally` of whoever showed the curtain stays correct
  /// afterwards — it simply finds nothing left to do.
  ///
  /// This does **not** replace hiding the curtain where it belongs. The `catch`
  /// that is about to show a message still owes its `hide()`, because it is the
  /// one that knows the operation ended. This is the safety net, not the rule.
  static int hideAll() {
    if (_mounted.isEmpty) return 0;
    final mounted = _mounted.toList(growable: false);
    for (final loading in mounted) {
      loading.hide();
    }
    return mounted.length;
  }

  /// How many overlays are mounted right now. Useful for tests and diagnostics.
  static int get mountedCount => _mounted.length;

  bool _visible = false;

  /// Whether an overlay from this instance is currently mounted.
  bool get isVisible => _visible;

  Element _root = DivElement();
  Element? _spinner;
  Element? _target;
  Timer? _labelTimer;

  StreamSubscription<Event>? _winScrollSub;
  StreamSubscription<Event>? _containerScrollSub;
  StreamSubscription<Event>? _resizeSub;
  ResizeObserver? _ro;

  double _safeMargin = 64; // px
  EventTarget? _scrollContainer;

  String _overlayColor() => _resolveLoadingOverlayColor();

  int _resolvedZIndex(Element? target, int? zIndex) =>
      zIndex ?? (target == null ? defaultBodyZIndex : defaultTargetZIndex);

  void _prepareTargetForOverlay(Element? target) {
    if (target != null && target.getComputedStyle().position == 'static') {
      target.style.position = 'relative';
    }
  }

  DivElement _createRoot({
    required String position,
    required int zIndex,
    required String height,
    String? background,
  }) {
    final root = DivElement()
      ..classes.add('li-simple-loading')
      ..attributes['data-li-simple-loading'] = 'true'
      ..style.position = position
      ..style.left = '0'
      ..style.top = '0'
      ..style.width = '100%'
      ..style.height = height
      ..style.zIndex = '$zIndex';

    if (background != null) {
      root.style.background = background;
    }

    return root;
  }

  void _mountOverlay(Element? target) {
    _applyStatusSemantics();

    if (target != null) {
      target.append(_root);
    } else {
      document.body?.append(_root);
    }

    _scheduleLabel();
  }

  /// Turns the current root into a polite, busy status region with a
  /// visually hidden label, and hides the spinner and bars from screen
  /// readers: the label is what they announce.
  void _applyStatusSemantics() {
    for (final child in _root.children) {
      if (child is! StyleElement) {
        child.setAttribute('aria-hidden', 'true');
      }
    }

    _root
      ..setAttribute('role', 'status')
      ..setAttribute('aria-live', 'polite')
      ..setAttribute('aria-busy', 'true')
      ..append(SpanElement()
        ..classes.add('visually-hidden')
        ..setAttribute('data-li-simple-loading-label', 'true'));
  }

  void _scheduleLabel() {
    _labelTimer?.cancel();
    final labelElement =
        _root.querySelector('[data-li-simple-loading-label]');
    if (labelElement == null) {
      return;
    }
    _labelTimer = Timer(labelDelay, () {
      _labelTimer = null;
      labelElement.text = resolvedLabel;
    });
  }

  void showOnBody({
    double safeMargin = 64,
    int? zIndex,
  }) => show(target: null, safeMargin: safeMargin, zIndex: zIndex);

  void show({Element? target, double safeMargin = 64, int? zIndex}) {
    _assertNotAlreadyVisible('show');
    hide();
    _safeMargin = safeMargin;

    _target = target ?? document.body;
    _prepareTargetForOverlay(target);

    _root = _createRoot(
      position: target != null ? 'absolute' : 'fixed',
      zIndex: _resolvedZIndex(target, zIndex),
      height: '100%',
      background: _overlayColor(),
    );

    _spinner = DivElement()
      ..classes.add('li-simple-loading__spinner')
      ..setInnerHtml(
        '<i class="ph-spinner ph-3x spinner text-primary"></i>',
        treeSanitizer: NodeTreeSanitizer.trusted,
      )
      ..style.position = 'absolute'
      ..style.left = '50%'
      ..style.transform = 'translateX(-50%)';
    _spinner!.style.pointerEvents = 'none';

    _root.append(_spinner!);
    _mountOverlay(target);

    _scrollContainer = _findScrollableAncestor(_target!);

    _winScrollSub = window.onScroll.listen((_) => _rafUpdate());

    if (_scrollContainer is Element) {
      _containerScrollSub =
          (_scrollContainer as Element).onScroll.listen((_) => _rafUpdate());
    }

    _resizeSub = window.onResize.listen((_) => _rafUpdate());

    _ro = ResizeObserver((List<dynamic> entries, ResizeObserver observer) {
      _rafUpdate();
    })
      ..observe(_target!);

    _visible = true;
    _mounted.add(this);
    _rafUpdate();
  }

  void _assertNotAlreadyVisible(String method) {
    assert(
      !debugAssertSingleShow || !_visible,
      'LiSimpleLoading.$method() foi chamado com um overlay desta instância '
      'ainda visível. Chame hide() antes, ou desligue '
      'LiSimpleLoading.debugAssertSingleShow.',
    );
  }

  void _rafUpdate() {
    if (_target != null && _target!.isConnected == true) {
      window.requestAnimationFrame((_) => _updateSpinnerPosition());
    } else {
      hide();
    }
  }

  void _updateSpinnerPosition() {
    if (_spinner == null || _target == null) {
      return;
    }

    final Rectangle<num> rect =
        (_target == document.body || _target == document.documentElement)
            ? Rectangle<num>(
                0,
                0,
                (window.innerWidth ?? 0).toDouble(),
                (document.documentElement?.scrollHeight ?? 0).toDouble(),
              )
            : _target!.getBoundingClientRect();

    final double viewportH = (window.innerHeight ?? 0).toDouble();
    final double centerYViewport = (rect.top + rect.height / 2).toDouble();
    final double topClamp = _safeMargin;
    final double bottomClamp = viewportH - _safeMargin;
    final double clampedY =
        math.max(topClamp, math.min(centerYViewport, bottomClamp));
    final double topInTarget = clampedY - rect.top.toDouble();

    _spinner!.style.top = '${topInTarget}px';
  }

  void hide() {
    _visible = false;
    _mounted.remove(this);
    _labelTimer?.cancel();
    _labelTimer = null;
    _winScrollSub?.cancel();
    _containerScrollSub?.cancel();
    _resizeSub?.cancel();
    _ro?.disconnect();

    _winScrollSub = null;
    _containerScrollSub = null;
    _resizeSub = null;
    _ro = null;

    _spinner = null;
    _target = null;
    _scrollContainer = null;

    _root.remove();
  }

  EventTarget _findScrollableAncestor(Element start) {
    Element? el = start;
    while (el != null && el != document.body) {
      final oy = el.getComputedStyle().overflowY;
      if (oy == 'auto' || oy == 'scroll') {
        return el;
      }
      el = el.parent;
    }
    return window;
  }

  void showSimple({Element? target, int? zIndex}) {
    _assertNotAlreadyVisible('showSimple');
    hide();
    _prepareTargetForOverlay(target);
    _root = _createRoot(
      position: target != null ? 'absolute' : 'fixed',
      zIndex: _resolvedZIndex(target, zIndex),
      height: '100%',
      background: _overlayColor(),
    );
    _root.style.display = 'flex';
    _root.style.flexDirection = 'column';
    _root.style.alignItems = 'center';
    _root.style.justifyContent = 'center';

    _root.appendHtml('''
<div>
<i class="ph-spinner ph-3x spinner text-primary"></i>
</div>
''');

    _mountOverlay(target);
    _visible = true;
    _mounted.add(this);
  }

  void showHorizontal({Element? target, int? zIndex}) {
    _assertNotAlreadyVisible('showHorizontal');
    hide();
    _prepareTargetForOverlay(target);
    _root = _createRoot(
      position: target != null ? 'absolute' : 'fixed',
      zIndex: _resolvedZIndex(target, zIndex),
      height: 'auto',
    );

    var backColor = '#2196f3';
    var frontColor = '#fff';

    _root.setInnerHtml(
      '''
<style>
.loader {
  width:100%;
  margin:0 auto;
  position:relative;
  padding:0;
  height: 3px;
  background-color: $backColor;
}
.loader:before {
  content:'';
  position:absolute;
  top:0;
  right:0;
  bottom:0;
  left:0;
}
.loader .loaderBar {
  position:absolute;
  height: 3px;
  border-radius:0;
  top:0;
  right:100%;
  bottom:0;
  left:0;
  background: $frontColor;
  width:0;
  animation:borealisBar 2s linear infinite;
}
@keyframes borealisBar {
  0% {
    left:0%;
    right:100%;
    width:0%;
  }
  10% {
    left:0%;
    right:75%;
    width:25%;
  }
  90% {
    right:0%;
    left:75%;
    width:25%;
  }
  100% {
    left:100%;
    right:0%;
    width:0%;
  }
}
</style>
<div class="loader">
  <div class="loaderBar"></div>
</div>
''',
      treeSanitizer: NodeTreeSanitizer.trusted,
    );

    _mountOverlay(target);
    _visible = true;
    _mounted.add(this);
  }

  void showHorizontal2({Element? target, int? zIndex}) {
    _assertNotAlreadyVisible('showHorizontal2');
    hide();
    _prepareTargetForOverlay(target);
    _root = _createRoot(
      position: target != null ? 'absolute' : 'fixed',
      zIndex: _resolvedZIndex(target, zIndex),
      height: 'auto',
    );

    _root.setInnerHtml(
      '''<style>
        .progress-container.indeterminate {
          background-color: #c6dafc
        }
        .progress-container {
          position: relative;
          height: 100%;
          background-color: #e0e0e0;
          overflow: hidden
        }
        .progress-container.indeterminate.fallback>.secondary-progress {
          animation-name: indeterminate-secondary-progress;
          animation-duration: 2s;
          animation-iteration-count: infinite;
          animation-timing-function: linear
        }
        .progress-container.indeterminate>.secondary-progress {
          background-color: #4285f4
        }
        .secondary-progress {
          background-color: #a1c2fa
        }
        .active-progress,
        .secondary-progress {
          transform-origin: left center;
          transform: scaleX(0);
          position: absolute;
          top: 0;
          transition: transform 218ms cubic-bezier(.4, 0, .2, 1);
          right: 0;
          bottom: 0;
          left: 0;
          will-change: transform
        }
        .progress-container {
          position: relative;
          height: 100%;
          background-color: #e0e0e0;
          overflow: hidden
        }
        .progress-container.indeterminate {
          background-color: #c6dafc
        }
        .progress-container.indeterminate>.secondary-progress {
          background-color: #4285f4
        }
        .active-progress,
        .secondary-progress {
          transform-origin: left center;
          transform: scaleX(0);
          position: absolute;
          top: 0;
          transition: transform 218ms cubic-bezier(.4, 0, .2, 1);
          right: 0;
          bottom: 0;
          left: 0;
          will-change: transform
        }
        .active-progress {
          background-color: #4285f4
        }
        .secondary-progress {
          background-color: #a1c2fa
        }
        .progress-container.indeterminate.fallback>.active-progress {
          animation-name: indeterminate-active-progress;
          animation-duration: 2s;
          animation-iteration-count: infinite;
          animation-timing-function: linear
        }
        .progress-container.indeterminate.fallback>.secondary-progress {
          animation-name: indeterminate-secondary-progress;
          animation-duration: 2s;
          animation-iteration-count: infinite;
          animation-timing-function: linear
        }
        @keyframes indeterminate-active-progress {
          0% {
            transform: translate(0) scaleX(0)
          }
          25% {
            transform: translate(0) scaleX(.5)
          }
          50% {
            transform: translate(25%) scaleX(.75)
          }
          75% {
            transform: translate(100%) scaleX(0)
          }
          100% {
            transform: translate(100%) scaleX(0)
          }
        }
        @keyframes indeterminate-secondary-progress {
          0% {
            transform: translate(0) scaleX(0)
          }
          60% {
            transform: translate(0) scaleX(0)
          }
          80% {
            transform: translate(0) scaleX(.6)
          }
          100% {
            transform: translate(100%) scaleX(.1)
          }
        }
        .loadContainer {
            width: 100%;
        }
        .loadingC {
           width: 100%;
           height: 4px;
        }
      </style>
      <div class="loadContainer">
        <div class="loadingC">
          <div class="progress-container _ngcontent-xao-51 indeterminate fallback">
            <div class="secondary-progress _ngcontent-xao-51" style="transform: scaleX(0);"></div>
            <div class="active-progress _ngcontent-xao-51" style="transform: scaleX(0);"></div>
          </div>
        </div>
      </div>''',
      treeSanitizer: NodeTreeSanitizer.trusted,
    );

    _mountOverlay(target);
    _visible = true;
    _mounted.add(this);
  }
}

/// How [LiNarratedFullScreenLoading] draws itself over the page.
enum LiNarratedLoadingPresentation {
  /// A card in the middle of the backdrop: spinner in a circle, title,
  /// message and the progress track, on a white surface with a shadow.
  card,

  /// Title, message and track straight on the blurred backdrop — no card,
  /// no spinner. The look SALI had before it moved to `limitless_ui`, kept
  /// for applications that want the overlay to read as a veil over the
  /// page rather than a dialog in front of it.
  plain,
}

class LiNarratedFullScreenLoading {
  static int? _defaultZIndexOverride;

  /// Presentation used when the constructor gets none. An application that
  /// wants every narrated overlay to be the plain veil sets it once:
  ///
  /// ```dart
  /// LiNarratedFullScreenLoading.defaultPresentation =
  ///     LiNarratedLoadingPresentation.plain;
  /// ```
  static LiNarratedLoadingPresentation defaultPresentation =
      LiNarratedLoadingPresentation.card;

  /// Stacking order of the narrated overlay.
  ///
  /// Follows [LiSimpleLoading.defaultBodyZIndex] by one so it always covers the
  /// plain loading curtain, including when an application moves that value.
  /// Assign it to pin an explicit order instead — an application whose own
  /// alert sits above the curtain has to raise this to stay on top of it:
  ///
  /// ```dart
  /// LiNarratedFullScreenLoading.defaultZIndex = 500200;
  /// ```
  static int get defaultZIndex =>
      _defaultZIndexOverride ?? LiSimpleLoading.defaultBodyZIndex + 1;

  static set defaultZIndex(int value) => _defaultZIndexOverride = value;

  /// Drops an explicit [defaultZIndex], going back to following
  /// [LiSimpleLoading.defaultBodyZIndex].
  static void resetDefaultZIndex() => _defaultZIndexOverride = null;

  static const List<String> defaultPdfMessages = <String>[
    'Preparando documento...',
    'Analisando conteudo...',
    'Construindo estrutura...',
    'Convertendo para PDF...',
    'Gerando páginas...',
    'Finalizando arquivo...',
  ];

  LiNarratedFullScreenLoading({
    required this.title,
    required this.messages,
    this.stepDuration = const Duration(milliseconds: 1600),
    int? zIndex,
    LiNarratedLoadingPresentation? presentation,
  })  : zIndex = zIndex ?? defaultZIndex,
        presentation = presentation ?? defaultPresentation;

  factory LiNarratedFullScreenLoading.pdfGeneration({
    String title = 'Gerando PDF',
    List<String>? messages,
    Duration stepDuration = const Duration(milliseconds: 1600),
    int? zIndex,
    LiNarratedLoadingPresentation? presentation,
  }) {
    return LiNarratedFullScreenLoading(
      title: title,
      messages: messages ?? defaultPdfMessages,
      stepDuration: stepDuration,
      zIndex: zIndex,
      presentation: presentation,
    );
  }

  final String title;
  final List<String> messages;
  final Duration stepDuration;
  final int zIndex;

  /// Card or plain veil — see [LiNarratedLoadingPresentation].
  final LiNarratedLoadingPresentation presentation;

  bool get _isPlain => presentation == LiNarratedLoadingPresentation.plain;

  Element _root = DivElement();
  DivElement? _messageElement;
  Timer? _messageTimer;
  int _currentMessageIndex = 0;
  bool _rotationStopped = false;

  void showOnBody({int? zIndex}) {
    hide();
    _currentMessageIndex = 0;
    _rotationStopped = false;

    final resolvedZIndex = zIndex ?? this.zIndex;

    _root = DivElement()
      ..classes.add('li-narrated-full-screen-loading')
      ..classes.add(_isPlain
          ? 'li-narrated-full-screen-loading--plain'
          : 'li-narrated-full-screen-loading--card')
      ..attributes['data-li-narrated-full-screen-loading'] = 'true'
      ..attributes['data-li-narrated-presentation'] =
          _isPlain ? 'plain' : 'card'
      ..style.position = 'fixed'
      ..style.left = '0'
      ..style.top = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.zIndex = '$resolvedZIndex'
      ..style.display = 'flex'
      ..style.alignItems = 'center'
      ..style.justifyContent = 'center'
      ..style.padding = '24px'
      ..style.background = _resolveLoadingOverlayColor();

    _root.style.setProperty('backdrop-filter', 'blur(2px)');
    _root.style.setProperty('-webkit-backdrop-filter', 'blur(2px)');

    _root.setInnerHtml(
      '''
<style>
.li-narrated-full-screen-loading__shell {
  display: inline-block;
  width: min(32rem, calc(100vw - 3rem));
  padding: 1.5rem;
  border: 1px solid var(--border-color-translucent);
  border-radius: var(--border-radius-lg, 1rem);
  background: var(--card-bg, #fff);
  box-shadow: 0 1.5rem 3rem rgb(15 23 42 / 18%);
  text-align: center;
}
.li-narrated-full-screen-loading__icon {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 3.5rem;
  height: 3.5rem;
  margin: 0 auto 1rem;
  border-radius: 999px;
  background: rgb(13 110 253 / 12%);
  color: #0d6efd;
}
.li-narrated-full-screen-loading__icon i {
  animation: liNarratedFullScreenLoadingSpin 1.1s linear infinite;
}
.li-narrated-full-screen-loading__title,
.li-narrated-full-screen-loading__message {
  text-align: center;
}
.li-narrated-full-screen-loading__title {
  margin: 0 0 0.5rem;
  color: var(--body-color, #0f172a);
  font-size: 1.05rem;
  font-weight: 700;
}
.li-narrated-full-screen-loading__message {
  min-height: 1.5rem;
  margin: 0 0 1rem;
  color: rgb(var(--body-color-rgb, 51 65 85) / 80%);
  font-size: 0.95rem;
}
.li-narrated-full-screen-loading__track {
  position: relative;
  width: 100%;
  height: 4px;
  overflow: hidden;
  background-color: #c6dafc;
  border-radius: 999px;
}
.li-narrated-full-screen-loading__bar,
.li-narrated-full-screen-loading__secondary {
  transform-origin: left center;
  transform: scaleX(0);
  position: absolute;
  top: 0;
  right: 0;
  bottom: 0;
  left: 0;
  will-change: transform;
}
.li-narrated-full-screen-loading__bar {
  background-color: #4285f4;
  animation: liNarratedFullScreenLoadingPrimary 2000ms linear infinite;
}
.li-narrated-full-screen-loading__secondary {
  background-color: #a1c2fa;
  animation: liNarratedFullScreenLoadingSecondary 2000ms linear infinite;
}
@keyframes liNarratedFullScreenLoadingPrimary {
  0% {
    transform: translate(0%) scaleX(0);
  }
  25% {
    transform: translate(0%) scaleX(0.5);
  }
  50% {
    transform: translate(25%) scaleX(0.75);
  }
  75% {
    transform: translate(100%) scaleX(0);
  }
  100% {
    transform: translate(100%) scaleX(0);
  }
}
@keyframes liNarratedFullScreenLoadingSecondary {
  0% {
    transform: translate(0%) scaleX(0);
  }
  60% {
    transform: translate(0%) scaleX(0);
  }
  80% {
    transform: translate(0%) scaleX(0.6);
  }
  100% {
    transform: translate(100%) scaleX(0.1);
  }
}
@keyframes liNarratedFullScreenLoadingSpin {
  from {
    transform: rotate(0deg);
  }
  to {
    transform: rotate(360deg);
  }
}
/* The plain veil: the same title, message and track, with nothing drawn
   around them — the backdrop is the surface. */
.li-narrated-full-screen-loading--plain .li-narrated-full-screen-loading__shell {
  padding: 0;
  border: 0;
  border-radius: 0;
  background: transparent;
  box-shadow: none;
}
.li-narrated-full-screen-loading--plain .li-narrated-full-screen-loading__title {
  font-size: 1.1rem;
}
.li-narrated-full-screen-loading--plain .li-narrated-full-screen-loading__message {
  margin-bottom: 1.125rem;
}
.li-narrated-full-screen-loading--plain .li-narrated-full-screen-loading__track {
  border-radius: 0;
}
</style>
<div class="li-narrated-full-screen-loading__shell" role="status" aria-live="polite" aria-busy="true">
  ${_isPlain ? '' : '<div class="li-narrated-full-screen-loading__icon"><i class="ph-spinner-gap ph-lg"></i></div>'}
  <div class="li-narrated-full-screen-loading__title"></div>
  <div class="li-narrated-full-screen-loading__message"></div>
  <div class="li-narrated-full-screen-loading__track">
    <div class="li-narrated-full-screen-loading__secondary"></div>
    <div class="li-narrated-full-screen-loading__bar"></div>
  </div>
</div>
''',
      treeSanitizer: NodeTreeSanitizer.trusted,
    );

    final titleElement =
        _root.querySelector('.li-narrated-full-screen-loading__title')
            as DivElement?;
    _messageElement =
        _root.querySelector('.li-narrated-full-screen-loading__message')
            as DivElement?;

    titleElement?.text = title;
    _applyCurrentMessage();

    document.body?.append(_root);
    _startMessageRotation();
  }

  void _applyCurrentMessage() {
    if (_messageElement == null || messages.isEmpty) {
      return;
    }

    _messageElement!.text = messages[_currentMessageIndex % messages.length];
  }

  void _startMessageRotation() {
    _messageTimer?.cancel();
    if (messages.length <= 1 || _rotationStopped) {
      return;
    }

    _messageTimer = Timer.periodic(stepDuration, (_) {
      _currentMessageIndex = (_currentMessageIndex + 1) % messages.length;
      _applyCurrentMessage();
    });
  }

  void updateMessage(String message, {bool stopRotation = true}) {
    if (stopRotation) {
      _rotationStopped = true;
      _messageTimer?.cancel();
      _messageTimer = null;
    }

    if (_messageElement == null) {
      return;
    }

    _messageElement!.text = message;
  }

  void hide() {
    _messageTimer?.cancel();
    _messageTimer = null;
    _messageElement = null;
    _rotationStopped = false;
    _currentMessageIndex = 0;
    _root.remove();
    _root = DivElement();
  }
}
