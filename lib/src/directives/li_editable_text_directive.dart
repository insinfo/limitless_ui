import 'dart:async';
import 'dart:html' as html;

import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart'
    show ChangeFunction, ControlValueAccessor, TouchFunction, ngValueAccessor;

const liEditableTextValueAccessor = ExistingProvider.forToken(
  ngValueAccessor,
  LiEditableTextDirective,
);

/// Turns an element into editable text and optionally binds it to AngularDart
/// forms as a [ControlValueAccessor].
///
/// While editable the element is exposed as `role="textbox"` (unless it has a
/// role of its own), with `aria-multiline` following
/// [liEditableTextSubmitOnEnter] and `aria-disabled` when the form control is
/// disabled. [liEditableTextMaxLength] only refuses new characters: Tab,
/// Escape and Ctrl/Cmd/Alt shortcuts keep working at the limit.
@Directive(
  selector: '[liEditableText]',
  providers: [liEditableTextValueAccessor],
)
class LiEditableTextDirective
    implements AfterChanges, OnDestroy, ControlValueAccessor<String?> {
  LiEditableTextDirective(this._element) {
    _inputSubscription = _element.onInput.listen((_) => _emitValue());
    _focusSubscription = _element.onFocus.listen((_) {
      _valueAtFocus = _element.innerText;
    });
    _blurSubscription = _element.onBlur.listen((_) {
      onTouched();
      if (liEditableTextSubmitOnBlur) {
        _submit();
      }
    });
    _keydownSubscription = _element.onKeyDown.listen(_handleKeyDown);
  }

  final html.Element _element;
  StreamSubscription<html.Event>? _inputSubscription;
  StreamSubscription<html.Event>? _blurSubscription;
  StreamSubscription<html.Event>? _focusSubscription;
  final _cancelController = StreamController<void>.broadcast(sync: true);

  /// The text when the element got the focus, restored by Escape when
  /// [liEditableTextCancelOnEscape] is on.
  String? _valueAtFocus;

  /// Whether the directive set the `role` itself (so it may remove it).
  bool _ownsRole = false;
  StreamSubscription<html.KeyboardEvent>? _keydownSubscription;
  final _submitController = StreamController<String>.broadcast(sync: true);

  bool _disabled = false;
  String _value = '';

  /// Enables or disables editing.
  @Input('liEditableText')
  bool liEditableText = true;

  /// Maximum accepted text length. `null` means no limit.
  @Input()
  int? liEditableTextMaxLength;

  /// Trims text before notifying the form model and submit output.
  @Input()
  bool liEditableTextTrim = false;

  /// Emits submit and prevents a newline when Enter is pressed.
  @Input()
  bool liEditableTextSubmitOnEnter = true;

  /// Emits submit and prevents the default action when Escape is pressed.
  ///
  /// Ignored when [liEditableTextCancelOnEscape] is on.
  @Input()
  bool liEditableTextSubmitOnEscape = true;

  /// Escape discards the edit: the text goes back to what it was when the
  /// element got the focus and [liEditableTextCancel] fires, without a
  /// submit. This is what keyboard and screen reader users expect from
  /// Escape; it is off by default to keep the original submit behavior.
  @Input()
  bool liEditableTextCancelOnEscape = false;

  /// Emits when Escape discards the edit, see [liEditableTextCancelOnEscape].
  @Output('liEditableTextCancel')
  Stream<void> get liEditableTextCancel => _cancelController.stream;

  /// Emits submit when the element loses focus.
  @Input()
  bool liEditableTextSubmitOnBlur = false;

  /// Emits the current value when a configured submit interaction happens.
  @Output('liEditableTextSubmit')
  Stream<String> get liEditableTextSubmit => _submitController.stream;

  ChangeFunction<String?> onChange = (String? _, {String? rawValue}) {};
  TouchFunction onTouched = () {};

  @override
  void ngAfterChanges() {
    _syncEditableState();
  }

  @override
  void writeValue(String? value) {
    _value = value ?? '';
    if (_element.innerText != _value) {
      _element.innerText = _value;
    }
    _syncEditableState();
  }

  @override
  void registerOnChange(ChangeFunction<String?> fn) {
    onChange = fn;
  }

  @override
  void registerOnTouched(TouchFunction fn) {
    onTouched = fn;
  }

  @override
  void onDisabledChanged(bool isDisabled) {
    _disabled = isDisabled;
    _syncEditableState();
  }

  void _handleKeyDown(html.KeyboardEvent event) {
    final code = event.keyCode;
    final key = event.key ?? '';
    final isEnter = key == 'Enter' || code == html.KeyCode.ENTER;
    final isEscape = key == 'Escape' || key == 'Esc' || code == html.KeyCode.ESC;
    if (liEditableTextSubmitOnEnter && isEnter) {
      event.preventDefault();
      _submit();
      return;
    }
    if (isEscape && liEditableTextCancelOnEscape) {
      event.preventDefault();
      _cancel();
      return;
    }
    if (liEditableTextSubmitOnEscape && isEscape) {
      event.preventDefault();
      _submit();
      return;
    }

    final maxLength = liEditableTextMaxLength;
    if (maxLength == null || _currentValue().length < maxLength) {
      return;
    }
    // Only keys that insert text are refused at the limit. Tab (leaving the
    // field), Escape, arrows, deletion and Ctrl/Cmd/Alt shortcuts pass.
    if (event.ctrlKey || event.metaKey || event.altKey) return;
    final insertsText = key.isNotEmpty
        ? (key.length == 1 || isEnter)
        : _legacyInsertsText(code);
    if (insertsText && !_hasSelectedText()) {
      event.preventDefault();
    }
  }

  /// Fallback for events without `key`: everything except navigation,
  /// deletion and Tab inserts text.
  bool _legacyInsertsText(int code) {
    const passKeys = <int>{
      html.KeyCode.BACKSPACE,
      html.KeyCode.DELETE,
      html.KeyCode.LEFT,
      html.KeyCode.RIGHT,
      html.KeyCode.UP,
      html.KeyCode.DOWN,
      html.KeyCode.HOME,
      html.KeyCode.END,
      html.KeyCode.TAB,
      html.KeyCode.ESC,
      html.KeyCode.SHIFT,
      html.KeyCode.PAGE_UP,
      html.KeyCode.PAGE_DOWN,
    };
    return !passKeys.contains(code);
  }

  void _cancel() {
    final original = _valueAtFocus ?? _value;
    if (_element.innerText != original) {
      _element.innerText = original;
    }
    _emitValue();
    _cancelController.add(null);
  }

  void _emitValue() {
    final value = _currentValue();
    _value = value;
    onChange(value, rawValue: value);
  }

  void _submit() {
    _emitValue();
    _submitController.add(_value);
  }

  String _currentValue() {
    final text = _element.innerText;
    return liEditableTextTrim ? text.trim() : text;
  }

  bool _hasSelectedText() {
    final selection = html.window.getSelection();
    return selection != null &&
        selection.toString().isNotEmpty &&
        selection.anchorNode?.parentNode == _element;
  }

  void _syncEditableState() {
    if (liEditableText && !_disabled) {
      _element.setAttribute('contenteditable', 'true');
    } else {
      _element.attributes.remove('contenteditable');
    }

    // A textbox while it can be edited (or is a disabled form field); plain
    // text otherwise.
    final exposeAsTextbox = liEditableText;
    if (exposeAsTextbox) {
      if (_ownsRole || _element.getAttribute('role') == null) {
        _element.setAttribute('role', 'textbox');
        _ownsRole = true;
      }
      _element.setAttribute(
          'aria-multiline', liEditableTextSubmitOnEnter ? 'false' : 'true');
      if (_disabled) {
        _element.setAttribute('aria-disabled', 'true');
      } else {
        _element.attributes.remove('aria-disabled');
      }
    } else {
      if (_ownsRole) {
        _element.attributes.remove('role');
        _ownsRole = false;
      }
      _element.attributes
        ..remove('aria-multiline')
        ..remove('aria-disabled');
    }
  }

  @override
  void ngOnDestroy() {
    _inputSubscription?.cancel();
    _blurSubscription?.cancel();
    _focusSubscription?.cancel();
    _keydownSubscription?.cancel();
    _submitController.close();
    _cancelController.close();
  }
}
