import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/add_edit_breeding_dialog.dart';
import 'package:dairymate/widgets/dashboard_card.dart';

class BreedingScreen extends StatefulWidget {
  const BreedingScreen({super.key});

  @override
  State<BreedingScreen> createState() => _BreedingScreenState();
}

class _BreedingScreenState extends State<BreedingScreen> {
  String _searchQuery = '';
  String _categoryFilter = 'All'; // All, Cow, Buffalo
  String _statusFilter = 'All'; // All, Active, Calved

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Consumer<DairyProvider>(
        builder: (context, provider, child) {
          // Task 6: Find the nearest active record for Upcoming Section
          final activeRecords = provider.breedingRecords
              .where((r) => r.status == BreedingStatus.active)
              .toList();
          activeRecords.sort((a, b) => a.expectedCalvingDate.compareTo(b.expectedCalvingDate));
          final nextUpcoming = activeRecords.isNotEmpty ? activeRecords.first : null;

          // Filtering Logic
          final filteredRecords = provider.breedingRecords.where((rec) {
            final matchesSearch = rec.animalName
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
            
            final matchesCategory = _categoryFilter == 'All' || 
                rec.category.name.toLowerCase() == _categoryFilter.toLowerCase();
            
            final matchesStatus = _statusFilter == 'All' || 
                rec.status.name.toLowerCase() == _statusFilter.toLowerCase();

            return matchesSearch && matchesCategory && matchesStatus;
          }).toList();

          // Sort: Newest breeding date first
          filteredRecords.sort((a, b) => b.breedingDate.compareTo(a.breedingDate));

          final isFiltering = _searchQuery.isNotEmpty || 
                             _categoryFilter != 'All' || 
                             _statusFilter != 'All';

          return RefreshIndicator(
            onRefresh: () => provider.refreshAll(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (nextUpcoming != null && !isFiltering) ...[
                  _buildSectionTitle('Upcoming Calving', theme),
                  const SizedBox(height: 8),
                  _buildUpcomingCard(context, nextUpcoming, theme),
                  const SizedBox(height: 24),
                ],

                _buildSectionTitle('Search & Filters', theme),
                const SizedBox(height: 8),
                _buildSearchField(colorScheme),
                const SizedBox(height: 12),
                _buildFilterChips(),
                
                const SizedBox(height: 24),
                _buildSectionTitle('All Records (${filteredRecords.length})', theme),
                const SizedBox(height: 8),
                
                if (filteredRecords.isEmpty)
                  _buildEmptyState(theme, isFiltering)
                else
                  ...filteredRecords.map((record) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildRecordCard(context, record, theme),
                  )),
                const SizedBox(height: 80), // Space for FAB
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(context),
        tooltip: 'Add Breeding',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: theme.colorScheme.primary,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildSearchField(ColorScheme colorScheme) {
    return TextField(
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: InputDecoration(
        hintText: 'Search by animal name...',
        prefixIcon: const Icon(Icons.search),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Cow', 'Buffalo'].map((cat) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: _categoryFilter == cat,
                  label: Text(cat == 'All' ? 'All Types' : cat),
                  onSelected: (selected) => setState(() => _categoryFilter = cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Active', 'Calved'].map((status) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: _statusFilter == status,
                  label: Text(status),
                  onSelected: (selected) => setState(() => _statusFilter = status),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingCard(BuildContext context, BreedingRecord record, ThemeData theme) {
    final colorScheme = theme.colorScheme;
    final daysLeft = AppDateUtils.getDaysDifferenceFromToday(AppDateUtils.formatDateToIso(record.expectedCalvingDate));
    final isBuffalo = record.category == AnimalCategory.buffalo;

    return DashboardCard(
      color: colorScheme.secondaryContainer,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.onSecondaryContainer.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Text(isBuffalo ? '🐃' : '🐄', style: const TextStyle(fontSize: 32)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.animalName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSecondaryContainer,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Expected: ${AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(record.expectedCalvingDate))}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSecondaryContainer.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _buildDaysBadge(daysLeft, colorScheme),
        ],
      ),
    );
  }

  Widget _buildRecordCard(BuildContext context, BreedingRecord rec, ThemeData theme) {
    final statusColor = _getStatusColor(rec.status, theme);
    final daysLeft = AppDateUtils.getDaysDifferenceFromToday(AppDateUtils.formatDateToIso(rec.expectedCalvingDate));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rec.animalName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      _buildAnimalBadge(rec.category, theme),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildStatusBadge(rec.status, statusColor),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          color: theme.colorScheme.primary,
                          onPressed: () => _showAddEditDialog(context, rec),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20),
                          color: theme.colorScheme.error,
                          onPressed: () => _confirmDelete(context, rec),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    if (rec.status == BreedingStatus.active) ...[
                      const SizedBox(height: 8),
                      _buildDaysBadge(daysLeft, theme.colorScheme, mini: true),
                    ],
                  ],
                ),
              ],
            ),
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: _buildInfoItem(
                    'Breeding',
                    AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(rec.breedingDate)),
                    theme,
                  ),
                ),
                Expanded(
                  child: _buildInfoItem(
                    'Expected',
                    AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(rec.expectedCalvingDate)),
                    theme,
                  ),
                ),
                if (rec.actualCalvingDate != null)
                  Expanded(
                    child: _buildInfoItem(
                      'Actual',
                      AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(rec.actualCalvingDate!)),
                      theme,
                    ),
                  ),
              ],
            ),
            if (rec.status == BreedingStatus.active) ...[
              const Divider(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _markAsCalved(context, rec),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Mark Calved'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.secondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDaysBadge(int daysLeft, ColorScheme colorScheme, {bool mini = false}) {
    final isOverdue = daysLeft < 0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: mini ? 8 : 12, 
        vertical: mini ? 4 : 8
      ),
      decoration: BoxDecoration(
        color: isOverdue ? colorScheme.error : colorScheme.secondary,
        borderRadius: BorderRadius.circular( mini ? 8 : 12),
      ),
      child: Text(
        isOverdue ? '⚠️ OVERDUE' : '$daysLeft ${mini ? 'd' : 'DAYS LEFT'}',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: mini ? 10 : 12,
        ),
      ),
    );
  }

  Widget _buildAnimalBadge(AnimalCategory category, ThemeData theme) {
    final isBuffalo = category == AnimalCategory.buffalo;
    final colorScheme = theme.colorScheme;
    
    // Theme-adaptive badge colors
    final bgColor = isBuffalo ? colorScheme.tertiaryContainer : colorScheme.primaryContainer;
    final textColor = isBuffalo ? colorScheme.onTertiaryContainer : colorScheme.onPrimaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isBuffalo ? 'BUFFALO' : 'COW',
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BreedingStatus status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeData theme, bool isFiltering) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 64),
          Icon(
            isFiltering ? Icons.filter_list_off : Icons.pets_outlined,
            size: 80,
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            isFiltering ? 'No animals match your filters' : 'No breeding records yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          if (!isFiltering) ...[
            const SizedBox(height: 8),
            Text(
              'Tap the + button to add a record',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getStatusColor(BreedingStatus status, ThemeData theme) {
    switch (status) {
      case BreedingStatus.active:
        return theme.colorScheme.primary;
      case BreedingStatus.calved:
        return theme.colorScheme.secondary;
      case BreedingStatus.cancelled:
        return theme.colorScheme.error;
    }
  }

  void _showAddEditDialog(BuildContext context, [BreedingRecord? record]) {
    showDialog(
      context: context,
      builder: (context) => AddEditBreedingDialog(initialRecord: record),
    );
  }

  Future<void> _markAsCalved(BuildContext context, BreedingRecord record) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: record.breedingDate,
      lastDate: DateTime.now().add(const Duration(days: 30)),
      helpText: 'Actual Calving Date',
    );

    if (pickedDate != null && context.mounted) {
      final provider = Provider.of<DairyProvider>(context, listen: false);
      final updatedRecord = record.copyWith(
        status: BreedingStatus.calved,
        actualCalvingDate: pickedDate,
        updatedAt: DateTime.now(),
      );
      await provider.updateBreedingRecord(updatedRecord);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${record.animalName} marked as calved')),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, BreedingRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record?'),
        content: Text('Are you sure you want to delete the breeding record for ${record.animalName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final provider = Provider.of<DairyProvider>(context, listen: false);
      await provider.deleteBreedingRecord(record.id);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Record for ${record.animalName} deleted')),
        );
      }
    }
  }
}
