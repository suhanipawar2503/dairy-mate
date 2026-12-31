import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/widgets/dashboard_card.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/screens/monthly_billing_history_screen.dart';
import 'package:dairymate/screens/settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              height: 32,
              width: 32,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(2),
              child: Image.asset('assets/logo.jpeg', fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            const Text('DairyMate', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Consumer<DairyProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.milkRecords.isEmpty && provider.billingPeriods.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final now = DateTime.now();
          final todayIso = AppDateUtils.formatDateToIso(now);
          
          MilkRecord? todayRecord;
          try {
            todayRecord = provider.milkRecords.firstWhere(
              (r) => AppDateUtils.formatDateToIso(r.date) == todayIso,
            );
          } catch (_) {
            todayRecord = null;
          }

          final overview = provider.getMonthlyOverview(now);
          final currentBill = overview['draft'] as BillingPeriod?;
          
          final finalizedBills = provider.billingPeriods.where((b) => b.status == BillStatus.finalized).toList()
            ..sort((a, b) => b.startDate.compareTo(a.startDate));
          final latestFinal = finalizedBills.firstOrNull;
          
          final bool isLive = currentBill != null;
          final latestBill = currentBill ?? latestFinal;
          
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeHeader(context, provider.userName),
                  const SizedBox(height: 24),
                  _buildTodayMilkCard(context, todayRecord, provider),
                  if (provider.missingMilkDatesCurrentPeriod.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _buildMissingEntriesCard(context, provider),
                  ],
                  const SizedBox(height: 24),
                  _buildMonthlyBillingDashboard(context, overview, provider),
                  const SizedBox(height: 16),
                  _buildCurrentPeriodStatus(context, latestBill, isLive, provider),
                  const SizedBox(height: 24),
                  _buildUpcomingCalvingCard(context, provider, upcomingCalving),
                  const SizedBox(height: 32),
                  _buildQuickActions(context, provider),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWelcomeHeader(BuildContext context, String? name) {
    final hour = DateTime.now().hour;
    String greeting = "Good Evening";
    if (hour >= 4 && hour < 12) {
      greeting = "Good Morning";
    } else if (hour >= 12 && hour < 17) {
      greeting = "Good Afternoon";
    }

    final todayDisplay = AppDateUtils.displayFormatWithDay.format(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$greeting 👋",
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          name ?? 'DairyMate User',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: Theme.of(context).colorScheme.onSurface,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          todayDisplay,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.outline,
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }

  Widget _buildTodayMilkCard(BuildContext context, MilkRecord? record, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = record?.totalMilk ?? 0.0;

    return DashboardCard(
      color: colorScheme.primaryContainer.withValues(alpha: 0.15),
      padding: 20,
      onTap: () => provider.setTab(MainTab.milk),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Production",
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "${AppDateUtils.formatQuantity(total)}L",
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildSmallSummary(context, "☀️", "Morning", AppDateUtils.formatQuantity(record != null ? (record.cowDay + record.buffaloDay) : 0.0)),
              const SizedBox(width: 12),
              _buildSmallSummary(context, "🌙", "Evening", AppDateUtils.formatQuantity(record != null ? (record.cowNight + record.buffaloNight) : 0.0)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildSmallSummary(context, "🐄", "Cow", AppDateUtils.formatQuantity(record?.cowTotal ?? 0.0)),
              const SizedBox(width: 12),
              _buildSmallSummary(context, "🐃", "Buffalo", AppDateUtils.formatQuantity(record?.buffaloTotal ?? 0.0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallSummary(BuildContext context, String emoji, String label, String value) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold)),
                  Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMissingEntriesCard(BuildContext context, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final missingDates = provider.missingMilkDatesCurrentPeriod;

    return DashboardCard(
      color: colorScheme.errorContainer.withValues(alpha: 0.15),
      padding: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Missing This Period",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.error,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.error,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "${missingDates.length}",
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: colorScheme.onError,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: missingDates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final date = missingDates[index];
                return Container(
                  width: 120,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colorScheme.error.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('dd MMM').format(date),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => provider.setPendingMilkDate(date),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          "ADD ENTRY",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyBillingDashboard(BuildContext context, Map<String, dynamic> overview, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final now = DateTime.now();
    
    final totalAmount = (overview['totalAmount'] as num).toDouble();
    final totalMilk = (overview['totalMilk'] as num).toDouble();
    final activeDays = overview['activeDays'] as int;
    final daysInMonth = CalculationService.getDaysInMonth(now.year, now.month);
    
    final totalPaid = (overview['totalPaid'] as num).toDouble();
    final totalPending = (overview['totalPending'] as num).toDouble();

    final avgDailyRevenue = activeDays > 0 ? totalAmount / activeDays : 0.0;
    final projectedRevenue = avgDailyRevenue * daysInMonth;

    return DashboardCard(
      color: colorScheme.surfaceContainer,
      padding: 24,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MonthlyBillingHistoryScreen()),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('MMMM yyyy').format(now).toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w900, 
                      color: colorScheme.outline,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    "Revenue Dashboard",
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              Icon(Icons.analytics_rounded, color: colorScheme.primary.withValues(alpha: 0.5), size: 28),
            ],
          ),
          const SizedBox(height: 24),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildBigStat(context, "COLLECTED", AppDateUtils.formatCurrency(totalPaid), Colors.green),
              _buildBigStat(context, "PENDING", AppDateUtils.formatCurrency(totalPending), Colors.orange, crossAxisAlignment: CrossAxisAlignment.end),
            ],
          ),
          
          const SizedBox(height: 20),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "PROJECTED: ${AppDateUtils.formatCurrency(projectedRevenue)}",
                style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.outline),
              ),
              Text(
                "${((totalAmount / (projectedRevenue > 0 ? projectedRevenue : 1)) * 100).toInt()}% of goal",
                style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: projectedRevenue > 0 ? totalAmount / projectedRevenue : 0,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.withValues(alpha: 0.4)),
                  minHeight: 8,
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: projectedRevenue > 0 ? totalPaid / projectedRevenue : 0,
                  backgroundColor: Colors.transparent,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                  minHeight: 8,
                ),
              ),
            ],
          ),
          
          const Divider(height: 48),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("MONTHLY VOLUME", style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                  Text("${AppDateUtils.formatQuantity(totalMilk)} Liters", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                ],
              ),
              Row(
                children: [
                  _buildCompactTag(context, "🐄", (overview['cowMilk'] as num).toDouble(), Colors.brown.shade300),
                  const SizedBox(width: 8),
                  _buildCompactTag(context, "🐃", (overview['buffaloMilk'] as num).toDouble(), Colors.blueGrey.shade300),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBigStat(BuildContext context, String label, String value, Color color, {CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactTag(BuildContext context, String emoji, double qty, Color color) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 6),
          Text(
            "${AppDateUtils.formatQuantity(qty)}L", 
            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: color)
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPeriodStatus(BuildContext context, BillingPeriod? bill, bool isLive, DairyProvider provider) {
    if (bill == null) return const SizedBox.shrink();
    
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final range = AppDateUtils.formatRangeDisplay(bill.startDate, bill.endDate);

    return Container(
      decoration: BoxDecoration(
        color: isLive ? colorScheme.primary.withValues(alpha: 0.05) : colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isLive ? colorScheme.primary.withValues(alpha: 0.2) : colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: () => provider.setTab(MainTab.bills),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isLive ? colorScheme.primary.withValues(alpha: 0.1) : colorScheme.primaryContainer.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isLive ? Icons.timer_outlined : Icons.verified_rounded,
                  color: isLive ? colorScheme.primary : Colors.green,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLive ? "ONGOING PERIOD" : "LATEST BILL",
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: isLive ? colorScheme.primary : Colors.green,
                      ),
                    ),
                    Text(range, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppDateUtils.formatCurrency(bill.totalAmount),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: isLive ? colorScheme.primary : Colors.green,
                    ),
                  ),
                  Text(
                    "${AppDateUtils.formatQuantity(bill.totalMilk)}L total",
                    style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingCalvingCard(BuildContext context, DairyProvider provider, BreedingRecord? record) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DashboardCard(
      color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
      onTap: () => provider.setTab(MainTab.breeding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Upcoming Calving",
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSecondaryContainer),
              ),
              const Icon(Icons.pets_rounded, size: 20),
            ],
          ),
          const SizedBox(height: 16),
          if (record != null) ...[
            Builder(builder: (context) {
              final daysLeft = AppDateUtils.getDaysDifferenceFromToday(AppDateUtils.formatDateToIso(record.expectedCalvingDate));
              final isBuffalo = record.category == AnimalCategory.buffalo;
              return Row(
                children: [
                  Text(isBuffalo ? "🐃" : "🐄", style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.animalName, 
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        Text(
                          "Exp: ${AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(record.expectedCalvingDate))}",
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: daysLeft < 0 ? colorScheme.error : colorScheme.secondary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      daysLeft < 0 ? "PASSED" : "$daysLeft DAYS",
                      style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 10),
                    ),
                  ),
                ],
              );
            }),
          ] else
            Text(
              "No upcoming events scheduled.",
              style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSecondaryContainer, fontWeight: FontWeight.bold),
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
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: theme.colorScheme.outline,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _QuickActionTile(label: "Add Milk", icon: Icons.water_drop_rounded, onTap: () => provider.setTab(MainTab.milk)),
            const SizedBox(width: 12),
            _QuickActionTile(label: "Breeding", icon: Icons.add_moderator_rounded, onTap: () => provider.setTab(MainTab.breeding)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _QuickActionTile(label: "Billing", icon: Icons.receipt_long_rounded, onTap: () => provider.setTab(MainTab.bills)),
            const SizedBox(width: 12),
            _QuickActionTile(label: "History", icon: Icons.history_edu_rounded, onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyBillingHistoryScreen()));
            }),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionTile({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, color: colorScheme.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w900),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
