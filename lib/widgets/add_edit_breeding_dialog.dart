import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/calculation_service.dart';

class AddEditBreedingDialog extends StatefulWidget {
  final BreedingRecord? initialRecord;

  const AddEditBreedingDialog({super.key, this.initialRecord});

  @override
  State<AddEditBreedingDialog> createState() => _AddEditBreedingDialogState();
}

class _AddEditBreedingDialogState extends State<AddEditBreedingDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _notesController;
  late AnimalCategory _category;
  late BreedingStatus _status;
  late DateTime _breedingDate;
  late DateTime _expectedDate;
  DateTime? _actualDate;
  String? _animalId; 

  @override
  void initState() {
    super.initState();
    final rec = widget.initialRecord;
    
    // Check if this is a "New Cycle" for an existing animal (ID is empty, but name/animalId might exist)
    final isNewCycle = rec != null && rec.id.isEmpty;
    
    _nameController = TextEditingController(text: rec?.animalName ?? '');
    _notesController = TextEditingController(text: isNewCycle ? '' : (rec?.notes ?? ''));
    _category = rec?.category ?? AnimalCategory.cow;
    _status = isNewCycle ? BreedingStatus.active : (rec?.status ?? BreedingStatus.active);
    _breedingDate = isNewCycle ? DateTime.now() : (rec?.breedingDate ?? DateTime.now());
    
    _expectedDate = (isNewCycle || rec == null) ? _calculateExpectedInitial() : rec.expectedCalvingDate;
    _actualDate = isNewCycle ? null : rec?.actualCalvingDate;
    _animalId = rec?.animalId; 

    if (rec == null || isNewCycle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _expectedDate = _calculateExpected(_breedingDate, _category);
          });
        }
      });
    }
  }

  DateTime _calculateExpectedInitial() {
    final days = _category == AnimalCategory.cow ? 283 : 310;
    return _breedingDate.add(Duration(days: days));
  }

  DateTime _calculateExpected(DateTime breeding, AnimalCategory category) {
    final settings = Provider.of<DairyProvider>(context, listen: false).settings;
    return CalculationService.calculateExpectedCalvingDate(
      breeding,
      category.name,
      settings,
    );
  }

  void _onBreedingDateChanged(DateTime date) {
    setState(() {
      _breedingDate = date;
      _expectedDate = _calculateExpected(_breedingDate, _category);
    });
  }

  void _onCategoryChanged(AnimalCategory? category) {
    if (category == null) return;
    setState(() {
      _category = category;
      _expectedDate = _calculateExpected(_breedingDate, _category);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = Provider.of<DairyProvider>(context);

    // List of unique existing animals for suggestions
    final existingAnimals = provider.breedingRecords
        .fold<Map<String, Map<String, dynamic>>>({}, (map, r) {
          final key = r.animalName.trim().toLowerCase();
          if (!map.containsKey(key)) {
            map[key] = {
              'name': r.animalName,
              'id': r.animalId,
              'category': r.category,
            };
          }
          return map;
        }).values.toList();

    return Dialog(
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.pets_rounded, color: colorScheme.primary, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      isEdit ? 'Edit Record' : 'Add Breeding',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                      style: IconButton.styleFrom(
                        backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Animal Name with Autocomplete to prevent duplicates
                Autocomplete<Map<String, dynamic>>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) return const Iterable.empty();
                    return existingAnimals.where((animal) => animal['name']
                        .toLowerCase()
                        .contains(textEditingValue.text.toLowerCase()));
                  },
                  displayStringForOption: (option) => option['name'],
                  onSelected: (selection) {
                    setState(() {
                      _nameController.text = selection['name'];
                      _animalId = selection['id'];
                      _category = selection['category'];
                      _expectedDate = _calculateExpected(_breedingDate, _category);
                    });
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    if (controller.text.isEmpty && _nameController.text.isNotEmpty) {
                      controller.text = _nameController.text;
                    }
                    controller.addListener(() => _nameController.text = controller.text);
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: 'Animal Name',
                        labelStyle: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                        prefixIcon: const Icon(Icons.badge_outlined),
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                      validator: (v) => v == null || v.isEmpty ? 'Entry required' : null,
                      textCapitalization: TextCapitalization.words,
                    );
                  },
                ),

                const SizedBox(height: 20),
                Text('ANIMAL TYPE', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: 1.2, color: colorScheme.outline)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildTypeOption(AnimalCategory.cow, 'Cow 🐄'),
                    const SizedBox(width: 12),
                    _buildTypeOption(AnimalCategory.buffalo, 'Buffalo 🐃'),
                  ],
                ),
                const SizedBox(height: 24),
                _buildDatePickerTile(
                  context,
                  label: 'Breeding Date',
                  date: _breedingDate,
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _breedingDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) _onBreedingDateChanged(picked);
                  },
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colorScheme.secondary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: colorScheme.secondary, size: 20),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('EXPECTED CALVING', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSecondaryContainer, letterSpacing: 0.5)),
                          Text(DateFormat('dd MMMM yyyy').format(_expectedDate), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSecondaryContainer)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                DropdownButtonFormField<BreedingStatus>(
                  value: _status,
                  decoration: InputDecoration(
                    labelText: 'Current Status',
                    labelStyle: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                  items: BreedingStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(s.name.toUpperCase()))).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _status = v);
                  },
                ),
                if (_status == BreedingStatus.calved) ...[
                  const SizedBox(height: 16),
                  _buildDatePickerTile(
                    context,
                    label: 'Actual Calving Date',
                    date: _actualDate ?? DateTime.now(),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _actualDate ?? DateTime.now(),
                        firstDate: _breedingDate,
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) setState(() => _actualDate = picked);
                    },
                  ),
                ],
                const SizedBox(height: 24),
                TextFormField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    labelText: 'Notes (Optional)',
                    labelStyle: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(backgroundColor: colorScheme.primary, foregroundColor: colorScheme.onPrimary, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                        child: Text(isEdit ? 'UPDATE' : 'SAVE', style: const TextStyle(fontWeight: FontWeight.w900)),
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

  Widget _buildTypeOption(AnimalCategory cat, String label) {
    final isSelected = _category == cat;
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: () => _onCategoryChanged(cat),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? colorScheme.primary : colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? colorScheme.primary : colorScheme.outlineVariant),
          ),
          child: Center(child: Text(label, style: TextStyle(fontWeight: FontWeight.w900, color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface, fontSize: 13))),
        ),
      ),
    );
  }

  Widget _buildDatePickerTile(BuildContext context, {required String label, required DateTime date, required VoidCallback onTap}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        title: Text(label, style: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold, fontSize: 12)),
        subtitle: Text(DateFormat('dd MMM yyyy').format(date), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        trailing: const Icon(Icons.calendar_month_rounded, size: 20),
        onTap: onTap,
      ),
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    
    final provider = Provider.of<DairyProvider>(context, listen: false);
    final name = _nameController.text.trim();
    
    // Auto-detect existing animal if animalId is null to link records
    if (_animalId == null) {
      try {
        final existing = provider.breedingRecords.firstWhere(
          (r) => r.animalName.trim().toLowerCase() == name.toLowerCase()
        );
        _animalId = existing.animalId;
      } catch (_) {
        // Truly new animal: create a unique animalId based on name and random suffix
        _animalId = name.toLowerCase().replaceAll(' ', '_') + '_' + const Uuid().v4().substring(0, 4);
      }
    }

    final record = BreedingRecord(
      id: (widget.initialRecord == null || widget.initialRecord!.id.isEmpty) ? const Uuid().v4() : widget.initialRecord!.id,
      animalId: _animalId!,
      animalName: name,
      category: _category,
      breedingDate: _breedingDate,
      expectedCalvingDate: _expectedDate,
      actualCalvingDate: _status == BreedingStatus.calved ? (_actualDate ?? DateTime.now()) : null,
      status: _status,
      notes: _notesController.text.trim(),
      updatedAt: DateTime.now(),
      createdAt: widget.initialRecord?.createdAt,
    );

    if (isEdit) {
      await provider.updateBreedingRecord(record);
    } else {
      await provider.addBreedingRecord(record);
    }

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Record updated successfully' : 'New cycle added'), behavior: SnackBarBehavior.floating));
  }

  bool get isEdit => widget.initialRecord != null && widget.initialRecord!.id.isNotEmpty;
}
