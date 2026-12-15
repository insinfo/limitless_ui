/// Accessibility helpers shared by `li-date-picker` and
/// `li-date-range-picker`.
///
/// Not exported from `limitless_ui.dart`: the calendars use them to follow the
/// WAI-ARIA APG "Date Picker Dialog" pattern (grid keyboard, roving
/// `tabindex`, names for the navigation buttons) in English and Brazilian
/// Portuguese.
library;

import 'dart:html' as html;

import '../../core/li_locale.dart';

/// Texts the calendars write for screen readers.
class LiCalendarTexts {
  const LiCalendarTexts._(this.isEnglish);

  static const LiCalendarTexts _en = LiCalendarTexts._(true);
  static const LiCalendarTexts _pt = LiCalendarTexts._(false);

  /// The table for [locale] (`en*` selects English).
  static LiCalendarTexts of(String? locale) =>
      LiLocale.isEnglish(locale) ? _en : _pt;

  /// Whether this is the English table.
  final bool isEnglish;

  String _t(String en, String pt) => isEnglish ? en : pt;

  static const List<String> _weekdaysEn = <String>[
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const List<String> _weekdaysPt = <String>[
    'domingo',
    'segunda-feira',
    'terça-feira',
    'quarta-feira',
    'quinta-feira',
    'sexta-feira',
    'sábado',
  ];

  static const List<String> _monthsEn = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _monthsPt = <String>[
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  /// Name of the single-date dialog.
  String get chooseDate => _t('Choose date', 'Escolher data');

  /// Name of the range dialog.
  String get chooseDateRange =>
      _t('Choose date range', 'Escolher período');

  /// Name of the left calendar of a range picker.
  String get startCalendar => _t('Start calendar', 'Calendário inicial');

  /// Name of the right calendar of a range picker.
  String get endCalendar => _t('End calendar', 'Calendário final');

  /// Name of the list of preset ranges.
  String get presets => _t('Preset ranges', 'Períodos predefinidos');

  /// Name of the "previous" navigation button for the current view.
  String previousLabel({required bool monthView, required bool yearView}) {
    if (yearView) return _t('Previous years', 'Anos anteriores');
    if (monthView) return _t('Previous year', 'Ano anterior');
    return _t('Previous month', 'Mês anterior');
  }

  /// Name of the "next" navigation button for the current view.
  String nextLabel({required bool monthView, required bool yearView}) {
    if (yearView) return _t('Next years', 'Próximos anos');
    if (monthView) return _t('Next year', 'Próximo ano');
    return _t('Next month', 'Próximo mês');
  }

  /// Name of the button that switches between the day, month and year views.
  /// It starts with the visible [heading] (WCAG 2.5.3).
  String viewSwitchLabel(String heading,
      {required bool monthView, required bool yearView}) {
    if (yearView) return _t('$heading, show days', '$heading, mostrar dias');
    if (monthView) {
      return _t('$heading, choose year', '$heading, escolher ano');
    }
    return _t('$heading, choose month', '$heading, escolher mês');
  }

  /// Full weekday name, [weekdayIndex] 0 = Sunday.
  String weekday(int weekdayIndex) =>
      (isEnglish ? _weekdaysEn : _weekdaysPt)[weekdayIndex % 7];

  /// Full month name, [month] 1 = January.
  String month(int month) => (isEnglish ? _monthsEn : _monthsPt)[month - 1];

  /// Month name and year, such as `April 2026` / `abril de 2026`.
  String monthYear(int monthValue, int year) =>
      isEnglish ? '${month(monthValue)} $year' : '${month(monthValue)} de $year';

  /// Long date read by screen readers, such as
  /// `Thursday, April 9, 2026` / `quinta-feira, 9 de abril de 2026`.
  String longDate(DateTime date) {
    final weekdayName = weekday(date.weekday % 7);
    return isEnglish
        ? '$weekdayName, ${month(date.month)} ${date.day}, ${date.year}'
        : '$weekdayName, ${date.day} de ${month(date.month)} de ${date.year}';
  }

  /// Suffix appended to the long date of the first day of a range.
  String get rangeStart => _t('start of range', 'início do período');

  /// Suffix appended to the long date of the last day of a range.
  String get rangeEnd => _t('end of range', 'fim do período');
}

/// The date a key press moves the calendar focus to, following the APG
/// "Date Picker Dialog" grid: arrows move by day or week, Home/End go to the
/// start/end of the week, PageUp/PageDown move by month and, with Shift, by
/// year. Returns `null` for any other key.
DateTime? liCalendarKeyTarget(DateTime focused, html.KeyboardEvent event) {
  final day = DateTime(focused.year, focused.month, focused.day);
  switch (event.key) {
    case 'ArrowLeft':
      return DateTime(day.year, day.month, day.day - 1);
    case 'ArrowRight':
      return DateTime(day.year, day.month, day.day + 1);
    case 'ArrowUp':
      return DateTime(day.year, day.month, day.day - 7);
    case 'ArrowDown':
      return DateTime(day.year, day.month, day.day + 7);
    case 'Home':
      return DateTime(day.year, day.month, day.day - (day.weekday % 7));
    case 'End':
      return DateTime(day.year, day.month, day.day + (6 - day.weekday % 7));
    case 'PageUp':
      return liAddMonths(day, event.shiftKey ? -12 : -1);
    case 'PageDown':
      return liAddMonths(day, event.shiftKey ? 12 : 1);
  }
  return null;
}

/// [date] moved by [months], keeping the day when the target month has it
/// and using the last day of the month otherwise.
DateTime liAddMonths(DateTime date, int months) {
  final firstOfTarget = DateTime(date.year, date.month + months, 1);
  final lastDay = DateTime(firstOfTarget.year, firstOfTarget.month + 1, 0).day;
  final day = date.day > lastDay ? lastDay : date.day;
  return DateTime(firstOfTarget.year, firstOfTarget.month, day);
}

/// Whether [event] is Enter or Space, the keys that select the focused day.
bool liIsActivationKey(html.KeyboardEvent event) =>
    event.key == 'Enter' ||
    event.key == ' ' ||
    event.key == 'Spacebar' ||
    event.code == 'Space' ||
    event.code == 'NumpadEnter';
