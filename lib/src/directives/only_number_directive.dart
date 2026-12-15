// ignore_for_file: unnecessary_cast

import 'dart:async';
import 'dart:html';
import 'package:ngdart/angular.dart';

/// Restricts keyboard and paste input to numeric characters only.
///
/// [liOnlyNumber] is read on every key and paste, so binding it to `false`
/// (or toggling it) turns the restriction off. A pasted value keeps its
/// digits instead of being refused whole, so a formatted CPF, CNPJ or phone
/// number (`123.456.789-09`) can be pasted. While enabled, the input gets
/// `inputmode="numeric"` (unless it has one), which brings up the numeric
/// keyboard on mobile devices.
///
/// Example:
/// ```html
/// <input [liOnlyNumber]="true" name="phone" type="text">
/// ```
@Directive(selector: '[liOnlyNumber]')
class LiOnlyNumberDirective implements OnDestroy {
  late InputElement inputElement;
  final Element _el;
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  /// Whether `inputmode` was set by the directive (so it may remove it).
  bool _ownsInputMode = false;

  bool _liOnlyNumber = true;

  @Input('liOnlyNumber')
  set liOnlyNumber(bool value) {
    _liOnlyNumber = value;
    _syncInputMode();
  }

  bool get liOnlyNumber => _liOnlyNumber;

  LiOnlyNumberDirective(this._el) {
    if (_el is! InputElement) {
      throw Exception(
          'LiOnlyNumberDirective has to be applied to an InputElement');
    }
    inputElement = _el as InputElement;
    _syncInputMode();
    _subscriptions
      ..add(inputElement.onKeyPress.listen(onlyNumberKey))
      ..add(inputElement.onPaste.listen(_handlePaste));
  }

  /// Prevents non-digit key presses from reaching the input.
  void onlyNumberKey(KeyboardEvent evt) {
    if (!_liOnlyNumber) return;
    if (evt.ctrlKey || evt.metaKey || evt.altKey) return;
    final key = evt.key ?? '';
    if (key.length == 1) {
      if (!_isDigit(key)) evt.preventDefault();
      return;
    }
    final whichCode = evt.which;
    final asciiCode =
        (whichCode == null || whichCode == 0) ? evt.keyCode : whichCode;
    if (asciiCode > 31 && (asciiCode < 48 || asciiCode > 57)) {
      evt.preventDefault();
    }
  }

  void _handlePaste(ClipboardEvent event) {
    if (!_liOnlyNumber) return;
    final data = event.clipboardData?.getData('text/plain') ?? '';
    if (RegExp(r'^[0-9]*$').hasMatch(data)) return;

    // Keep the digits of a formatted number instead of refusing it whole.
    event.preventDefault();
    final digits = data.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final value = inputElement.value ?? '';
    final start = inputElement.selectionStart ?? value.length;
    final end = inputElement.selectionEnd ?? start;
    inputElement.value =
        value.substring(0, start) + digits + value.substring(end);
    final caret = start + digits.length;
    try {
      inputElement.setSelectionRange(caret, caret);
    } catch (_) {
      // Some input types (number, email) do not support selection.
    }
    inputElement.dispatchEvent(Event('input', canBubble: true));
  }

  bool _isDigit(String char) {
    final code = char.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  void _syncInputMode() {
    final current = _el.getAttribute('inputmode');
    if (_liOnlyNumber) {
      if (current == null) {
        _el.setAttribute('inputmode', 'numeric');
        _ownsInputMode = true;
      }
    } else if (_ownsInputMode) {
      _el.attributes.remove('inputmode');
      _ownsInputMode = false;
    }
  }

  @override
  void ngOnDestroy() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }
}
