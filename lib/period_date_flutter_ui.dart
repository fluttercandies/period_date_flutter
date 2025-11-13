import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'period_date_flutter_provider.dart';

/// Period Date Picker Widget
class PeriodDatePicker extends StatelessWidget {
  final PeriodDateType initialType;
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final Function(PeriodDateRange)? onChanged;
  final bool canChangeType;

  const PeriodDatePicker({
    super.key,
    this.initialType = PeriodDateType.day,
    this.initialStartDate,
    this.initialEndDate,
    this.firstDate,
    this.lastDate,
    this.onChanged,
    this.canChangeType = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create:
          (context) => PeriodDatePickerProvider(
            initialType: initialType,
            initialStartDate: initialStartDate,
            initialEndDate: initialEndDate,
            firstDate: firstDate ?? DateTime(2017),
            lastDate: lastDate ?? DateTime.now(),
            onChanged: onChanged,
          ),
      child: const _PeriodDatePickerContent(),
    );
  }

  /// Show the period date picker as a dialog
  static Future<PeriodDateRange?> show({
    required BuildContext context,
    PeriodDateType initialType = PeriodDateType.day,
    DateTime? initialStartDate,
    DateTime? initialEndDate,
    DateTime? firstDate,
    DateTime? lastDate,
    bool canChangeType = false,
  }) {
    return showDialog<PeriodDateRange>(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: PeriodDatePicker(
            initialType: initialType,
            initialStartDate: initialStartDate,
            initialEndDate: initialEndDate,
            firstDate: firstDate,
            lastDate: lastDate,
            canChangeType: canChangeType,
          ),
        );
      },
    );
  }
}

class _PeriodDatePickerContent extends StatelessWidget {
  const _PeriodDatePickerContent();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Period Type Selection (only show if canChangeType is true)
          Consumer<PeriodDatePickerProvider>(
            builder: (context, provider, child) {
              if (!context
                  .findAncestorWidgetOfExactType<PeriodDatePicker>()!
                  .canChangeType) {
                return const SizedBox.shrink();
              }

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children:
                          PeriodDateType.values.map((PeriodDateType type) {
                            return Expanded(
                              child: RadioListTile<PeriodDateType>(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  provider.getTypeLabel(type),
                                  style: const TextStyle(fontSize: 14),
                                ),
                                value: type,
                                groupValue: provider.selectedType,
                                onChanged: (PeriodDateType? value) {
                                  if (value != null) {
                                    provider.setSelectedType(value);
                                  }
                                },
                              ),
                            );
                          }).toList(),
                    ),
                  ),
                  const Divider(height: 1),
                ],
              );
            },
          ),

          // Cupertino-style picker wheel
          const Expanded(child: _PickerWheel()),

          const Divider(height: 1),

          // Action buttons
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Confirm button
                Consumer<PeriodDatePickerProvider>(
                  builder: (context, provider, child) {
                    return SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed:
                            provider.selectedYear != null
                                ? () {
                                  final PeriodDateRange range = PeriodDateRange(
                                    startDate: provider.getStartDate(),
                                    endDate: provider.getEndDate(),
                                    type: provider.selectedType,
                                  );
                                  Navigator.of(context).pop(range);
                                }
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Confirm',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 8),

                // Cancel button
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontSize: 16, color: Colors.black),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerWheel extends StatelessWidget {
  const _PickerWheel();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Year picker
        const Expanded(flex: 2, child: _YearPicker()),

        // Period picker (month/day/week)
        const Expanded(flex: 3, child: _PeriodPicker()),
      ],
    );
  }
}

class _YearPicker extends StatefulWidget {
  const _YearPicker();

  @override
  State<_YearPicker> createState() => _YearPickerState();
}

class _YearPickerState extends State<_YearPicker> {
  late FixedExtentScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = FixedExtentScrollController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ensure we scroll to the correct position after the provider is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final provider = Provider.of<PeriodDatePickerProvider>(
          context,
          listen: false,
        );
        final List<int> years = provider.getAvailableYears();
        if (years.isNotEmpty) {
          final int initialIndex = provider.getInitialYearIndex();
          if (initialIndex >= 0 && initialIndex < years.length) {
            _scrollController.animateToItem(
              initialIndex,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PeriodDatePickerProvider>(
      builder: (context, provider, child) {
        final List<int> years = provider.getAvailableYears();

        // Handle empty years list
        if (years.isEmpty) {
          return Container(
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: Colors.grey[300]!, width: 0.5),
              ),
            ),
            child: Container(
              alignment: Alignment.center,
              child: Text(
                'No years available',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: Colors.grey[300]!, width: 0.5),
            ),
          ),
          child: ListWheelScrollView.useDelegate(
            controller: _scrollController,
            itemExtent: 50,
            perspective: 0.005,
            diameterRatio: 1.2,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (int index) {
              if (index >= 0 && index < years.length) {
                provider.setSelectedYear(years[index]);
              }
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: years.length,
              builder: (BuildContext context, int index) {
                if (index >= years.length) return const SizedBox.shrink();

                final int year = years[index];
                final bool isSelected = provider.selectedYear == year;

                return Container(
                  alignment: Alignment.center,
                  child: Text(
                    year.toString(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? Colors.black : Colors.grey[600],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _PeriodPicker extends StatelessWidget {
  const _PeriodPicker();

  @override
  Widget build(BuildContext context) {
    return Consumer<PeriodDatePickerProvider>(
      builder: (context, provider, child) {
        if (provider.selectedYear == null) {
          return Container(
            alignment: Alignment.center,
            child: Text(
              'Select Year First',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          );
        }

        switch (provider.selectedType) {
          case PeriodDateType.day:
            return const _DayPicker();
          case PeriodDateType.week:
            return const _WeekPicker();
          case PeriodDateType.month:
            return const _MonthPicker();
        }
      },
    );
  }
}

class _DayPicker extends StatefulWidget {
  const _DayPicker();

  @override
  State<_DayPicker> createState() => _DayPickerState();
}

class _DayPickerState extends State<_DayPicker> {
  late FixedExtentScrollController _monthScrollController;
  late FixedExtentScrollController _dayScrollController;

  @override
  void initState() {
    super.initState();
    _monthScrollController = FixedExtentScrollController();
    _dayScrollController = FixedExtentScrollController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ensure we scroll to the correct position after the provider is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshScrollPositions();
      }
    });
  }

  void _refreshScrollPositions() {
    final provider = Provider.of<PeriodDatePickerProvider>(
      context,
      listen: false,
    );
    final List<MonthRange> months = provider.getAvailableMonths();
    final List<int> days = provider.getAvailableDays();

    if (months.isNotEmpty) {
      final int monthIndex = provider.getInitialMonthIndex();
      if (monthIndex >= 0 && monthIndex < months.length) {
        _monthScrollController.animateToItem(
          monthIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }

    if (days.isNotEmpty) {
      final int dayIndex = provider.getInitialDayIndex();
      if (dayIndex >= 0 && dayIndex < days.length) {
        _dayScrollController.animateToItem(
          dayIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  @override
  void dispose() {
    _monthScrollController.dispose();
    _dayScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PeriodDatePickerProvider>(
      builder: (context, provider, child) {
        final List<MonthRange> months = provider.getAvailableMonths();
        final List<int> days = provider.getAvailableDays();

        // Handle empty months list
        if (months.isEmpty) {
          return Container(
            alignment: Alignment.center,
            child: Text(
              'No months available',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          );
        }

        return Row(
          children: [
            // Month picker
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(color: Colors.grey[300]!, width: 0.5),
                  ),
                ),
                child: ListWheelScrollView.useDelegate(
                  controller: _monthScrollController,
                  itemExtent: 50,
                  perspective: 0.005,
                  diameterRatio: 1.2,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (int index) {
                    if (index >= 0 && index < months.length) {
                      provider.setSelectedMonth(months[index]);
                    }
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: months.length,
                    builder: (BuildContext context, int index) {
                      if (index >= months.length) {
                        return const SizedBox.shrink();
                      }

                      final MonthRange monthRange = months[index];
                      final bool isSelected =
                          provider.selectedMonth?.startDate.isAtSameMomentAs(
                            monthRange.startDate,
                          ) ??
                          false;

                      return Container(
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              monthRange.startDate.month.toString(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight:
                                    isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                color:
                                    isSelected
                                        ? Colors.black
                                        : Colors.grey[600],
                              ),
                            ),
                            if (monthRange.isPartialMonth)
                              Text(
                                'Partial',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.orange[600],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Day picker
            Expanded(
              child:
                  days.isEmpty
                      ? Container(
                        alignment: Alignment.center,
                        child: Text(
                          'No days available',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      )
                      : ListWheelScrollView.useDelegate(
                        controller: _dayScrollController,
                        itemExtent: 50,
                        perspective: 0.005,
                        diameterRatio: 1.2,
                        physics: const FixedExtentScrollPhysics(),
                        onSelectedItemChanged: (int index) {
                          if (index >= 0 && index < days.length) {
                            provider.setSelectedDay(days[index]);
                          }
                        },
                        childDelegate: ListWheelChildBuilderDelegate(
                          childCount: days.length,
                          builder: (BuildContext context, int index) {
                            if (index >= days.length) {
                              return const SizedBox.shrink();
                            }

                            final int day = days[index];
                            final bool isSelected = provider.selectedDay == day;

                            return Container(
                              alignment: Alignment.center,
                              child: Text(
                                day.toString(),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight:
                                      isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                  color:
                                      isSelected
                                          ? Colors.black
                                          : Colors.grey[600],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
            ),
          ],
        );
      },
    );
  }
}

class _WeekPicker extends StatefulWidget {
  const _WeekPicker();

  @override
  State<_WeekPicker> createState() => _WeekPickerState();
}

class _WeekPickerState extends State<_WeekPicker> {
  late FixedExtentScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = FixedExtentScrollController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ensure we scroll to the correct position after the provider is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final provider = Provider.of<PeriodDatePickerProvider>(
          context,
          listen: false,
        );
        final List<WeekRange> weeks = provider.getAvailableWeeks();
        if (weeks.isNotEmpty) {
          final int initialIndex = provider.getInitialWeekIndex();
          if (initialIndex >= 0 && initialIndex < weeks.length) {
            _scrollController.animateToItem(
              initialIndex,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PeriodDatePickerProvider>(
      builder: (context, provider, child) {
        final List<WeekRange> weeks = provider.getAvailableWeeks();

        // Handle empty weeks list
        if (weeks.isEmpty) {
          return Container(
            alignment: Alignment.center,
            child: Text(
              'No weeks available',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          );
        }

        return ListWheelScrollView.useDelegate(
          controller: _scrollController,
          itemExtent: 50,
          perspective: 0.005,
          diameterRatio: 1.2,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: (int index) {
            if (index >= 0 && index < weeks.length) {
              provider.setSelectedWeekRange(weeks[index]);
            }
          },
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: weeks.length,
            builder: (BuildContext context, int index) {
              if (index >= weeks.length) return const SizedBox.shrink();

              final WeekRange weekRange = weeks[index];
              final bool isSelected =
                  provider.selectedWeek?.startDate == weekRange.startDate;

              return Container(
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      weekRange.displayRange,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.black : Colors.grey[600],
                      ),
                    ),
                    if (weekRange.isPartialWeek)
                      Text(
                        'Partial',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _MonthPicker extends StatefulWidget {
  const _MonthPicker();

  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  late FixedExtentScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = FixedExtentScrollController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ensure we scroll to the correct position after the provider is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final provider = Provider.of<PeriodDatePickerProvider>(
          context,
          listen: false,
        );
        final List<MonthRange> months = provider.getAvailableMonths();
        if (months.isNotEmpty) {
          final int initialIndex = provider.getInitialMonthIndex();
          if (initialIndex >= 0 && initialIndex < months.length) {
            _scrollController.animateToItem(
              initialIndex,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PeriodDatePickerProvider>(
      builder: (context, provider, child) {
        final List<MonthRange> months = provider.getAvailableMonths();

        // Handle empty months list
        if (months.isEmpty) {
          return Container(
            alignment: Alignment.center,
            child: Text(
              'No months available',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          );
        }

        return ListWheelScrollView.useDelegate(
          controller: _scrollController,
          itemExtent: 50,
          perspective: 0.005,
          diameterRatio: 1.2,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: (int index) {
            if (index >= 0 && index < months.length) {
              provider.setSelectedMonth(months[index]);
            }
          },
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: months.length,
            builder: (BuildContext context, int index) {
              if (index >= months.length) return const SizedBox.shrink();

              final MonthRange monthRange = months[index];
              final bool isSelected =
                  provider.selectedMonth?.startDate.isAtSameMomentAs(
                    monthRange.startDate,
                  ) ??
                  false;

              return Container(
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      monthRange.displayRange,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.black : Colors.grey[600],
                      ),
                    ),
                    if (monthRange.isPartialMonth)
                      Text(
                        'Partial',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.orange[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
