import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/utils/date_utils.dart';

class BillDetailsScreen extends StatelessWidget {
  final BillingPeriod bill;

  const BillDetailsScreen({super.key, required this.bill});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing Period Details'),
      ),
      body: Consumer<DairyProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // Use the permanently stored records from the bill
          final dailyRecords = List<MilkRecord>.from(bill.dailyRecords);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 24),
                _buildMilkBreakdown(context),
                const SizedBox(height: 24),
                _buildGrandTotalCard(context),
                const SizedBox(height: 32),
                Text(
                  'Daily Breakdown',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                if (dailyRecords.isEmpty)
                  _buildErrorState(context, 'Daily milk records unavailable.')
                else
                  ...dailyRecords.map((record) => _buildDailyItem(context, record)),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final periodRange = AppDateUtils.formatRangeDisplay(bill.startDate, bill.endDate);
    final isDraft = bill.status == BillStatus.draft;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Period: $periodRange',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Generated: ${DateFormat('dd MMM yyyy').format(bill.createdAt)}',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
              ),
            ],
          ),
        ),
        _buildStatusBadge(isDraft),
      ],
    );
  }

  Widget _buildStatusBadge(bool isDraft) {
    final color = isDraft ? Colors.orange : Colors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        isDraft ? 'DRAFT' : 'FINAL',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildMilkBreakdown(BuildContext context) {
    return Column(
      children: [
        _buildAnimalCard(
          context: context,
          emoji: '🐄',
          label: 'Cow',
          dayQty: bill.cowDayQuantity,
          nightQty: bill.cowNightQuantity,
          totalQty: bill.cowQuantity,
          rate: bill.cowRate,
          amount: bill.cowAmount,
        ),
        const SizedBox(height: 16),
        _buildAnimalCard(
          context: context,
          emoji: '🐃',
          label: 'Buffalo',
          dayQty: bill.buffaloDayQuantity,
          nightQty: bill.buffaloNightQuantity,
          totalQty: bill.buffaloQuantity,
          rate: bill.buffaloRate,
          amount: bill.buffaloAmount,
        ),
      ],
    );
  }

  Widget _buildAnimalCard({
    required BuildContext context,
    required String emoji,
    required String label,
    required double dayQty,
    required double nightQty,
    required double totalQty,
    required double rate,
    required double amount,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            _buildRow('Day', AppDateUtils.formatQuantity(dayQty), theme),
            _buildRow('Night', AppDateUtils.formatQuantity(nightQty), theme),
            _buildRow('Total', AppDateUtils.formatQuantity(totalQty), theme, isBold: true),
            _buildRow('Rate', '₹${rate.toStringAsFixed(0)}/L', theme),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Amount'),
                Text(
                  AppDateUtils.formatCurrency(amount),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, ThemeData theme, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrandTotalCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final highlightColor = colorScheme.primary;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: highlightColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: highlightColor.withValues(alpha: 0.5), width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTotalItem('Total Milk', AppDateUtils.formatQuantity(bill.totalMilk), theme, highlightColor),
          ),
          Container(height: 48, width: 1, color: highlightColor.withValues(alpha: 0.3)),
          Expanded(
            child: _buildTotalItem('Total Amount', AppDateUtils.formatCurrency(bill.totalAmount), theme, highlightColor),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalItem(String label, String value, ThemeData theme, Color color) {
    return Column(
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
        const SizedBox(height: 4),
        FittedBox(
          child: Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDailyItem(BuildContext context, MilkRecord record) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              DateFormat('dd MMM').format(record.date),
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildDailyLabel('🐄', record.cowTotal),
                _buildDailyLabel('🐃', record.buffaloTotal),
                Text(
                  'Total ${AppDateUtils.formatQuantity(record.totalMilk)}',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyLabel(String emoji, double qty) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 4),
        Text(AppDateUtils.formatQuantity(qty), style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 12),
          Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ),
    );
  }
}
