import 'dart:async';
import 'dart:html' as html;

import 'package:ngdart/angular.dart';

import '../../core/li_locale.dart';

/// Declarative Bootstrap/Limitless toast component.
@Component(
  selector: 'li-toast',
  templateUrl: 'toast_component.html',
  styleUrls: ['toast_component.css'],
  directives: [coreDirectives],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiToastComponent implements OnInit, OnDestroy {
  static const Duration _animationDuration = Duration(milliseconds: 150);

  LiToastComponent(this._changeDetectorRef, this._hostElement);

  final ChangeDetectorRef _changeDetectorRef;
  final html.Element _hostElement;
  bool _hovered = false;
  bool _focusWithin = false;

  final StreamController<void> _shownController =
      StreamController<void>.broadcast();
  final StreamController<void> _hiddenController =
      StreamController<void>.broadcast();

  Timer? _autohideTimer;
  Timer? _transitionTimer;
  bool _mounted = false;
  bool _showClass = false;

  @Input()
  String header = '';

  @Input()
  String body = '';

  @Input()
  String helperText = '';

  @Input()
  String badgeText = '';

  @Input()
  String iconClass = '';

  @Input()
  String toastClass = '';

  @Input()
  String headerClass = '';

  @Input()
  String bodyClass = '';

  @Input()
  String automationValue = '';

  @Input()
  String ariaLive = 'polite';

  /// Accessible label of the close button. Empty (the default) uses the
  /// text of [locale] ("Close" / "Fechar").
  @Input()
  String closeButtonAriaLabel = '';

  /// Language of the texts written for screen readers; `en*` selects
  /// English, anything else Brazilian Portuguese. Blank follows
  /// `LiLocale.defaultLocale`.
  @Input()
  String locale = 'pt_BR';

  @Input()
  int delay = 5000;

  @Input()
  bool animation = true;

  @Input()
  bool autohide = true;

  @Input()
  bool dismissible = true;

  /// Whether the auto-hide timer stops while the pointer is over the toast
  /// (WCAG 2.2.1). The timer always stops while the focus is inside it.
  @Input()
  bool pauseOnHover = true;

  @Input()
  bool rounded = false;

  @Input()
  bool startOpen = true;

  @Output()
  Stream<void> get shown => _shownController.stream;

  @Output()
  Stream<void> get hidden => _hiddenController.stream;

  /// `alert` for an assertive toast, `status` for a polite one, none when
  /// [ariaLive] is `off`, so the role never contradicts `aria-live`.
  String? get resolvedRole {
    switch (resolvedAriaLive) {
      case 'assertive':
        return 'alert';
      case 'off':
        return null;
      default:
        return 'status';
    }
  }

  /// [ariaLive] normalized to `polite`, `assertive` or `off`.
  String get resolvedAriaLive {
    final value = ariaLive.trim().toLowerCase();
    return value == 'assertive' || value == 'off' ? value : 'polite';
  }

  /// The label of the close button, see [closeButtonAriaLabel].
  String get resolvedCloseButtonAriaLabel {
    final custom = closeButtonAriaLabel.trim();
    return custom.isNotEmpty ? custom : LiA11yTexts.of(locale).close;
  }

  bool get isMounted => _mounted;
  bool get isOpen => _mounted;
  bool get hasHeader => hasHeaderChrome;
  bool get hasBody => body.trim().isNotEmpty;
  bool get hasHeaderChrome =>
      helperText.trim().isNotEmpty ||
      badgeText.trim().isNotEmpty ||
      iconClass.trim().isNotEmpty ||
      header.trim().isNotEmpty;
  bool get hasIcon => iconClass.trim().isNotEmpty;
  bool get hasBadge => badgeText.trim().isNotEmpty;
  bool get hasHelperText => helperText.trim().isNotEmpty;
  bool get usesLightText =>
      toastClass.contains('text-white') || headerClass.contains('text-white');
  bool get useSolidHeaderChrome =>
      headerClass.trim().isEmpty && toastClass.contains('text-white');

  String get resolvedToastClasses => _joinClasses(<String>[
        'toast',
        animation ? 'fade' : '',
        _showClass ? 'show' : '',
        rounded ? 'rounded-pill' : '',
        toastClass,
      ]);

  String get resolvedHeaderClasses => _joinClasses(<String>[
        'toast-header',
        useSolidHeaderChrome ? 'bg-black bg-opacity-10 text-white' : '',
        headerClass,
      ]);

  String get resolvedBodyClasses => _joinClasses(<String>[
        'toast-body',
        bodyClass,
      ]);

  String get resolvedIconClasses => _joinClasses(<String>[
        iconClass,
        'me-2',
      ]);

  String get resolvedBadgeClasses => _joinClasses(<String>[
        'badge',
        usesLightText
            ? 'bg-black bg-opacity-20 text-white'
            : 'bg-primary text-white',
        'me-2',
      ]);

  String get resolvedHelperTextClasses => _joinClasses(<String>[
        usesLightText ? 'text-white text-opacity-75' : 'text-muted',
        'me-2',
      ]);

  String get resolvedCloseButtonClasses => _joinClasses(<String>[
        'btn-close',
        usesLightText ? 'btn-close-white' : '',
      ]);

  @override
  void ngOnInit() {
    if (startOpen) {
      show();
    }
  }

  @HostListener('mouseenter')
  void onMouseEnter() {
    if (pauseOnHover) {
      _hovered = true;
      _cancelAutohideTimer();
    }
  }

  @HostListener('mouseleave')
  void onMouseLeave() {
    if (!_hovered) {
      return;
    }
    _hovered = false;
    if (isOpen && !_focusWithin) {
      _scheduleAutohide();
    }
  }

  /// The timer stops while the keyboard focus is inside the toast.
  @HostListener('focusin')
  void onFocusIn() {
    _focusWithin = true;
    _cancelAutohideTimer();
  }

  @HostListener('focusout', [r'$event'])
  void onFocusOut(html.Event event) {
    final next = event is html.FocusEvent ? event.relatedTarget : null;
    if (next is html.Node && _hostElement.contains(next)) {
      return;
    }
    _focusWithin = false;
    if (isOpen && !_hovered) {
      _scheduleAutohide();
    }
  }

  void show() {
    _cancelTransitionTimer();
    _cancelAutohideTimer();

    if (_mounted) {
      _scheduleAutohide();
      return;
    }

    _mounted = true;
    _showClass = false;

    if (!animation) {
      _showClass = true;
      _changeDetectorRef.markForCheck();
      _shownController.add(null);
      _scheduleAutohide();
      return;
    }

    Future<void>.microtask(() {
      if (!_mounted) {
        return;
      }
      _showClass = true;
      _changeDetectorRef.markForCheck();
    });

    _transitionTimer = Timer(_animationDuration, () {
      if (_mounted) {
        _changeDetectorRef.markForCheck();
        _shownController.add(null);
        _scheduleAutohide();
      }
    });
  }

  void hide() {
    if (!_mounted) {
      return;
    }

    _cancelAutohideTimer();
    _cancelTransitionTimer();

    if (!animation) {
      _showClass = false;
      _mounted = false;
      _changeDetectorRef.markForCheck();
      _hiddenController.add(null);
      return;
    }

    _showClass = false;
    _changeDetectorRef.markForCheck();
    _transitionTimer = Timer(_animationDuration, () {
      _mounted = false;
      _changeDetectorRef.markForCheck();
      _hiddenController.add(null);
    });
  }

  String _joinClasses(List<String> values) {
    return values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');
  }

  void _scheduleAutohide() {
    if (!autohide || delay <= 0 || _hovered || _focusWithin) {
      return;
    }
    _cancelAutohideTimer();

    _autohideTimer = Timer(Duration(milliseconds: delay), hide);
  }

  void _cancelAutohideTimer() {
    _autohideTimer?.cancel();
    _autohideTimer = null;
  }

  void _cancelTransitionTimer() {
    _transitionTimer?.cancel();
    _transitionTimer = null;
  }

  @override
  void ngOnDestroy() {
    _cancelAutohideTimer();
    _cancelTransitionTimer();
    _shownController.close();
    _hiddenController.close();
  }
}
