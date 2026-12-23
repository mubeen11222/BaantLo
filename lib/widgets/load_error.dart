import 'package:flutter/material.dart';

class LoadError extends StatelessWidget {
  final String subject;
  final VoidCallback retry;

  const LoadError({super.key, required this.subject, required this.retry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Could not load $subject. Please try again.',
            textAlign: TextAlign.center,
          ),
          TextButton(onPressed: retry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
