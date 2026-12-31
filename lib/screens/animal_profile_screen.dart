import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/auth_service.dart';
import 'package:dairymate/utils/date_utils.dart';

class AnimalProfileScreen extends StatelessWidget {
  final String animalId;
  final String animalName;
  final AnimalCategory category;

  const AnimalProfileScreen({
    super.key,
    required this.animalId,
    required this.animalName,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authService = Provider.of<AuthService>(context, listen: false);

    return DefaultTabController(
      length: 2,
      child: Consumer<DairyProvider>(
        builder: (context, provider, child) {
          final animalRecords = provider.breedingRecords
              .where((r) => r.animalId == animalId)
              .toList()
            ..sort((a, b) => b.breedingDate.compareTo(a.breedingDate));

          final lastRecord = animalRecords.isNotEmpty ? animalRecords.first : null;
          final activeRecord = animalRecords
              .where((r) => r.status == BreedingStatus.active)
              .firstOrNull;

          final currentName = lastRecord?.animalName ?? animalName;
          final currentCategory = lastRecord?.category ?? category;

          String statusText = "IDLE";
          Color statusColor = colorScheme.outline;
          if (activeRecord != null) {
            statusText = "PREGNANT / ACTIVE";
            statusColor = colorScheme.primary;
          }

          return Scaffold(
            backgroundColor: colorScheme.surface,
            appBar: AppBar(
              title: Text(currentName, style: const TextStyle(fontWeight: FontWeight.bold)),
              centerTitle: true,
              actions: [
                IconButton(
                  onPressed: () => _showEditAnimalDialog(context, provider, currentName, currentCategory),
                  icon: const Icon(Icons.edit_rounded),
                  tooltip: 'Edit Name/Category',
                ),
              ],
              bottom: TabBar(
                tabs: const [
                  Tab(text: 'OVERVIEW'),
                  Tab(text: 'HISTORY'),
                ],
                labelStyle: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.1),
                unselectedLabelStyle: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            body: TabBarView(
              children: [
                _buildInfoTab(context, provider, animalRecords, lastRecord, activeRecord, statusText, statusColor, currentCategory, authService),
                _buildHistoryTab(context, animalRecords),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoTab(
    BuildContext context,
    DairyProvider provider,
    List<BreedingRecord> animalRecords,
    BreedingRecord? last,
    BreedingRecord? active,
    String status,
    Color statusColor,
    AnimalCategory category,
    AuthService authService,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    String latestBreedingStr = last != null ? DateFormat('dd MMM yyyy').format(last.breedingDate) : 'No records';

    String expectedCalvingStr = 'N/A';
    int? daysRemaining;
    if (active != null) {
      expectedCalvingStr = DateFormat('dd MMM yyyy').format(active.expectedCalvingDate);
      daysRemaining = AppDateUtils.getDaysDifferenceFromToday(
          AppDateUtils.formatDateToIso(active.expectedCalvingDate));
    }

    String actualCalvingStr = 'N/A';
    if (last != null && last.status == BreedingStatus.calved) {
      final actualDate = last.actualCalvingDate;
      if (actualDate != null) {
        actualCalvingStr = DateFormat('dd MMM yyyy').format(actualDate);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeroCard(context, status, statusColor, category),
          const SizedBox(height: 24),
          _buildSectionLabel(context, 'Breed Details'),
          const SizedBox(height: 12),
          _buildDetailContainer(
            context,
            children: [
              _buildDataRow(context, 'Category', category == AnimalCategory.cow ? 'Cow 🐄' : 'Buffalo 🐃'),
              _buildDataRow(context, 'Total Cycles', animalRecords.length.toString()),
              _buildDataRow(context, 'Latest Breeding', latestBreedingStr),
            ],
          ),
          const SizedBox(height: 24),
          if (active != null) ...[
            _buildSectionLabel(context, 'Active Cycle'),
            const SizedBox(height: 12),
            _buildDetailContainer(
              context,
              accentColor: colorScheme.primary,
              children: [
                _buildDataRow(context, 'Expected Date', expectedCalvingStr, isHighlighted: true),
                _buildDataRow(
                  context,
                  'Remaining',
                  daysRemaining! < 0 ? 'PASSED' : '$daysRemaining Days',
                  valueColor: daysRemaining <= 30 ? colorScheme.error : colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
          if (last?.status == BreedingStatus.calved) ...[
            _buildSectionLabel(context, 'Last Calving'),
            const SizedBox(height: 12),
            _buildDetailContainer(
              context,
              children: [
                _buildDataRow(context, 'Actual Date', actualCalvingStr),
              ],
            ),
            const SizedBox(height: 32),
          ],
          _buildDangerZone(context, provider, authService),
          const SizedBox(height: 40),
        ],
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

  Widget _buildHeroCard(BuildContext context, String status, Color statusColor, AnimalCategory category) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: statusColor.withValues(alpha: 0.3), width: 2),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: colorScheme.surface,
            child: Text(
              category == AnimalCategory.cow ? '🐄' : '🐃',
              style: const TextStyle(fontSize: 40),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            animalName,
            style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: colorScheme.surface,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailContainer(BuildContext context, {required List<Widget> children, Color? accentColor}) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor?.withValues(alpha: 0.5) ?? Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: accentColor != null ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: children.asMap().entries.map((entry) {
          final isLast = entry.key == children.length - 1;
          return Column(
            children: [
              entry.value,
              if (!isLast)
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDataRow(BuildContext context, String label, String value, {Color? valueColor, bool isHighlighted = false}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: valueColor ?? (isHighlighted ? theme.colorScheme.primary : theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerZone(BuildContext context, DairyProvider provider, AuthService authService) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.error.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Theme.of(context).colorScheme.error),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Deleting this animal will permanently remove all its breeding history.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () => _confirmDeleteAnimal(context, provider, authService),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('DELETE', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context, List<BreedingRecord> records) {
    if (records.isEmpty) {
      return const Center(child: Text('No breeding history available.', style: TextStyle(fontWeight: FontWeight.bold)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: records.length,
      itemBuilder: (context, index) {
        return _buildTimelineItem(context, records[index], index == records.length - 1);
      },
    );
  }

  Widget _buildTimelineItem(BuildContext context, BreedingRecord record, bool isLast) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = _getStatusColor(record.status, colorScheme);

    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.surface, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: statusColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    )
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: colorScheme.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('dd MMM yyyy').format(record.breedingDate),
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            record.status.name.toUpperCase(),
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildTimelineDetail(context, 'Expected:', DateFormat('dd MMM yyyy').format(record.expectedCalvingDate)),
                    if (record.status == BreedingStatus.calved && record.actualCalvingDate != null)
                      _buildTimelineDetail(context, 'Calved:', DateFormat('dd MMM yyyy').format(record.actualCalvingDate!), color: Colors.green),
                    if (record.notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Note: ${record.notes}',
                        style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic, color: colorScheme.outline),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineDetail(BuildContext context, String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.outline)),
          const SizedBox(width: 8),
          Text(value, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }

  Color _getStatusColor(BreedingStatus status, ColorScheme colorScheme) {
    switch (status) {
      case BreedingStatus.active:
        return colorScheme.primary;
      case BreedingStatus.calved:
        return Colors.green;
      case BreedingStatus.cancelled:
        return colorScheme.error;
    }
  }

  void _confirmDeleteAnimal(BuildContext context, DairyProvider provider, AuthService authService) {
    final colorScheme = Theme.of(context).colorScheme;
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: colorScheme.error.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: Icon(Icons.delete_forever_rounded, color: colorScheme.error, size: 32),
                ),
                const SizedBox(height: 20),
                const Text('Delete Animal?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                const SizedBox(height: 12),
                Text(
                  'This will permanently delete all records for $animalName. This action cannot be undone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    errorText: errorMessage,
                    prefixIcon: const Icon(Icons.lock_outline),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: isLoading ? null : () => Navigator.pop(ctx),
                        child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isLoading ? null : () async {
                          setState(() {
                            isLoading = true;
                            errorMessage = null;
                          });
                          try {
                            await authService.reauthenticate(passwordController.text);
                            await provider.deleteAnimal(animalId);
                            if (ctx.mounted) {
                              Navigator.pop(ctx); 
                              Navigator.pop(context); 
                            }
                          } catch (e) {
                            setState(() {
                              isLoading = false;
                              errorMessage = 'Incorrect password';
                            });
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: colorScheme.error, foregroundColor: Colors.white),
                        child: isLoading 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('DELETE'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditAnimalDialog(BuildContext context, DairyProvider provider, String currentName, AnimalCategory currentCategory) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final nameController = TextEditingController(text: currentName);
    AnimalCategory selectedCategory = currentCategory;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: colorScheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                      child: Icon(Icons.edit_note_rounded, color: colorScheme.primary, size: 24),
                    ),
                    const SizedBox(width: 16),
                    const Text('Edit Animal', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                  ],
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: nameController,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    labelText: 'Animal Name',
                    labelStyle: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                    prefixIcon: const Icon(Icons.badge_outlined),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),
                Text('CATEGORY', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.outline, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildCategoryOption(context, AnimalCategory.cow, 'Cow 🐄', selectedCategory == AnimalCategory.cow, (val) => setState(() => selectedCategory = val)),
                    const SizedBox(width: 12),
                    _buildCategoryOption(context, AnimalCategory.buffalo, 'Buffalo 🐃', selectedCategory == AnimalCategory.buffalo, (val) => setState(() => selectedCategory = val)),
                  ],
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final newName = nameController.text.trim();
                          if (newName.isNotEmpty) {
                            final categoryString = selectedCategory.name;
                            await provider.updateAnimal(animalId, newName, categoryString);
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                          }
                        },
                        child: const Text('SAVE'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryOption(BuildContext context, AnimalCategory cat, String label, bool isSelected, Function(AnimalCategory) onSelect) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: () => onSelect(cat),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? colorScheme.primary : colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? colorScheme.primary : colorScheme.outlineVariant),
          ),
          child: Center(
            child: Text(label, style: TextStyle(fontWeight: FontWeight.w900, color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface, fontSize: 13)),
          ),
        ),
      ),
    );
  }
}
