// Shared helper for the accessibility tests: builds real KeyboardEvents with
// `key`, `code` and modifiers, which the dart:html constructor cannot set.
import 'dart:html' as html;
import 'dart:js_util' as js_util;

/// A bubbling, cancelable `keydown` (or [type]) event for [key].
html.KeyboardEvent liKeyEvent(String key,
    {String type = 'keydown', bool shift = false, bool alt = false, String? code}) {
  return js_util.callConstructor(
    js_util.getProperty(html.window, 'KeyboardEvent'),
    <Object>[
      type,
      js_util.jsify(<String, Object>{
        'key': key,
        'code': code ?? (key == ' ' ? 'Space' : key),
        'shiftKey': shift,
        'altKey': alt,
        'bubbles': true,
        'cancelable': true,
      }),
    ],
  ) as html.KeyboardEvent;
}
