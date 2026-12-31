import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/payment.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/generate_bill_dialog.dart';
import 'package:dairymate/widgets/record_payment_dialog.dart';

class BillDetailsScreen extends StatefulWidget {
  final BillingPeriod bill;

  const BillDetailsScreen({super.key, required this.bill});

  @override
  State<BillDetailsScreen> createState() => _BillDetailsScreenState();
}

class _BillDetailsScreenState extends State<BillDetailsScreen> {
  bool _isProcessing = false;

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

    setState(() => _isProcessing = true);

    try {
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
        paidAmount: currentBill.paidAmount,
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
                : 'Bill recalculated successfully.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: colorScheme.error, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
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

  Future<void> _recordPayment(BuildContext context, BillingPeriod currentBill) async {
    final payment = await showDialog<Payment>(
      context: context,
      builder: (context) => RecordPaymentDialog(
        billId: currentBill.id,
        totalAmount: currentBill.totalAmount,
        alreadyPaid: currentBill.paidAmount,
      ),
    );

    if (payment != null && context.mounted) {
      setState(() => _isProcessing = true);
      try {
        await Provider.of<DairyProvider>(context, listen: false).addPayment(payment);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment recorded successfully.'), behavior: SnackBarBehavior.floating),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to record payment: $e'), backgroundColor: Theme.of(context).colorScheme.error, behavior: SnackBarBehavior.floating),
          );
        }
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _editPayment(BuildContext context, BillingPeriod currentBill, Payment existingPayment) async {
    final payment = await showDialog<Payment>(
      context: context,
      builder: (context) => RecordPaymentDialog(
        billId: currentBill.id,
        totalAmount: currentBill.totalAmount,
        alreadyPaid: currentBill.paidAmount,
        initialPayment: existingPayment,
      ),
    );

    if (payment != null && context.mounted) {
      setState(() => _isProcessing = true);
      try {
        await Provider.of<DairyProvider>(context, listen: false).updatePayment(payment);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment updated successfully.'), behavior: SnackBarBehavior.floating),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update payment: $e'), backgroundColor: Theme.of(context).colorScheme.error, behavior: SnackBarBehavior.floating),
          );
        }
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        final baseBill = provider.billingPeriods.firstWhere(
          (b) => b.id == widget.bill.id,
          orElse: () => widget.bill,
        );

        final currentBill = provider.getComputedBill(baseBill);

        // Generate full chronological list of all dates that SHOULD be in this period
        final List<DateTime> allDatesInPeriod = [];
        DateTime tempDate = currentBill.startDate;
        while (!tempDate.isAfter(currentBill.endDate)) {
          allDatesInPeriod.add(DateTime(tempDate.year, tempDate.month, tempDate.day));
          tempDate = tempDate.add(const Duration(days: 1));
        }
        allDatesInPeriod.sort((a, b) => b.compareTo(a)); // Newest first for better UX

        final Map<String, MilkRecord> recordMap = {
          for (var r in currentBill.dailyRecords)
            AppDateUtils.formatDateToIso(r.date): r
        };

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: ClipOval(
                    child: Image.asset('assets/logo.jpeg', height: 28, width: 28, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Period Details', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            centerTitle: true,
            actions: [
              IconButton(
                onPressed: _isProcessing ? null : () => _recalculateBill(context, currentBill),
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'Recalculate',
              ),
              IconButton(
                onPressed: _isProcessing ? null : () => _showEditRatesDialog(context, currentBill),
                icon: const Icon(Icons.edit_rounded),
                tooltip: 'Edit Rates',
              ),
            ],
          ),
          body: Stack(
            children: [
              RefreshIndicator(
                onRefresh: () => provider.backgroundRefresh(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeroHeader(context, currentBill, allDatesInPeriod.length),
                      const SizedBox(height: 24),
                      _buildPaymentStatusSection(context, currentBill),
                      const SizedBox(height: 24),
                      _buildRatesSection(context, currentBill),
                      const SizedBox(height: 24),
                      _buildAnimalProductionBreakdown(context, currentBill),
                      const SizedBox(height: 24),
                      _buildGrandTotalHero(context, currentBill),
                      const SizedBox(height: 32),
                      _buildPaymentHistorySection(context, provider, currentBill),
                      const SizedBox(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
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
                          Text(
                            '${currentBill.dailyRecords.length} / ${allDatesInPeriod.length} Days Recorded',
                            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: allDatesInPeriod.length,
                        itemBuilder: (context, index) {
                          final date = allDatesInPeriod[index];
                          final isoDate = AppDateUtils.formatDateToIso(date);
                          final record = recordMap[isoDate];
                          
                          final isMissing = record == null;
                          final displayRecord = record ?? MilkRecord(
                            id: 'missing_$isoDate',
                            date: date,
                          );

                          return InkWell(
                            onTap: isMissing ? () {
                              provider.setPendingMilkDate(date);
                              Navigator.popUntil(context, (route) => route.isFirst);
                            } : null,
                            borderRadius: BorderRadius.circular(16),
                            child: _buildDailyListItem(context, displayRecord),
                          );
                        },
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
              if (_isProcessing)
                Container(
                  color: Colors.black26,
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
          floatingActionButton: currentBill.status == BillStatus.finalized && !_isProcessing
              ? FloatingActionButton.extended(
                  onPressed: () => _recordPayment(context, currentBill),
                  icon: const Icon(Icons.add_card_rounded),
                  label: const Text('RECORD PAYMENT', style: TextStyle(fontWeight: FontWeight.bold)),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                )
              : null,
        );
      },
    );
  }

  Widget _buildHeroHeader(BuildContext context, BillingPeriod bill, int daysCount) {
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
              Row(
                children: [
                  Text(
                    'Generated on ${DateFormat('d MMM yyyy').format(bill.createdAt)}',
                    style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text('$daysCount Days', style: theme.textTheme.labelSmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w900)),
                  ),
                ],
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

  Widget _buildPaymentStatusSection(BuildContext context, BillingPeriod bill) {
    if (bill.status == BillStatus.draft) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final status = bill.paymentStatus;
    
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case PaymentStatus.paid:
        statusColor = Colors.green;
        statusText = 'FULLY PAID';
        statusIcon = Icons.check_circle_rounded;
        break;
      case PaymentStatus.overpaid:
        statusColor = Colors.blue;
        statusText = 'OVERPAID';
        statusIcon = Icons.stars_rounded;
        break;
      case PaymentStatus.partiallyPaid:
        statusColor = Colors.orange;
        statusText = 'PARTIALLY PAID';
        statusIcon = Icons.pending_rounded;
        break;
      case PaymentStatus.unpaid:
        statusColor = Colors.red;
        statusText = 'UNPAID';
        statusIcon = Icons.error_outline_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: statusColor.withValues(alpha: 0.2), width: 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(statusIcon, color: statusColor, size: 24),
              const SizedBox(width: 12),
              Text(
                statusText,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: statusColor),
              ),
              const Spacer(),
              if (status == PaymentStatus.overpaid)
                Text(
                  'Extra: ${AppDateUtils.formatCurrency(bill.overpaidAmount)}',
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold, color: statusColor),
                )
              else if (status != PaymentStatus.paid)
                Text(
                  'Due: ${AppDateUtils.formatCurrency(bill.pendingAmount)}',
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold, color: statusColor),
                ),
            ],
          ),
          if (status == PaymentStatus.partiallyPaid) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: bill.totalAmount > 0 ? bill.paidAmount / bill.totalAmount : 0,
                backgroundColor: statusColor.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                minHeight: 8,
              ),
            ),
          ],
        ],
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
            onPressed: _isProcessing ? null : () => _showEditRatesDialog(context, bill),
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
          if (isFinal) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildMiniTotal(context, 'PAID', bill.paidAmount, Colors.green),
                Container(width: 1, height: 30, color: colorScheme.outlineVariant),
                _buildMiniTotal(
                  context, 
                  bill.paymentStatus == PaymentStatus.overpaid ? 'EXTRA' : 'DUE', 
                  bill.paymentStatus == PaymentStatus.overpaid ? bill.overpaidAmount : bill.pendingAmount, 
                  bill.paymentStatus == PaymentStatus.overpaid ? Colors.blue : Colors.red
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniTotal(BuildContext context, String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: color)),
        Text(AppDateUtils.formatCurrency(amount), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: color)),
      ],
    );
  }

  Widget _buildPaymentHistorySection(BuildContext context, DairyProvider provider, BillingPeriod bill) {
    if (bill.status == BillStatus.draft) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.history_rounded, size: 20),
            const SizedBox(width: 8),
            Text(
              'PAYMENT HISTORY',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: colorScheme.outline,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<Payment>>(
          stream: provider.watchPayments(bill.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Text('Error loading payments: ${snapshot.error}', style: TextStyle(color: colorScheme.error));
            }
            final payments = snapshot.data ?? [];
            if (payments.isEmpty) {
              return _buildEmptyState(context, 'No payments recorded yet.', Icons.payments_outlined);
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: payments.length,
              itemBuilder: (context, index) => _buildPaymentListItem(context, payments[index], provider, colorScheme, bill),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPaymentListItem(BuildContext context, Payment payment, DairyProvider provider, ColorScheme colorScheme, BillingPeriod bill) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, color: Colors.green, size: 16),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppDateUtils.formatCurrency(payment.amount),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: Colors.green),
                ),
                Text(
                  DateFormat('dd MMM yyyy').format(payment.date),
                  style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
                ),
                if (payment.notes.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    payment.notes,
                    style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: _isProcessing ? null : () => _editPayment(context, bill, payment),
            icon: Icon(Icons.edit_note_rounded, size: 24, color: colorScheme.primary),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: _isProcessing ? null : () async {
              final confirm = await _showDeleteConfirm(context);
              if (confirm == true) {
                setState(() => _isProcessing = true);
                try {
                  await provider.deletePayment(payment.id, payment.billId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Payment deleted successfully.'), behavior: SnackBarBehavior.floating),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to delete payment: $e'), backgroundColor: colorScheme.error, behavior: SnackBarBehavior.floating),
                    );
                  }
                } finally {
                  if (mounted) setState(() => _isProcessing = false);
                }
              }
            },
            icon: Icon(Icons.delete_outline_rounded, size: 20, color: colorScheme.error),
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }

  Future<bool?> _showDeleteConfirm(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Payment?'),
        content: const Text('This will remove the payment record and update the pending balance.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('DELETE', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  Widget _buildDailyListItem(BuildContext context, MilkRecord record) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMissing = record.id.startsWith('missing_');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isMissing ? colorScheme.surfaceContainer : colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMissing 
              ? colorScheme.outlineVariant.withValues(alpha: 0.2)
              : colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isMissing ? colorScheme.surface : colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              DateFormat('dd MMM').format(record.date),
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: isMissing ? colorScheme.outline : colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 16),
          _buildDailyAnimalMetric('🐄', record.cowTotal, isMissing ? colorScheme.outline : Colors.brown.shade300),
          const SizedBox(width: 12),
          _buildDailyAnimalMetric('🐃', record.buffaloTotal, isMissing ? colorScheme.outline : Colors.blueGrey.shade300),
          const Spacer(),
          if (isMissing)
            Row(
              children: [
                Text(
                  'MISSING',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.error.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w900,
                    fontSize: 8,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.add_circle_outline_rounded, size: 14, color: colorScheme.primary),
              ],
            )
          else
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

  Widget _buildEmptyState(BuildContext context, String msg, IconData icon) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: theme.colorScheme.outline.withValues(alpha: 0.3)),
          const SizedBox(height: 8),
          Text(msg, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
