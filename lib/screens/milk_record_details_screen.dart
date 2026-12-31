import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/models/milk_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/utils/date_utils.dart';

class MilkRecordDetailsScreen extends StatefulWidget {
  final MilkRecord record;

  const MilkRecordDetailsScreen({
    super.key,
    required this.record,
  });

  @override
  State<MilkRecordDetailsScreen> createState() => _MilkRecordDetailsScreenState();
}

class _MilkRecordDetailsScreenState extends State<MilkRecordDetailsScreen> {
  bool _isEditing = false;
  late TextEditingController _cowDayController;
  late TextEditingController _cowNightController;
  late TextEditingController _buffaloDayController;
  late TextEditingController _buffaloNightController;

  @override
  void initState() {
    super.initState();
    _cowDayController = TextEditingController(text: widget.record.cowDay.toString());
    _cowNightController = TextEditingController(text: widget.record.cowNight.toString());
    _buffaloDayController = TextEditingController(text: widget.record.buffaloDay.toString());
    _buffaloNightController = TextEditingController(text: widget.record.buffaloNight.toString());
  }

  @override
  void dispose() {
    _cowDayController.dispose();
    _cowNightController.dispose();
    _buffaloDayController.dispose();
    _buffaloNightController.dispose();
    super.dispose();
  }

  Future<void> _updateRecord() async {
    final provider = Provider.of<DairyProvider>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    final cowDay = double.tryParse(_cowDayController.text) ?? 0.0;
    final cowNight = double.tryParse(_cowNightController.text) ?? 0.0;
    final buffaloDay = double.tryParse(_buffaloDayController.text) ?? 0.0;
    final buffaloNight = double.tryParse(_buffaloNightController.text) ?? 0.0;

    if (cowDay < 0 || cowNight < 0 || buffaloDay < 0 || buffaloNight < 0) {
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Values cannot be negative')),
      );
      return;
    }

    final updatedRecord = widget.record.copyWith(
      cowDay: cowDay,
      cowNight: cowNight,
      buffaloDay: buffaloDay,
      buffaloNight: buffaloNight,
      updatedAt: DateTime.now(),
    );

    try {
      await provider.updateMilkRecord(updatedRecord);
      await provider.refreshAll();
      
      if (mounted) {
        setState(() {
          _isEditing = false;
        });
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('Record updated successfully'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error updating record: $e')),
      );
    }
  }

  void _confirmDelete(MilkRecord record) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Milk Record?'),
        content: const Text('This action cannot be undone and will affect billing for this period.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () async {
              final provider = Provider.of<DairyProvider>(context, listen: false);
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              
              await provider.deleteMilkRecord(record.id);
              await provider.refreshAll();
              
              if (dialogContext.mounted) navigator.pop(); // Pop dialog
              navigator.pop(); // Return to Milk screen
              scaffoldMessenger.showSnackBar(
                const SnackBar(
                  content: Text('Record deleted successfully'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Text('DELETE', style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        MilkRecord? currentRecord;
        try {
          currentRecord = provider.milkRecords.firstWhere((r) => r.id == widget.record.id);
        } catch (_) {
          currentRecord = null;
        }

        if (currentRecord == null) return const Scaffold(body: Center(child: Text('Record not found')));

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
                const Text('Record Details', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroHeader(context, currentRecord),
                const SizedBox(height: 24),
                _buildSectionLabel(context, 'Combined Output'),
                const SizedBox(height: 12),
                _buildTotalMilkCard(context, currentRecord),
                const SizedBox(height: 32),
                _buildSectionLabel(context, 'Detailed Breakdown'),
                const SizedBox(height: 12),
                _buildAnimalDetailsCard(
                  context: context,
                  title: 'Cow Production',
                  emoji: '🐄',
                  dayController: _cowDayController,
                  nightController: _cowNightController,
                  dayValue: currentRecord.cowDay,
                  nightValue: currentRecord.cowNight,
                  totalValue: currentRecord.cowTotal,
                  accent: Colors.brown.shade300,
                ),
                const SizedBox(height: 16),
                _buildAnimalDetailsCard(
                  context: context,
                  title: 'Buffalo Production',
                  emoji: '🐃',
                  dayController: _buffaloDayController,
                  nightController: _buffaloNightController,
                  dayValue: currentRecord.buffaloDay,
                  nightValue: currentRecord.buffaloNight,
                  totalValue: currentRecord.buffaloTotal,
                  accent: Colors.blueGrey.shade300,
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
          bottomNavigationBar: _buildBottomActions(context, colorScheme, currentRecord),
        );
      },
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

  Widget _buildHeroHeader(BuildContext context, MilkRecord record) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppDateUtils.displayFormatWithDay.format(record.date),
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.history_rounded, size: 14, color: colorScheme.outline),
            const SizedBox(width: 6),
            Text(
              'Last updated: ${DateFormat('dd MMM, hh:mm a').format(record.updatedAt)}',
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTotalMilkCard(BuildContext context, MilkRecord record) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3), width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'GRAND TOTAL',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${AppDateUtils.formatQuantity(record.totalMilk)} Liters',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          Icon(Icons.water_drop_rounded, color: colorScheme.primary.withValues(alpha: 0.5), size: 40),
        ],
      ),
    );
  }

  Widget _buildAnimalDetailsCard({
    required BuildContext context,
    required String title,
    required String emoji,
    required TextEditingController dayController,
    required TextEditingController nightController,
    required double dayValue,
    required double nightValue,
    required double totalValue,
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
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              if (!_isEditing)
                Text(
                  '${AppDateUtils.formatQuantity(totalValue)}L',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: accent),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1),
          ),
          _buildRow(context, 'Morning Collection', dayController, dayValue, Icons.wb_sunny_rounded, accent),
          const SizedBox(height: 12),
          _buildRow(context, 'Evening Collection', nightController, nightValue, Icons.nights_stay_rounded, accent),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, TextEditingController controller, double value, IconData icon, Color accent) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: colorScheme.outline),
            const SizedBox(width: 8),
            Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.bold)),
          ],
        ),
        if (_isEditing)
          SizedBox(
            width: 100,
            child: TextFormField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.end,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                isDense: true,
                fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                suffixText: ' L',
              ),
            ),
          )
        else
          Text(
            '${AppDateUtils.formatQuantity(value)} L',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
      ],
    );
  }

  Widget _buildBottomActions(BuildContext context, ColorScheme colorScheme, MilkRecord record) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Expanded(
              child: _isEditing
                  ? OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _isEditing = false;
                          _cowDayController.text = record.cowDay.toString();
                          _cowNightController.text = record.cowNight.toString();
                          _buffaloDayController.text = record.buffaloDay.toString();
                          _buffaloNightController.text = record.buffaloNight.toString();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900)),
                    )
                  : OutlinedButton.icon(
                      onPressed: () => _confirmDelete(record),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('DELETE'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isEditing ? _updateRecord : () => setState(() => _isEditing = true),
                icon: Icon(_isEditing ? Icons.check_circle_rounded : Icons.edit_rounded),
                label: Text(_isEditing ? 'SAVE CHANGES' : 'EDIT RECORD', style: const TextStyle(fontWeight: FontWeight.w900)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
