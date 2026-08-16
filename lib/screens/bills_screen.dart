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
  bool _isGenerating = false;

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

    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        final monthRecords = provider.milkRecords.where((r) =>
            r.date.year == _selectedMonth.year &&
            r.date.month == _selectedMonth.month).toList();

        final monthlyQty = CalculationService.calculateQuantities(monthRecords);
        final totalMilk = monthlyQty['total'] ?? 0.0;
        
        // Use hardcoded defaults for summary estimation since permanent rates are removed
        const defaultCowRate = 42.0;
        const defaultBuffaloRate = 60.0;
        
        final monthlyAmount = (monthlyQty['cowTotal'] ?? 0.0) * defaultCowRate +
            (monthlyQty['buffaloTotal'] ?? 0.0) * defaultBuffaloRate;
            
        final avgDaily = CalculationService.calculateAverageDailyMilk(monthRecords);
        
        MilkRecord? highestDay;
        if (monthRecords.isNotEmpty) {
          highestDay = monthRecords.reduce((a, b) => a.totalMilk > b.totalMilk ? a : b);
        }

        final currentPeriod = CalculationService.getCurrentBillingPeriod();
        final periodStart = currentPeriod['startDate'] as DateTime;
        final periodEnd = currentPeriod['endDate'] as DateTime;

        final currentPeriodRecords = provider.milkRecords.where((r) {
          final d = DateTime(r.date.year, r.date.month, r.date.day);
          return (d.isAfter(periodStart.subtract(const Duration(seconds: 1))) &&
              d.isBefore(periodEnd.add(const Duration(days: 1))));
        }).toList();

        final periodQty = CalculationService.calculateQuantities(currentPeriodRecords);
        final periodTotalMilk = periodQty['total'] ?? 0.0;
        final periodEstimatedAmount = (periodQty['cowTotal'] ?? 0.0) * defaultCowRate +
            (periodQty['buffaloTotal'] ?? 0.0) * defaultBuffaloRate;

        List<BillingPeriod> filteredPeriods = provider.weeklyBills.where((period) {
          final now = DateTime.now();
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
                matchesFilter = (period.startDate.isAfter(_customRange!.start.subtract(const Duration(seconds: 1))) &&
                                period.startDate.isBefore(_customRange!.end.add(const Duration(days: 1))));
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
        }).toList();

        switch (_activeSort) {
          case BillSort.newest: filteredPeriods.sort((a, b) => b.startDate.compareTo(a.startDate)); break;
          case BillSort.oldest: filteredPeriods.sort((a, b) => a.startDate.compareTo(b.startDate)); break;
          case BillSort.highestAmount: filteredPeriods.sort((a, b) => b.totalAmount.compareTo(a.totalAmount)); break;
          case BillSort.lowestAmount: filteredPeriods.sort((a, b) => a.totalAmount.compareTo(b.totalAmount)); break;
        }

        return Scaffold(
          body: Stack(
            children: [
              RefreshIndicator(
                onRefresh: () => provider.refreshAll(),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _buildMonthSelector(context),
                    const SizedBox(height: 20),
                    
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      transitionBuilder: (Widget child, Animation<double> animation) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                      child: monthRecords.isEmpty
                        ? _buildEmptyState(context, "No milk records for this month.", Icons.calendar_today_outlined)
                        : Column(
                            key: ValueKey('summary_${_selectedMonth.year}_${_selectedMonth.month}'),
                            children: [
                              _buildMonthlySummaryCard(context, totalMilk, monthlyAmount, avgDaily, monthRecords.length, highestDay),
                              const SizedBox(height: 16),
                              _buildAnimalBreakdownRow(context, monthlyQty),
                              const SizedBox(height: 24),
                            ],
                          ),
                    ),

                    _buildSectionTitle(context, 'Billing Period Summary'),
                    const SizedBox(height: 12),
                    _buildPeriodSummaryCard(context, periodTotalMilk, periodEstimatedAmount, defaultCowRate, defaultBuffaloRate),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isGenerating ? null : () => _handleGenerateBill(context, provider, tillToday: true),
                        icon: const Icon(Icons.history_edu),
                        label: const Text('GENERATE TILL TODAY (DRAFT)'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.primary,
                          side: BorderSide(color: colorScheme.primary),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    _buildSectionTitle(context, 'Billing Period History'),
                    const SizedBox(height: 12),
                    _buildSearchAndSortBar(colorScheme),
                    const SizedBox(height: 12),
                    _buildFilterChips(colorScheme),
                    const SizedBox(height: 16),
                    
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      transitionBuilder: (Widget child, Animation<double> animation) {
                        return FadeTransition(opacity: animation, child: child);
                      },
                      child: filteredPeriods.isEmpty
                        ? _buildEmptyState(context, "No billing periods found.", Icons.receipt_long_outlined, isHistory: true)
                        : Column(
                            key: ValueKey('history_${filteredPeriods.length}_$_searchQuery$_activeFilter'),
                            children: filteredPeriods.asMap().entries.map((entry) {
                              final period = entry.value;
                              
                              final pInfo = CalculationService.getBillingPeriodForDate(period.startDate);
                              final periodNum = pInfo['periodNumber'] as int;
                              
                              return _buildBillCard(context, period, provider, periodNum);
                            }).toList(),
                          ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
              if (_isGenerating)
                Positioned.fill(
                  child: Container(
                    color: Colors.black54,
                    child: Center(
                      child: Card(
                        elevation: 8,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 20),
                              Text(
                                "Generating Billing Period...",
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _isGenerating ? null : () => _handleGenerateBill(context, provider),
            icon: const Icon(Icons.add_chart),
            label: const Text('Generate Billing Period'),
          ),
        );
      },
    );
  }

  Widget _buildMonthSelector(BuildContext context) {
    final theme = Theme.of(context);
    final monthDisplay = DateFormat('MMMM yyyy').format(_selectedMonth);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: _previousMonth,
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous Month',
          style: IconButton.styleFrom(backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)),
        ),
        Text(monthDisplay, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        IconButton(
          onPressed: _nextMonth,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Next Month',
          style: IconButton.styleFrom(backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)),
        ),
      ],
    );
  }

  Widget _buildSearchAndSortBar(ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: const InputDecoration(
              hintText: 'Search range, month...',
              prefixIcon: Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: () => _showSortMenu(context),
          icon: const Icon(Icons.sort),
          tooltip: 'Sort Billing Periods',
          style: IconButton.styleFrom(
            backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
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
    if (sort != null) {
      setState(() => _activeSort = sort);
      _showFeedback('Sorted by ${_getSortLabel(sort)}');
    }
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
          _buildFilterChip('This Month', BillFilter.thisMonth),
          _buildFilterChip('Last Month', BillFilter.lastMonth),
          _buildFilterChip('This Year', BillFilter.thisYear),
          _buildFilterChip('All', BillFilter.all),
          _buildCustomRangeChip(),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, BillFilter filter) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: _activeFilter == filter,
        onSelected: (selected) {
          if (selected) {
            setState(() {
              _activeFilter = filter;
              _customRange = null;
              if (filter == BillFilter.thisMonth) _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
            });
            _showFeedback('Filter: $label');
          }
        },
      ),
    );
  }

  Widget _buildCustomRangeChip() {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: const Text('Custom Range'),
        selected: _activeFilter == BillFilter.custom && _customRange != null,
        onSelected: (selected) async {
          if (selected) {
            final range = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: Theme.of(context).colorScheme.copyWith(
                      primary: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (range != null) {
              setState(() { _activeFilter = BillFilter.custom; _customRange = range; });
              _showFeedback('Custom range applied');
            }
          }
        },
      ),
    );
  }

  Widget _buildMonthlySummaryCard(BuildContext context, double total, double amount, double avg, int days, MilkRecord? high) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return DashboardCard(
      color: colorScheme.primaryContainer.withValues(alpha: 0.85),
      padding: 24,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("MONTHLY TOTAL", style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                  const SizedBox(height: 4),
                  Text(AppDateUtils.formatQuantity(total), style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("EST. AMOUNT", style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onPrimaryContainer, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                  const SizedBox(height: 4),
                  FittedBox(child: Text(AppDateUtils.formatCurrency(amount), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary))),
                ],
              ),
            ],
          ),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryMiniItem(context, "Avg Daily", AppDateUtils.formatQuantity(avg)),
              _buildSummaryMiniItem(context, "Active Days", "$days"),
              _buildSummaryMiniItem(context, "Peak Production", high != null ? AppDateUtils.formatQuantity(high.totalMilk) : "N/A"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSummaryCard(BuildContext context, double totalMilk, double estimatedAmount, double cowRate, double buffaloRate) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSmallSummary(context, 'Billing Period Milk', AppDateUtils.formatQuantity(totalMilk), Icons.water_drop, Colors.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSmallSummary(context, 'Current Rates', 'C:₹${cowRate.toInt()} | B:₹${buffaloRate.toInt()}', Icons.currency_rupee, Colors.orange),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildSmallSummary(context, 'Estimated Period Amount', AppDateUtils.formatCurrency(estimatedAmount), Icons.account_balance_wallet, Colors.green),
      ],
    );
  }

  Widget _buildSummaryMiniItem(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 10)),
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildAnimalBreakdownRow(BuildContext context, Map<String, double> qty) {
    final total = qty['total'] ?? 1.0;
    final cowTotal = qty['cowTotal'] ?? 0.0;
    final buffTotal = qty['buffaloTotal'] ?? 0.0;
    return Row(
      children: [
        Expanded(child: _buildAnimalBreakdownCard(context, "🐄 Cow", cowTotal, total, Colors.brown)),
        const SizedBox(width: 12),
        Expanded(child: _buildAnimalBreakdownCard(context, "🐃 Buffalo", buffTotal, total, Colors.blueGrey)),
      ],
    );
  }

  Widget _buildAnimalBreakdownCard(BuildContext context, String title, double qty, double total, Color color) {
    final theme = Theme.of(context);
    final percent = total > 0 ? (qty / total * 100).round() : 0;
    return DashboardCard(
      color: color.withValues(alpha: 0.1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(AppDateUtils.formatQuantity(qty), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                child: Text("$percent%", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBillCard(BuildContext context, BillingPeriod period, DairyProvider provider, int periodNumber) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final range = AppDateUtils.formatRangeDisplay(period.startDate, period.endDate);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context, 
          MaterialPageRoute(builder: (_) => BillDetailsScreen(bill: period))
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              "Bill Number: #$periodNumber",
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary, 
                                fontWeight: FontWeight.bold
                              )
                            ),
                            if (period.isDraft) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  "DRAFT",
                                  style: TextStyle(
                                    color: Colors.orange,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Billing Period: $range", 
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 22),
                    color: colorScheme.error,
                    tooltip: 'Delete Billing Period',
                    onPressed: () => _confirmDelete(context, period, provider),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBillDetail(context, 'Total Milk', AppDateUtils.formatQuantity(period.totalMilk)),
                  _buildBillDetail(context, 'Total Amount', AppDateUtils.formatCurrency(period.totalAmount)),
                ],
              ),
            ],
          ),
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

  Widget _buildEmptyState(BuildContext context, String message, IconData icon, {bool isHistory = false}) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, size: 48, color: theme.colorScheme.primary.withValues(alpha: 0.5)),
            ),
            const SizedBox(height: 24),
            Text(message, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurface, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              isHistory ? "Try adjusting your filters or generate a new billing period." : "Record daily production to see monthly stats.",
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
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

  void _showFeedback(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  Future<void> _handleGenerateBill(BuildContext context, DairyProvider provider, {bool tillToday = false}) async {
    final now = DateTime.now();
    final period = CalculationService.getBillingPeriodForDate(now);
    final startDate = period['startDate'] as DateTime;
    
    // If tillToday is true, use now as endDate, otherwise use the period end date
    final endDate = tillToday ? now : (period['endDate'] as DateTime);

    // Check if a finalized bill already exists for this exact period
    if (!tillToday) {
      final existing = provider.weeklyBills.any((b) =>
        b.status == BillStatus.finalized &&
        AppDateUtils.formatDateToIso(b.startDate) == AppDateUtils.formatDateToIso(startDate) &&
        AppDateUtils.formatDateToIso(b.endDate) == AppDateUtils.formatDateToIso(endDate)
      );

      if (existing) {
        _showFeedback('Billing period already exists.');
        return;
      }
    }

    final records = provider.milkRecords.where((r) {
      final d = DateTime(r.date.year, r.date.month, r.date.day);
      return (d.isAfter(startDate.subtract(const Duration(seconds: 1))) &&
              d.isBefore(endDate.add(const Duration(days: 1))));
    }).toList();

    if (records.isEmpty) {
      _showFeedback('No milk records found for this period.');
      return;
    }

    // Default rates to show in dialog
    const defaultCowRate = 42.0;
    const defaultBuffaloRate = 60.0;

    final rates = await showDialog<Map<String, double>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _GenerateBillDialog(
        initialCowRate: defaultCowRate,
        initialBuffaloRate: defaultBuffaloRate,
      ),
    );

    if (rates == null) return;

    final cowRate = rates['cowRate']!;
    final buffaloRate = rates['buffaloRate']!;

    setState(() => _isGenerating = true);
    try {
      await Future.delayed(const Duration(milliseconds: 600));
      
      final periodBill = CalculationService.calculatePeriodBill(
        records: records,
        startDate: startDate,
        endDate: endDate,
        cowRate: cowRate,
        buffaloRate: buffaloRate,
        status: tillToday ? BillStatus.draft : BillStatus.finalized,
      );
      await provider.saveWeeklyBill(periodBill);
      _showFeedback(tillToday ? 'Draft billing period generated successfully' : 'Billing period generated successfully');
    } catch (e) {
      _showFeedback('Error generating billing period: $e');
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _confirmDelete(BuildContext context, BillingPeriod period, DairyProvider provider) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete Billing Period?'), content: const Text('This action cannot be undone.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')), TextButton(onPressed: () => Navigator.pop(ctx, true), style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error), child: const Text('DELETE'))]));
    if (confirmed == true) { await provider.deleteWeeklyBill(period.id); _showFeedback('Billing period deleted successfully.'); }
  }
}

class _GenerateBillDialog extends StatefulWidget {
  final double initialCowRate;
  final double initialBuffaloRate;

  const _GenerateBillDialog({
    required this.initialCowRate,
    required this.initialBuffaloRate,
  });

  @override
  State<_GenerateBillDialog> createState() => _GenerateBillDialogState();
}

class _GenerateBillDialogState extends State<_GenerateBillDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cowRateController;
  late final TextEditingController _buffaloRateController;

  @override
  void initState() {
    super.initState();
    _cowRateController = TextEditingController(
      text: widget.initialCowRate % 1 == 0 ? widget.initialCowRate.toInt().toString() : widget.initialCowRate.toString()
    );
    _buffaloRateController = TextEditingController(
      text: widget.initialBuffaloRate % 1 == 0 ? widget.initialBuffaloRate.toInt().toString() : widget.initialBuffaloRate.toString()
    );
  }

  @override
  void dispose() {
    _cowRateController.dispose();
    _buffaloRateController.dispose();
    super.dispose();
  }

  String? _validateRate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Rate is required';
    }
    final parsed = double.tryParse(value);
    if (parsed == null) {
      return 'Must be a valid number';
    }
    if (parsed <= 0) {
      return 'Must be positive';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter Milk Rates'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _cowRateController,
                decoration: const InputDecoration(
                  labelText: 'Cow Rate (₹)',
                  prefixIcon: Icon(Icons.currency_rupee),
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _validateRate,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _buffaloRateController,
                decoration: const InputDecoration(
                  labelText: 'Buffalo Rate (₹)',
                  prefixIcon: Icon(Icons.currency_rupee),
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: _validateRate,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final cow = double.parse(_cowRateController.text);
              final buffalo = double.parse(_buffaloRateController.text);
              Navigator.pop(context, {
                'cowRate': cow,
                'buffaloRate': buffalo,
              });
            }
          },
          child: const Text('GENERATE'),
        ),
      ],
    );
  }
}
