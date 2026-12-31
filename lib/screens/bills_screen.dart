import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/models/billing_period.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/dashboard_card.dart';
import 'package:dairymate/screens/bill_details_screen.dart';
import 'package:dairymate/widgets/generate_bill_dialog.dart';
import 'package:dairymate/screens/monthly_billing_history_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

enum BillFilter { thisMonth, lastMonth, thisYear, all, custom }

enum BillSort { newest, oldest, highestAmount, lowestAmount }

class _BillsScreenState extends State<BillsScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _searchQuery = '';
  BillFilter _activeFilter = BillFilter.thisMonth;
  BillSort _activeSort = BillSort.newest;
  DateTimeRange? _customRange;

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
      _activeFilter = BillFilter.custom;
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
      _activeFilter = BillFilter.custom;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final now = DateTime.now();

    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return Scaffold(
            backgroundColor: colorScheme.surface,
            appBar: AppBar(title: const Text('Billing Cycles', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final overview = provider.getMonthlyOverview(_selectedMonth);
        final monthRecords = overview['records'] as List<MilkRecord>;
        
        final double avgDaily = (overview['avgDaily'] as num).toDouble();
        final int activeDays = overview['activeDays'] as int;

        final MilkRecord? peakRecord = monthRecords.isEmpty 
            ? null 
            : monthRecords.reduce((a, b) => a.totalMilk > b.totalMilk ? a : b);

        final BillingPeriod? draft = overview['draft'] as BillingPeriod?;
        final bool isViewingCurrentMonth = _selectedMonth.year == now.year && _selectedMonth.month == now.month;

        final double displayMilk = isViewingCurrentMonth 
            ? (draft?.totalMilk ?? 0.0) 
            : (overview['totalMilk'] as num).toDouble();
            
        final double displayCowMilk = isViewingCurrentMonth 
            ? (draft?.cowQuantity ?? 0.0) 
            : (overview['cowMilk'] as num).toDouble();
            
        final double displayBuffaloMilk = isViewingCurrentMonth 
            ? (draft?.buffaloQuantity ?? 0.0) 
            : (overview['buffaloMilk'] as num).toDouble();

        final double displayAmount = isViewingCurrentMonth 
            ? (draft?.totalAmount ?? 0.0) 
            : (overview['totalAmount'] as num).toDouble();
        
        final double totalPaid = (overview['totalPaid'] as num).toDouble();
        final double totalPending = (overview['totalPending'] as num).toDouble();

        String? progressDisplay;
        if (isViewingCurrentMonth) {
          final currentPeriod = CalculationService.getBillingPeriodForDate(now, provider.settings.billingCycle);
          final elapsed = CalculationService.getElapsedDaysInPeriod(provider.settings.billingCycle);
          progressDisplay = '$elapsed / ${currentPeriod.daysCount}d';
        }

        List<BillingPeriod> filteredBills = provider.billingPeriods.where((period) {
          if (period.status != BillStatus.finalized) return false;
          
          // CRITICAL: Only show bills that match the current cycle type to avoid duplicate overlapping bills
          if (!period.id.contains(provider.settings.billingCycle)) return false;

          bool matchesFilter = true;
          switch (_activeFilter) {
            case BillFilter.thisMonth:
              matchesFilter = period.startDate.year == now.year && period.startDate.month == now.month;
              break;
            case BillFilter.lastMonth:
              final lastMonth = DateTime(now.year, now.month - 1);
              matchesFilter = period.startDate.year == lastMonth.year && period.startDate.month == lastMonth.month;
              break;
            case BillFilter.thisYear:
              matchesFilter = period.startDate.year == now.year;
              break;
            case BillFilter.all:
              matchesFilter = true;
              break;
            case BillFilter.custom:
              if (_customRange != null) {
                matchesFilter = !period.startDate.isBefore(_customRange!.start) && !period.startDate.isAfter(_customRange!.end);
              } else {
                matchesFilter = period.startDate.year == _selectedMonth.year && period.startDate.month == _selectedMonth.month;
              }
              break;
          }

          if (!matchesFilter) return false;

          if (_searchQuery.isNotEmpty) {
            final query = _searchQuery.toLowerCase();
            final rangeDisplay = AppDateUtils.formatRangeDisplay(period.startDate, period.endDate).toLowerCase();
            final monthName = DateFormat('MMMM').format(period.startDate).toLowerCase();
            return rangeDisplay.contains(query) || monthName.contains(query) || period.startDate.year.toString().contains(query);
          }
          return true;
        }).map((b) => provider.getComputedBill(b)).toList();

        switch (_activeSort) {
          case BillSort.newest: filteredBills.sort((a, b) => b.startDate.compareTo(a.startDate)); break;
          case BillSort.oldest: filteredBills.sort((a, b) => a.startDate.compareTo(b.startDate)); break;
          case BillSort.highestAmount: filteredBills.sort((a, b) => b.totalAmount.compareTo(a.totalAmount)); break;
          case BillSort.lowestAmount: filteredBills.sort((a, b) => a.totalAmount.compareTo(b.totalAmount)); break;
        }

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 32,
                  width: 32,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2)),
                    ],
                  ),
                  padding: const EdgeInsets.all(2),
                  child: Image.asset('assets/logo.jpeg', fit: BoxFit.contain),
                ),
                const SizedBox(width: 12),
                const Text('Billing Cycles', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            centerTitle: true,
          ),
          body: RefreshIndicator(
            onRefresh: () => provider.refreshAll(),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              children: [
                _buildMonthSelector(context),
                const SizedBox(height: 16),
                _buildCycleToggle(context, provider),
                const SizedBox(height: 24),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: (displayMilk == 0 && monthRecords.isEmpty && !isViewingCurrentMonth)
                      ? _buildEmptyState(context, "No records for this month.", Icons.calendar_today_outlined)
                      : Column(
                          key: ValueKey('summary_${_selectedMonth.year}_${_selectedMonth.month}_${provider.settings.billingCycle}'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSectionHeader(
                              context, 
                              isViewingCurrentMonth ? 'Current Period Draft' : 'Monthly Summary',
                              status: isViewingCurrentMonth ? 'LIVE' : 'FINAL',
                              statusColor: isViewingCurrentMonth ? colorScheme.primary : Colors.green,
                            ),
                            const SizedBox(height: 12),
                            _buildMainOverview(context, displayMilk, displayCowMilk, displayBuffaloMilk, displayAmount, isViewingCurrentMonth),
                            const SizedBox(height: 16),
                            _buildPaymentSummaryRow(context, totalPaid, totalPending),
                            const SizedBox(height: 24),

                            _buildSectionHeader(context, 'Animal Breakdown (Monthly)'),
                            const SizedBox(height: 12),
                            _buildAnimalGrid(context, overview, provider),
                            const SizedBox(height: 24),

                            _buildSectionHeader(context, 'Performance Metrics'),
                            const SizedBox(height: 12),
                            _buildMetricsGrid(context, avgDaily, activeDays, progressDisplay, peakRecord),
                          ],
                        ),
                ),

                const SizedBox(height: 32),
                _buildSectionHeader(context, 'Rate Management'),
                const SizedBox(height: 12),
                _buildRateManagementCard(context, provider),
                
                const SizedBox(height: 40),
                _buildSectionHeader(
                  context, 
                  'Billing History',
                  trailing: TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MonthlyBillingHistoryScreen()),
                    ),
                    icon: const Icon(Icons.history, size: 16),
                    label: const Text('View All'),
                  ),
                ),
                const SizedBox(height: 8),
                _buildHistoryControls(colorScheme),
                const SizedBox(height: 12),
                _buildFilterChips(colorScheme),
                const SizedBox(height: 16),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: filteredBills.isEmpty
                      ? _buildEmptyState(context, "No finalized bills found.", Icons.receipt_long_outlined, isHistory: true)
                      : Column(
                          key: ValueKey('history_${filteredBills.length}_$_searchQuery$_activeFilter'),
                          children: filteredBills.map((period) {
                            final periodNum = CalculationService.getBillNumber(period.startDate, provider.settings.billingCycle);
                            return _buildBillHistoryCard(context, period, periodNum, provider);
                          }).toList(),
                        ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCycleToggle(BuildContext context, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentCycle = provider.settings.billingCycle;

    return Center(
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildToggleButton(context, '10 Days', currentCycle == '10days', () {
              provider.updateBillingCycle('10days');
            }),
            const SizedBox(width: 4),
            _buildToggleButton(context, '15 Days', currentCycle == '15days', () {
              provider.updateBillingCycle('15days');
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleButton(BuildContext context, String label, bool isSelected, VoidCallback onTap) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: isSelected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, {String? status, Color? statusColor, Widget? trailing}) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              title.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: theme.colorScheme.outline,
              ),
            ),
            if (status != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (statusColor ?? Colors.blue).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: (statusColor ?? Colors.blue).withValues(alpha: 0.3)),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor ?? Colors.blue,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildMonthSelector(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final monthDisplay = DateFormat('MMMM yyyy').format(_selectedMonth);

    return Container(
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
          Text(
            monthDisplay,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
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

  Widget _buildMainOverview(BuildContext context, double milk, double cowMilk, double buffaloMilk, double amount, bool isLive) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DashboardCard(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
      padding: 24,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TOTAL PRODUCTION', 
                      style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                      AppDateUtils.formatQuantity(milk),
                      style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '🐄 ${AppDateUtils.formatQuantity(cowMilk)}  •  🐃 ${AppDateUtils.formatQuantity(buffaloMilk)}',
                      style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Icon(Icons.water_drop_rounded, color: colorScheme.primary.withValues(alpha: 0.4), size: 48),
            ],
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isLive ? 'ESTIMATED PERIOD EARNINGS' : 'FINAL EARNINGS', 
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isLive ? colorScheme.primary : Colors.green, 
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    )),
                  const SizedBox(height: 4),
                  Text(
                    AppDateUtils.formatCurrency(amount),
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w900, 
                      color: isLive ? colorScheme.primary : Colors.green,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (isLive ? colorScheme.primary : Colors.green).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.payments_rounded, color: isLive ? colorScheme.primary : Colors.green),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSummaryRow(BuildContext context, double paid, double pending) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('COLLECTED (MONTH)', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: Colors.green)),
                Text(AppDateUtils.formatCurrency(paid), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: Colors.green)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DUE BALANCE (MONTH)', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: Colors.orange)),
                Text(AppDateUtils.formatCurrency(pending), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: Colors.orange)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimalGrid(BuildContext context, Map<String, dynamic> overview, DairyProvider provider) {
    final double monthlyCowMilk = (overview['cowMilk'] as num).toDouble();
    final double monthlyBuffaloMilk = (overview['buffaloMilk'] as num).toDouble();
    final double cowAmount = (overview['cowAmount'] as num).toDouble();
    final double buffaloAmount = (overview['buffaloAmount'] as num).toDouble();

    return Row(
      children: [
        Expanded(
          child: _buildAnimalMiniCard(
            context,
            'Cow Production',
            '🐄',
            monthlyCowMilk,
            cowAmount,
            provider.latestCowRate,
            Colors.brown.shade300,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildAnimalMiniCard(
            context,
            'Buffalo Production',
            '🐃',
            monthlyBuffaloMilk,
            buffaloAmount,
            provider.latestBuffaloRate,
            Colors.blueGrey.shade300,
          ),
        ),
      ],
    );
  }

  Widget _buildAnimalMiniCard(BuildContext context, String title, String emoji, double qty, double amount, double rate, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, 
                  style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.outline),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(AppDateUtils.formatQuantity(qty), 
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: accent)),
          const SizedBox(height: 4),
          Text(AppDateUtils.formatCurrency(amount), 
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('₹${rate.toInt()}/L', 
              style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(BuildContext context, double avg, int active, String? progressDisplay, MilkRecord? peak) {
    return Row(
      children: [
        Expanded(child: _buildMetricTile(context, 'Daily Avg', AppDateUtils.formatQuantity(avg), Icons.auto_graph_rounded)),
        const SizedBox(width: 8),
        Expanded(child: _buildMetricTile(context, progressDisplay != null ? 'Month Progress' : 'Active Days', progressDisplay ?? '${active}d', Icons.calendar_today_rounded)),
        const SizedBox(width: 8),
        Expanded(child: _buildMetricTile(context, 'Peak Output', peak != null ? AppDateUtils.formatQuantity(peak.totalMilk) : '—', Icons.star_rounded)),
      ],
    );
  }

  Widget _buildMetricTile(BuildContext context, String label, String value, IconData icon) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: colorScheme.primary.withValues(alpha: 0.8)),
          const SizedBox(height: 8),
          Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, 
            style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.outline, fontSize: 10),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildRateManagementCard(BuildContext context, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;    final settings = provider.settings;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.currency_exchange_rounded, color: Colors.orange, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BILLING RATE DEFAULTS', 
                  style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.outline, letterSpacing: 0.5)),
                const SizedBox(height: 4),
                Text(
                  'Cow: ₹${settings.defaultCowRate.toInt()} • Buffalo: ₹${settings.defaultBuffaloRate.toInt()}',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          FilledButton.tonal(
            onPressed: () => _showEditDefaultRatesDialog(context, provider),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryControls(ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search past bills...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor: colorScheme.surfaceContainerLowest,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: IconButton(
            onPressed: () => _showSortMenu(context),
            icon: const Icon(Icons.tune_rounded, size: 22),
            tooltip: 'Filter & Sort',
          ),
        ),
      ],
    );
  }

  void _showSortMenu(BuildContext context) async {
    final sort = await showMenu<BillSort>(
      context: context,
      position: const RelativeRect.fromLTRB(100, 400, 16, 0),
      items: BillSort.values.map((s) => PopupMenuItem(value: s, child: Text(_getSortLabel(s)))).toList(),
    );
    if (sort != null) setState(() => _activeSort = sort);
  }

  String _getSortLabel(BillSort s) {
    switch (s) {
      case BillSort.newest: return 'Newest First';
      case BillSort.oldest: return 'Oldest First';
      case BillSort.highestAmount: return 'Highest Amount';
      case BillSort.lowestAmount: return 'Lowest Amount';
    }
  }

  Widget _buildFilterChips(ColorScheme colorScheme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildChip('This Month', BillFilter.thisMonth),
          _buildChip('Last Month', BillFilter.lastMonth),
          _buildChip('This Year', BillFilter.thisYear),
          _buildChip('All History', BillFilter.all),
          _buildCustomChip(),
        ],
      ),
    );
  }

  Widget _buildChip(String label, BillFilter filter) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        selected: _activeFilter == filter,
        onSelected: (val) {
          if (val) {
            setState(() {
              _activeFilter = filter;
              _customRange = null;
              if (filter == BillFilter.thisMonth) {
                _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
              } else if (filter == BillFilter.lastMonth) {
                _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month - 1);
              }
            });
          }
        },
      ),
    );
  }

  Widget _buildCustomChip() {
    return FilterChip(
      label: const Text('Custom Range', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      selected: _activeFilter == BillFilter.custom && _customRange != null,
      onSelected: (val) async {
        if (val) {
          final res = await showDateRangePicker(context: context, firstDate: DateTime(2022), lastDate: DateTime.now());
          if (res != null) {
            setState(() {
              _activeFilter = BillFilter.custom;
              _customRange = res;
            });
          }
        }
      },
    );
  }

  Widget _buildBillHistoryCard(BuildContext context, BillingPeriod bill, int num, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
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
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => BillDetailsScreen(bill: bill)));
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
                          color: colorScheme.primaryContainer, 
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('BILL #$num', 
                          style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onPrimaryContainer)),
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
                          style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: paymentColor, fontSize: 9),
                        ),
                      ),
                    ],
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, size: 14, color: colorScheme.outline),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppDateUtils.formatRangeDisplay(bill.startDate, bill.endDate), 
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text('${AppDateUtils.formatQuantity(bill.totalMilk)} Collected Total',
                          style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppDateUtils.formatCurrency(bill.totalAmount), 
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface),
                      ),
                      if (bill.paymentStatus == PaymentStatus.overpaid)
                        Text(
                          'Extra: ${AppDateUtils.formatCurrency(bill.overpaidAmount)}',
                          style: theme.textTheme.labelSmall?.copyWith(color: Colors.blue, fontWeight: FontWeight.bold),
                        )
                      else if (bill.paymentStatus != PaymentStatus.paid)
                        Text(
                          'Due: ${AppDateUtils.formatCurrency(bill.pendingAmount)}',
                          style: theme.textTheme.labelSmall?.copyWith(color: Colors.red, fontWeight: FontWeight.bold),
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

  Widget _buildEmptyState(BuildContext context, String msg, IconData icon, {bool isHistory = false}) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(msg, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            Text(
              isHistory ? "Try a different filter or search term." : "Start recording milk to see monthly insights.",
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline.withValues(alpha: 0.7)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDefaultRatesDialog(BuildContext context, DairyProvider provider) async {
    final rates = await showDialog<Map<String, double>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => GenerateBillDialog(
        title: 'Edit Default Rates',
        confirmButtonText: 'SAVE DEFAULTS',
        initialCowRate: provider.settings.defaultCowRate,
        initialBuffaloRate: provider.settings.defaultBuffaloRate,
      ),
    );

    if (rates != null) {
      await provider.updateDefaultRates(rates['cowRate']!, rates['buffaloRate']!);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Billing rates updated successfully'), behavior: SnackBarBehavior.floating),
      );
    }
  }
}
