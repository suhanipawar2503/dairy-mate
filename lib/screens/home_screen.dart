import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/widgets/dashboard_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final now = DateTime.now();
        final todayIso = AppDateUtils.formatDateToIso(now);
        
        // Today's Milk Record
        MilkRecord? todayRecord;
        try {
          todayRecord = provider.milkRecords.firstWhere(
            (r) => AppDateUtils.formatDateToIso(r.date) == todayIso,
          );
        } catch (_) {
          todayRecord = null;
        }

        // Hardcoded defaults for estimation
        const defaultCowRate = 42.0;
        const defaultBuffaloRate = 60.0;

        // Current Billing Period Logic (Firebase-backed if bill exists)
        final currentRange = CalculationService.getCurrentBillingPeriod();
        final DateTime standardStart = currentRange['startDate'];
        final DateTime standardEnd = currentRange['endDate'];
        final periodNum = currentRange['periodNumber'] as int;

        // Check for an existing saved bill (Draft or Final) for this period in Firebase
        final existingBill = provider.weeklyBills.where((b) {
          return !b.startDate.isBefore(standardStart) && !b.startDate.isAfter(standardEnd);
        }).firstOrNull;

        double periodQtyTotal;
        double periodBillEstimate;
        String rangeDisplay;
        bool isDraft = false;

        if (existingBill != null) {
          // Use data from saved Firebase document
          periodQtyTotal = existingBill.totalMilk;
          periodBillEstimate = existingBill.totalAmount;
          rangeDisplay = AppDateUtils.formatRangeDisplay(existingBill.startDate, existingBill.endDate);
          isDraft = existingBill.status == BillStatus.draft;
        } else {
          // Calculate real-time estimate from milk records
          final periodRecords = provider.milkRecords.where((r) {
            final d = DateTime(r.date.year, r.date.month, r.date.day);
            return (d.isAfter(standardStart.subtract(const Duration(seconds: 1))) &&
                   d.isBefore(standardEnd.add(const Duration(days: 1))));
          }).toList();
          
          final calculatedBill = CalculationService.calculatePeriodBill(
            records: periodRecords,
            startDate: standardStart,
            endDate: standardEnd,
            cowRate: defaultCowRate,
            buffaloRate: defaultBuffaloRate,
          );
          periodQtyTotal = calculatedBill.totalMilk;
          periodBillEstimate = calculatedBill.totalAmount;
          rangeDisplay = AppDateUtils.formatRangeDisplay(calculatedBill.startDate, calculatedBill.endDate);
        }

        // Monthly Summary
        final monthlyRecords = provider.milkRecords.where((r) =>
            r.date.year == now.year && r.date.month == now.month).toList();
        final monthlyQty = CalculationService.calculateQuantities(monthlyRecords);
        final monthlyAmountEstimate = (monthlyQty['cowTotal']! * defaultCowRate) +
            (monthlyQty['buffaloTotal']! * defaultBuffaloRate);

        // Upcoming Calving (Nearest Active Record)
        BreedingRecord? upcomingCalving;
        final activeRecords = provider.breedingRecords.where((r) => r.status == BreedingStatus.active).toList();
        if (activeRecords.isNotEmpty) {
          activeRecords.sort((a, b) => a.expectedCalvingDate.compareTo(b.expectedCalvingDate));
          upcomingCalving = activeRecords.first;
        }

        return RefreshIndicator(
          onRefresh: () => provider.refreshAll(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context, provider.userName),
                const SizedBox(height: 20),
                _buildTodayMilkCard(context, todayRecord, provider),
                const SizedBox(height: 16),
                _buildPeriodMonthlyRow(
                    context, 
                    provider, 
                    periodNum,
                    periodQtyTotal,
                    periodBillEstimate, 
                    rangeDisplay,
                    monthlyQty['total']!, 
                    monthlyAmountEstimate,
                    isDraft,
                ),
                const SizedBox(height: 16),
                _buildUpcomingCalvingCard(context, provider, upcomingCalving),
                const SizedBox(height: 24),
                _buildQuickActions(context, provider),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, String? name) {
    final hour = DateTime.now().hour;
    String greetingPrefix = "Good Evening,";
    if (hour >= 4 && hour < 12) {
      greetingPrefix = "Good Morning,";
    } else if (hour >= 12 && hour < 17) {
      greetingPrefix = "Good Afternoon,";
    }

    final todayDisplay = AppDateUtils.displayFormatWithDay.format(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$greetingPrefix 👋",
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        Text(
          name ?? 'DairyMate',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        Text(
          todayDisplay,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
      ],
    );
  }

  Widget _buildTodayMilkCard(BuildContext context, MilkRecord? record, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final total = record?.totalMilk ?? 0.0;
    final day = record != null ? (record.cowDay + record.buffaloDay) : 0.0;
    final night = record != null ? (record.cowNight + record.buffaloNight) : 0.0;
    final cow = record?.cowTotal ?? 0.0;
    final buffalo = record?.buffaloTotal ?? 0.0;

    return DashboardCard(
      color: colorScheme.primaryContainer,
      padding: 20,
      onTap: () => provider.setTab(MainTab.milk),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Milk",
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "Total: ${AppDateUtils.formatQuantity(total)}",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (record == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        "No milk recorded today.",
                        style: TextStyle(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () => provider.setTab(MainTab.milk),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text("Add Milk"),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: [
              _buildSmallSummary(context, "☀️", "Day", AppDateUtils.formatQuantity(day)),
              const SizedBox(width: 12),
              _buildSmallSummary(context, "🌙", "Night", AppDateUtils.formatQuantity(night)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildSmallSummary(context, "🐄", "Cow", AppDateUtils.formatQuantity(cow)),
              const SizedBox(width: 12),
              _buildSmallSummary(context, "🐃", "Buffalo", AppDateUtils.formatQuantity(buffalo)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallSummary(BuildContext context, String emoji, String label, String value) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label, 
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value, 
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold), 
                    overflow: TextOverflow.ellipsis
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodMonthlyRow(
      BuildContext context, 
      DairyProvider provider, 
      int periodNum,
      double periodQty, 
      double periodBill, 
      String periodRange,
      double monthQty, 
      double monthAmount,
      bool isDraft,
  ) {
    final theme = Theme.of(context);
    final monthName = DateFormat('MMMM yyyy').format(DateTime.now());

    return Row(
      children: [
        Expanded(
          child: DashboardCard(
            color: theme.colorScheme.surfaceContainerHighest,
            onTap: () => provider.setTab(MainTab.bills),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_month, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "Bill Period #$periodNum", 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(periodRange, style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: theme.colorScheme.outline)),
                    if (isDraft) ...[
                      const SizedBox(width: 4),
                      Text("(DRAFT)", style: TextStyle(color: Colors.orange.shade800, fontSize: 8, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text("Milk Collected:", style: theme.textTheme.bodySmall),
                Text(
                  periodQty > 0 ? AppDateUtils.formatQuantity(periodQty) : "No records", 
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(isDraft ? "Draft Amount:" : "Estimated Amt:", style: theme.textTheme.bodySmall),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppDateUtils.formatCurrency(periodBill),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DashboardCard(
            color: theme.colorScheme.surfaceContainerHighest,
            onTap: () => provider.setTab(MainTab.bills),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.receipt_long, size: 18, color: theme.colorScheme.secondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        monthName, 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), 
                        overflow: TextOverflow.ellipsis
                      )
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text("Total Milk:", style: theme.textTheme.bodySmall),
                Text(
                  monthQty > 0 ? AppDateUtils.formatQuantity(monthQty) : "No records", 
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text("Total Amount:", style: theme.textTheme.bodySmall),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppDateUtils.formatCurrency(monthAmount),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingCalvingCard(BuildContext context, DairyProvider provider, BreedingRecord? record) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DashboardCard(
      color: colorScheme.secondaryContainer,
      onTap: () => provider.setTab(MainTab.breeding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Upcoming Calving",
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(height: 10),
          if (record != null) ...[
            Builder(builder: (context) {
              final daysLeft = AppDateUtils.getDaysDifferenceFromToday(AppDateUtils.formatDateToIso(record.expectedCalvingDate));
              final isBuffalo = record.category == AnimalCategory.buffalo;
              return Row(
                children: [
                  Text(isBuffalo ? "🐃" : "🐄", style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.animalName, 
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          "${isBuffalo ? 'Buffalo' : 'Cow'} • Expected: ${AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(record.expectedCalvingDate))}",
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: daysLeft < 0 ? colorScheme.error : colorScheme.secondary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      daysLeft < 0 ? "⚠️ Calving passed" : "$daysLeft days remaining",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 10),
                    ),
                  ),
                ],
              );
            }),
          ] else
            Text(
              "No upcoming calving.",
              style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSecondaryContainer),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, DairyProvider provider) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "QUICK ACTIONS",
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _QuickActionBtn(
              label: "Add Milk",
              icon: Icons.water_drop,
              onTap: () => provider.setTab(MainTab.milk),
            ),
            const SizedBox(width: 12),
            _QuickActionBtn(
              label: "Add Breeding",
              icon: Icons.pets,
              onTap: () => provider.setTab(MainTab.breeding),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _QuickActionBtn(
              label: "View Bills",
              icon: Icons.receipt_long,
              onTap: () => provider.setTab(MainTab.bills),
            ),
            const SizedBox(width: 12),
            _QuickActionBtn(
              label: "View History",
              icon: Icons.history,
              onTap: () => provider.setTab(MainTab.milk),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionBtn({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: DashboardCard(
        padding: 0,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: theme.colorScheme.primary, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
