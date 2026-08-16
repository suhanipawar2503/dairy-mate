import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/dashboard_card.dart';
import 'package:dairymate/widgets/milk_history_item.dart';

class MilkScreen extends StatefulWidget {
  const MilkScreen({super.key});

  @override
  State<MilkScreen> createState() => _MilkScreenState();
}

class _MilkScreenState extends State<MilkScreen> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _cowDayFocusNode = FocusNode();

  DateTime _selectedDate = DateTime.now();
  final _cowDayController = TextEditingController();
  final _cowNightController = TextEditingController();
  final _buffaloDayController = TextEditingController();
  final _buffaloNightController = TextEditingController();

  bool _isEditing = false;
  String? _editingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRecordForDate(_selectedDate);
    });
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

  void _editRecord(MilkRecord record) {
    setState(() {
      _selectedDate = record.date;
      _isEditing = true;
      _editingId = record.id;
      _cowDayController.text = record.cowDay.toString();
      _cowNightController.text = record.cowNight.toString();
      _buffaloDayController.text = record.buffaloDay.toString();
      _buffaloNightController.text = record.buffaloNight.toString();
    });

    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    _cowDayFocusNode.requestFocus();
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
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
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
    
    // Logic to prevent duplicates and handle updates strictly
    if (_isEditing && _editingId != null) {
      // Direct update of the known ID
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
      // Check if a record already exists for this date (Prevents duplication if user manually changed date)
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

    // Refresh history and dashboard through provider
    await provider.refreshAll();

    // Exit edit mode and reset form
    setState(() {
      _isEditing = false;
      _editingId = null;
    });
    _loadRecordForDate(DateTime.now());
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

  void _confirmDelete(MilkRecord record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Milk Record?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Provider.of<DairyProvider>(context, listen: false).deleteMilkRecord(record.id);
              Navigator.pop(context);
              _loadRecordForDate(_selectedDate);
            },
            child: Text('DELETE', style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DairyProvider>(context);
    final stats = CalculationService.calculateMilkStats(provider.milkRecords);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Milk Production'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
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
          padding: const EdgeInsets.all(16.0),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DashboardCard(
                      color: Colors.blue.withValues(alpha: 0.1),
                      child: Column(
                        children: [
                          const Icon(Icons.water_drop, color: Colors.blue),
                          const SizedBox(height: 4),
                          const Text('Today\'s Total', style: TextStyle(fontSize: 12)),
                          Text(
                            '${stats.todayTotal.toStringAsFixed(1)}L',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DashboardCard(
                      color: Colors.green.withValues(alpha: 0.1),
                      child: Column(
                        children: [
                          const Icon(Icons.bar_chart, color: Colors.green),
                          const SizedBox(height: 4),
                          const Text('Month Avg', style: TextStyle(fontSize: 12)),
                          Text(
                            '${stats.monthlyAverage.toStringAsFixed(1)}L',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(_selectedDate)),
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (_isEditing)
                            Chip(
                              label: const Text('Editing'),
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              labelStyle: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onPrimaryContainer),
                            ),
                        ],
                      ),
                      const Divider(height: 24),
                      _buildEntrySection('Cow', _cowDayController, _cowNightController, isFirst: true),
                      const SizedBox(height: 16),
                      _buildEntrySection('Buffalo', _buffaloDayController, _buffaloNightController),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          if (_isEditing)
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _confirmDelete(provider.milkRecords.firstWhere((r) => r.id == _editingId)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Theme.of(context).colorScheme.error,
                                  side: BorderSide(color: Theme.of(context).colorScheme.error),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: const Text('DELETE'),
                              ),
                            ),
                          if (_isEditing) const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: _saveRecord,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text(_isEditing ? 'Update Milk Record' : 'SAVE RECORD'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Recent Records',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: provider.milkRecords.take(10).length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final record = provider.milkRecords[index];
                  return MilkHistoryItem(
                    record: record,
                    onEdit: () => _editRecord(record),
                    onDelete: () => _confirmDelete(record),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntrySection(String label, TextEditingController day, TextEditingController night, {bool isFirst = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: day,
                focusNode: isFirst ? _cowDayFocusNode : null,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Day (L)',
                  prefixIcon: Icon(Icons.wb_sunny_outlined),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: night,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Night (L)',
                  prefixIcon: Icon(Icons.nightlight_outlined),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
