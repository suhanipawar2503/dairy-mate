import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/generate_bill_dialog.dart';

class BillDetailsScreen extends StatelessWidget {
  final BillingPeriod bill;

  const BillDetailsScreen({super.key, required this.bill});

  Future<void> _recalculateBill(BuildContext context, BillingPeriod currentBill, {double? cowRate, double? buffaloRate}) async {
    final provider = Provider.of<DairyProvider>(context, listen: false);
    final colorScheme = Theme.of(context).colorScheme;
    
    if (currentBill.status == BillStatus.finalized) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: colorScheme.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: Icon(Icons.refresh_rounded, color: colorScheme.primary, size: 32),
                ),
                const SizedBox(height: 20),
                const Text('Recalculate Bill?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                const SizedBox(height: 12),
                Text(
                  'This finalized bill will be updated based on current milk records. This cannot be undone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('PROCEED'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (confirm != true) return;
    }

    if (!context.mounted) return;

    final records = provider.milkRecords.where((r) {
      final date = DateTime(r.date.year, r.date.month, r.date.day);
      return !date.isBefore(currentBill.startDate) && !date.isAfter(currentBill.endDate);
    }).toList();

    final updatedBill = CalculationService.calculatePeriodBill(
      records: records,
      startDate: currentBill.startDate,
      endDate: currentBill.endDate,
      cowRate: cowRate ?? currentBill.cowRate,
      buffaloRate: buffaloRate ?? currentBill.buffaloRate,
      status: currentBill.status,
    ).copyWith(
      id: currentBill.id,
      createdAt: currentBill.createdAt,
    );

    await provider.saveBillingPeriod(updatedBill);
    
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cowRate != null || buffaloRate != null 
              ? 'Bill updated with new rates.' 
              : 'Bill recalculated using its stored records.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showEditRatesDialog(BuildContext context, BillingPeriod currentBill) async {
    final rates = await showDialog<Map<String, double>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => GenerateBillDialog(
        title: 'Edit Milk Rates',
        confirmButtonText: 'RECALCULATE',
        initialCowRate: currentBill.cowRate,
        initialBuffaloRate: currentBill.buffaloRate,
      ),
    );

    if (rates != null && context.mounted) {
      await _recalculateBill(
        context, 
        currentBill, 
        cowRate: rates['cowRate'], 
        buffaloRate: rates['buffaloRate'],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        final currentBill = provider.billingPeriods.firstWhere(
          (b) => b.id == bill.id,
          orElse: () => bill,
        );

        final dailyRecords = List<MilkRecord>.from(currentBill.dailyRecords)
          ..sort((a, b) => b.date.compareTo(a.date));

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            title: const Text('Period Details', style: TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            actions: [
              IconButton(
                onPressed: () => _recalculateBill(context, currentBill),
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Recalculate',
              ),
              IconButton(
                onPressed: () => _showEditRatesDialog(context, currentBill),
                icon: const Icon(Icons.edit_rounded),
                tooltip: 'Edit Rates',
              ),
            ],
          ),
          body: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeroHeader(context, currentBill),
                      const SizedBox(height: 24),
                      _buildRatesSection(context, currentBill),
                      const SizedBox(height: 24),
                      _buildAnimalProductionBreakdown(context, currentBill),
                      const SizedBox(height: 24),
                      _buildGrandTotalHero(context, currentBill),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          const Icon(Icons.list_alt_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'DAILY BREAKDOWN',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (dailyRecords.isEmpty)
                        _buildEmptyBreakdown(context)
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: dailyRecords.length,
                          itemBuilder: (context, index) => _buildDailyListItem(context, dailyRecords[index]),
                        ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildHeroHeader(BuildContext context, BillingPeriod bill) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final range = AppDateUtils.formatRangeDisplay(bill.startDate, bill.endDate);
    final isDraft = bill.status == BillStatus.draft;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                range,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                'Generated on ${DateFormat('d MMM yyyy').format(bill.createdAt)}',
                style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        _buildStatusPill(context, isDraft),
      ],
    );
  }

  Widget _buildStatusPill(BuildContext context, bool isDraft) {
    final color = isDraft ? Colors.orange : Colors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        isDraft ? 'DRAFT' : 'FINAL',
        style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.1),
      ),
    );
  }

  Widget _buildRatesSection(BuildContext context, BillingPeriod bill) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.price_change_rounded, color: Colors.orange, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'APPLIED MILK RATES',
                  style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.outline, letterSpacing: 0.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cow: ₹${bill.cowRate.toInt()}/L • Buffalo: ₹${bill.buffaloRate.toInt()}/L',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            onPressed: () => _showEditRatesDialog(context, bill),
            icon: const Icon(Icons.edit_rounded, size: 20),
            style: IconButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimalProductionBreakdown(BuildContext context, BillingPeriod bill) {
    return Column(
      children: [
        _buildProductionCard(
          context: context,
          label: 'Cow',
          emoji: '🐄',
          totalQty: bill.cowQuantity,
          dayQty: bill.cowDayQuantity,
          nightQty: bill.cowNightQuantity,
          amount: bill.cowAmount,
          accent: Colors.brown.shade300,
        ),
        const SizedBox(height: 16),
        _buildProductionCard(
          context: context,
          label: 'Buffalo',
          emoji: '🐃',
          totalQty: bill.buffaloQuantity,
          dayQty: bill.buffaloDayQuantity,
          nightQty: bill.buffaloNightQuantity,
          amount: bill.buffaloAmount,
          accent: Colors.blueGrey.shade300,
        ),
      ],
    );
  }

  Widget _buildProductionCard({
    required BuildContext context,
    required String label,
    required String emoji,
    required double totalQty,
    required double dayQty,
    required double nightQty,
    required double amount,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Text(label, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              Text(
                '${AppDateUtils.formatQuantity(totalQty)}L',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: accent),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          _buildBreakdownRow(context, 'Morning Collection', '${AppDateUtils.formatQuantity(dayQty)}L'),
          _buildBreakdownRow(context, 'Evening Collection', '${AppDateUtils.formatQuantity(nightQty)}L'),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Subtotal Amount', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.outline)),
              Text(
                AppDateUtils.formatCurrency(amount),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildGrandTotalHero(BuildContext context, BillingPeriod bill) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isFinal = bill.status == BillStatus.finalized;
    final color = isFinal ? Colors.green : colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
      ),
      child: Column(
        children: [
          Text(
            isFinal ? 'TOTAL SETTLED AMOUNT' : 'TOTAL ESTIMATED AMOUNT',
            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.5, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            AppDateUtils.formatCurrency(bill.totalAmount),
            style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            'for ${AppDateUtils.formatQuantity(bill.totalMilk)} Liters Total',
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: color.withValues(alpha: 0.7)),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyListItem(BuildContext context, MilkRecord record) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              DateFormat('dd MMM').format(record.date),
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 16),
          _buildDailyAnimalMetric('🐄', record.cowTotal, Colors.brown.shade300),
          const SizedBox(width: 12),
          _buildDailyAnimalMetric('🐃', record.buffaloTotal, Colors.blueGrey.shade300),
          const Spacer(),
          Text(
            '${AppDateUtils.formatQuantity(record.totalMilk)}L',
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyAnimalMetric(String emoji, double qty, Color color) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 4),
        Text(
          AppDateUtils.formatQuantity(qty),
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color),
        ),
      ],
    );
  }

  Widget _buildEmptyBreakdown(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: Text('No daily records found for this period.', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
