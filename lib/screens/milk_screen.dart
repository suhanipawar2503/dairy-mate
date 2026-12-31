import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/milk_history_item.dart';
import 'package:dairymate/screens/milk_record_details_screen.dart';
import 'package:dairymate/screens/monthly_milk_records_screen.dart';

class MilkScreen extends StatefulWidget {
  const MilkScreen({super.key});

  @override
  State<MilkScreen> createState() => _MilkScreenState();
}

class _MilkScreenState extends State<MilkScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _cowDayFocusNode = FocusNode();

  DateTime _selectedDate = DateTime.now();
  DateTime _missingEntriesMonth = DateTime(DateTime.now().year, DateTime.now().month);
  
  final _cowDayController = TextEditingController();
  final _cowNightController = TextEditingController();
  final _buffaloDayController = TextEditingController();
  final _buffaloNightController = TextEditingController();

  bool _isEditing = false;
  String? _editingId;
  static const int _recentRecordsLimit = 7;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<DairyProvider>(context, listen: false);
      if (provider.pendingMilkDate != null) {
        _loadRecordForDate(provider.pendingMilkDate!, shouldScrollAndFocus: true);
        provider.clearPendingMilkDate();
      } else {
        _loadRecordForDate(_selectedDate);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = Provider.of<DairyProvider>(context, listen: false);
    if (provider.pendingMilkDate != null) {
      _loadRecordForDate(provider.pendingMilkDate!, shouldScrollAndFocus: true);
      provider.clearPendingMilkDate();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _cowDayFocusNode.dispose();
    _cowDayController.dispose();
    _cowNightController.dispose();
    _buffaloDayController.dispose();
    _buffaloNightController.dispose();
    super.dispose();
  }

  void _loadRecordForDate(DateTime date, {bool shouldScrollAndFocus = false}) {
    if (!mounted) return;
    final provider = Provider.of<DairyProvider>(context, listen: false);
    final dateIso = AppDateUtils.formatDateToIso(date);
    
     MilkRecord? existing;
    try {
      existing = provider.milkRecords.firstWhere(
        (r) => AppDateUtils.formatDateToIso(r.date) == dateIso,
      );
    } catch (_) {
      existing = null;
    }

    setState(() {
      _selectedDate = date;
      if (existing != null) {
        _isEditing = true;
        _editingId = existing.id;
        _cowDayController.text = existing.cowDay.toString();
        _cowNightController.text = existing.cowNight.toString();
        _buffaloDayController.text = existing.buffaloDay.toString();
        _buffaloNightController.text = existing.buffaloNight.toString();
      } else {
        _isEditing = false;
        _editingId = null;
        _cowDayController.clear();
        _cowNightController.clear();
        _buffaloDayController.clear();
        _buffaloNightController.clear();
      }
    });

    if (shouldScrollAndFocus) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
      _cowDayFocusNode.requestFocus();
    }
  }

  void _saveRecord() async {
    final provider = Provider.of<DairyProvider>(context, listen: false);
    
    final cowDay = double.tryParse(_cowDayController.text) ?? 0.0;
    final cowNight = double.tryParse(_cowNightController.text) ?? 0.0;
    final buffaloDay = double.tryParse(_buffaloDayController.text) ?? 0.0;
    final buffaloNight = double.tryParse(_buffaloNightController.text) ?? 0.0;

    if (cowDay < 0 || cowNight < 0 || buffaloDay < 0 || buffaloNight < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Values cannot be negative')),
      );
      return;
    }

    final dateIso = AppDateUtils.formatDateToIso(_selectedDate);
    
    if (_isEditing && _editingId != null) {
      final record = MilkRecord(
        id: _editingId!,
        date: _selectedDate,
        cowDay: cowDay,
        cowNight: cowNight,
        buffaloDay: buffaloDay,
        buffaloNight: buffaloNight,
        updatedAt: DateTime.now(),
      );
      await provider.updateMilkRecord(record);
      _showSuccessFeedback('Milk record updated successfully.');
    } else {
      final existingIndex = provider.milkRecords.indexWhere(
        (r) => AppDateUtils.formatDateToIso(r.date) == dateIso
      );

      final record = MilkRecord(
        id: existingIndex != -1 ? provider.milkRecords[existingIndex].id : const Uuid().v4(),
        date: _selectedDate,
        cowDay: cowDay,
        cowNight: cowNight,
        buffaloDay: buffaloDay,
        buffaloNight: buffaloNight,
        updatedAt: DateTime.now(),
      );

      if (existingIndex != -1) {
        await provider.updateMilkRecord(record);
        _showSuccessFeedback('Milk record updated successfully.');
      } else {
        await provider.addMilkRecord(record);
        _showSuccessFeedback('Milk record saved successfully!');
      }
    }

    if (mounted) {
      setState(() {
        _isEditing = false;
        _editingId = null;
        _cowDayController.clear();
        _cowNightController.clear();
        _buffaloDayController.clear();
        _buffaloNightController.clear();
        _selectedDate = DateTime.now();
      });
      _loadRecordForDate(_selectedDate);
    }
  }

  void _showSuccessFeedback(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.green.shade800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = Provider.of<DairyProvider>(context);
    final stats = CalculationService.calculateMilkStats(provider.milkRecords, provider.settings.billingCycle);
    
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
              ),
              padding: const EdgeInsets.all(4),
              child: Image.asset('assets/logo.jpeg', fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            const Text('Milk Records', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_rounded),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (picked != null) _loadRecordForDate(picked);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.refreshAll(),
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildProductionStatCard(
                      context, 
                      'TODAY', 
                      '${AppDateUtils.formatQuantity(stats.todayTotal)}L', 
                      Icons.water_drop_rounded, 
                      colorScheme.primary
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildProductionStatCard(
                      context, 
                      'AVG DAILY', 
                      '${AppDateUtils.formatQuantity(stats.monthlyAverage)}L', 
                      Icons.show_chart_rounded, 
                      Colors.green
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              _buildSectionLabel(context, 'Entry Details'),
              const SizedBox(height: 12),
              _buildEntryFormCard(context),

              const SizedBox(height: 32),
              _buildSectionLabel(context, 'Missing Monthly Gaps'),
              const SizedBox(height: 12),
              _buildMonthlyGapsCard(context, provider),
              
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionLabel(
                    context,
                    'Recent Records',
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MonthlyMilkRecordsScreen(
                            initialMonth: _selectedDate,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.history_rounded, size: 16),
                    label: const Text('View All History'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final records = provider.milkRecords.take(_recentRecordsLimit).toList();
                  if (records.isEmpty) {
                    return _buildEmptyState(context);
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: records.length,
                    itemBuilder: (context, index) {
                      final record = records[index];
                      return MilkHistoryItem(
                        record: record,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => MilkRecordDetailsScreen(record: record),
                            ),
                          ).then((_) => _loadRecordForDate(_selectedDate));
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String title) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }

  Widget _buildProductionStatCard(BuildContext context, String label, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryFormCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateDisplay = AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(_selectedDate));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateDisplay, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  Text(
                    _isEditing ? 'Editing existing record' : 'Creating new record',
                    style: theme.textTheme.labelSmall?.copyWith(color: _isEditing ? colorScheme.primary : colorScheme.outline, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              IconButton.filledTonal(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) _loadRecordForDate(picked);
                },
                icon: const Icon(Icons.edit_calendar_rounded, size: 20),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(height: 1),
          ),
          _buildEntrySection(context, 'Cow Production', '🐄', _cowDayController, _cowNightController, isFirst: true, accent: Colors.brown.shade300),
          const SizedBox(height: 24),
          _buildEntrySection(context, 'Buffalo Production', '🐃', _buffaloDayController, _buffaloNightController, accent: Colors.blueGrey.shade300),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _saveRecord,
            icon: Icon(_isEditing ? Icons.update_rounded : Icons.save_rounded),
            label: Text(_isEditing ? 'UPDATE RECORD' : 'SAVE COLLECTION', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1)),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              minimumSize: const Size(double.infinity, 60),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyGapsCard(BuildContext context, DairyProvider provider) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final missingDates = provider.getMissingMilkDatesForMonth(_missingEntriesMonth);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () {
                      setState(() {
                        _missingEntriesMonth = DateTime(_missingEntriesMonth.year, _missingEntriesMonth.month - 1);
                      });
                    },
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_missingEntriesMonth),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () {
                      setState(() {
                        _missingEntriesMonth = DateTime(_missingEntriesMonth.year, _missingEntriesMonth.month + 1);
                      });
                    },
                  ),
                ],
              ),
              if (missingDates.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "${missingDates.length} Gaps",
                    style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.error),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (missingDates.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline_rounded, color: Colors.green.withValues(alpha: 0.5), size: 40),
                  const SizedBox(height: 8),
                  Text('All entries complete for this month!', style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold)),
                ],
              ),
            )
          else
            SizedBox(
              height: 90,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: missingDates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final date = missingDates[index];
                  return InkWell(
                    onTap: () => _loadRecordForDate(date, shouldScrollAndFocus: true),
                    child: Container(
                      width: 100,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            DateFormat('dd MMM').format(date),
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "ADD",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEntrySection(BuildContext context, String label, String emoji, TextEditingController day, TextEditingController night, {bool isFirst = false, required Color accent}) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(label, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMilkTextField(context, day, 'Morning', Icons.wb_sunny_rounded, accent, focusNode: isFirst ? _cowDayFocusNode : null),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMilkTextField(context, night, 'Evening', Icons.nights_stay_rounded, accent),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMilkTextField(BuildContext context, TextEditingController controller, String label, IconData icon, Color color, {FocusNode? focusNode}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold, fontSize: 12),
        prefixIcon: Icon(icon, size: 18, color: color.withValues(alpha: 0.7)),
        suffixText: 'L',
        suffixStyle: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.outline),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.water_drop_outlined, size: 64, color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          const Text('No records found.', style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
