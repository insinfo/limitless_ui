import 'dart:html' as html;

import 'package:ngdart/angular.dart';

import 'accordion_item_directive.dart';

/// Custom toggle directive for declarative accordion headers.
///
/// On an element that is not a `<button>` (a `div`, a `span`, a link) the
/// directive adds what a native button would give: `role="button"`, a tab
/// stop, `aria-disabled` and Enter/Space activation.
@Directive(selector: '[liAccordionToggle]')
class LiAccordionToggleDirective {
  LiAccordionToggleDirective(this.item, this._host);

  final LiAccordionItemDirective item;
  final html.Element _host;

  bool get _isNativeButton => _host is html.ButtonElement;

  bool get _isFocusableLink =>
      _host is html.AnchorElement && _host.hasAttribute('href');

  @HostBinding('attr.role')
  String? get role => _isNativeButton ? null : 'button';

  @HostBinding('attr.tabindex')
  String? get tabIndex {
    if (_isNativeButton) {
      return null;
    }
    if (item.disabled) {
      return '-1';
    }
    return _isFocusableLink ? null : '0';
  }

  @HostBinding('attr.aria-disabled')
  String? get ariaDisabled => item.disabled ? 'true' : null;

  @HostBinding('attr.id')
  String get id => item.toggleId;

  @HostBinding('class.collapsed')
  bool get collapsedClass => item.collapsed;

  @HostBinding('attr.aria-controls')
  String get ariaControls => item.collapseId;

  @HostBinding('attr.aria-expanded')
  String get ariaExpanded => (!item.collapsed).toString();

  @HostBinding('attr.data-label')
  String get dataLabel => 'li_accordion_toggle';

  @HostBinding('attr.data-value')
  String get dataValue => item.id;

  @HostBinding('attr.data-open')
  String get dataOpen => item.collapsed ? 'false' : 'true';

  @HostBinding('attr.data-disabled')
  String get dataDisabled => item.disabled ? 'true' : 'false';

  @HostListener('click', ['\$event'])
  void onClick(html.Event event) {
    if (item.disabled) {
      event.preventDefault();
      return;
    }

    item.toggle();
  }

  @HostListener('keydown', ['\$event'])
  void onKeyDown(html.KeyboardEvent event) {
    if (_isNativeButton) {
      return;
    }
    final key = event.key;
    if (key != 'Enter' && key != ' ' && key != 'Spacebar') {
      return;
    }
    event.preventDefault();
    if (!item.disabled) {
      item.toggle();
    }
  }
}
