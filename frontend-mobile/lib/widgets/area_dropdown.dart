import 'package:flutter/material.dart';
import '../models/contact.dart';

class AreaDropdown extends StatelessWidget {
  final Area value;
  final ValueChanged<Area?> onChanged;

  const AreaDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<Area>(
      value: value,
      decoration: const InputDecoration(
        labelText: 'Área *',
        prefixIcon: Icon(Icons.category),
      ),
      items: Area.values
          .map((area) => DropdownMenuItem(
                value: area,
                child: Text(area.label),
              ))
          .toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? 'Seleccione un área' : null,
    );
  }
}
