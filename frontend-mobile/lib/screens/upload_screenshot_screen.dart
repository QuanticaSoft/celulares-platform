import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/contact.dart';
import '../services/api_service.dart';
import 'manual_entry_screen.dart';

class UploadScreenshotScreen extends StatefulWidget {
  const UploadScreenshotScreen({super.key});

  @override
  State<UploadScreenshotScreen> createState() => _UploadScreenshotScreenState();
}

class _UploadScreenshotScreenState extends State<UploadScreenshotScreen> {
  File? _selectedImage;
  bool _processing = false;
  ProcessImageResult? _result;
  final _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1920,
    );

    if (picked == null) return;

    setState(() {
      _selectedImage = File(picked.path);
      _result = null;
    });
  }

  Future<void> _processImage() async {
    if (_selectedImage == null) return;

    setState(() => _processing = true);

    try {
      final api = context.read<ApiService>();
      final result = await api.uploadScreenshot(_selectedImage!);

      setState(() => _result = result);

      if (!mounted) return;

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.mensaje),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _selectedImage = null;
          _result = null;
        });
      } else if (result.requiereCorreccion) {
        _showCorrectDialog(result);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _showCorrectDialog(ProcessImageResult result) {
    final datos = result.datosExtraidos;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Datos extraídos incompletos'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(result.mensaje),
            const SizedBox(height: 16),
            if (datos != null) ...[
              _DataRow('Nombre', datos['nombre']?.toString()),
              _DataRow('Número', datos['numeroCelular']?.toString()),
              _DataRow('Área', datos['area']?.toString()),
              _DataRow('Confianza', datos['confianza']?.toString()),
            ],
            const SizedBox(height: 8),
            const Text('¿Desea completar los datos manualmente?',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _goToManualEntry(datos);
            },
            child: const Text('Completar manualmente'),
          ),
        ],
      ),
    );
  }

  void _goToManualEntry(Map<String, dynamic>? datos) {
    Contact? prefilled;
    if (datos != null) {
      prefilled = Contact(
        nombre: datos['nombre']?.toString() ?? '',
        numeroCelular: datos['numeroCelular']?.toString() ?? '',
        area: datos['area'] != null
            ? AreaExtension.fromString(datos['area'].toString())
            : Area.otro,
        origenRegistro: OrigenRegistro.screenshot,
        imagenUrl: _result?.imagenUrl,
      );
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManualEntryScreen(prefilled: prefilled),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar desde Screenshot')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instrucciones
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        const Text('¿Cómo funciona?',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '1. Selecciona o toma una foto de un contacto\n'
                      '2. La IA analizará la imagen automáticamente\n'
                      '3. Los datos se guardarán en la base de datos',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Área de imagen
            GestureDetector(
              onTap: () => _showPickerOptions(),
              child: Container(
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
                child: _selectedImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(_selectedImage!, fit: BoxFit.cover),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 64,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Toca para seleccionar una imagen',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 16),

            // Botones de selección
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galería'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Cámara'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Botón procesar
            FilledButton.icon(
              onPressed:
                  _selectedImage != null && !_processing ? _processImage : null,
              icon: _processing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_processing ? 'Procesando con IA...' : 'Analizar con IA'),
            ),

            if (_processing) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text(
                'La IA está analizando la imagen...',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showPickerOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Seleccionar de galería'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Tomar foto'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  final String label;
  final String? value;

  const _DataRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value ?? 'No detectado',
              style: TextStyle(
                  color: value != null ? null : Colors.orange)),
        ],
      ),
    );
  }
}
