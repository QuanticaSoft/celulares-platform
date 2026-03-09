import 'package:flutter/material.dart';
import '../models/contact.dart';

class ContactCard extends StatelessWidget {
  final Contact contact;
  final VoidCallback onTap;

  const ContactCard({super.key, required this.contact, required this.onTap});

  Color _areaColor(BuildContext context, Area area) {
    switch (area) {
      case Area.mercado:
        return Colors.green.shade100;
      case Area.hobby:
        return Colors.blue.shade100;
      case Area.otro:
        return Colors.orange.shade100;
    }
  }

  Color _areaTextColor(Area area) {
    switch (area) {
      case Area.mercado:
        return Colors.green.shade800;
      case Area.hobby:
        return Colors.blue.shade800;
      case Area.otro:
        return Colors.orange.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(
            contact.nombre.isNotEmpty ? contact.nombre[0].toUpperCase() : '?',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          contact.nombre,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(contact.numeroCelular),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _areaColor(context, contact.area),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                contact.area.label,
                style: TextStyle(
                  fontSize: 11,
                  color: _areaTextColor(contact.area),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Icon(
              contact.origenRegistro == OrigenRegistro.screenshot
                  ? Icons.camera_alt
                  : Icons.edit,
              size: 14,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
