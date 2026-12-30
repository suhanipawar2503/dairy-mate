import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:dairymate/models/payment.dart';
import 'package:dairymate/services/auth_service.dart';
import 'package:dairymate/utils/date_utils.dart';

class RecordPaymentDialog extends StatefulWidget {
  final String billId;
  final double totalAmount;
  final double alreadyPaid;
  final Payment? initialPayment;

  const RecordPaymentDialog({
    super.key,
    required this.billId,
    required this.totalAmount,
    required this.alreadyPaid,
    this.initialPayment,
  });

  @override
  State<RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<RecordPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  late final FocusNode _amountFocusNode;
  late final FocusNode _notesFocusNode;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _amountFocusNode = FocusNode();
    _notesFocusNode = FocusNode();
    if (widget.initialPayment != null) {
      _amountController = TextEditingController(
        text: widget.initialPayment!.amount % 1 == 0 
            ? widget.initialPayment!.amount.toInt().toString() 
            : widget.initialPayment!.amount.toStringAsFixed(2),
      );
      _notesController = TextEditingController(text: widget.initialPayment!.notes);
      _selectedDate = widget.initialPayment!.date;
    } else {
      final remaining = (widget.totalAmount - widget.alreadyPaid).clamp(0.0, double.infinity);
      _amountController = TextEditingController(
        text: remaining % 1 == 0 ? remaining.toInt().toString() : remaining.toStringAsFixed(2),
      );
      _notesController = TextEditingController();
      _selectedDate = DateTime.now();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    _amountFocusNode.dispose();
    _notesFocusNode.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isEditing = widget.initialPayment != null;
    
    // If editing, "remaining" for display purposes should consider the current payment being edited as not yet paid.
    final remaining = isEditing 
        ? widget.totalAmount - (widget.alreadyPaid - widget.initialPayment!.amount)
        : widget.totalAmount - widget.alreadyPaid;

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
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(isEditing ? Icons.edit_note_rounded : Icons.add_card_rounded, color: Colors.green, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      isEditing ? 'Edit Payment' : 'Record Payment',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  isEditing 
                    ? 'Update payment details. Total due for this period is ${AppDateUtils.formatCurrency(remaining)}.'
                    : 'Enter the amount received for this bill. Remaining balance is ${AppDateUtils.formatCurrency(remaining)}.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.outline),
                ),
                const SizedBox(height: 24),
                
                // Amount Field
                TextFormField(
                  controller: _amountController,
                  focusNode: _amountFocusNode,
                  decoration: InputDecoration(
                    labelText: 'Payment Amount',
                    prefixText: '₹ ',
                    prefixStyle: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.green),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    final val = double.tryParse(v);
                    if (val == null || val <= 0) return 'Invalid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Date Picker
                InkWell(
                  onTap: _selectDate,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: 20, color: colorScheme.primary),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('dd MMMM yyyy').format(_selectedDate),
                          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        Text('Edit', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Notes Field
                TextFormField(
                  controller: _notesController,
                  focusNode: _notesFocusNode,
                  decoration: InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'e.g. Cash, UPI, Cheque...',
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 32),

                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  spacing: 8,
                  overflowSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          final userId = context.read<AuthService>().currentUid ?? '';
                          final payment = isEditing 
                            ? widget.initialPayment!.copyWith(
                                amount: double.parse(_amountController.text),
                                date: _selectedDate,
                                notes: _notesController.text.trim(),
                                userId: userId,
                              )
                            :Payment(
                                id: const Uuid().v4(),
                                billId: widget.billId,
                                userId: userId,
                                amount: double.parse(_amountController.text),
                                date: _selectedDate,
                                notes: _notesController.text.trim(),
                              );
                          Navigator.pop(context, payment);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: Text(isEditing ? 'UPDATE PAYMENT' : 'SAVE PAYMENT', style: const TextStyle(fontWeight: FontWeight.w900)),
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
}
