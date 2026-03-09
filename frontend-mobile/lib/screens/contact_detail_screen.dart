import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/contact.dart';
import '../services/api_service.dart';
import '../widgets/area_dropdown.dart';

class ContactDetailScreen extends StatefulWidget {
  final Contact contact;

  const ContactDetailScreen({super.key, required this.contact});

  @override
  State<ContactDetailScreen> createState() => _ContactDetailScreenState();
}

class _ContactDetailScreenState extends State<ContactDetailScreen> {
  bool _editing = false;
  bool _saving = false;
  bool _deleting = false;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nombreCtrl;
  late TextEditingController _numCtrl;
  late TextEditingController _notasCtrl;
  late Area _selectedArea;

  late Contact _contact;

  @override
  void initState() {
    super.initState();
    _contact = widget.contact;
    _initControllers();
  }

  void _initControllers() {
    _nombreCtrl = TextEditingController(text: _contact.nombre);
    _numCtrl = TextEditingController(text: _contact.numeroCelular);
    _notasCtrl = TextEditingController(text: _contact.notas ?? '');
    _selectedArea = _contact.area;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _numCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final api = context.read<ApiService>();
      final updated = await api.updateContact(
        _contact.id!,
        _contact.copyWith(
          nombre: _nombreCtrl.text.trim(),
          numeroCelular: _numCtrl.text.trim(),
          area: _selectedArea,
          notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
        ),
      );
      setState(() {
        _contact = updated;
        _editing = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Contacto actualizado'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar contacto'),
        content: Text('¿Seguro que desea eliminar a ${_contact.nombre}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _deleting = true);
    try {
      final api = context.read<ApiService>();
      await api.deleteContact(_contact.id!);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de contacto'),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _editing = true),
            ),
          if (!_editing)
            IconButton(
              icon: _deleting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _deleting ? null : _delete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: _editing ? _buildEditForm() : _buildViewMode(dateFormat),
      ),
    );
  }

  Widget _buildViewMode(DateFormat fmt) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Avatar
        Center(
          child: CircleAvatar(
            radius: 48,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              _contact.nombre.isNotEmpty ? _contact.nombre[0].toUpperCase() : '?',
              style: TextStyle(
                fontSize: 36,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        _InfoTile(icon: Icons.person, label: 'Nombre', value: _contact.nombre),
        _InfoTile(icon: Icons.phone, label: 'Número', value: _contact.numeroCelular),
        _InfoTile(icon: Icons.category, label: 'Área', value: _contact.area.label),
        _InfoTile(
          icon: Icons.source,
          label: 'Origen',
          value: _contact.origenRegistro.label,
        ),
        if (_contact.notas != null)
          _InfoTile(icon: Icons.notes, label: 'Notas', value: _contact.notas!),
        if (_contact.createdAt != null)
          _InfoTile(
            icon: Icons.calendar_today,
            label: 'Creado',
            value: fmt.format(_contact.createdAt!),
          ),
        if (_contact.updatedAt != null)
          _InfoTile(
            icon: Icons.update,
            label: 'Actualizado',
            value: fmt.format(_contact.updatedAt!),
          ),
        if (_contact.imagenUrl != null) ...[
          const SizedBox(height: 16),
          const Text('Screenshot original',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              _contact.imagenUrl!,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image, size: 64),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nombreCtrl,
            decoration: const InputDecoration(
              labelText: 'Nombre *',
              prefixIcon: Icon(Icons.person),
            ),
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Requerido' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _numCtrl,
            decoration: const InputDecoration(
              labelText: 'Número celular *',
              prefixIcon: Icon(Icons.phone),
            ),
            keyboardType: TextInputType.phone,
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Requerido' : null,
          ),
          const SizedBox(height: 16),
          AreaDropdown(
            value: _selectedArea,
            onChanged: (a) => setState(() => _selectedArea = a!),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _notasCtrl,
            decoration: const InputDecoration(
              labelText: 'Notas',
              prefixIcon: Icon(Icons.notes),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save),
            label: Text(_saving ? 'Guardando...' : 'Guardar cambios'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              _initControllers();
              setState(() => _editing = false);
            },
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey)),
                Text(value, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
