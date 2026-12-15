import 'dart:html' as html;

import 'package:ngdart/angular.dart';

import 'accordion_item_directive.dart';

/// Declarative accordion header wrapper.
@Directive(selector: '[liAccordionHeader]')
class LiAccordionHeaderHostDirective {
  LiAccordionHeaderHostDirective(this._host, [@Optional() this.item]);

  final html.Element _host;
  final LiAccordionItemDirective? item;

  /// Heading level announced when the host is not a native `h1`–`h6`
  /// (`role="heading"` requires `aria-level`). Defaults to 2, the level of
  /// the `h2.accordion-header` used by the component accordion. A native
  /// heading keeps its own level unless this is set.
  @Input()
  int? ariaLevel;

  @HostBinding('attr.aria-level')
  String? get hostAriaLevel {
    final level = ariaLevel;
    if (level != null) {
      return level.toString();
    }
    return _host is html.HeadingElement ? null : '2';
  }

  @HostBinding('class.accordion-header')
  bool hostAccordionHeaderClass = true;

  @HostBinding('attr.role')
  String role = 'heading';

  @HostBinding('attr.data-label')
  String get dataLabel => 'li_accordion_header';

  @HostBinding('attr.data-value')
  String get dataValue => item?.id ?? '';

  @HostBinding('attr.data-open')
  String get dataOpen => item == null || item!.collapsed ? 'false' : 'true';
}
