import 'package:flutter/material.dart';

class DashboardCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final double padding;

  const DashboardCard({
    super.key,
    required this.child,
    this.color,
    this.onTap,
    this.padding = 16,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Card(
      color: color,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: child,
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: content,
      );
    }

    return content;
  }
}
