/// Internal accessibility helpers shared by the components.
///
/// Not exported from `limitless_ui.dart`: they are implementation details of
/// the components that link messages, popovers and dialogs to assistive
/// technologies.
library;

import 'dart:html';
import 'dart:js_util' as js_util;

/// Joins id lists into one `aria-describedby` value.
///
/// Each entry may hold several ids separated by spaces. Blank entries and
/// repeated ids are dropped, and the order is kept, because screen readers read
/// the descriptions in that order. Returns `null` when nothing is left, so a
/// template binding `[attr.aria-describedby]` removes the attribute.
String? liJoinDescribedBy(Iterable<String?> idLists) {
  final ids = <String>[];
  for (final list in idLists) {
    if (list == null) continue;
    for (final id in list.split(RegExp(r'\s+'))) {
      if (id.isNotEmpty && !ids.contains(id)) {
        ids.add(id);
      }
    }
  }
  return ids.isEmpty ? null : ids.join(' ');
}

/// Adds [id] to the `aria-describedby` of [element], keeping the ids the
/// element already had.
void liAddDescribedBy(Element element, String id) {
  final value = liJoinDescribedBy(<String?>[
    element.getAttribute('aria-describedby'),
    id,
  ]);
  if (value != null) {
    element.setAttribute('aria-describedby', value);
  }
}

/// Removes [id] from the `aria-describedby` of [element], and the attribute
/// itself when no other id is left.
void liRemoveDescribedBy(Element element, String id) {
  final current = element.getAttribute('aria-describedby');
  if (current == null) return;
  final value = liJoinDescribedBy(
    current.split(RegExp(r'\s+')).where((token) => token != id),
  );
  if (value == null) {
    element.attributes.remove('aria-describedby');
  } else {
    element.setAttribute('aria-describedby', value);
  }
}

const String _focusableSelector = 'a[href], area[href], button, input, select, '
    'textarea, iframe, object, embed, summary, [contenteditable], [tabindex]';

/// The elements inside [container] that Tab reaches, in document order.
///
/// Leaves out disabled controls, hidden inputs, elements with a negative
/// `tabindex`, elements that are not rendered (`display: none` on them or on
/// an ancestor) and elements inside an `inert` subtree.
List<Element> liTabbableElements(Element container) {
  final result = <Element>[];
  for (final element in container.querySelectorAll(_focusableSelector)) {
    if (element is! HtmlElement) continue;
    if ((element.tabIndex ?? -1) < 0) continue;
    if (element.matches(':disabled')) continue;
    if (element is InputElement && element.type == 'hidden') continue;
    if (element.getAttribute('contenteditable') == 'false' &&
        element.getAttribute('tabindex') == null) {
      continue;
    }
    if (element.closest('[inert]') != null) continue;
    if (element.getClientRects().isEmpty) continue;
    result.add(element);
  }
  return result;
}

/// The element that should carry ARIA attributes describing [host] and
/// receive the focus back: [host] itself when it can take the focus,
/// otherwise its first focusable descendant (for wrappers such as
/// `<li-tooltip><button>…</button></li-tooltip>`), otherwise [host].
Element liFocusTargetOf(Element host) {
  if (_isFocusable(host)) return host;
  for (final element in host.querySelectorAll(_focusableSelector)) {
    if (_isFocusable(element)) return element;
  }
  return host;
}

bool _isFocusable(Element element) {
  if (element is! HtmlElement) return false;
  if (!element.matches(_focusableSelector)) return false;
  if (element.matches(':disabled')) return false;
  final tabIndex = element.getAttribute('tabindex');
  if (tabIndex != null && tabIndex.trim().startsWith('-')) {
    // Still focusable by script, but not a natural control: only accept it
    // when nothing better exists, which the caller handles by falling back.
    return element.matches('a[href], button, input, select, textarea');
  }
  return true;
}

/// Listens to `keydown` on the window in the capture phase, before any
/// listener on the document (an enclosing modal, for example). [onKey]
/// returns `true` when it handled the key; the event then stops there, so
/// Escape closes only the innermost floating element. Returns the function
/// that removes the listener.
void Function() liListenKeydownFirst(bool Function(KeyboardEvent event) onKey) {
  void listener(Event event) {
    if (event is! KeyboardEvent) return;
    if (onKey(event)) {
      event.stopPropagation();
      event.preventDefault();
    }
  }

  window.addEventListener('keydown', listener, true);
  return () => window.removeEventListener('keydown', listener, true);
}

/// The first element Tab reaches after [reference] (or before it, with
/// [backwards]) in the whole document, leaving out the elements inside
/// [skip].
///
/// Used by menus portaled to the end of `<body>`: their items are not next to
/// the trigger in the document, so the browser's own Tab order would jump
/// from the last item to the browser chrome. The menu moves the focus here
/// instead, to where Tab would have gone from the trigger.
Element? liTabbableAfter(Element reference,
    {Element? skip, bool backwards = false}) {
  final body = document.body;
  if (body == null) return null;
  final candidates = liTabbableElements(body)
      .where((element) =>
          !identical(element, reference) &&
          !reference.contains(element) &&
          (skip == null || !skip.contains(element)))
      .toList();
  // Node.DOCUMENT_POSITION_PRECEDING = 2, DOCUMENT_POSITION_FOLLOWING = 4.
  final wanted = backwards ? 2 : 4;
  final ordered = backwards ? candidates.reversed : candidates;
  for (final element in ordered) {
    final position = js_util.callMethod<int>(
        reference, 'compareDocumentPosition', <Object>[element]);
    if (position & wanted != 0) return element;
  }
  return null;
}

/// The id of the `<label for="[controlId]">` that sits in the same tree as
/// [host] (the document, or the detached fragment a view is being built in),
/// or `null` when there is none.
///
/// A label without an id gets `<controlId>-label`, so the control and its
/// popup can point at it through `aria-labelledby`. Used by comboboxes whose
/// focusable element is not a labelable HTML element (a `div` trigger) or
/// whose popup (the listbox) also needs the name of the field.
String? liLabelIdFor(Element host, String controlId) {
  final id = controlId.trim();
  if (id.isEmpty) return null;

  Node root = host;
  while (root.parentNode != null) {
    root = root.parentNode!;
  }

  final Iterable<Element> labels;
  if (root is Document) {
    labels = root.querySelectorAll('label[for]');
  } else if (root is DocumentFragment) {
    labels = root.querySelectorAll('label[for]');
  } else if (root is Element) {
    labels = root.querySelectorAll('label[for]');
  } else {
    return null;
  }

  for (final label in labels) {
    if (label.getAttribute('for') != id) continue;
    if (label.id.trim().isEmpty) {
      label.id = '$id-label';
    }
    return label.id;
  }
  return null;
}
