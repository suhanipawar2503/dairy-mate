import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/milk_history_item.dart';
import 'package:dairymate/screens/milk_record_details_screen.dart';

class MonthlyMilkRecordsScreen extends StatefulWidget {
  final DateTime initialMonth;

  const MonthlyMilkRecordsScreen({super.key, required this.initialMonth});

  @override
  State<MonthlyMilkRecordsScreen> createState() => _MonthlyMilkRecordsScreenState();
}

class _MonthlyMilkRecordsScreenState extends State<MonthlyMilkRecordsScreen> {
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateTime(widget.initialMonth.year, widget.initialMonth.month);
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
  }

  Future<void> _selectMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'SELECT MONTH',
    );
    if (picked != null) {
      setState(() {
        _selectedMonth = DateTime(picked.year, picked.month);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        final monthRecords = provider.milkRecords.where((r) =>
            r.date.year == _selectedMonth.year && r.date.month == _selectedMonth.month).toList()
          ..sort((a, b) => b.date.compareTo(a.date));

        final totalMilk = monthRecords.fold<double>(0, (sum, r) => sum + r.totalMilk);
        final cowMilk = monthRecords.fold<double>(0, (sum, r) => sum + r.cowTotal);
        final buffaloMilk = monthRecords.fold<double>(0, (sum, r) => sum + r.buffaloTotal);

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 28,
                  width: 28,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Image.asset('assets/logo.jpeg', fit: BoxFit.contain),
                ),
                const SizedBox(width: 12),
                const Text('Milk History', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            centerTitle: true,
          ),
          body: Column(
            children: [
              _buildMonthSelector(context),
              _buildMonthlySummary(context, totalMilk, cowMilk, buffaloMilk),
              Expanded(
                child: monthRecords.isEmpty
                    ? _buildEmptyState(context)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: monthRecords.length,
                        itemBuilder: (context, index) {
                          final record = monthRecords[index];
                          return MilkHistoryItem(
                            record: record,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MilkRecordDetailsScreen(record: record),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMonthSelector(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final monthDisplay = DateFormat('MMMM yyyy').format(_selectedMonth);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton.filledTonal(
            onPressed: _previousMonth,
            icon: const Icon(Icons.chevron_left_rounded, size: 20),
            style: IconButton.styleFrom(backgroundColor: colorScheme.surface),
          ),
          InkWell(
            onTap: _selectMonth,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month_rounded, size: 20, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    monthDisplay,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ),
          IconButton.filledTonal(
            onPressed: _nextMonth,
            icon: const Icon(Icons.chevron_right_rounded, size: 20),
            style: IconButton.styleFrom(backgroundColor: colorScheme.surface),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlySummary(BuildContext context, double total, double cow, double buffalo) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem(context, 'Total', AppDateUtils.formatQuantity(total), colorScheme.primary),
          _buildSummaryItem(context, 'Cow', AppDateUtils.formatQuantity(cow), Colors.brown.shade400),
          _buildSummaryItem(context, 'Buffalo', AppDateUtils.formatQuantity(buffalo), Colors.blueGrey.shade400),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(BuildContext context, String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: color),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.outline),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.water_drop_outlined, size: 64, color: theme.colorScheme.outline.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            'No records for this month.',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
