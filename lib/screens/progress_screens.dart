import 'package:flutter/material.dart';
import 'package:sankalp/features/home/data/sankalp_progress_repository.dart';
import 'package:sankalp/features/home/data/user_sankalp_repository.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

// ───────────────────────── 13. PROGRESS DASHBOARD ─────────────────────────

class ProgressDashboardScreen extends StatefulWidget {
  const ProgressDashboardScreen({super.key});

  @override
  State<ProgressDashboardScreen> createState() =>
      _ProgressDashboardScreenState();
}

class _ProgressDashboardScreenState extends State<ProgressDashboardScreen> {
  bool _isLoading = true;
  String? _error;

  int _written = 0;
  int _target = 0;
  double _dailyAverage = 0;

  int _currentStreak = 0;
  int _longestStreak = 0;
  int _totalActiveDays = 0;

  DateTime? _startedAt;

  List<Map<String, dynamic>> _dailyTargetHistory = [];

  final Map<String, int> _progressByDate = {};
  final Map<String, Map<String, dynamic>> _calendarDetailsByDate = {};

  DateTime _month = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  static const List<String> _monthNames = [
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

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  int _toInt(dynamic value) {
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  // int get _selectedDayCount {
  //   return _progressByDate[_dateKey(_selectedDate)] ?? 0;
  // }

  Future<void> _loadProgress() async {
    final sankalpId = AppState.createdSankalpId;

    if (sankalpId == null || sankalpId <= 0) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = 'Sankalp not found. Please create your Sankalp first.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final dashboard = await SankalpProgressRepository.fetchDashboard(
        sankalpId,
        month: '${_month.year}-${_month.month.toString().padLeft(2, '0')}',
      );

      final sankalp = Map<String, dynamic>.from(
        dashboard['sankalp'] ?? {},
      );

      final lifetime = Map<String, dynamic>.from(
        dashboard['lifetime_summary'] ?? {},
      );

      final streak = Map<String, dynamic>.from(
        dashboard['streak'] ?? {},
      );

      final calendar = Map<String, dynamic>.from(
        dashboard['calendar'] ?? {},
      );

      final totalWritten = _toInt(lifetime['total_completed']);
      final totalTarget = _toInt(sankalp['target_count']);

      final startedAt = DateTime.tryParse(
        sankalp['started_at']?.toString() ?? '',
      );

      final currentStreak = _toInt(streak['current_streak']);
      final longestStreak = _toInt(streak['longest_streak']);
      final totalActiveDays = _toInt(streak['total_active_days']);

      final Map<String, int> progress = {};
      final Map<String, Map<String, dynamic>> calendarDetails = {};

      var dailyTotal = 0;
      var activeDates = 0;

      final days = calendar['days'];

      if (days is List) {
        for (final item in days) {
          if (item is! Map) continue;

          final date = item['date']?.toString() ?? '';
          if (date.isEmpty) continue;

          final details = Map<String, dynamic>.from(item);
          final count = _toInt(details['total_count']);

          progress[date] = count;
          calendarDetails[date] = details;

          if (count > 0) {
            dailyTotal += count;
            activeDates++;
          }
        }
      }

      final average = activeDates > 0 ? dailyTotal / activeDates : 0.0;

      // Existing Daily Target history functionality preserved.
      final dailyTargetHistory =
          await SankalpProgressRepository.fetchDailyTargetHistory(
        sankalpId,
      );

      if (!mounted) return;

      setState(() {
        _written = totalWritten;
        _target = totalTarget;
        _startedAt = startedAt;
        _dailyAverage = average;

        _currentStreak = currentStreak;
        _longestStreak = longestStreak;
        _totalActiveDays = totalActiveDays;

        _dailyTargetHistory = dailyTargetHistory;

        _progressByDate
          ..clear()
          ..addAll(progress);

        _calendarDetailsByDate
          ..clear()
          ..addAll(calendarDetails);

        AppState.written = totalWritten;
        AppState.target = totalTarget;

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _changeMonth(int amount) async {
    final newMonth = DateTime(
      _month.year,
      _month.month + amount,
    );

    final daysInMonth = DateTime(
      newMonth.year,
      newMonth.month + 1,
      0,
    ).day;

    final day =
        _selectedDate.day > daysInMonth ? daysInMonth : _selectedDate.day;

    setState(() {
      _month = newMonth;
      _selectedDate = DateTime(
        newMonth.year,
        newMonth.month,
        day,
      );
    });

    await _loadProgress();
  }

  String _startedDateText() {
    if (_startedAt == null) return '—';

    final date = _startedAt!.toLocal();

    return '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year}';
  }

  Widget _selectedDateBreakdown() {
    final details = _calendarDetailsByDate[_dateKey(_selectedDate)] ?? {};

    final writingCount = _toInt(details['writing_count']);
    final japCount = _toInt(details['jap_count']);
    final totalCount = _toInt(details['total_count']);
    final dailyTarget = _toInt(details['daily_target']);
    final remainingCount = _toInt(details['remaining_count']);

    final targetAchieved = details['target_achieved'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _detailRow('Writing Count', fmt(writingCount)),
        _detailRow('Jap Count', fmt(japCount)),
        const Divider(height: 18, color: AppColors.line),
        _detailRow('Total Completed', fmt(totalCount)),
        _detailRow('Daily Target', fmt(dailyTarget)),
        _detailRow('Remaining', fmt(remainingCount)),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              targetAchieved
                  ? Icons.check_circle_rounded
                  : Icons.info_outline_rounded,
              size: 17,
              color: targetAchieved ? AppColors.success : AppColors.muted,
            ),
            const SizedBox(width: 7),
            Text(
              targetAchieved ? 'Target Achieved' : 'Target Not Achieved',
              style: AppText.body(
                12,
                c: targetAchieved ? AppColors.success : AppColors.muted,
                w: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppText.body(12.5, c: AppColors.muted),
          ),
          Text(
            value,
            style: AppText.body(
              13,
              c: AppColors.ink,
              w: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deity = AppState.deity;

    final target = _target > 0 ? _target : 0;
    final safeWritten = _written.clamp(
      0,
      target > 0 ? target : _written,
    );

    final pct =
        target > 0 ? (safeWritten / target).clamp(0.0, 1.0).toDouble() : 0.0;

    return DevScaffold(
      title: 'Your Sankalp',
      showBack: false,
      navIndex: 2,
      scroll: false,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView()
              : RefreshIndicator(
                  onRefresh: _loadProgress,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        deity != null ? 'श्री ${deity.hi}' : 'Your Sankalp',
                        textAlign: TextAlign.center,
                        style: AppText.hindi(38),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${fmt(_written)} / ${fmt(target)}',
                        textAlign: TextAlign.center,
                        style: AppText.body(
                          16,
                          w: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: GradientProgress(
                              value: pct,
                              height: 11,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${(pct * 100).toStringAsFixed(2)}%',
                            style: AppText.body(
                              12.5,
                              c: AppColors.maroon,
                              w: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          StatBox(
                            label: 'Started',
                            value: _startedDateText(),
                          ),
                          StatBox(
                            label: 'Streak',
                            value: '$_currentStreak Days',
                          ),
                          StatBox(
                            label: 'Daily Avg',
                            value: fmt(_dailyAverage.round()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          StatBox(
                            label: 'Longest Streak',
                            value: '$_longestStreak Days',
                          ),
                          StatBox(
                            label: 'Active Days',
                            value: '$_totalActiveDays',
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Daily History',
                          style: AppText.display(18),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _historyCalendar(),
                      const SizedBox(height: 22),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Milestones',
                          style: AppText.display(18),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DevCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            if (_dailyTargetHistory.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                child: Text(
                                  'No daily targets set yet.',
                                  style: AppText.body(
                                    13,
                                    c: AppColors.muted,
                                  ),
                                ),
                              )
                            else
                              for (var i = 0;
                                  i < _dailyTargetHistory.length;
                                  i++) ...[
                                _milestoneItem(_dailyTargetHistory[i]),
                                if (i != _dailyTargetHistory.length - 1)
                                  const Divider(
                                    height: 1,
                                    color: AppColors.line,
                                  ),
                              ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Pull down to refresh your progress.',
                        textAlign: TextAlign.center,
                        style: AppText.body(
                          11,
                          c: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }

  Widget _historyCalendar() {
    final daysInMonth = DateTime(
      _month.year,
      _month.month + 1,
      0,
    ).day;

    final offset = DateTime(
          _month.year,
          _month.month,
          1,
        ).weekday -
        1;

    final cells = <int?>[
      for (var i = 0; i < offset; i++) null,
      for (var day = 1; day <= daysInMonth; day++) day,
    ];

    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final today = DateTime.now();

    return DevCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => _changeMonth(-1),
              ),
              Text(
                '${_monthNames[_month.month - 1]} ${_month.year}',
                style: AppText.display(16, c: AppColors.ink),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => _changeMonth(1),
              ),
            ],
          ),
          Row(
            children: [
              for (final weekday in [
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
                'Sun',
              ])
                Expanded(
                  child: Center(
                    child: Text(
                      weekday,
                      style: AppText.body(
                        10.5,
                        c: AppColors.muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var row = 0; row < cells.length / 7; row++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: _historyCell(
                        cells[row * 7 + col],
                        today,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Naam completed',
                style: AppText.body(
                  10.5,
                  c: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 14),
          Text(
            '${_selectedDate.day} '
            '${_monthNames[_selectedDate.month - 1]} '
            '${_selectedDate.year}',
            style: AppText.body(
              14,
              w: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          _selectedDateBreakdown(),
        ],
      ),
    );
  }

  Widget _historyCell(int? day, DateTime today) {
    if (day == null) {
      return const SizedBox(height: 38);
    }

    final date = DateTime(_month.year, _month.month, day);
    final count = _progressByDate[_dateKey(date)] ?? 0;

    final done = count > 0;

    final selected = date.year == _selectedDate.year &&
        date.month == _selectedDate.month &&
        date.day == _selectedDate.day;

    final isToday = today.year == date.year &&
        today.month == date.month &&
        today.day == date.day;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedDate = date;
        });
      },
      child: Center(
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? AppColors.success
                : done
                    ? AppColors.success.o(0.15)
                    : Colors.transparent,
            border: isToday
                ? Border.all(
                    color: AppColors.maroon,
                    width: 1.4,
                  )
                : null,
          ),
          child: Text(
            '$day',
            style: AppText.body(
              12.5,
              c: selected
                  ? Colors.white
                  : done
                      ? AppColors.success
                      : AppColors.ink,
              w: done || selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _milestoneItem(Map<String, dynamic> milestone) {
    final targetCount = _toInt(milestone['target_count']);

    final effectiveFrom = milestone['effective_from']?.toString() ?? '';

    final date = effectiveFrom.length >= 10
        ? DateTime.tryParse(effectiveFrom.substring(0, 10))
        : null;

    final dateText = date == null
        ? effectiveFrom
        : '${date.day.toString().padLeft(2, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Icon(
            Icons.flag_rounded,
            color: AppColors.gold,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${fmt(targetCount)} Naam',
                  style: AppText.body(
                    14.5,
                    w: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  dateText,
                  style: AppText.body(
                    11.5,
                    c: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Target Set',
            style: AppText.body(
              11.5,
              c: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppColors.maroon,
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Unable to load progress.',
              textAlign: TextAlign.center,
              style: AppText.body(
                14,
                c: AppColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Try Again',
              onTap: _loadProgress,
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── 14. SANKALP HISTORY ─────────────────────────

class SankalpHistoryScreen extends StatefulWidget {
  const SankalpHistoryScreen({super.key});

  @override
  State<SankalpHistoryScreen> createState() => _SankalpHistoryScreenState();
}

class _SankalpHistoryScreenState extends State<SankalpHistoryScreen> {
  DateTime _month = DateTime.now();
  DateTime _selectedDate = DateTime.now();

  bool _isLoading = true;
  String? _error;

  final Map<String, int> _progressByDate = {};

  static const _monthNames = [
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

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  Future<void> _loadHistory() async {
    final sankalpId = AppState.createdSankalpId;

    if (sankalpId == null || sankalpId <= 0) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = 'Sankalp not found. Please create your Sankalp first.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final records =
          await SankalpProgressRepository.fetchProgressHistory(sankalpId);

      final Map<String, int> progress = {};

      for (final record in records) {
        final date = record['progress_date']?.toString().trim();

        if (date == null || date.isEmpty) continue;

        final count = int.tryParse(record['count'].toString()) ?? 0;

        progress[date] = (progress[date] ?? 0) + count;
      }

      if (!mounted) return;

      setState(() {
        _progressByDate
          ..clear()
          ..addAll(progress);

        // Automatically select the latest date with recorded progress.
        if (progress.isNotEmpty) {
          final availableDates = progress.keys
              .map((date) => DateTime.tryParse(date))
              .whereType<DateTime>()
              .toList();

          if (availableDates.isNotEmpty) {
            availableDates.sort((a, b) => a.compareTo(b));

            final latestDate = availableDates.last;

            _selectedDate = latestDate;
            _month = DateTime(latestDate.year, latestDate.month);
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  int get _selectedDayCount {
    return _progressByDate[_dateKey(_selectedDate)] ?? 0;
  }

  void _changeMonth(int amount) {
    setState(() {
      _month = DateTime(_month.year, _month.month + amount);

      final daysInMonth = DateTime(
        _month.year,
        _month.month + 1,
        0,
      ).day;

      final day =
          _selectedDate.day > daysInMonth ? daysInMonth : _selectedDate.day;

      _selectedDate = DateTime(_month.year, _month.month, day);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return DevScaffold(
        title: 'Sankalp History',
        scroll: false,
        bottom: null,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return DevScaffold(
        title: 'Sankalp History',
        scroll: false,
        bottom: null,
        body: _errorView(),
      );
    }

    final daysInMonth = DateTime(
      _month.year,
      _month.month + 1,
      0,
    ).day;

    final offset = DateTime(
          _month.year,
          _month.month,
          1,
        ).weekday -
        1;

    final cells = <int?>[
      for (var i = 0; i < offset; i++) null,
      for (var day = 1; day <= daysInMonth; day++) day,
    ];

    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final today = DateTime.now();

    return DevScaffold(
      title: 'Sankalp History',
      scroll: false,
      bottom: null,
      body: RefreshIndicator(
        onRefresh: _loadHistory,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _changeMonth(-1),
                ),
                Text(
                  '${_monthNames[_month.month - 1]} ${_month.year}',
                  style: AppText.display(18, c: AppColors.ink),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
            Row(
              children: [
                for (final weekday in [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ])
                  Expanded(
                    child: Center(
                      child: Text(
                        weekday,
                        style: AppText.body(10.5, c: AppColors.muted),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var row = 0; row < cells.length / 7; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _cell(
                          cells[row * 7 + col],
                          today,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            DevCard(
              child: Column(
                children: [
                  Text(
                    '${_selectedDate.day} '
                    '${_monthNames[_selectedDate.month - 1]} '
                    '${_selectedDate.year}',
                    style: AppText.body(14, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedDayCount > 0
                        ? '${fmt(_selectedDayCount)} Naam completed'
                        : 'No Naam written',
                    style: AppText.body(13, c: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'View Details',
                    onTap: () {
                      if (_selectedDayCount > 0) {
                        showDemoSnack(
                          context,
                          '${fmt(_selectedDayCount)} Naam completed on this day.',
                        );
                      } else {
                        showDemoSnack(
                          context,
                          'No Naam progress recorded for this day.',
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppColors.maroon,
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Unable to load history.',
              textAlign: TextAlign.center,
              style: AppText.body(14, c: AppColors.muted),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Try Again',
              onTap: _loadHistory,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(int? day, DateTime today) {
    if (day == null) {
      return const SizedBox(height: 36);
    }

    final date = DateTime(_month.year, _month.month, day);
    final done = (_progressByDate[_dateKey(date)] ?? 0) > 0;

    final selected = date.year == _selectedDate.year &&
        date.month == _selectedDate.month &&
        date.day == _selectedDate.day;

    final isToday = today.year == date.year &&
        today.month == date.month &&
        today.day == date.day;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedDate = date;
        });
      },
      child: Center(
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? AppColors.success
                : done
                    ? AppColors.success.o(0.15)
                    : Colors.transparent,
            border: isToday
                ? Border.all(
                    color: AppColors.maroon,
                    width: 1.4,
                  )
                : null,
          ),
          child: Text(
            '$day',
            style: AppText.body(
              12.5,
              c: selected
                  ? Colors.white
                  : done
                      ? AppColors.success
                      : AppColors.ink,
              w: done || selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── 15. MY SANKALPS ─────────────────────────

class MySankalpsScreen extends StatefulWidget {
  const MySankalpsScreen({super.key});

  @override
  State<MySankalpsScreen> createState() => _MySankalpsScreenState();
}

class _MySankalpsScreenState extends State<MySankalpsScreen> {
  bool _isLoading = true;
  String? _error;

  List<Map<String, dynamic>> _sankalps = [];

  @override
  void initState() {
    super.initState();
    _loadSankalps();
  }

  Future<void> _loadSankalps() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await UserSankalpRepository.fetchMySankalps();

      debugPrint('SANKALP API COUNT: ${result.length}');
      debugPrint('SANKALP API DATA: $result');

      if (!mounted) return;

      setState(() {
        _sankalps = result;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('MY SANKALPS ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  int _intValue(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic> _safeMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return <String, dynamic>{};
  }

  String _status(Map<String, dynamic> sankalp) {
    return sankalp['status']?.toString().trim().toLowerCase() ?? '';
  }

  Deity _getDeity(Map<String, dynamic> sankalp) {
    final naam = _safeMap(sankalp['naam']);

    final icon = naam['icon']?.toString().trim();

    String? imageUrl;

    if (icon != null && icon.isNotEmpty) {
      if (icon.startsWith('http://') || icon.startsWith('https://')) {
        imageUrl = icon;
      } else {
        final imagePath = icon.startsWith('/') ? icon.substring(1) : icon;

        imageUrl =
            'https://sankalp.premierwebtechservices.com/storage/$imagePath';
      }
    }

    return Deity(
      _intValue(naam['id']).toString(),
      naam['name_hindi']?.toString() ?? '',
      naam['name']?.toString() ?? 'Naam',
      'ॐ',
      AppColors.maroon,
      AppColors.gold,
      imageUrl: imageUrl,
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Text(
        text,
        style: AppText.display(16, c: AppColors.ink),
      ),
    );
  }

  Widget _item(Map<String, dynamic> sankalp) {
    final naam = _safeMap(sankalp['naam']);

    final total = _intValue(sankalp['target_count']);
    final completed = _intValue(sankalp['completed_count']);

    final safeTotal = total > 0 ? total : 0;
    final safeDone = completed.clamp(0, safeTotal).toInt();

    final percentage =
        safeTotal > 0 ? (safeDone / safeTotal).clamp(0.0, 1.0).toDouble() : 0.0;

    final hindiName = naam['name_hindi']?.toString() ?? '';
    final englishName = naam['name']?.toString() ?? 'Naam';

    final title = hindiName.isNotEmpty ? '$hindiName नाम' : '$englishName Naam';

    final isCompleted = _status(sankalp) == 'completed';
    final deity = _getDeity(sankalp);

    final sankalpId = _intValue(sankalp['id']);

    // Family linkage returned by GET /user-sankalps API.
    final familyLink = _safeMap(sankalp['family_link']);

    final hasFamilyLink =
        familyLink.isNotEmpty && familyLink['family_id'] != null;

    return _SankalpCard(
      sankalpId: sankalpId,
      title: title,
      deity: deity,
      completed: safeDone,
      total: safeTotal,
      percentage: percentage,
      isCompleted: isCompleted,

      // Family information (null when Sankalp is not linked).
      familyLink: hasFamilyLink ? familyLink : null,

      onOpen: () {
        if (sankalpId <= 0) {
          showDemoSnack(
            context,
            'Invalid Sankalp. Please refresh and try again.',
          );
          return;
        }

        AppState.createdSankalpId = sankalpId;
        AppState.target = safeTotal;
        AppState.written = safeDone;
        AppState.deity = deity;

        Navigator.pushNamed(
          context,
          isCompleted ? '/completion' : '/progress',
        );
      },
    );
  }

  Widget _emptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.menu_book_rounded,
              size: 44,
              color: AppColors.maroon,
            ),
            const SizedBox(height: 12),
            Text(
              'You have not created any Sankalp yet.',
              textAlign: TextAlign.center,
              style: AppText.body(14, c: AppColors.muted),
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Choose Naam',
              trailing: Icons.arrow_forward_rounded,
              onTap: () => Navigator.pushNamed(context, '/library'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppColors.maroon,
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Unable to load Sankalps.',
              textAlign: TextAlign.center,
              style: AppText.body(14, c: AppColors.muted),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Try Again',
              onTap: _loadSankalps,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeSankalps =
        _sankalps.where((item) => _status(item) == 'active').toList();

    final completedSankalps =
        _sankalps.where((item) => _status(item) == 'completed').toList();

    return DevScaffold(
      title: 'My Sankalps',
      scroll: false,
      bottom: PrimaryButton(
        label: 'New Sankalp',
        leading: Icons.add_rounded,
        onTap: () => Navigator.pushNamed(context, '/library'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView()
              : _sankalps.isEmpty
                  ? _emptyView()
                  : RefreshIndicator(
                      onRefresh: _loadSankalps,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          if (activeSankalps.isNotEmpty) ...[
                            _label('Active'),
                            for (final sankalp in activeSankalps)
                              _item(sankalp),
                          ],
                          if (completedSankalps.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _label('Completed'),
                            for (final sankalp in completedSankalps)
                              _item(sankalp),
                          ],
                        ],
                      ),
                    ),
    );
  }
}

// ───────────────────────── SANKALP CARD ─────────────────────────

class _SankalpCard extends StatefulWidget {
  final int sankalpId;
  final String title;
  final Deity deity;
  final int completed;
  final int total;
  final double percentage;
  final bool isCompleted;
  final VoidCallback onOpen;

  // Family linkage information from API.
  final Map<String, dynamic>? familyLink;

  const _SankalpCard({
    required this.sankalpId,
    required this.title,
    required this.deity,
    required this.completed,
    required this.total,
    required this.percentage,
    required this.isCompleted,
    required this.onOpen,
    this.familyLink,
  });

  @override
  State<_SankalpCard> createState() => _SankalpCardState();
}

class _SankalpCardState extends State<_SankalpCard> {
  int? _dailyTarget;
  int _completedToday = 0;

  bool _isLoadingTarget = true;
  bool _isSavingTarget = false;

  String? _targetError;

  @override
  void initState() {
    super.initState();

    if (!widget.isCompleted) {
      _loadDailyTarget();
    } else {
      _isLoadingTarget = false;
    }
  }

  int? _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '');
  }

  Map<String, dynamic>? _readMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return null;
  }

  // Family linked information.
  Widget _familyLinkSection() {
    final family = widget.familyLink;

    if (family == null || family.isEmpty) {
      return const SizedBox.shrink();
    }

    final familyName = family['family_name']?.toString().trim() ?? 'Family';

    final role = family['role']?.toString().toLowerCase() ?? '';

    final roleLabel = role == 'owner'
        ? 'Family Owner'
        : role == 'member'
            ? 'Family Member'
            : 'Family Participant';

    final familyTarget = _readInt(family['family_target_count']) ?? 0;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.groups_rounded,
                color: AppColors.maroon,
                size: 21,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Linked to $familyName',
                  style: AppText.body(
                    13,
                    c: AppColors.maroon,
                    w: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.only(left: 29),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roleLabel,
                  style: AppText.body(
                    11.5,
                    c: AppColors.muted,
                    w: FontWeight.w600,
                  ),
                ),
                if (familyTarget > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Family Target: ${fmt(familyTarget)} Naam',
                    style: AppText.body(
                      12,
                      c: AppColors.ink,
                      w: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Your personal Sankalp target remains separate.',
                  style: AppText.body(
                    10.5,
                    c: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadDailyTarget() async {
    if (widget.sankalpId <= 0) {
      if (!mounted) return;

      setState(() {
        _isLoadingTarget = false;
        _targetError = 'Invalid Sankalp ID.';
      });
      return;
    }

    if (mounted) {
      setState(() {
        _isLoadingTarget = true;
        _targetError = null;
      });
    }

    try {
      final response = await SankalpProgressRepository.fetchTodaySummary(
        widget.sankalpId,
      );

      final summary = _readMap(response);

      if (summary == null) {
        throw Exception('Invalid daily target response.');
      }

      final dailyTarget = _readMap(summary['daily_target']);

      if (!mounted) return;

      setState(() {
        _dailyTarget = _readInt(dailyTarget?['target_count']);
        _completedToday = _readInt(summary['completed_today']) ?? 0;
        _isLoadingTarget = false;
        _targetError = null;
      });
    } catch (e) {
      debugPrint(
        'DAILY TARGET LOAD ERROR (${widget.sankalpId}): $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoadingTarget = false;
        _targetError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _showTargetDialog() async {
    if (_isSavingTarget) return;

    final target = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _DailyTargetDialog(
          title: widget.title,
          currentTarget: _dailyTarget,
        );
      },
    );

    if (target == null || !mounted) return;

    await _saveDailyTarget(target);
  }

  Future<void> _saveDailyTarget(int targetCount) async {
    if (_isSavingTarget) return;

    setState(() {
      _isSavingTarget = true;
      _targetError = null;
    });

    try {
      await SankalpProgressRepository.setDailyTarget(
        sankalpId: widget.sankalpId,
        targetCount: targetCount,
      );

      await _loadDailyTarget();

      if (!mounted) return;

      setState(() {
        _isSavingTarget = false;
        _dailyTarget = targetCount;
      });

      showDemoSnack(
        context,
        'Daily target saved successfully 🙏',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSavingTarget = false;
        _targetError = e.toString().replaceFirst('Exception: ', '');
      });

      showDemoSnack(
        context,
        'Unable to save daily target: $_targetError',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dailyProgress = _dailyTarget != null && _dailyTarget! > 0
        ? (_completedToday / _dailyTarget!).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return DevCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      onTap: widget.onOpen,
      child: Column(
        children: [
          Row(
            children: [
              DeityAvatar(
                deity: widget.deity,
                size: 56,
                radius: 10,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: AppText.hindi(
                        16,
                        c: AppColors.maroon,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${fmt(widget.completed)} / ${fmt(widget.total)}',
                      style: AppText.body(
                        12.5,
                        w: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: GradientProgress(
                            value: widget.percentage,
                            height: 7,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(widget.percentage * 100).round()}%',
                          style: AppText.body(
                            11,
                            c: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Family linkage: personal target remains independent.
          if (widget.familyLink != null) _familyLinkSection(),

          // Daily Target section: active Sankalps only.
          if (!widget.isCompleted) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            if (_isLoadingTarget)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text('Loading daily target...'),
                  ],
                ),
              )
            else ...[
              Row(
                children: [
                  Icon(
                    Icons.flag_rounded,
                    size: 18,
                    color: AppColors.maroon,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _dailyTarget != null && _dailyTarget! > 0
                          ? 'Daily Target: ${fmt(_dailyTarget!)}'
                          : 'Daily Target: Not Set',
                      style: AppText.body(
                        13,
                        c: AppColors.maroon,
                        w: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_dailyTarget != null && _dailyTarget! > 0)
                    Text(
                      '${fmt(_completedToday)} / ${fmt(_dailyTarget!)}',
                      style: AppText.body(
                        11,
                        c: AppColors.muted,
                      ),
                    ),
                ],
              ),
              if (_dailyTarget != null && _dailyTarget! > 0) ...[
                const SizedBox(height: 8),
                GradientProgress(
                  value: dailyProgress,
                  height: 6,
                ),
              ],
              if (_targetError != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Could not load daily target. You can retry below.',
                  style: AppText.body(
                    11,
                    c: AppColors.muted,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isSavingTarget
                      ? null
                      : _targetError != null
                          ? _loadDailyTarget
                          : _showTargetDialog,
                  icon: _isSavingTarget
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          _targetError != null
                              ? Icons.refresh_rounded
                              : _dailyTarget != null && _dailyTarget! > 0
                                  ? Icons.edit_rounded
                                  : Icons.add_rounded,
                        ),
                  label: Text(
                    _isSavingTarget
                        ? 'Saving...'
                        : _targetError != null
                            ? 'Retry Daily Target'
                            : _dailyTarget != null && _dailyTarget! > 0
                                ? 'Update Daily Target'
                                : 'Set Daily Target',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.maroon,
                    side: BorderSide(
                      color: AppColors.maroon.withValues(alpha: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// ───────────────────────── DAILY TARGET DIALOG ─────────────────────────

class _DailyTargetDialog extends StatefulWidget {
  final String title;
  final int? currentTarget;

  const _DailyTargetDialog({
    required this.title,
    required this.currentTarget,
  });

  @override
  State<_DailyTargetDialog> createState() => _DailyTargetDialogState();
}

class _DailyTargetDialogState extends State<_DailyTargetDialog> {
  late final TextEditingController _controller;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(
      text: widget.currentTarget?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    final value = int.parse(_controller.text.trim());

    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final isUpdate = widget.currentTarget != null && widget.currentTarget! > 0;

    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Text(
        isUpdate ? 'Update Daily Target' : 'Set Daily Target',
        style: AppText.display(
          20,
          c: AppColors.maroon,
        ),
      ),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: AppText.body(
                  13,
                  c: AppColors.muted,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: 'Daily Naam Target',
                  hintText: 'Example: 108',
                  prefixIcon: const Icon(Icons.flag_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                validator: (value) {
                  final count = int.tryParse(value?.trim() ?? '');

                  if (count == null || count <= 0) {
                    return 'Enter a valid target greater than 0.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Your target will be saved for this Sankalp only.',
                style: AppText.body(
                  11,
                  c: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.maroon,
            foregroundColor: Colors.white,
          ),
          onPressed: _save,
          child: const Text('Save Target'),
        ),
      ],
    );
  }
}
