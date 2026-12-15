/// Internal accessibility helpers shared by the components.
///
/// Not exported from `limitless_ui.dart`: they are implementation details of
/// the components that link messages, popovers and dialogs to assistive
/// technologies.
library;

import 'dart:html';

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
