import 'dart:async';
import 'dart:html' as html;

import 'package:ngdart/angular.dart';

import 'dynamic_tab_header_directive.dart';
import 'dynamic_tabs.dart';

/// Creates a tab which will be inside the [LiTabsComponent]
@Component(
  selector: 'li-tabx',
  template: '''
    <template [ngIf]="shouldRenderBody">
      <ng-content></ng-content>
    </template>
  ''',
  directives: [coreDirectives],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiTabxDirective implements OnInit {
  LiTabxDirective(this._ref, this._host)
      : _generatedId = 'li-tabx-${_nextId++}';

  static int _nextId = 0;

  final ChangeDetectorRef _ref;
  final html.Element _host;
  final String _generatedId;

  @HostBinding('class.tab-pane')
  bool tabPane = true;

  @HostBinding('attr.role')
  String get hostRole => 'tabpanel';

  @HostBinding('attr.aria-labelledby')
  String get hostAriaLabelledBy => tabId;

  /// APG: the panel is a tab stop of its own, so Tab from the tab list lands
  /// on the content even when it has no focusable element.
  @HostBinding('attr.tabindex')
  String get hostTabIndex => '0';

  /// Id of the panel (the host). An `id` set by the application is kept;
  /// otherwise a stable generated one is used.
  String get panelId {
    final own = _host.id;
    return own.isNotEmpty ? own : _generatedId;
  }

  /// Id of the tab (`<a role="tab">`) that controls this panel.
  String get tabId => '$panelId-tab';

  @override
  void ngOnInit() {
    if (_host.id.isEmpty) {
      _host.id = _generatedId;
    }
  }

  @HostBinding('attr.data-label')
  String get hostDataLabel => 'li_tab_panel';

  @HostBinding('attr.data-value')
  String get hostDataValue {
    final index = tabsx?.tabs.indexOf(this) ?? -1;
    return index < 0 ? '' : index.toString();
  }

  @HostBinding('attr.data-open')
  String get hostDataOpen => active ? 'true' : 'false';

  @HostBinding('attr.data-disabled')
  String get hostDataDisabled => disabled ? 'true' : 'false';

  /// provides the injected parent tabset
  LiTabsComponent? tabsx;

  /// if `true` tab can not be activated
  @Input()
  bool disabled = false;

  /// tab header text
  @Input()
  String? header;

  /// Template reference to the heading template
  @ContentChildren(LiTabxHeaderDirective, descendants: false)
  List<LiTabxHeaderDirective> headerTemplates = [];

  LiTabxHeaderDirective? get headerTemplate =>
      headerTemplates.isEmpty ? null : headerTemplates.first;

  final _selectCtrl = StreamController<LiTabxDirective>.broadcast();

  /// emits the selected element change
  @Output()
  Stream<LiTabxDirective> get select => _selectCtrl.stream;

  final _deselectCtrl = StreamController<LiTabxDirective>.broadcast();

  /// emits the deselected element change
  @Output()
  Stream get deselect => _deselectCtrl.stream;

  bool _active = false;
  bool _hasActivatedOnce = false;

  /// if tab is active equals true, or set `true` to activate tab
  @HostBinding('class.active')
  bool get active => _active;

  @HostBinding('class.show')
  bool get show => _active;

  bool get shouldRenderBody {
    if (!resolvedLazyLoad) {
      return true;
    }

    if (_active) {
      return true;
    }

    if (!resolvedDestroyOnHide && _hasActivatedOnce) {
      return true;
    }

    return false;
  }

  bool get resolvedLazyLoad => tabsx?.lazyLoad ?? false;

  bool get resolvedDestroyOnHide => tabsx?.destroyOnHide ?? false;

  /// if tab is active equals true, or set `true` to activate tab
  @Input()
  set active(bool? activeP) {
    activeP ??= true;
    if (_active != activeP) {
      _active = activeP;
      if (_active) {
        _hasActivatedOnce = true;
      }
      //_ref.detectChanges();
      _ref.markForCheck();
    }
    if (activeP) {
      _selectCtrl.add(this);
    } else {
      _deselectCtrl.add(this);
    }
  }
}
