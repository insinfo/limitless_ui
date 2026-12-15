// ignore_for_file: constant_identifier_names

import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import '../../core/overlay_layers.dart';
import '../../core/aria.dart';
import '../../core/li_locale.dart';

enum LiDialogColor { DANGER, PRIMARY, SUCCESS, WARNING, INFO, PINK }

enum LiSimpleDialogInputType { text, textarea }

typedef LiSimpleDialogInputValidator = FutureOr<String?> Function(String value);

class LiSimpleDialogInputConfig {
  const LiSimpleDialogInputConfig({
    this.className,
    this.style,
    this.attributes,
    this.rows,
    this.cols,
    this.minLength,
    this.maxLength,
    this.autocomplete,
  });

  final String? className;
  final Map<String, String>? style;
  final Map<String, String>? attributes;
  final int? rows;
  final int? cols;
  final int? minLength;
  final int? maxLength;
  final String? autocomplete;
}

/// Default visible texts of [LiSimpleDialogComponent], picked by
/// [LiLocale.defaultLocale]. The Portuguese ones are the texts the dialogs
/// always had.
class _LiSimpleDialogTexts {
  const _LiSimpleDialogTexts(this.en);

  final bool en;

  static _LiSimpleDialogTexts get current =>
      _LiSimpleDialogTexts(LiLocale.isEnglish());

  String get alertTitle => en ? 'Alert' : 'Alerta';
  String get detail => en ? 'Details' : 'Detalhe';
  String get confirmTitle => en ? 'Confirm' : 'Confirmar';
  String get cancel => en ? 'Cancel' : 'Cancelar';
  String get yes => en ? 'Yes' : 'Sim';
  String get promptTitle => en ? 'Request information' : 'Solicitar informação';
  String get confirm => en ? 'Confirm' : 'Confirmar';
}

class LiSimpleDialogComponent {
  static int _nextId = 0;

  /// Kept `const` because it is the default value of a parameter, which Dart
  /// requires to be constant. The layer that actually moves is
  /// [LiOverlayLayers.dialog]; pass `zIndex: LiOverlayLayers.dialog` to follow
  /// an application that shifted the scale.
  static const int defaultZIndex = 2000;

  static String getColor(LiDialogColor dialogColor) {
    var headerColor = '';
    switch (dialogColor) {
      case LiDialogColor.PRIMARY:
        headerColor = 'primary';
        break;
      case LiDialogColor.SUCCESS:
        headerColor = 'success';
        break;
      case LiDialogColor.DANGER:
        headerColor = 'danger';
        break;
      case LiDialogColor.WARNING:
        headerColor = 'warning';
        break;
      case LiDialogColor.INFO:
        headerColor = 'info';
        break;
      case LiDialogColor.PINK:
        headerColor = 'pink';
        break;
    }
    return headerColor;
  }

  static int _backdropZIndex(int zIndex) => zIndex <= 0 ? 0 : zIndex - 1;

  static void showFullScreenDialog(String content,
      {int zIndex = defaultZIndex}) {
    var template = '''
    <div style="width: 100%;height: 100%;display: block; 
    position: fixed;top: 0;left: 0;z-index:$zIndex;background: rgba(255, 255, 255, 0.5);">
    $content
    </div>
     ''';
    // ignore: omit_local_variable_types
    html.DivElement root = html.DivElement();
    html.document.querySelector('body')?.append(root);
    // ignore: unsafe_html
    root.setInnerHtml(template, treeSanitizer: html.NodeTreeSanitizer.trusted);
  }

  static void showFullScreenAlert(String message,
      {String backgroundColor = '#de589d', int zIndex = defaultZIndex}) {
    var template = '''
    <div style="width: 100%;height: 100%;display: block; 
        position: fixed;top: 0;left: 0;z-index:$zIndex;background: rgba(255, 255, 255, 0.5);">
        <div style="display:flex;align-items:center;justify-content:center;width: 100%;height: 100%;">
            <h1 style="width:50%;height:77px;text-align:center;background:$backgroundColor;color:#fff;padding:20px;">$message</h1>
        </div>
    </div>
     ''';
    html.document.querySelector('.FullScreenAlert')?.remove();
    // ignore: omit_local_variable_types
    html.DivElement root = html.DivElement();
    root.classes.add('FullScreenAlert');
    html.document.querySelector('body')?.append(root);
    // ignore: unsafe_html
    root.setInnerHtml(template, treeSanitizer: html.NodeTreeSanitizer.trusted);
  }

  static void showAlert(
    String message, {
    String? subMessage,
    String? title,
    String? detailLabel,
    LiDialogColor dialogColor = LiDialogColor.PRIMARY,
    Function? okAction,
    int zIndex = defaultZIndex,
  }) {
    final texts = _LiSimpleDialogTexts.current;
    title ??= texts.alertTitle;
    detailLabel ??= texts.detail;
    final backdropZIndex = _backdropZIndex(zIndex);
    final template = '''
      <div class="modal fade show li-simple-dialog__modal" tabindex="-1" style="padding-left: 0px; display: block;overflow: auto;z-index:$zIndex;" aria-modal="true" data-li-simple-dialog="true" data-label="li_sd_modal" data-value="alert" data-open="true">
        <div class="modal-dialog" data-label="li_sd_dialog" data-value="alert">
            <div class="modal-content" data-label="li_sd_content" data-value="alert">
                <div class="modal-header bg-${getColor(dialogColor)} text-white border-0" data-label="li_sd_header" data-value="alert">
                  <h6 class="modal-title" data-label="li_sd_title" data-value="alert">$title</h6>
                  <!--<button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>-->
							  </div>
                <div class="modal-body" data-label="li_sd_body" data-value="alert">
                    $message                   
                </div>
                <div class="modal-footer" data-label="li_sd_footer" data-value="alert">
                    <button type="button" class="BtnOk btn btn-primary" data-bs-dismiss="modal" data-label="li_sd_confirm" data-value="alert">OK</button>
                </div>
            </div>
        </div>
    </div>
        <div class="modal-backdrop fade show li-simple-dialog__backdrop" style="z-index:$backdropZIndex;" data-label="li_sd_backdrop" data-value="alert" data-open="true"></div>
    ''';
    var root = html.DivElement();
    root.classes.add('li-simple-dialog-root');
    root
      ..setAttribute('data-label', 'li_sd_root')
      ..setAttribute('data-value', 'alert')
      ..setAttribute('data-open', 'true');
    html.document.querySelector('body')?.append(root);
    // ignore: unsafe_html
    root.setInnerHtml(template, treeSanitizer: html.NodeTreeSanitizer.trusted);
    final idBase = 'li-simple-dialog-${_nextId++}';
    if (subMessage != null) {
      // A real button, reachable by Tab, that says whether the detail is
      // open; it used to be a clickable div around a link with no href.
      final detailId = '$idBase-detail';
      final btnEle = html.ButtonElement()
        ..type = 'button'
        ..classes.addAll(<String>[
          'btn',
          'btn-link',
          'p-0',
          'text-muted',
          'text-decoration-none',
          'li-simple-dialog__detail-toggle',
        ])
        ..setAttribute('data-label', 'li_sd_detail_toggle')
        ..setAttribute('data-value', 'alert')
        ..setAttribute('aria-expanded', 'false')
        ..setAttribute('aria-controls', detailId);
      btnEle.style
        ..marginTop = '15px'
        ..marginBottom = '5px';
      btnEle
        ..append(html.SpanElement()..text = detailLabel)
        ..append(html.SpanElement()
          ..classes.addAll(<String>['dropdown-toggle', 'ms-1'])
          ..setAttribute('aria-hidden', 'true'));
      final wrapper = html.DivElement()..append(btnEle);
      root.querySelector('.modal-body')?.append(wrapper);

      final container = html.DivElement()
        ..id = detailId
        ..classes.add('modal-detail')
        ..setAttribute('data-label', 'li_sd_detail')
        ..setAttribute('data-value', 'alert');
      root.querySelector('.modal-body')?.append(container);

      btnEle.onClick.listen((_) {
        final open = container.style.display == 'none';
        container.style.display = open ? 'block' : 'none';
        btnEle.setAttribute('aria-expanded', open ? 'true' : 'false');
      });

      container.style.overflow = 'hidden';
      container.style.display = 'none';
      container.innerHtml = subMessage;
    }

    late final void Function() closeDialog;
    void ok() {
      if (okAction != null) {
        okAction();
      }
      closeDialog();
    }

    closeDialog = _wireDialog(
      root,
      idBase: idBase,
      role: 'alertdialog',
      describeWithBody: true,
      onEscape: ok,
    );
    root.querySelector('button.BtnOk')?.onClick.listen((e) => ok());

    Future.delayed(Duration(milliseconds: 40), () {
      (root.querySelector('button.BtnOk') as html.HtmlElement?)?.focus();
    });
  }

  /// Gives the dialog in [root] its accessible name and description, a role,
  /// a focus trap and Escape, and returns the function that closes it and
  /// gives the focus back to the element focused before it opened.
  static void Function() _wireDialog(
    html.Element root, {
    required String idBase,
    required String role,
    required bool describeWithBody,
    required void Function() onEscape,
  }) {
    final previousFocus = html.document.activeElement;
    final modal = root.querySelector('.modal');
    final title = root.querySelector('.modal-title');
    final body = root.querySelector('.modal-body');
    title?.id = '$idBase-title';
    modal?.setAttribute('role', role);
    if (title != null) {
      modal?.setAttribute('aria-labelledby', '$idBase-title');
    }
    if (describeWithBody && body != null) {
      body.id = '$idBase-body';
      modal?.setAttribute('aria-describedby', '$idBase-body');
    }

    var closed = false;
    StreamSubscription<html.KeyboardEvent>? keySub;
    void close() {
      if (closed) return;
      closed = true;
      keySub?.cancel();
      root.remove();
      if (previousFocus is html.HtmlElement &&
          previousFocus.isConnected == true &&
          previousFocus != html.document.body) {
        previousFocus.focus();
      }
    }

    keySub = root.onKeyDown.listen((event) {
      if (event.key == 'Escape' || event.keyCode == 27) {
        event.preventDefault();
        event.stopPropagation();
        onEscape();
        return;
      }
      if (event.key != 'Tab' || modal == null) {
        return;
      }
      final tabbables = liTabbableElements(modal);
      if (tabbables.isEmpty) {
        event.preventDefault();
        return;
      }
      final active = html.document.activeElement;
      final index = active == null ? -1 : tabbables.indexOf(active);
      if (event.shiftKey && index <= 0) {
        event.preventDefault();
        (tabbables.last as html.HtmlElement).focus();
      } else if (!event.shiftKey &&
          (index == -1 || index == tabbables.length - 1)) {
        event.preventDefault();
        (tabbables.first as html.HtmlElement).focus();
      }
    });
    return close;
  }

  static Future<bool> showConfirm(String message,
      {String? subMessage,
      String? title,
      String? cancelButtonText,
      Function? cancelAction,
      String? confirmButtonText,
      Function? confirmAction,
      LiDialogColor dialogColor = LiDialogColor.DANGER,
      int zIndex = defaultZIndex}) {
    final texts = _LiSimpleDialogTexts.current;
    title ??= texts.confirmTitle;
    cancelButtonText ??= texts.cancel;
    confirmButtonText ??= texts.yes;
    // var uuid = Uuid();
    // final idModal = uuid.v1();
    final comp = Completer<bool>();
    final backdropZIndex = _backdropZIndex(zIndex);
    final template = '''
      <div class="modal fade show li-simple-dialog__modal" tabindex="-1" style="padding-left: 0px; display: block;overflow: auto;z-index:$zIndex;" aria-modal="true" data-li-simple-dialog="true" data-label="li_sd_modal" data-value="confirm" data-open="true">
        <div class="modal-dialog" data-label="li_sd_dialog" data-value="confirm">
            <div class="modal-content" data-label="li_sd_content" data-value="confirm">
                <div class="modal-header bg-${getColor(dialogColor)} text-white border-0" data-label="li_sd_header" data-value="confirm">
                  <h6 class="modal-title" data-label="li_sd_title" data-value="confirm">$title</h6>
                  <!--<button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>-->
							  </div>
                <div class="modal-body" data-label="li_sd_body" data-value="confirm">
                    $message
                    ${subMessage != null ? '<div class="mt-2 text-muted">$subMessage</div>' : ''}                   
                </div>
                <div class="modal-footer" data-label="li_sd_footer" data-value="confirm">
                  <button data-bb-handler="cancel" type="button" class="BtnCancel btn btn-primary" data-label="li_sd_cancel" data-value="confirm">$cancelButtonText</button>
                  <button data-bb-handler="confirm" type="button" class="BtnOk btn btn-danger" data-label="li_sd_confirm" data-value="confirm">$confirmButtonText</button>
               </div>
            </div>
        </div>
    </div>
        <div class="modal-backdrop fade show li-simple-dialog__backdrop" style="z-index:$backdropZIndex;" data-label="li_sd_backdrop" data-value="confirm" data-open="true"></div>
    ''';
    final root = html.DivElement();
    root.classes.add('li-simple-dialog-root');
    root
      ..setAttribute('data-label', 'li_sd_root')
      ..setAttribute('data-value', 'confirm')
      ..setAttribute('data-open', 'true');
    html.document.querySelector('body')?.append(root);
    // ignore: unsafe_html
    root.setInnerHtml(template, treeSanitizer: html.NodeTreeSanitizer.trusted);
    late final void Function() closeDialog;
    void cancel() {
      if (cancelAction != null) {
        cancelAction();
      }
      closeDialog();
      if (!comp.isCompleted) {
        comp.complete(false);
      }
    }

    closeDialog = _wireDialog(
      root,
      idBase: 'li-simple-dialog-${_nextId++}',
      role: 'alertdialog',
      describeWithBody: true,
      onEscape: cancel,
    );
    root.querySelector('button.BtnCancel')?.onClick.listen((e) => cancel());
    root.querySelector('button.BtnOk')?.onClick.listen((e) {
      if (confirmAction != null) {
        confirmAction();
      }
      closeDialog();
      if (!comp.isCompleted) {
        comp.complete(true);
      }
    });

    // The least destructive choice takes the focus (APG alert dialog).
    Future.delayed(Duration(milliseconds: 40), () {
      (root.querySelector('button.BtnCancel') as html.HtmlElement?)?.focus();
    });

    return comp.future;
  }

  static Future<String?> showPrompt(
    String message, {
    String? subMessage,
    String? title,
    String? cancelButtonText,
    Function? cancelAction,
    String? confirmButtonText,
    Function(String value)? confirmAction,
    LiDialogColor dialogColor = LiDialogColor.PRIMARY,
    LiSimpleDialogInputType inputType = LiSimpleDialogInputType.text,
    String? inputLabel,
    String? inputPlaceholder,
    String inputValue = '',
    LiSimpleDialogInputConfig? inputConfig,
    LiSimpleDialogInputValidator? inputValidator,
    int zIndex = defaultZIndex,
  }) {
    final texts = _LiSimpleDialogTexts.current;
    title ??= texts.promptTitle;
    cancelButtonText ??= texts.cancel;
    confirmButtonText ??= texts.confirm;
    final comp = Completer<String?>();
    final backdropZIndex = _backdropZIndex(zIndex);
    final idBase = 'li-simple-dialog-${_nextId++}';
    final inputId =
        'li-simple-dialog-input-${DateTime.now().microsecondsSinceEpoch}';
    final messageId = '$idBase-message';
    final validationId = '$idBase-validation';
    final escapedTitle = _escapeHtml(title);
    final escapedMessage = _escapeHtml(message);
    final escapedSubMessage =
        subMessage == null ? null : _escapeHtml(subMessage);
    final escapedInputLabel =
        inputLabel == null ? null : _escapeHtml(inputLabel);
    final escapedCancelButtonText = _escapeHtml(cancelButtonText);
    final escapedConfirmButtonText = _escapeHtml(confirmButtonText);
    final template = '''
      <div class="modal fade show li-simple-dialog__modal" tabindex="-1" style="padding-left: 0px; display: block;overflow: auto;z-index:$zIndex;" aria-modal="true" data-li-simple-dialog="true" data-label="li_sd_modal" data-value="prompt" data-open="true">
        <div class="modal-dialog" data-label="li_sd_dialog" data-value="prompt">
            <div class="modal-content" data-label="li_sd_content" data-value="prompt">
                <div class="modal-header bg-${getColor(dialogColor)} text-white border-0" data-label="li_sd_header" data-value="prompt">
                  <h6 class="modal-title" data-label="li_sd_title" data-value="prompt">$escapedTitle</h6>
							  </div>
                <div class="modal-body" data-label="li_sd_body" data-value="prompt">
                    <div class="mb-3" id="$messageId">$escapedMessage</div>
                    ${escapedSubMessage != null ? '<div class="mb-3 text-muted">$escapedSubMessage</div>' : ''}
                    ${escapedInputLabel != null && escapedInputLabel.trim().isNotEmpty ? '<label class="form-label" for="$inputId" data-label="li_sd_input_label" data-value="prompt">$escapedInputLabel</label>' : ''}
                    ${_promptInputTemplate(inputType, inputId)}
                    <div id="$validationId" class="invalid-feedback li-simple-dialog__validation" role="alert" style="display:none;" data-label="li_sd_validation" data-value="prompt"></div>
                </div>
                <div class="modal-footer" data-label="li_sd_footer" data-value="prompt">
                  <button data-bb-handler="cancel" type="button" class="BtnCancel btn btn-light" data-label="li_sd_cancel" data-value="prompt">$escapedCancelButtonText</button>
                  <button data-bb-handler="confirm" type="button" class="BtnOk btn btn-primary" data-label="li_sd_confirm" data-value="prompt">$escapedConfirmButtonText</button>
               </div>
            </div>
        </div>
    </div>
        <div class="modal-backdrop fade show li-simple-dialog__backdrop" style="z-index:$backdropZIndex;" data-label="li_sd_backdrop" data-value="prompt" data-open="true"></div>
    ''';
    final root = html.DivElement();
    root.classes.add('li-simple-dialog-root');
    root
      ..setAttribute('data-label', 'li_sd_root')
      ..setAttribute('data-value', 'prompt')
      ..setAttribute('data-open', 'true');
    html.document.querySelector('body')?.append(root);
    // ignore: unsafe_html
    root.setInnerHtml(template, treeSanitizer: html.NodeTreeSanitizer.trusted);

    final input = root.querySelector('#$inputId') as html.HtmlElement?;
    if (input is html.InputElement) {
      input
        ..placeholder = inputPlaceholder ?? ''
        ..value = inputValue
        ..autocomplete = inputConfig?.autocomplete ?? 'off';
    } else if (input is html.TextAreaElement) {
      input
        ..placeholder = inputPlaceholder ?? ''
        ..value = inputValue
        ..rows = inputConfig?.rows ?? 4;
    }
    if (input != null) {
      _applyInputConfig(input, inputConfig);
      // Without a visible label the message names the field, unless the
      // application named it through inputConfig.attributes.
      final hasLabel = escapedInputLabel != null &&
          escapedInputLabel.trim().isNotEmpty;
      if (!hasLabel &&
          !input.attributes.containsKey('aria-label') &&
          !input.attributes.containsKey('aria-labelledby')) {
        input.setAttribute('aria-labelledby', messageId);
      }
    }

    late final void Function() closeDialog;
    Future<void> confirm() async {
      final value = _readPromptValue(input);
      final validationMessage = root
          .querySelector('.li-simple-dialog__validation') as html.DivElement?;

      if (inputValidator != null) {
        final validation = await inputValidator(value);
        if (validation != null && validation.trim().isNotEmpty) {
          if (validationMessage != null) {
            validationMessage
              ..text = validation
              ..style.display = 'block';
          }
          if (input != null) {
            input.classes.add('is-invalid');
            input.setAttribute('aria-invalid', 'true');
            liAddDescribedBy(input, validationId);
          }
          return;
        }
      }

      if (validationMessage != null) {
        validationMessage
          ..text = ''
          ..style.display = 'none';
      }
      if (input != null) {
        input.classes.remove('is-invalid');
        input.attributes.remove('aria-invalid');
        liRemoveDescribedBy(input, validationId);
      }
      confirmAction?.call(value);
      closeDialog();
      if (!comp.isCompleted) {
        comp.complete(value);
      }
    }

    void cancel() {
      cancelAction?.call();
      closeDialog();
      if (!comp.isCompleted) {
        comp.complete(null);
      }
    }

    closeDialog = _wireDialog(
      root,
      idBase: idBase,
      role: 'dialog',
      describeWithBody: false,
      onEscape: cancel,
    );
    root.querySelector('button.BtnCancel')?.onClick.listen((e) => cancel());
    root.querySelector('button.BtnOk')?.onClick.listen((e) {
      confirm();
    });
    input?.onKeyDown.listen((event) {
      final isEnter = event.key == 'Enter' || event.keyCode == 13;
      if (!isEnter) {
        return;
      }
      if (input is html.TextAreaElement && !event.ctrlKey && !event.metaKey) {
        return;
      }
      event.preventDefault();
      confirm();
    });

    Future.delayed(Duration(milliseconds: 40), () {
      input?.focus();
    });

    return comp.future;
  }

  static String _promptInputTemplate(
    LiSimpleDialogInputType inputType,
    String inputId,
  ) {
    switch (inputType) {
      case LiSimpleDialogInputType.textarea:
        return '<textarea id="$inputId" class="form-control li-simple-dialog__input li-simple-dialog__textarea" style="min-height:7rem;resize:vertical;" data-label="li_sd_input" data-value="textarea"></textarea>';
      case LiSimpleDialogInputType.text:
        return '<input id="$inputId" type="text" class="form-control li-simple-dialog__input" data-label="li_sd_input" data-value="text">';
    }
  }

  static String _readPromptValue(html.HtmlElement? input) {
    if (input is html.InputElement) {
      return input.value ?? '';
    }
    if (input is html.TextAreaElement) {
      return input.value ?? '';
    }
    return '';
  }

  static String _escapeHtml(String value) => const HtmlEscape().convert(value);

  static void _applyInputConfig(
    html.HtmlElement input,
    LiSimpleDialogInputConfig? inputConfig,
  ) {
    if (inputConfig == null) {
      return;
    }

    final className = inputConfig.className?.trim();
    if (className != null && className.isNotEmpty) {
      input.classes.addAll(className.split(RegExp(r'\s+')));
    }
    for (final entry
        in (inputConfig.style ?? const <String, String>{}).entries) {
      final property = entry.key.trim();
      if (property.isNotEmpty) {
        input.style.setProperty(property, entry.value);
      }
    }
    for (final entry
        in (inputConfig.attributes ?? const <String, String>{}).entries) {
      final attribute = entry.key.trim();
      if (attribute.isNotEmpty) {
        input.attributes[attribute] = entry.value;
      }
    }

    if (input is html.TextAreaElement) {
      if (inputConfig.rows != null) {
        input.rows = inputConfig.rows!;
      }
      if (inputConfig.cols != null) {
        input.cols = inputConfig.cols!;
      }
      if (inputConfig.minLength != null) {
        input.minLength = inputConfig.minLength!;
      }
      if (inputConfig.maxLength != null) {
        input.maxLength = inputConfig.maxLength!;
      }
      return;
    }

    if (input is html.InputElement) {
      if (inputConfig.minLength != null) {
        input.minLength = inputConfig.minLength!;
      }
      if (inputConfig.maxLength != null) {
        input.maxLength = inputConfig.maxLength!;
      }
      if (inputConfig.autocomplete != null) {
        input.autocomplete = inputConfig.autocomplete!;
      }
    }
  }
}
