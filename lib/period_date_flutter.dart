/// Period Date Flutter Plugin
/// 
/// A Flutter plugin for selecting date periods (day, week, month) with customizable constraints.
/// 
/// This plugin provides:
/// - PeriodDatePicker widget for selecting date ranges
/// - Support for day, week, and month period types
/// - Date range constraints (firstDate, lastDate)
/// - Provider-based state management
/// - Cupertino-style picker wheels
/// 
/// Example usage:
/// ```dart
/// PeriodDatePicker.show(
///   context: context,
///   initialType: PeriodDateType.day,
///   firstDate: DateTime(2020, 1, 1),
///   lastDate: DateTime(2030, 12, 31),
///   canChangeType: true,
/// );
/// ```
library;

// Export all public APIs
export 'period_date_flutter_provider.dart';
export 'period_date_flutter_ui.dart';