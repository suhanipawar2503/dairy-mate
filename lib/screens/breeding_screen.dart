import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/utils/date_utils.dart';
import 'package:dairymate/widgets/add_edit_breeding_dialog.dart';
import 'package:dairymate/screens/animal_profile_screen.dart';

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
              padding: const EdgeInsets.all(2),
              child: Image.asset('assets/logo.jpeg', fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
            const Text('Breeding History', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
      ),
      body: Consumer<DairyProvider>(
        builder: (context, provider, child) {
          // Find the nearest active record for Upcoming Section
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (nextUpcoming != null && !isFiltering) ...[
                  _buildSectionHeader(context, 'Upcoming Calving'),
                  const SizedBox(height: 12),
                  _buildUpcomingHeroCard(context, nextUpcoming),
                  const SizedBox(height: 32),
                ],

                _buildSectionHeader(context, 'Search & Filters'),
                const SizedBox(height: 12),
                _buildSearchBar(colorScheme),
                const SizedBox(height: 12),
                _buildFilterRow(),
                
                const SizedBox(height: 32),
                _buildSectionHeader(context, 'Breeding Records (${filteredRecords.length})'),
                const SizedBox(height: 12),
                
                if (filteredRecords.isEmpty)
                  _buildEmptyState(context, isFiltering)
                else
                  ...filteredRecords.map((record) => _buildRecordCard(context, record)),
                const SizedBox(height: 100), // Space for FAB
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Record', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5)),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme colorScheme) {
    return TextField(
      onChanged: (value) => setState(() => _searchQuery = value),
      style: const TextStyle(fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        hintText: 'Search animal name...',
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
      ),
    );
  }

  Widget _buildFilterRow() {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Cow', 'Buffalo'].map((cat) {
              final isSelected = _categoryFilter == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: isSelected,
                  label: Text(cat == 'All' ? 'All Types' : cat, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  onSelected: (selected) => setState(() => _categoryFilter = cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', 'Active', 'Calved'].map((status) {
              final isSelected = _statusFilter == status;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: isSelected,
                  label: Text(status, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  onSelected: (selected) => setState(() => _statusFilter = status),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingHeroCard(BuildContext context, BreedingRecord record) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final daysLeft = AppDateUtils.getDaysDifferenceFromToday(AppDateUtils.formatDateToIso(record.expectedCalvingDate));
    final isBuffalo = record.category == AnimalCategory.buffalo;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: colorScheme.secondary.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: InkWell(
        onTap: () => _navigateToProfile(context, record.animalName, record.category),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.5),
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
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                      Text(
                        'Expected Calving Date',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSecondaryContainer.withValues(alpha: 0.7),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Divider(height: 1, color: Colors.white24),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(record.expectedCalvingDate)),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                    Text(
                      'Due Date',
                      style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSecondaryContainer.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
                _buildDaysHeroBadge(daysLeft, colorScheme),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDaysHeroBadge(int days, ColorScheme colorScheme) {
    final isOverdue = days < 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isOverdue ? colorScheme.error : colorScheme.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isOverdue ? 'PASSED' : '$days DAYS LEFT',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 12,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildRecordCard(BuildContext context, BreedingRecord rec) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = _getStatusColor(rec.status, theme);
    final daysLeft = AppDateUtils.getDaysDifferenceFromToday(AppDateUtils.formatDateToIso(rec.expectedCalvingDate));

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _navigateToProfile(context, rec.animalName, rec.category),
        child: Padding(
          padding: const EdgeInsets.all(20),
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
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _buildTypeBadge(rec.category, colorScheme),
                            const SizedBox(width: 8),
                            _buildStatusPill(rec.status, statusColor),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => _showAddEditDialog(context, rec),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        style: IconButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: () => _confirmDelete(context, rec),
                        icon: const Icon(Icons.delete_rounded, size: 18),
                        style: IconButton.styleFrom(
                          foregroundColor: colorScheme.error,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Divider(height: 1),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCardMetric('BREEDING', AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(rec.breedingDate)), theme),
                  _buildCardMetric('EXPECTED', AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(rec.expectedCalvingDate)), theme),
                ],
              ),
              if (rec.status == BreedingStatus.active) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (daysLeft < 0 ? colorScheme.error : colorScheme.secondary).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        daysLeft < 0 ? 'OVERDUE' : '$daysLeft DAYS REMAINING',
                        style: TextStyle(
                          color: daysLeft < 0 ? colorScheme.error : colorScheme.secondary,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _markAsCalved(context, rec),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: const Text('MARK CALVED'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.green,
                        textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ] else if (rec.actualCalvingDate != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: Colors.green, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Calved on ${AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(rec.actualCalvingDate!))}',
                        style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeBadge(AnimalCategory category, ColorScheme colorScheme) {
    final isCow = category == AnimalCategory.cow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: (isCow ? Colors.brown : Colors.blueGrey).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: (isCow ? Colors.brown : Colors.blueGrey).withValues(alpha: 0.3)),
      ),
      child: Text(
        isCow ? 'COW' : 'BUFFALO',
        style: TextStyle(
          color: isCow ? Colors.brown.shade300 : Colors.blueGrey.shade300,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildStatusPill(BreedingStatus status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget _buildCardMetric(String label, String value, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isFiltering) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 80),
          Icon(
            isFiltering ? Icons.filter_list_off_rounded : Icons.pets_rounded,
            size: 80,
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 20),
          Text(
            isFiltering ? 'No animals match your filters' : 'No breeding records yet',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.outline),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(BreedingStatus status, ThemeData theme) {
    switch (status) {
      case BreedingStatus.active:
        return theme.colorScheme.primary;
      case BreedingStatus.calved:
        return Colors.green;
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

  void _navigateToProfile(BuildContext context, String name, AnimalCategory category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AnimalProfileScreen(
          animalName: name,
          category: category,
        ),
      ),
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
          SnackBar(
            content: Text('${record.animalName} marked as calved'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.green.shade800,
          ),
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
          SnackBar(
            content: Text('Record for ${record.animalName} deleted'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
