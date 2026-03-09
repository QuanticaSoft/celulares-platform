enum Area { mercado, hobby, otro }

enum OrigenRegistro { screenshot, manual }

extension AreaExtension on Area {
  String get label {
    switch (this) {
      case Area.mercado:
        return 'Mercado';
      case Area.hobby:
        return 'Hobby';
      case Area.otro:
        return 'Otro';
    }
  }

  static Area fromString(String value) {
    switch (value.toLowerCase()) {
      case 'mercado':
        return Area.mercado;
      case 'hobby':
        return Area.hobby;
      default:
        return Area.otro;
    }
  }
}

extension OrigenExtension on OrigenRegistro {
  String get label {
    switch (this) {
      case OrigenRegistro.screenshot:
        return 'screenshot';
      case OrigenRegistro.manual:
        return 'manual';
    }
  }

  static OrigenRegistro fromString(String value) {
    return value == 'screenshot'
        ? OrigenRegistro.screenshot
        : OrigenRegistro.manual;
  }
}

class Contact {
  final String? id;
  final String nombre;
  final String numeroCelular;
  final Area area;
  final OrigenRegistro origenRegistro;
  final String? imagenUrl;
  final String? notas;
  final DateTime? fechaCreacion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Contact({
    this.id,
    required this.nombre,
    required this.numeroCelular,
    required this.area,
    this.origenRegistro = OrigenRegistro.manual,
    this.imagenUrl,
    this.notas,
    this.fechaCreacion,
    this.createdAt,
    this.updatedAt,
  });

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: json['id'],
      nombre: json['nombre'] ?? '',
      numeroCelular: json['numeroCelular'] ?? json['numero_celular'] ?? '',
      area: AreaExtension.fromString(json['area'] ?? 'Otro'),
      origenRegistro: OrigenExtension.fromString(
          json['origenRegistro'] ?? json['origen_registro'] ?? 'manual'),
      imagenUrl: json['imagenUrl'] ?? json['imagen_url'],
      notas: json['notas'],
      fechaCreacion: json['fechaCreacion'] != null || json['fecha_creacion'] != null
          ? DateTime.tryParse(json['fechaCreacion'] ?? json['fecha_creacion'])
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'numeroCelular': numeroCelular,
      'area': area.label,
      'origenRegistro': origenRegistro.label,
      if (imagenUrl != null) 'imagenUrl': imagenUrl,
      if (notas != null) 'notas': notas,
      if (fechaCreacion != null)
        'fechaCreacion': fechaCreacion!.toIso8601String(),
    };
  }

  Contact copyWith({
    String? id,
    String? nombre,
    String? numeroCelular,
    Area? area,
    OrigenRegistro? origenRegistro,
    String? imagenUrl,
    String? notas,
    DateTime? fechaCreacion,
  }) {
    return Contact(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      numeroCelular: numeroCelular ?? this.numeroCelular,
      area: area ?? this.area,
      origenRegistro: origenRegistro ?? this.origenRegistro,
      imagenUrl: imagenUrl ?? this.imagenUrl,
      notas: notas ?? this.notas,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

class ContactsResponse {
  final List<Contact> data;
  final int total;
  final int page;
  final int limit;

  ContactsResponse({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory ContactsResponse.fromJson(Map<String, dynamic> json) {
    return ContactsResponse(
      data: (json['data'] as List<dynamic>? ?? [])
          .map((e) => Contact.fromJson(e))
          .toList(),
      total: json['total'] ?? 0,
      page: json['page'] ?? 1,
      limit: json['limit'] ?? 20,
    );
  }
}

class ProcessImageResult {
  final bool success;
  final bool requiereCorreccion;
  final String mensaje;
  final String imagenUrl;
  final Contact? contacto;
  final bool created;
  final Map<String, dynamic>? datosExtraidos;

  ProcessImageResult({
    required this.success,
    required this.requiereCorreccion,
    required this.mensaje,
    required this.imagenUrl,
    this.contacto,
    this.created = false,
    this.datosExtraidos,
  });

  factory ProcessImageResult.fromJson(Map<String, dynamic> json) {
    return ProcessImageResult(
      success: json['success'] ?? false,
      requiereCorreccion: json['requiereCorreccion'] ?? true,
      mensaje: json['mensaje'] ?? '',
      imagenUrl: json['imagenUrl'] ?? '',
      created: json['created'] ?? false,
      contacto: json['contacto'] != null
          ? Contact.fromJson(json['contacto'])
          : null,
      datosExtraidos: json['datosExtraidos'],
    );
  }
}
