import 'dart:async';
import 'dart:html' as html;

import 'package:ngdart/angular.dart';

import 'dynamic_tab_directive.dart';
import 'dynamic_tab_header_directive.dart';

/// Directives needed to create a tab-set
const esDynamicTabsDirectives = [
  LiTabxDirective,
  LiTabxHeaderDirective,
  LiTabsComponent
];

@Component(
    selector: 'li-tabsx',
    templateUrl: 'dynamic_tabs.html',
    styleUrls: ['dynamic_tabs.css'],
    directives: [coreDirectives])
class LiTabsComponent implements OnInit, AfterContentInit {
  LiTabsComponent(this._host);

  final html.Element _host;

  /// Tab that holds the tab stop while the user moves through the list with
  /// the arrow keys in [manualActivation] mode; `null` means the active tab.
  LiTabxDirective? _focusedTab;

  /// if `true` tabs will be placed vertically
  bool get vertical => placement == 'left' || placement == 'right';

  bool get usesTabNavigation => type != 'pills';

  @HostBinding('class.d-flex')
  bool get usesFlexLayout => vertical || placementBottom;

  @HostBinding('class.gap-3')
  bool get usesFlexGap => vertical || placementBottom;

  @HostBinding('class.align-items-start')
  bool get alignItemsStart => vertical;

  @HostBinding('class.flex-row')
  bool get placementLeft => placement == 'left';

  @HostBinding('class.flex-row-reverse')
  bool get placementRight => placement == 'right';

  @HostBinding('class.flex-column-reverse')
  bool get placementBottom => placement == 'bottom';

  @HostBinding('class.li-tabsx-active-text-body-color')
  bool get usesBodyColorOnActiveTab => activeTextBodyColor;

  @HostBinding('attr.data-label')
  String get hostDataLabel => 'li_tab';

  @HostBinding('attr.data-value')
  String get hostDataValue => activeTabValue;

  @Input()
  @HostBinding('attr.placement')
  String? placement;

  /// if `true` tabs will be justified
  @Input()
  bool justified = false;

  /// navigation context class: 'tabs', 'highlight', 'underline',
  /// 'overline', 'solid' or 'pills'.
  @Input()
  String? type;

  /// Defers non-active tab body rendering until the tab is opened.
  @Input()
  bool lazyLoad = false;

  /// If `true`, removes inactive tab bodies from the DOM after tab changes.
  @Input()
  bool destroyOnHide = false;

  /// Applies the default padding to the tab content wrapper.
  @Input()
  bool contentPadding = true;

  /// Uses the regular body color for the active tab text instead of the theme accent.
  ///
  /// Useful for underline/highlight variants that should keep emphasis only in the tab indicator.
  @Input()
  bool activeTextBodyColor = false;

  /// When `true`, the arrow keys, Home and End only move the focus between
  /// the tabs, and Enter or Space opens the focused one (APG "manual
  /// activation"). When `false` (default) the tab opens as soon as it gets
  /// the focus.
  @Input()
  bool manualActivation = false;

  /// `vertical` for the tabs placed on the left or right, `null` otherwise.
  String? get ariaOrientation => vertical ? 'vertical' : null;

  /// Roving tabindex: only one tab is in the tab sequence — the focused one
  /// while the user navigates with the keyboard, the active one otherwise.
  String tabIndexFor(LiTabxDirective tab) {
    if (tab.disabled) {
      return '-1';
    }
    final stop = _focusedTab ?? _activeOrFirstEnabled;
    return identical(stop, tab) ? '0' : '-1';
  }

  LiTabxDirective? get _activeOrFirstEnabled {
    for (final tab in tabs) {
      if (tab.active && !tab.disabled) {
        return tab;
      }
    }
    for (final tab in tabs) {
      if (!tab.disabled) {
        return tab;
      }
    }
    return null;
  }

  /// Keyboard support of the tab list: arrows (Left/Right, or Up/Down when
  /// [vertical]), Home and End move between the enabled tabs, wrapping at
  /// the ends; Enter and Space open the focused tab.
  void onTabKeydown(html.KeyboardEvent event, LiTabxDirective tab) {
    final key = event.key ?? '';
    if (key == 'Enter' || key == ' ' || key == 'Spacebar') {
      event.preventDefault();
      _focusedTab = tab;
      activateTab(tab);
      return;
    }

    final enabled = tabs.where((t) => !t.disabled).toList(growable: false);
    if (enabled.isEmpty) {
      return;
    }
    var position = enabled.indexOf(tab);
    if (position < 0) {
      position = 0;
    }

    final previousKey = vertical ? 'ArrowUp' : 'ArrowLeft';
    final nextKey = vertical ? 'ArrowDown' : 'ArrowRight';
    if (key == previousKey) {
      position = (position - 1 + enabled.length) % enabled.length;
    } else if (key == nextKey) {
      position = (position + 1) % enabled.length;
    } else if (key == 'Home') {
      position = 0;
    } else if (key == 'End') {
      position = enabled.length - 1;
    } else {
      return;
    }

    event.preventDefault();
    final target = enabled[position];
    _focusedTab = target;
    if (!manualActivation) {
      activateTab(target);
    }
    _focusTab(target);
  }

  /// Gives the tab stop back to the active tab when the focus leaves the
  /// tab list.
  void onTabListFocusout(html.FocusEvent event) {
    final related = event.relatedTarget;
    final list = event.currentTarget;
    if (related is html.Node && list is html.Element && list.contains(related)) {
      return;
    }
    _focusedTab = null;
  }

  void _focusTab(LiTabxDirective tab) {
    final index = tabs.indexOf(tab);
    if (index < 0) {
      return;
    }
    final links = _host.querySelectorAll(':scope > ul > li > a');
    if (index < links.length) {
      final link = links[index];
      if (link is html.HtmlElement) {
        link.focus();
      }
    }
  }

  /*Map get navTypeMap =>
      {'flex-column': vertical, 'nav-justified': justified, 'nav-tabs': type == 'tabs', 'nav-pills': type == 'pills'};*/

  //Map tabTypeMap(EsTabxDirective tab) => {'active': tab.active, 'disabled': tab.disabled};

  /// List of sub tabs
  @ContentChildren(LiTabxDirective, descendants: false)
  List<LiTabxDirective> tabs = [];

  /// initialize attributes
  @override
  void ngOnInit() {
    type ??= 'tabs';
    placement ??= 'top';
  }

  final _selectCtrl = StreamController<LiTabxDirective>.broadcast();

  /// emits the selected element change
  @Output()
  Stream<LiTabxDirective> get select => _selectCtrl.stream;

  int get activeTabIndex => tabs.indexWhere((tab) => tab.active);

  String get activeTabValue {
    final index = activeTabIndex;
    return index < 0 ? '' : index.toString();
  }

  @override
  void ngAfterContentInit() {
    for (final tab in tabs) {
      tab.tabsx = this;
    }

    activateTab(tabs.firstWhere((tab) => tab.active, orElse: () => tabs[0]));

    //selected element change
    for (final t in tabs) {
      t.select.listen((event) {
        _selectCtrl.add(event);
      });
    }
  }

  /// adds a new tab at the end
  void addTab(LiTabxDirective tab) {
    tabs.add(tab);
    tab.active = tabs.length == 1 && tab.active != false;
  }

  /// removes the specified tab
  void removeTab(LiTabxDirective tab) {
    var index = tabs.indexOf(tab);
    if (index == -1) return;

    // Select a new tab if the tab to be removed is selected and not destroyed
    if (tab.active && tabs.length > 1) {
      // If this is the last tab, select the previous tab. else, the next tab.
      var newActiveIndex = index == tabs.length - 1 ? index - 1 : index + 1;
      tabs[newActiveIndex].active = true;
    }
    tabs.remove(tab);
  }

  void activateTab(LiTabxDirective tab) {
    if (tab.disabled) return;
    _focusedTab = null;

    for (final t in tabs) {
      t.active = t == tab;
    }
  }
}
