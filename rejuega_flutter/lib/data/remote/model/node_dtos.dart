// (nuevo) Equivalentes a NodeDtos.kt de Kotlin: un solo archivo con todos los DTOs.
import 'parse_utils.dart';

// ---------- WRAPPERS GENÉRICOS DE RESPUESTA ----------

class ApiListResponse<T> {
  final bool success;
  final int count;
  final List<T> data;
  ApiListResponse({required this.success, required this.count, required this.data});

  factory ApiListResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) from,
  ) {
    final list = (json['data'] as List<dynamic>? ?? [])
        .map((e) => from(Map<String, dynamic>.from(e as Map)))
        .toList();
    return ApiListResponse(
      success: parseBool(json['success']),
      count: parseInt(json['count']),
      data: list,
    );
  }
}

class ApiCreateResponse {
  final bool success;
  final String message;
  ApiCreateResponse({required this.success, required this.message});
  factory ApiCreateResponse.fromJson(Map<String, dynamic> json) => ApiCreateResponse(
        success: parseBool(json['success']),
        message: parseStr(json['message'] ?? json['error']),
      );
}

// ---------- MATERIALES ----------

class MaterialNodeDto {
  final int id;
  final String tipoMaterial;
  final double co2AhorradoKg;
  final String descripcionImpacto;
  final String imagenUrl;
  MaterialNodeDto({
    required this.id,
    required this.tipoMaterial,
    required this.co2AhorradoKg,
    required this.descripcionImpacto,
    required this.imagenUrl,
  });
  factory MaterialNodeDto.fromJson(Map<String, dynamic> j) => MaterialNodeDto(
        id: parseInt(j['id']),
        tipoMaterial: parseStr(j['tipo_material']),
        co2AhorradoKg: parseDouble(j['co2_ahorrado_kg']),
        descripcionImpacto: parseStr(j['descripcion_impacto']),
        imagenUrl: parseStr(j['imagen_url']),
      );
}

// ---------- CAMPAÑAS ----------

class CampaignNodeDto {
  final String id;
  final String titulo;
  final String descripcion;
  final String fechaInicio;
  final String fechaFin;
  final String estado;
  final String imagenUrl;
  final String creadoPor;
  final int? fechaCreacion;
  CampaignNodeDto({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.fechaInicio,
    required this.fechaFin,
    required this.estado,
    required this.imagenUrl,
    required this.creadoPor,
    this.fechaCreacion,
  });
  factory CampaignNodeDto.fromJson(Map<String, dynamic> j) => CampaignNodeDto(
        id: parseStr(j['id']),
        titulo: parseStr(j['titulo']),
        descripcion: parseStr(j['descripcion']),
        fechaInicio: parseFechaDate(j['fecha_inicio']),
        fechaFin: parseFechaDate(j['fecha_fin']),
        estado: parseStr(j['estado']),
        imagenUrl: parseStr(j['imagen_url']),
        creadoPor: parseStr(j['creado_por']),
        fechaCreacion: parseMillis(j['fecha_creacion']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': titulo,
        'descripcion': descripcion,
        'fecha_inicio': fechaInicio,
        'fecha_fin': fechaFin,
        'estado': estado,
        'imagen_url': imagenUrl,
        'creado_por': creadoPor,
      };
}

// ---------- DONACIONES ----------

class HistorialNodeDto {
  final String estado;
  final int? fecha;
  final String cambiadoPor;
  HistorialNodeDto({required this.estado, this.fecha, required this.cambiadoPor});
  factory HistorialNodeDto.fromJson(Map<String, dynamic> j) => HistorialNodeDto(
        estado: parseStr(j['estado']),
        fecha: parseMillis(j['fecha_cambio'] ?? j['fecha']),
        cambiadoPor: parseStr(j['cambiado_por'] ?? j['cambiadoPor']),
      );
}

class DonationNodeDto {
  final String id;
  final String userId;
  final String campaignId;
  final String nombreJuguete;
  final String descripcion;
  final String condicion;
  final String fotoUrl;
  final String estadoTrazabilidad;
  final String? motivoRechazo;
  final String materialTipo;
  final double co2AhorradoKg;
  final int? fechaRegistro;
  final List<HistorialNodeDto> historial;

  // Aliases para compatibilidad con pruebas y repositorios
  String get uid => userId;
  String get campaignFirestoreId => campaignId;
  String get nombre => nombreJuguete;

  DonationNodeDto({
    required this.id,
    String? userId,
    String? campaignId,
    String? nombreJuguete,
    required this.descripcion,
    required this.condicion,
    required this.fotoUrl,
    required this.estadoTrazabilidad,
    this.motivoRechazo,
    required this.materialTipo,
    required this.co2AhorradoKg,
    this.fechaRegistro,
    this.historial = const [],
    String? uid,
    String? campaignFirestoreId,
    String? nombre,
  })  : userId = userId ?? uid ?? '',
        campaignId = campaignId ?? campaignFirestoreId ?? '',
        nombreJuguete = nombreJuguete ?? nombre ?? '';

  factory DonationNodeDto.fromJson(Map<String, dynamic> j) => DonationNodeDto(
        id: parseStr(j['id']),
        userId: parseStr(j['user_id'] ?? j['uid']),
        campaignId: parseStr(j['campaign_id'] ?? j['campaignFirestoreId']),
        nombreJuguete: parseStr(j['nombre_juguete'] ?? j['nombre']),
        descripcion: parseStr(j['descripcion']),
        condicion: parseStr(j['condicion']),
        fotoUrl: parseStr(j['foto_url']),
        estadoTrazabilidad: parseStr(j['estado_trazabilidad']),
        motivoRechazo: j['motivo_rechazo']?.toString(),
        materialTipo: parseStr(j['material_tipo']),
        co2AhorradoKg: parseDouble(j['co2_ahorrado_kg']),
        fechaRegistro: parseMillis(j['fecha_registro']),
        historial: (j['historial'] as List<dynamic>? ?? [])
            .map((e) => HistorialNodeDto.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  DonationNodeDto copyWith({
    String? id,
    String? userId,
    String? campaignId,
    String? nombreJuguete,
    String? descripcion,
    String? condicion,
    String? fotoUrl,
    String? estadoTrazabilidad,
    String? motivoRechazo,
    String? materialTipo,
    double? co2AhorradoKg,
    int? fechaRegistro,
    List<HistorialNodeDto>? historial,
    String? uid,
    String? campaignFirestoreId,
    String? nombre,
  }) =>
      DonationNodeDto(
        id: id ?? this.id,
        userId: userId ?? uid ?? this.userId,
        campaignId: campaignId ?? campaignFirestoreId ?? this.campaignId,
        nombreJuguete: nombreJuguete ?? nombre ?? this.nombreJuguete,
        descripcion: descripcion ?? this.descripcion,
        condicion: condicion ?? this.condicion,
        fotoUrl: fotoUrl ?? this.fotoUrl,
        estadoTrazabilidad: estadoTrazabilidad ?? this.estadoTrazabilidad,
        motivoRechazo: motivoRechazo ?? this.motivoRechazo,
        materialTipo: materialTipo ?? this.materialTipo,
        co2AhorradoKg: co2AhorradoKg ?? this.co2AhorradoKg,
        fechaRegistro: fechaRegistro ?? this.fechaRegistro,
        historial: historial ?? this.historial,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'campaign_id': campaignId,
        'nombre_juguete': nombreJuguete,
        'descripcion': descripcion,
        'condicion': condicion,
        'foto_url': fotoUrl,
        'estado_trazabilidad': estadoTrazabilidad,
        'material_tipo': materialTipo,
        'co2_ahorrado_kg': co2AhorradoKg,
        'fecha_registro': fechaRegistro,
      };
}

// ---------- PUNTOS Y EVENTOS ----------

typedef PuntoEntregaNodeDto = DeliveryPointNodeDto;

class DeliveryPointNodeDto {
  final String id;
  final String nombre;
  final String direccion;
  final String horario;
  final String diasAtencion;
  final String horaInicio;
  final String horaFin;
  final double latitud;
  final double longitud;
  final bool activo;
  final String creadoPor;

  String get dias => diasAtencion;

  DeliveryPointNodeDto({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.horario,
    String? diasAtencion,
    required this.horaInicio,
    required this.horaFin,
    required this.latitud,
    required this.longitud,
    required dynamic activo,
    required this.creadoPor,
    String? dias,
  })  : diasAtencion = diasAtencion ?? dias ?? '',
        activo = (activo is bool) ? activo : (parseInt(activo) == 1);

  factory DeliveryPointNodeDto.fromJson(Map<String, dynamic> j) => DeliveryPointNodeDto(
        id: parseStr(j['id']),
        nombre: parseStr(j['nombre']),
        direccion: parseStr(j['direccion']),
        horario: parseStr(j['horario']),
        diasAtencion: parseStr(j['dias_atencion'] ?? j['dias']),
        horaInicio: parseStr(j['hora_inicio']),
        horaFin: parseStr(j['hora_fin']),
        latitud: parseDouble(j['latitud']),
        longitud: parseDouble(j['longitud']),
        activo: j['activo'],
        creadoPor: parseStr(j['creado_por']),
      );

  DeliveryPointNodeDto copyWith({
    String? id,
    String? nombre,
    String? direccion,
    String? horario,
    String? diasAtencion,
    String? horaInicio,
    String? horaFin,
    double? latitud,
    double? longitud,
    dynamic activo,
    String? creadoPor,
  }) =>
      DeliveryPointNodeDto(
        id: id ?? this.id,
        nombre: nombre ?? this.nombre,
        direccion: direccion ?? this.direccion,
        horario: horario ?? this.horario,
        diasAtencion: diasAtencion ?? this.diasAtencion,
        horaInicio: horaInicio ?? this.horaInicio,
        horaFin: horaFin ?? this.horaFin,
        latitud: latitud ?? this.latitud,
        longitud: longitud ?? this.longitud,
        activo: activo ?? this.activo,
        creadoPor: creadoPor ?? this.creadoPor,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'direccion': direccion,
        'horario': horario,
        'dias_atencion': diasAtencion,
        'hora_inicio': horaInicio,
        'hora_fin': horaFin,
        'latitud': latitud,
        'longitud': longitud,
        'activo': activo ? 1 : 0,
        'creado_por': creadoPor,
      };
}

class PickupEventNodeDto {
  final String id;
  final String campaignId;
  final String nombre;
  final String lugar;
  final String direccion;
  final String fecha;
  final String hora;
  final double latitud;
  final double longitud;
  final bool activo;
  final String creadoPor;

  PickupEventNodeDto({
    required this.id,
    required this.campaignId,
    required this.nombre,
    required this.lugar,
    required this.direccion,
    required this.fecha,
    required this.hora,
    required this.latitud,
    required this.longitud,
    required dynamic activo,
    required this.creadoPor,
  }) : activo = (activo is bool) ? activo : (parseInt(activo) == 1);

  factory PickupEventNodeDto.fromJson(Map<String, dynamic> j) => PickupEventNodeDto(
        id: parseStr(j['id']),
        campaignId: parseStr(j['campaign_id']),
        nombre: parseStr(j['nombre']),
        lugar: parseStr(j['lugar']),
        direccion: parseStr(j['direccion']),
        fecha: parseFechaDate(j['fecha']),
        hora: parseStr(j['hora']),
        latitud: parseDouble(j['latitud']),
        longitud: parseDouble(j['longitud']),
        activo: j['activo'],
        creadoPor: parseStr(j['creado_por']),
      );

  PickupEventNodeDto copyWith({
    String? id,
    String? campaignId,
    String? nombre,
    String? lugar,
    String? direccion,
    String? fecha,
    String? hora,
    double? latitud,
    double? longitud,
    dynamic activo,
    String? creadoPor,
  }) =>
      PickupEventNodeDto(
        id: id ?? this.id,
        campaignId: campaignId ?? this.campaignId,
        nombre: nombre ?? this.nombre,
        lugar: lugar ?? this.lugar,
        direccion: direccion ?? this.direccion,
        fecha: fecha ?? this.fecha,
        hora: hora ?? this.hora,
        latitud: latitud ?? this.latitud,
        longitud: longitud ?? this.longitud,
        activo: activo ?? this.activo,
        creadoPor: creadoPor ?? this.creadoPor,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'campaign_id': campaignId,
        'nombre': nombre,
        'lugar': lugar,
        'direccion': direccion,
        'fecha': fecha,
        'hora': hora,
        'latitud': latitud,
        'longitud': longitud,
        'activo': activo ? 1 : 0,
        'creado_por': creadoPor,
      };
}

// ---------- GALERÍA ----------

typedef CampaignGalleryNodeDto = GalleryNodeDto;

class GalleryNodeDto {
  final String id;
  final String campaignId;
  final String fotoUrl;
  final String descripcion;
  final String subidoPor;
  final int? fechaSubida;

  GalleryNodeDto({
    required this.id,
    required this.campaignId,
    required this.fotoUrl,
    required this.descripcion,
    required this.subidoPor,
    this.fechaSubida,
  });

  factory GalleryNodeDto.fromJson(Map<String, dynamic> j) => GalleryNodeDto(
        id: parseStr(j['id']),
        campaignId: parseStr(j['campaign_id']),
        fotoUrl: parseStr(j['foto_url']),
        descripcion: parseStr(j['descripcion']),
        subidoPor: parseStr(j['subido_por']),
        fechaSubida: parseMillis(j['fecha_subida']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'campaign_id': campaignId,
        'foto_url': fotoUrl,
        'descripcion': descripcion,
        'subido_por': subidoPor,
        'fecha_subida': fechaSubida,
      };
}

// ---------- USUARIOS ----------

class UserNodeDto {
  final String uid;
  final String nombre;
  final String correo;
  final String rol;
  final String ciudad;
  final String telefono;
  final String direccion;
  final String genero;
  final int? fechaRegistro;

  UserNodeDto({
    required this.uid,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.ciudad,
    required this.telefono,
    required this.direccion,
    required this.genero,
    this.fechaRegistro,
  });

  factory UserNodeDto.fromJson(Map<String, dynamic> j) => UserNodeDto(
        uid: parseStr(j['firebase_uid'] ?? j['uid']),
        nombre: parseStr(j['nombre']),
        correo: parseStr(j['correo']),
        rol: parseStr(j['rol']),
        ciudad: parseStr(j['ciudad']),
        telefono: parseStr(j['telefono']),
        direccion: parseStr(j['direccion']),
        genero: parseStr(j['genero']),
        fechaRegistro: parseMillis(j['fecha_registro']),
      );

  Map<String, dynamic> toJson() => {
        'firebase_uid': uid,
        'nombre': nombre,
        'correo': correo,
        'rol': rol,
        'ciudad': ciudad,
        'telefono': telefono,
        'direccion': direccion,
        'genero': genero,
      };
}

// ---------- NOTIFICACIONES ----------

class NotificationNodeDto {
  final String id;
  final String userId;
  final String titulo;
  final String mensaje;
  final String? donationId;
  final String tipo;
  final bool leida;
  final int? fechaCreacion;

  bool get leido => leida;
  String get uidDestinatario => userId;

  NotificationNodeDto({
    required this.id,
    String? userId,
    String? uidDestinatario,
    required this.titulo,
    required this.mensaje,
    this.donationId,
    required this.tipo,
    dynamic leida,
    dynamic leido,
    this.fechaCreacion,
  })  : userId = userId ?? uidDestinatario ?? '',
        leida = (leida != null)
            ? ((leida is bool) ? leida : (parseInt(leida) == 1))
            : ((leido != null) ? ((leido is bool) ? leido : (parseInt(leido) == 1)) : false);

  factory NotificationNodeDto.fromJson(Map<String, dynamic> j) => NotificationNodeDto(
        id: parseStr(j['id']),
        userId: parseStr(j['user_id'] ?? j['uidDestinatario']),
        titulo: parseStr(j['titulo']),
        mensaje: parseStr(j['mensaje']),
        donationId: j['donation_id']?.toString(),
        tipo: parseStr(j['tipo']),
        leida: j['leida'] ?? j['leido'],
        fechaCreacion: parseMillis(j['fecha_creacion']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'titulo': titulo,
        'mensaje': mensaje,
        'donation_id': donationId,
        'tipo': tipo,
        'leida': leida ? 1 : 0,
        'fecha_creacion': fechaCreacion,
      };
}
