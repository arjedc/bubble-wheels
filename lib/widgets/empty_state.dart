import 'package:flutter/material.dart';

Widget buildEmptyState(String message, IconData icon) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 80, color: Colors.grey[300]),
        const SizedBox(height: 16),
        Text(
          message,
          style: TextStyle(color: Colors.grey[600], fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );
}
