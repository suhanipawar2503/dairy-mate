import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:dairymate/models/breeding_record.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/calculation_service.dart';
import 'package:dairymate/utils/date_utils.dart';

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

  @override
  void initState() {
    super.initState();
    final rec = widget.initialRecord;
    _nameController = TextEditingController(text: rec?.animalName ?? '');
    _notesController = TextEditingController(text: rec?.notes ?? '');
    _category = rec?.category ?? AnimalCategory.cow;
    _status = rec?.status ?? BreedingStatus.active;
    _breedingDate = rec?.breedingDate ?? DateTime.now();
    
    _expectedDate = rec?.expectedCalvingDate ?? _calculateExpectedInitial();
    _actualDate = rec?.actualCalvingDate;

    // Use post frame to update expected date using settings from provider if it's a new record
    if (rec == null) {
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
    final colorScheme = Theme.of(context).colorScheme;
    final isEdit = widget.initialRecord != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEdit ? 'Edit Record' : 'Add Breeding',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Animal Name',
                    prefixIcon: Icon(Icons.pets),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Enter name' : null,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 16),
                const Text('Animal Type', style: TextStyle(fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<AnimalCategory>(
                        title: const Text('Cow'),
                        value: AnimalCategory.cow,
                        // ignore: deprecated_member_use
                        groupValue: _category,
                        // ignore: deprecated_member_use
                        onChanged: _onCategoryChanged,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<AnimalCategory>(
                        title: const Text('Buffalo'),
                        value: AnimalCategory.buffalo,
                        // ignore: deprecated_member_use
                        groupValue: _category,
                        // ignore: deprecated_member_use
                        onChanged: _onCategoryChanged,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Breeding Date'),
                  subtitle: Text(AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(_breedingDate))),
                  trailing: const Icon(Icons.calendar_today),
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
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_available, color: colorScheme.onSecondaryContainer),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Expected Calving Date', style: Theme.of(context).textTheme.labelSmall),
                          Text(
                            AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(_expectedDate)),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<BreedingStatus>(
                  // ignore: deprecated_member_use
                  initialValue: _status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(),
                  ),
                  items: BreedingStatus.values.map((s) => DropdownMenuItem(
                    value: s,
                    child: Text(s.name.toUpperCase()),
                  )).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _status = v);
                  },
                ),
                if (_status == BreedingStatus.calved) ...[
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Actual Calving Date'),
                    subtitle: Text(_actualDate == null ? 'Not selected' : AppDateUtils.formatIsoToDisplay(AppDateUtils.formatDateToIso(_actualDate!))),
                    trailing: const Icon(Icons.calendar_today),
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
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(isEdit ? 'UPDATE RECORD' : 'SAVE RECORD'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    
    final provider = Provider.of<DairyProvider>(context, listen: false);
    final record = BreedingRecord(
      id: widget.initialRecord?.id ?? const Uuid().v4(),
      animalName: _nameController.text.trim(),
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
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isEdit ? 'Record updated' : 'Record added')),
    );
  }

  bool get isEdit => widget.initialRecord != null;
}
