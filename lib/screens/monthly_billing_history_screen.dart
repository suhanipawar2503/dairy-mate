import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/billing_period.dart';
import '../services/calculation_service.dart';
import '../providers/dairy_provider.dart';
import 'package:intl/intl.dart';
import 'bill_details_screen.dart';

class MonthlyBillingHistoryScreen extends StatelessWidget {
  final List<BillingPeriod>? bills;
  final String? monthYear;

  const MonthlyBillingHistoryScreen({
    super.key,
    this.bills,
    this.monthYear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    final provider = Provider.of<DairyProvider>(context);
    final currentCycle = provider.settings.billingCycle;
    
    // Filter bills by the current cycle type to avoid showing duplicates from different cycle settings
    final displayBills = bills ?? provider
        .billingPeriods
        .where((p) => p.status == BillStatus.finalized && p.id.contains(currentCycle))
        .map((b) => provider.getComputedBill(b))
        .toList();
    
    final displayTitle = monthYear ?? 'Billing History';

    final sortedBills = List<BillingPeriod>.from(displayBills)
      ..sort((a, b) => b.startDate.compareTo(a.startDate));

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset('assets/logo.jpeg', height: 28, width: 28, fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            Text(displayTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.backgroundRefresh(),
        child: sortedBills.isEmpty
            ? _buildEmptyState(context)
            : ListView.builder(
                itemCount: sortedBills.length,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                itemBuilder: (context, index) {
                  final bill = sortedBills[index];
                  final periodNum = CalculationService.getBillNumber(bill.startDate, currentCycle);
                  return _buildHistoryCard(context, bill, periodNum, currentCycle);
                },
              ),
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, BillingPeriod bill, int num, String cycle) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final range = '${DateFormat('d MMM').format(bill.startDate)} - ${DateFormat('d MMM').format(bill.endDate)}';
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
    
    Color paymentColor;
    String statusLabel;
    switch (bill.paymentStatus) {
      case PaymentStatus.paid:
        paymentColor = Colors.green;
        statusLabel = 'PAID';
        break;
      case PaymentStatus.overpaid:
        paymentColor = Colors.blue;
        statusLabel = 'EXTRA';
        break;
      case PaymentStatus.partiallyPaid:
        paymentColor = Colors.orange;
        statusLabel = 'PARTIAL';
        break;
      case PaymentStatus.unpaid:
      default:
        paymentColor = Colors.red;
        statusLabel = 'UNPAID';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () async {
          final provider = Provider.of<DairyProvider>(context, listen: false);
          await Navigator.push(
            context, 
            MaterialPageRoute(builder: (_) => BillDetailsScreen(bill: bill))
          );
          provider.backgroundRefresh();
        },
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'PERIOD #$num',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w900, 
                            color: colorScheme.onPrimaryContainer,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: paymentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          statusLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: paymentColor,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          range,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _buildMiniMetric(context, '🐄', '${bill.cowQuantity.toStringAsFixed(1)}L'),
                            const SizedBox(width: 12),
                            _buildMiniMetric(context, '🐃', '${bill.buffaloQuantity.toStringAsFixed(1)}L'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Total Amount',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.outline,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(bill.totalAmount),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (bill.paymentStatus == PaymentStatus.overpaid)
                        Text(
                          'Extra: ${currencyFormat.format(bill.overpaidAmount)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      else if (bill.paymentStatus != PaymentStatus.paid)
                        Text(
                          'Due: ${currencyFormat.format(bill.pendingAmount)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniMetric(BuildContext context, String emoji, String value) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.outline,
          ),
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
          Icon(Icons.receipt_long_outlined, size: 80, color: theme.colorScheme.outline.withValues(alpha: 0.3)),
          const SizedBox(height: 20),
          Text(
            'No billing history found',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.outline,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
