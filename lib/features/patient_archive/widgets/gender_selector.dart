import 'package:flutter/material.dart';

class GenderSelector extends StatelessWidget {
  const GenderSelector({super.key, this.initialValue, required this.onChanged});

  final String? initialValue;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: initialValue == 'F' || initialValue == 'M' ? initialValue : null,
      decoration: const InputDecoration(labelText: 'Gender *', border: OutlineInputBorder()),
      items: const [
        DropdownMenuItem(value: 'F', child: Text('Female')),
        DropdownMenuItem(value: 'M', child: Text('Male')),
      ],
      onChanged: onChanged,
      validator: (v) => v == null ? 'Select a gender' : null,
    );
  }
}
