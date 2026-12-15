import 'dart:async';
import 'dart:html' as html;
import '../../core/overlay_positioning.dart';
import '../../core/overlay_layers.dart';
import '../../core/outside_click.dart';
import '../../core/aria.dart';
import '../../core/li_locale.dart';

/// Lightweight DOM-based popover helper for quick warning messages.
class LiSimplePopover {
  static const _popoverId = 'simple-popover-root';

  /// Closes the popover that is open, if any, with its listeners and the
  /// `aria-describedby` it added to its target.
  static void Function()? _closeCurrent;

  /// Shows a warning popover anchored to [target].
  ///
  /// Accessibility: the popover is an `alert` live region (announced as soon
  /// as it appears) and [target] gets its id in `aria-describedby` while it
  /// is open, keeping any id already there. [title] defaults to "Atenção" /
  /// "Warning" following `LiLocale.defaultLocale`. The countdown stops while
  /// the pointer is over the popover (WCAG 2.2.1); a `null` [timeout] keeps
  /// it open until a click on it, a click outside or Escape.
  static void showWarning(
    html.Element target,
    String message, {
    String? title,
    Duration? timeout = const Duration(seconds: 3),
  }) {
    _showPopover(
      target,
      message,
      title: (title == null || title.trim().isEmpty)
          ? LiA11yTexts.of(LiLocale.defaultLocale).warning
          : title,
      timeout: timeout,
    );
  }

  static void _showPopover(
    html.Element target,
    String message, {
    required String title,
    required Duration? timeout,
  }) {
    _closeCurrent?.call();
    html.document.querySelector('#$_popoverId')?.remove();

    final body = html.document.body;
    if (body == null) {
      return;
    }

    final root = html.DivElement()
      ..id = _popoverId
      ..classes.addAll(['popover', 'show', 'bs-popover-top'])
      ..style.position = 'fixed'
      ..style.margin = '0'
      ..style.maxWidth = '420px'
      // Above whatever is blocking right now — a popover anchored inside a
      // modal or an alert has to be reachable from it. See `LiOverlayLayers`.
      ..style.zIndex = '${LiOverlayStack.resolve(
        referenceElement: target,
        baseZIndex: LiOverlayLayers.anchoredMenu,
      )}'
      ..style.visibility = 'hidden'
      ..setAttribute('role', 'alert')
      ..setAttribute('aria-atomic', 'true');

    final arrow = html.DivElement()
      ..classes.add('popover-arrow')
      ..setAttribute('aria-hidden', 'true');
    final header = html.HeadingElement.h3()
      ..classes.add('popover-header')
      ..text = title;
    final content = html.DivElement()
      ..classes.add('popover-body')
      ..style.whiteSpace = 'pre-line'
      ..text = message;

    root
      ..append(arrow)
      ..append(header)
      ..append(content);
    body.append(root);

    _positionPopover(root, arrow, target);
    root.style.visibility = 'visible';

    StreamSubscription<html.MouseEvent>? clickSub;
    StreamSubscription<html.KeyboardEvent>? keySub;
    Timer? timer;
    var closed = false;
    var hovered = false;

    void close() {
      if (closed) {
        return;
      }
      closed = true;
      if (identical(_closeCurrent, close)) {
        _closeCurrent = null;
      }
      clickSub?.cancel();
      keySub?.cancel();
      timer?.cancel();
      liRemoveDescribedBy(target, _popoverId);
      root.remove();
    }

    void startTimer() {
      timer?.cancel();
      timer = null;
      if (timeout != null && !hovered && !closed) {
        timer = Timer(timeout, close);
      }
    }

    root.onMouseEnter.listen((_) {
      hovered = true;
      timer?.cancel();
    });
    root.onMouseLeave.listen((_) {
      hovered = false;
      startTimer();
    });

    liAddDescribedBy(target, _popoverId);
    _closeCurrent = close;

    root.onClick.listen((event) {
      event.stopPropagation();
      close();
    });

    clickSub = listenOutsideClick((event) {
      final clickTarget = event.target;
      if (clickTarget is html.Element &&
          !root.contains(clickTarget) &&
          !target.contains(clickTarget)) {
        close();
      }
    });

    keySub = html.document.onKeyDown.listen((event) {
      if (event.keyCode == 27 || event.key == 'Escape') {
        close();
      }
    });

    startTimer();
  }

  static void _positionPopover(
    html.DivElement popover,
    html.DivElement arrow,
    html.Element target,
  ) {
    final targetRect = target.getBoundingClientRect();
    final popoverRect = popover.getBoundingClientRect();
    final viewportWidth = html.window.innerWidth ?? 1366;
    final viewportHeight = html.window.innerHeight ?? 768;
    const spacing = 10.0;
    const pagePadding = 8.0;

    final showAbove =
        targetRect.top >= popoverRect.height + spacing + pagePadding;
    final placementClass = showAbove ? 'bs-popover-top' : 'bs-popover-bottom';
    popover.classes
      ..remove('bs-popover-top')
      ..remove('bs-popover-bottom')
      ..add(placementClass);

    var left =
        targetRect.left + (targetRect.width / 2) - (popoverRect.width / 2);
    left = left.clamp(
        pagePadding, viewportWidth - popoverRect.width - pagePadding);

    final top = showAbove
        ? targetRect.top - popoverRect.height - spacing
        : (targetRect.bottom + spacing).clamp(
            pagePadding, viewportHeight - popoverRect.height - pagePadding);

    popover.style
      ..left = '${left}px'
      ..top = '${top}px';

    final arrowLeft = (targetRect.left + (targetRect.width / 2) - left)
        .clamp(16, popoverRect.width - 16);
    arrow.style.left = '${arrowLeft}px';
  }
}
