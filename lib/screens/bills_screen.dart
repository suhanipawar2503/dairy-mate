import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/models/weekly_bill.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/dashboard_card.dart';

class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        // Current week summary calculation
        final todayIso = AppDateUtils.getTodayIso();
        final weekRange = AppDateUtils.getWeekRangeForDate(todayIso, weekStartsWithMonday: true);
        final weekStart = DateTime.parse(weekRange['start']!);
        final weekEnd = DateTime.parse(weekRange['end']!);

        final thisWeekRecords = provider.milkRecords.where((r) {
          final d = DateTime(r.date.year, r.date.month, r.date.day);
          return (d.isAfter(weekStart.subtract(const Duration(seconds: 1))) &&
              d.isBefore(weekEnd.add(const Duration(days: 1))));
        }).toList();

        final qty = CalculationService.calculateQuantities(thisWeekRecords);
        final totalMilkThisWeek = qty['total'] ?? 0.0;
        final estimatedAmountThisWeek = (qty['cowTotal']! * provider.settings.cowRate) +
            (qty['buffaloTotal']! * provider.settings.buffaloRate);

        // Historical bills
        final bills = List<WeeklyBill>.from(provider.weeklyBills);
        bills.sort((a, b) => b.startDate.compareTo(a.startDate));

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: () => provider.refreshAll(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildSummarySection(context, provider, totalMilkThisWeek, estimatedAmountThisWeek),
                const SizedBox(height: 32),
                _buildSectionTitle(context, 'Weekly Bills'),
                const SizedBox(height: 12),
                if (bills.isEmpty)
                  _buildEmptyState(context)
                else
                  ...bills.map((bill) => _buildBillCard(context, bill, provider)),
                const SizedBox(height: 80),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _generateBill(context, provider),
            icon: const Icon(Icons.add_chart),
            label: const Text('Generate Weekly Bill'),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    final currentMonth = DateFormat('MMMM yyyy').format(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bills & Payments',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        Text(
          currentMonth,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
      ],
    );
  }

  Widget _buildSummarySection(BuildContext context, DairyProvider provider, double totalMilk, double amount) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSmallSummary(context, 'This Week Milk', AppDateUtils.formatQuantity(totalMilk), Icons.water_drop, Colors.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSmallSummary(context, 'Milk Rates', 'C:₹${provider.settings.cowRate.toInt()} | B:₹${provider.settings.buffaloRate.toInt()}', Icons.currency_rupee, Colors.orange),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildSmallSummary(context, 'Estimated Weekly Amount', AppDateUtils.formatCurrency(amount), Icons.account_balance_wallet, Colors.green),
      ],
    );
  }

  Widget _buildSmallSummary(BuildContext context, String title, String val, IconData icon, Color color) {
    final theme = Theme.of(context);
    return DashboardCard(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
                Text(val, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold));
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text("No weekly bills generated yet.", style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.outline)),
          ],
        ),
      ),
    );
  }

  Widget _buildBillCard(BuildContext context, WeeklyBill bill, DairyProvider provider) {
    final theme = Theme.of(context);
    final weekRange = AppDateUtils.formatWeekRangeDisplay(
      AppDateUtils.formatDateToIso(bill.startDate),
      AppDateUtils.formatDateToIso(bill.endDate),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(weekRange, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      Text('Generated on ${DateFormat('dd MMM yyyy').format(bill.createdAt)}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(8)),
                      child: Text(AppDateUtils.formatCurrency(bill.totalAmount), style: TextStyle(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: theme.colorScheme.error,
                      onPressed: () => _confirmDelete(context, bill, provider),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildBillDetail(context, 'Cow', AppDateUtils.formatQuantity(bill.cowQuantity)),
                _buildBillDetail(context, 'Buffalo', AppDateUtils.formatQuantity(bill.buffaloQuantity)),
                _buildBillDetail(context, 'Total Milk', AppDateUtils.formatQuantity(bill.totalMilk)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillDetail(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
        Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Future<void> _generateBill(BuildContext context, DairyProvider provider) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Select Date Range for Bill',
    );

    if (range != null) {
      final records = provider.milkRecords.where((r) {
        final d = DateTime(r.date.year, r.date.month, r.date.day);
        return (d.isAfter(range.start.subtract(const Duration(seconds: 1))) &&
            d.isBefore(range.end.add(const Duration(days: 1))));
      }).toList();

      if (records.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No milk records found for the selected range.')));
        }
        return;
      }

      final bill = CalculationService.calculateWeeklyBill(
        records: records,
        startDate: range.start,
        endDate: range.end,
        settings: provider.settings,
      );

      await provider.saveWeeklyBill(bill);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Weekly bill generated successfully!'), behavior: SnackBarBehavior.floating));
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, WeeklyBill bill, DairyProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bill?'),
        content: const Text('Are you sure you want to delete this bill record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('CANCEL')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.deleteWeeklyBill(bill.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bill deleted successfully.'), behavior: SnackBarBehavior.floating));
      }
    }
  }
}
