import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/contact.dart';
import '../services/api_service.dart';
import '../widgets/area_dropdown.dart';

class ManualEntryScreen extends StatefulWidget {
  final Contact? prefilled;

  const ManualEntryScreen({super.key, this.prefilled});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _numCtrl;
  late final TextEditingController _notasCtrl;
  late Area _selectedArea;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.prefilled;
    _nombreCtrl = TextEditingController(text: p?.nombre ?? '');
    _numCtrl = TextEditingController(text: p?.numeroCelular ?? '');
    _notasCtrl = TextEditingController(text: p?.notas ?? '');
    _selectedArea = p?.area ?? Area.otro;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _numCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final contact = Contact(
      nombre: _nombreCtrl.text.trim(),
      numeroCelular: _numCtrl.text.trim(),
      area: _selectedArea,
      origenRegistro: widget.prefilled?.origenRegistro ?? OrigenRegistro.manual,
      imagenUrl: widget.prefilled?.imagenUrl,
      notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
    );

    try {
      final api = context.read<ApiService>();
      await api.createContact(contact);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contacto registrado exitosamente'),
          backgroundColor: Colors.green,
        ),
      );
      _clearForm();
    } on ConflictException catch (e) {
      if (!mounted) return;
      _showDuplicateDialog(e);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _clearForm() {
    _nombreCtrl.clear();
    _numCtrl.clear();
    _notasCtrl.clear();
    setState(() => _selectedArea = Area.otro);
    _formKey.currentState?.reset();
  }

  void _showDuplicateDialog(ConflictException e) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Número ya registrado'),
        content: Text(
            'El número ya existe en la base de datos.\n\n¿Desea actualizar el contacto existente?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (e.existingContact != null) {
                await _updateExisting(
                    e.existingContact['id']?.toString() ?? '');
              }
            },
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateExisting(String id) async {
    if (id.isEmpty) return;
    setState(() => _saving = true);

    try {
      final api = context.read<ApiService>();
      final contact = Contact(
        nombre: _nombreCtrl.text.trim(),
        numeroCelular: _numCtrl.text.trim(),
        area: _selectedArea,
        notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
      );
      await api.updateContact(id, contact);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contacto actualizado'),
          backgroundColor: Colors.blue,
        ),
      );
      _clearForm();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al actualizar: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPrefilled = widget.prefilled != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isPrefilled ? 'Completar datos' : 'Registro manual'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isPrefilled)
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Datos pre-llenados desde la imagen. Revise y corrija si es necesario.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (isPrefilled) const SizedBox(height: 16),

              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo *',
                  prefixIcon: Icon(Icons.person),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'El nombre es requerido' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _numCtrl,
                decoration: const InputDecoration(
                  labelText: 'Número celular *',
                  prefixIcon: Icon(Icons.phone),
                  hintText: '76543210',
                ),
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'El número celular es requerido';
                  }
                  if (!RegExp(r'^[\d\s\+\-\(\)]+$').hasMatch(v.trim())) {
                    return 'Número inválido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AreaDropdown(
                value: _selectedArea,
                onChanged: (area) => setState(() => _selectedArea = area!),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _notasCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  prefixIcon: Icon(Icons.notes),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(_saving ? 'Guardando...' : 'Guardar contacto'),
              ),

              const SizedBox(height: 12),

              OutlinedButton(
                onPressed: _saving ? null : _clearForm,
                child: const Text('Limpiar formulario'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
