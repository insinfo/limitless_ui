import 'dart:async';

import 'dart:html';

import 'package:ngdart/angular.dart';
import '../core/outside_click.dart';

/// Emits `liClickOutside` when the pointer clicks outside the host element.
///
/// Based on
/// https://javascript.plainenglish.io/creating-an-angular-directive-to-detect-clicking-outside-an-object-afd6c07212ef
///
/// Accessibility limitation: only pointer clicks are detected. Leaving the
/// host with the keyboard (Tab moving the focus out, or Escape) emits
/// nothing, so a popup closed only by this directive stays open for keyboard
/// users. Components that close on "outside" must also listen to `focusout`
/// (checking `relatedTarget` against the host) and to Escape.
///
@Directive(selector: '[liClickOutside]')
class LiClickOutsideDirective implements OnDestroy, OnInit {
  Element nativeElement;
  LiClickOutsideDirective(this.nativeElement);

  StreamSubscription? documentClickStreamSubscription;

  StreamController<MouseEvent> liClickOutsideSC =
      StreamController<MouseEvent>();

  @Output('liClickOutside')
  Stream<MouseEvent> get liClickOutside => liClickOutsideSC.stream;

  void onClick(MouseEvent event) {
    final target = event.target;
    if (target is! Node) {
      return;
    }

    var clickedInside = nativeElement.contains(target);
    if (!clickedInside) {
      liClickOutsideSC.add(event);
    }
  }

  @override
  void ngOnDestroy() {
    documentClickStreamSubscription?.cancel();
  }

  @override
  void ngOnInit() {
    documentClickStreamSubscription = listenOutsideClick(onClick);
  }
}
