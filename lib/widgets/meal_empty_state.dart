import 'package:flutter/material.dart';

class MealEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const MealEmptyState({required this.icon, required this.message, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.black45),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
