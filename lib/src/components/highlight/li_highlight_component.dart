import 'package:ngdart/angular.dart';

import '../../core/li_locale.dart';
import '../../core/tiny_highlight.dart';

@Component(
  selector: 'li-highlight',
  changeDetection: ChangeDetectionStrategy.onPush,
  encapsulation: ViewEncapsulation.none,
  template: '''
    <div class="li-highlight-container"
        [attr.tabindex]="'0'"
        [attr.role]="'region'"
        [attr.aria-label]="resolvedAriaLabel">
      <pre><code [innerHtml]="highlightedCode"></code></pre>
    </div>
  ''',
  styles: [
    '''
    .li-highlight-container {
      background-color: #282c34;
      border-radius: 6px;
      padding: 16px;
      overflow-x: auto;
      font-family: 'Fira Code', 'Courier New', Courier, monospace;
      font-size: 14px;
      line-height: 1.5;
    }

    .li-highlight-container:focus-visible {
      outline: 2px solid var(--focus-ring-color, #61afef);
      outline-offset: 2px;
    }

    .li-highlight-container pre {
      margin: 0;
      color: #abb2bf;
    }

    .li-highlight-container code {
      display: block;
      padding: 0;
      margin: 0;
      border-radius: 0;
      background: transparent;
      color: #abb2bf;
      font-family: inherit;
      font-size: inherit;
      white-space: pre;
      word-break: normal;
      overflow-wrap: normal;
    }

    .li-highlight-container code span {
      background: transparent;
    }

    .th-keyword { color: #c678dd; }
    .th-type    { color: #e5c07b; }
    .th-string  { color: #98c379; }
    .th-number  { color: #d19a66; }
    .th-comment { color: #9198a4; font-style: italic; }
    .th-tag     { color: #e5737c; }
    .th-attr    { color: #d19a66; }
    .th-prop    { color: #56b6c2; }
    '''
  ],
)
class LiHighlightComponent {
  String _code = '';
  String _language = 'dart';
  String highlightedCode = '';

  /// Language of the name read by screen readers (`en` or `pt_BR`).
  @Input()
  String locale = 'pt_BR';

  /// Accessible name of the scrollable code region. Empty (the default)
  /// uses "Código `language`"/"`language` code" from [locale].
  @Input()
  String ariaLabel = '';

  /// The name of the region: the code block scrolls sideways and takes the
  /// focus (so the keyboard can scroll it, WCAG 2.1.1), and a focusable
  /// region needs a name.
  String get resolvedAriaLabel {
    final own = ariaLabel.trim();
    if (own.isNotEmpty) {
      return own;
    }
    return LiLocale.isEnglish(locale) ? '$_language code' : 'Código $_language';
  }

  @Input()
  set code(String value) {
    if (_code == value) {
      return;
    }

    _code = value;
    _refreshHighlight();
  }

  String get code => _code;

  @Input()
  set language(String value) {
    final normalizedValue = value.isEmpty ? 'dart' : value;
    if (_language == normalizedValue) {
      return;
    }

    _language = normalizedValue;
    _refreshHighlight();
  }

  String get language => _language;

  void _refreshHighlight() {
    if (_code.isEmpty) {
      highlightedCode = '';
      return;
    }

    highlightedCode = TinyHighlight.highlight(_code, _language);
  }
}
