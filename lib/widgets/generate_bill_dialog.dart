import 'package:flutter/material.dart';

class GenerateBillDialog extends StatefulWidget {
  final String title;
  final String confirmButtonText;
  final double initialCowRate;
  final double initialBuffaloRate;

  const GenerateBillDialog({
    super.key,
    required this.title,
    this.confirmButtonText = 'FINALIZE',
    required this.initialCowRate,
    required this.initialBuffaloRate,
  });

  @override
  State<GenerateBillDialog> createState() => _GenerateBillDialogState();
}

class _GenerateBillDialogState extends State<GenerateBillDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cowRateController;
  late final TextEditingController _buffaloRateController;

  @override
  void initState() {
    super.initState();
    _cowRateController = TextEditingController(
        text: widget.initialCowRate % 1 == 0
            ? widget.initialCowRate.toInt().toString()
            : widget.initialCowRate.toString());
    _buffaloRateController = TextEditingController(
        text: widget.initialBuffaloRate % 1 == 0
            ? widget.initialBuffaloRate.toInt().toString()
            : widget.initialBuffaloRate.toString());
  }

  @override
  void dispose() {
    _cowRateController.dispose();
    _buffaloRateController.dispose();
    super.dispose();
  }

  String? _validateRate(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    final parsed = double.tryParse(value);
    if (parsed == null) return 'Invalid';
    if (parsed <= 0) return 'Positive only';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Dialog(
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.rate_review_rounded, color: Colors.orange, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Set the milk rates per liter for this billing period. These will be used to calculate the final amount.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.outline),
                ),
                const SizedBox(height: 24),
                _buildRateField(
                  context,
                  controller: _cowRateController,
                  label: 'Cow Milk Rate',
                  emoji: '🐄',
                  accentColor: Colors.brown.shade300,
                ),
                const SizedBox(height: 16),
                _buildRateField(
                  context,
                  controller: _buffaloRateController,
                  label: 'Buffalo Milk Rate',
                  emoji: '🐃',
                  accentColor: Colors.blueGrey.shade300,
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'CANCEL',
                        style: TextStyle(
                          fontWeight: FontWeight.w900, 
                          color: colorScheme.outline,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: ElevatedButton(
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
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                          minimumSize: const Size(80, 40),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          widget.confirmButtonText,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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

  Widget _buildRateField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required String emoji,
    required Color accentColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold, color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            prefixText: '₹ ',
            prefixStyle: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: accentColor),
            suffixText: '/ Liter',
            suffixStyle: theme.textTheme.bodySmall?.copyWith(color: colorScheme.outline),
            filled: true,
            fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            errorStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: _validateRate,
        ),
      ],
    );
  }
}
