import 'package:flutter/material.dart';

/// Enum for different period date types
enum PeriodDateType { day, week, month }

/// Model class for period date range
class PeriodDateRange {
  final DateTime? startDate;
  final DateTime? endDate;
  final PeriodDateType type;

  const PeriodDateRange({this.startDate, this.endDate, required this.type});

  /// Check if the range is valid
  bool get isValid {
    if (startDate == null || endDate == null) return false;
    return endDate!.isAfter(startDate!) ||
        endDate!.isAtSameMomentAs(startDate!);
  }

  /// Get the duration of the range
  Duration? get duration {
    if (!isValid) return null;
    return endDate!.difference(startDate!);
  }

  /// Copy with new values
  PeriodDateRange copyWith({
    DateTime? startDate,
    DateTime? endDate,
    PeriodDateType? type,
  }) {
    return PeriodDateRange(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      type: type ?? this.type,
    );
  }
}

/// Model class for week range
class WeekRange {
  final DateTime startDate;
  final DateTime endDate;
  final bool isPartialWeek;

  const WeekRange({
    required this.startDate,
    required this.endDate,
    this.isPartialWeek = false,
  });

  /// Format the week range as string (e.g., "2025-07-01-2025-07-07")
  String get formattedRange {
    final String startStr =
        '${startDate.year.toString().padLeft(4, '0')}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
    final String endStr =
        '${endDate.year.toString().padLeft(4, '0')}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
    return '$startStr-$endStr';
  }

  /// Format the week range for display (e.g., "7/1-7/7")
  String get displayRange {
    final String startStr = '${startDate.month}/${startDate.day}';
    final String endStr = '${endDate.month}/${endDate.day}';
    return '$startStr-$endStr';
  }
}

/// Model class for month range
class MonthRange {
  final DateTime startDate;
  final DateTime endDate;
  final bool isPartialMonth;

  const MonthRange({
    required this.startDate,
    required this.endDate,
    this.isPartialMonth = false,
  });

  /// Format the month range as string (e.g., "2025-07-01-2025-07-31")
  String get formattedRange {
    final String startStr =
        '${startDate.year.toString().padLeft(4, '0')}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
    final String endStr =
        '${endDate.year.toString().padLeft(4, '0')}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';
    return '$startStr-$endStr';
  }

  /// Format the month range for display (e.g., "7/1-7/31")
  String get displayRange {
    final String startStr = '${startDate.month}/${startDate.day}';
    final String endStr = '${endDate.month}/${endDate.day}';
    return '$startStr-$endStr';
  }
}

/// Helper class for date calculations
class DateHelper {
  /// Get the first day of the week (Monday) for a given date
  static DateTime getFirstDayOfWeek(DateTime date) {
    final int weekday = date.weekday;
    return date.subtract(Duration(days: weekday - 1));
  }

  /// Get the last day of the week (Sunday) for a given date
  static DateTime getLastDayOfWeek(DateTime date) {
    final int weekday = date.weekday;
    return date.add(Duration(days: 7 - weekday));
  }

  /// Get the first day of the month for a given date
  static DateTime getFirstDayOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  /// Get the last day of the month for a given date
  static DateTime getLastDayOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0);
  }

  /// Get week number in year
  static int getWeekNumber(DateTime date) {
    final DateTime firstDayOfYear = DateTime(date.year, 1, 1);
    final int daysSinceFirstDay = date.difference(firstDayOfYear).inDays;
    return (daysSinceFirstDay / 7).floor() + 1;
  }

  /// Format date range for display
  static String formatDateRange(
    DateTime start,
    DateTime end,
    PeriodDateType type,
  ) {
    switch (type) {
      case PeriodDateType.day:
        return '${start.month}/${start.day}';
      case PeriodDateType.week:
        final DateTime weekStart = getFirstDayOfWeek(start);
        final DateTime weekEnd = getLastDayOfWeek(start);
        return '${weekStart.month}/${weekStart.day}-${weekEnd.day}';
      case PeriodDateType.month:
        final DateTime monthStart = getFirstDayOfMonth(start);
        final DateTime monthEnd = getLastDayOfMonth(start);
        return '${monthStart.month}.${monthStart.day}-${monthEnd.day}';
    }
  }
}

/// Provider class for managing period date picker state
class PeriodDatePickerProvider extends ChangeNotifier {
  PeriodDateType _selectedType;
  int? _selectedYear;
  MonthRange? _selectedMonth;
  int? _selectedDay;
  WeekRange? _selectedWeek;

  final DateTime firstDate;
  final DateTime lastDate;
  final Function(PeriodDateRange)? onChanged;

  PeriodDatePickerProvider({
    required PeriodDateType initialType,
    DateTime? initialStartDate,
    DateTime? initialEndDate,
    required this.firstDate,
    required this.lastDate,
    this.onChanged,
  }) : _selectedType = initialType {
    final DateTime now = DateTime.now();

    // Constrain initial start date within firstDate and lastDate bounds
    final DateTime? constrainedStartDate = _constrainDate(initialStartDate);

    _selectedYear = constrainedStartDate?.year ?? now.year;

    // Initialize month range if constrained start date is provided
    if (constrainedStartDate != null) {
      _selectedMonth = _createMonthRange(
        constrainedStartDate.year,
        constrainedStartDate.month,
      );
    }

    _selectedDay = constrainedStartDate?.day ?? now.day;

    // Initialize week range if constrained start date is provided
    if (constrainedStartDate != null) {
      _selectedWeek = _createWeekRange(constrainedStartDate);
    }
  }

  // Get initial scroll indices for auto-scrolling
  int getInitialYearIndex() {
    final List<int> years = getAvailableYears();
    final int targetYear = _selectedYear ?? DateTime.now().year;
    final int index = years.indexOf(targetYear);
    return index >= 0 ? index : 0;
  }

  int getInitialMonthIndex() {
    if (_selectedMonth == null) return 0;
    final List<MonthRange> months = getAvailableMonths();
    final int index = months.indexWhere(
      (m) => m.startDate.isAtSameMomentAs(_selectedMonth!.startDate),
    );
    return index >= 0 ? index : 0;
  }

  int getInitialDayIndex() {
    if (_selectedDay == null) return 0;
    final List<int> days = getAvailableDays();
    final int index = days.indexOf(_selectedDay!);
    return index >= 0 ? index : 0;
  }

  int getInitialWeekIndex() {
    if (_selectedWeek == null) return 0;
    final List<WeekRange> weeks = getAvailableWeeks();
    final int index = weeks.indexWhere((week) {
      return week.startDate == _selectedWeek!.startDate;
    });
    if (index >= 0) {
      return index;
    }
    return 0;
  }

  // Getters
  PeriodDateType get selectedType => _selectedType;
  int? get selectedYear => _selectedYear;
  MonthRange? get selectedMonth => _selectedMonth;
  int? get selectedDay => _selectedDay;
  WeekRange? get selectedWeek => _selectedWeek;

  // Helper methods for creating ranges
  /// Constrain a date within firstDate and lastDate bounds
  DateTime? _constrainDate(DateTime? date) {
    if (date == null) return null;

    // If date is before firstDate, use firstDate
    if (date.isBefore(firstDate)) {
      return firstDate;
    }

    // If date is after lastDate, use lastDate
    if (date.isAfter(lastDate)) {
      return lastDate;
    }

    // Date is within bounds, return as is
    return date;
  }

  MonthRange? _createMonthRange(int year, int month) {
    final DateTime monthStart = DateHelper.getFirstDayOfMonth(
      DateTime(year, month),
    );
    final DateTime monthEnd = DateHelper.getLastDayOfMonth(
      DateTime(year, month),
    );

    // Adjust dates based on firstDate and lastDate constraints
    DateTime actualStartDate = monthStart;
    DateTime actualEndDate = monthEnd;
    bool isPartialMonth = false;

    if (actualStartDate.isBefore(firstDate)) {
      actualStartDate = firstDate;
      isPartialMonth = true;
    }

    if (actualEndDate.isAfter(lastDate)) {
      actualEndDate = lastDate;
      isPartialMonth = true;
    }

    // Only return if the range is valid
    if (actualStartDate.isBefore(actualEndDate) ||
        actualStartDate.isAtSameMomentAs(actualEndDate)) {
      return MonthRange(
        startDate: actualStartDate,
        endDate: actualEndDate,
        isPartialMonth: isPartialMonth,
      );
    }

    return null;
  }

  WeekRange? _createWeekRange(DateTime date) {
    final DateTime weekStart = DateHelper.getFirstDayOfWeek(date);
    final DateTime weekEnd = DateHelper.getLastDayOfWeek(date);

    // Adjust dates based on firstDate and lastDate constraints
    DateTime actualStartDate = weekStart;
    DateTime actualEndDate = weekEnd;
    bool isPartialWeek = false;

    if (actualStartDate.isBefore(firstDate)) {
      actualStartDate = firstDate;
      isPartialWeek = true;
    }

    if (actualEndDate.isAfter(lastDate)) {
      actualEndDate = lastDate;
      isPartialWeek = true;
    }

    // Only return if the range is valid
    if (actualStartDate.isBefore(actualEndDate) ||
        actualStartDate.isAtSameMomentAs(actualEndDate)) {
      return WeekRange(
        startDate: actualStartDate,
        endDate: actualEndDate,
        isPartialWeek: isPartialWeek,
      );
    }

    return null;
  }

  // Setters
  void setSelectedType(PeriodDateType type) {
    if (_selectedType != type) {
      _selectedType = type;
      // Reset selections when changing type
      _selectedMonth = null;
      _selectedDay = null;
      _selectedWeek = null;
      notifyListeners();
      _updateDateRange();
    }
  }

  void setSelectedYear(int year) {
    if (_selectedYear != year) {
      _selectedYear = year;

      // Handle different period types when year changes
      if (_selectedType == PeriodDateType.day) {
        if (_selectedMonth != null) {
          // Refresh month and day for the new year
          final int? currentDay = _selectedDay;
          final int? currentMonth = _selectedMonth?.startDate.month;

          // Create new month range for the new year
          final MonthRange? newMonthRange = _createMonthRange(
            year,
            currentMonth ?? 1,
          );
          _selectedMonth =
              newMonthRange ??
              MonthRange(
                startDate: getAvailableMonths().last.startDate,
                endDate: getAvailableMonths().last.endDate,
                isPartialMonth: true,
              );

          // Handle day selection for the new year
          if (currentDay != null && newMonthRange != null) {
            final List<int> availableDays = _getAvailableDaysForMonth(
              newMonthRange,
            );
            if (availableDays.contains(currentDay)) {
              // Keep the current day if it exists in the new year
              _selectedDay = currentDay;
            } else {
              // Set day to the last day of the month if current day is invalid
              _selectedDay =
                  availableDays.isNotEmpty ? availableDays.last : null;
            }
          } else {
            _selectedDay = null;
          }
        } else {
          // Auto-select current month and day if not set
          final DateTime now = DateTime.now();
          _selectedMonth = _createMonthRange(now.year, now.month);
          _selectedDay = now.day;
        }
      } else if (_selectedType == PeriodDateType.week) {
        if (_selectedWeek != null) {
          // Reset week selection when year changes
          _selectedWeek = null;
        } else {
          // Auto-select current week if not set
          _selectedWeek = _createWeekRange(DateTime.now());
        }
      } else if (_selectedType == PeriodDateType.month) {
        if (_selectedMonth != null) {
          // Refresh month for the new year
          final int? currentMonth = _selectedMonth?.startDate.month;
          _selectedMonth = _createMonthRange(year, currentMonth ?? 1);
        } else {
          // Auto-select current month if not set
          final DateTime now = DateTime.now();
          _selectedMonth = _createMonthRange(now.year, now.month);
        }
      }

      notifyListeners();
      _updateDateRange();
    }
  }

  void setSelectedMonth(MonthRange monthRange) {
    if (_selectedYear == null) return;

    final MonthRange? newMonthRange = _createMonthRange(
      _selectedYear!,
      monthRange.startDate.month,
    );
    if (_selectedMonth?.startDate.isAtSameMomentAs(monthRange.startDate) !=
        true) {
      _selectedMonth = newMonthRange;

      // Handle day selection when month changes
      if (_selectedDay != null && newMonthRange != null) {
        // Check if current day exists in the new month
        final List<int> availableDays = _getAvailableDaysForMonth(
          newMonthRange,
        );
        if (availableDays.contains(_selectedDay!)) {
          // Keep the current day if it exists in the new month
          // _selectedDay remains unchanged
        } else {
          // Set day to the last day of the month if current day is invalid
          _selectedDay = availableDays.isNotEmpty ? availableDays.last : null;
        }
      } else {
        // If no day was selected, reset to null
        _selectedDay = null;
      }

      notifyListeners();
      _updateDateRange();
    }
  }

  void setSelectedDay(int day) {
    if (_selectedDay != day) {
      _selectedDay = day;
      notifyListeners();
      _updateDateRange();
    }
  }

  void setSelectedWeekRange(WeekRange weekRange) {
    if (_selectedWeek?.startDate != weekRange.startDate) {
      _selectedWeek = weekRange;
      notifyListeners();
      _updateDateRange();
    }
  }

  void _updateDateRange() {
    if (_selectedYear == null) return;

    DateTime? startDate;
    DateTime? endDate;

    switch (_selectedType) {
      case PeriodDateType.day:
        if (_selectedMonth != null && _selectedDay != null) {
          startDate = DateTime(
            _selectedYear!,
            _selectedMonth!.startDate.month,
            _selectedDay!,
          );
          endDate = startDate;
        }
        break;
      case PeriodDateType.week:
        if (_selectedWeek != null) {
          startDate = _selectedWeek!.startDate;
          endDate = _selectedWeek!.endDate;
        }
        break;
      case PeriodDateType.month:
        if (_selectedMonth != null) {
          startDate = _selectedMonth!.startDate;
          endDate = _selectedMonth!.endDate;
        }
        break;
    }

    if (startDate != null && endDate != null) {
      final range = PeriodDateRange(
        startDate: startDate,
        endDate: endDate,
        type: _selectedType,
      );
      onChanged?.call(range);
    }
  }

  List<int> getAvailableYears() {
    final int minYear = firstDate.year;
    final int maxYear = lastDate.year;
    return List.generate(maxYear - minYear + 1, (int index) => minYear + index);
  }

  List<MonthRange> getAvailableMonths() {
    if (_selectedYear == null) return [];

    final List<MonthRange> availableMonths = <MonthRange>[];

    for (int month = 1; month <= 12; month++) {
      final MonthRange? monthRange = _createMonthRange(_selectedYear!, month);
      if (monthRange != null) {
        availableMonths.add(monthRange);
      }
    }

    return availableMonths;
  }

  List<int> getAvailableDays() {
    if (_selectedYear == null || _selectedMonth == null) return [];
    return _getAvailableDaysForMonth(_selectedMonth!);
  }

  /// Helper method to get available days for a specific month range
  List<int> _getAvailableDaysForMonth(MonthRange monthRange) {
    final List<int> availableDays = <int>[];
    final DateTime monthStart = monthRange.startDate;
    final DateTime monthEnd = monthRange.endDate;

    // Get all days within the month range
    DateTime currentDay = monthStart;
    while (!currentDay.isAfter(monthEnd)) {
      availableDays.add(currentDay.day);
      currentDay = currentDay.add(const Duration(days: 1));
    }

    return availableDays;
  }

  List<WeekRange> getAvailableWeeks() {
    if (_selectedYear == null) return [];

    final List<WeekRange> availableWeeks = <WeekRange>[];
    final DateTime firstDayOfYear = DateTime(_selectedYear!, 1, 1);

    // Start from the first week of the year
    DateTime currentWeekStart = DateHelper.getFirstDayOfWeek(firstDayOfYear);

    while (currentWeekStart.year <= _selectedYear!) {
      final WeekRange? weekRange = _createWeekRange(currentWeekStart);
      if (weekRange != null) {
        availableWeeks.add(weekRange);
      }

      currentWeekStart = currentWeekStart.add(const Duration(days: 7));
    }

    return availableWeeks;
  }

  DateTime? getStartDate() {
    if (_selectedYear == null) return null;

    switch (_selectedType) {
      case PeriodDateType.day:
        if (_selectedMonth != null && _selectedDay != null) {
          return DateTime(
            _selectedYear!,
            _selectedMonth!.startDate.month,
            _selectedDay!,
          );
        }
        break;
      case PeriodDateType.week:
        if (_selectedWeek != null) {
          return _selectedWeek!.startDate;
        }
        break;
      case PeriodDateType.month:
        if (_selectedMonth != null) {
          return _selectedMonth!.startDate;
        }
        break;
    }
    return null;
  }

  DateTime? getEndDate() {
    if (_selectedYear == null) return null;

    switch (_selectedType) {
      case PeriodDateType.day:
        if (_selectedMonth != null && _selectedDay != null) {
          return DateTime(
            _selectedYear!,
            _selectedMonth!.startDate.month,
            _selectedDay!,
          );
        }
        break;
      case PeriodDateType.week:
        if (_selectedWeek != null) {
          return _selectedWeek!.endDate;
        }
        break;
      case PeriodDateType.month:
        if (_selectedMonth != null) {
          return _selectedMonth!.endDate;
        }
        break;
    }
    return null;
  }

  String getTypeLabel(PeriodDateType type) {
    switch (type) {
      case PeriodDateType.day:
        return 'Day';
      case PeriodDateType.week:
        return 'Week';
      case PeriodDateType.month:
        return 'Month';
    }
  }
}
