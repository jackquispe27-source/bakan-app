// DATABASE ENUMS

enum AppRole {
  admin,
  moderador,
  usuario,
}

enum EstadoTransaccion {
  iniciada,
  pendientePago,
  pagoEnVerificacion,
  pagadaRetenida,
  enviado,
  completada,
  cancelada,
  enDisputa;

  // Helper to map from DB snake_case
  static EstadoTransaccion fromJson(String value) {
    switch (value) {
      case 'iniciada': return EstadoTransaccion.iniciada;
      case 'pendiente_pago': return EstadoTransaccion.pendientePago;
      case 'pago_en_verificacion': return EstadoTransaccion.pagoEnVerificacion;
      case 'pagada_retenida': return EstadoTransaccion.pagadaRetenida;
      case 'enviado': return EstadoTransaccion.enviado;
      case 'completada': return EstadoTransaccion.completada;
      case 'cancelada': return EstadoTransaccion.cancelada;
      case 'en_disputa': return EstadoTransaccion.enDisputa;
      default: return EstadoTransaccion.iniciada;
    }
  }
}

enum EstadoCuenta {
  activo,
  suspendido,
  baneado;
  
  static EstadoCuenta fromJson(String value) {
     return EstadoCuenta.values.firstWhere((e) => e.toString().split('.').last == value, orElse: () => EstadoCuenta.activo);
  }
}

enum EstadoVerificacion {
  noVerificado,
  pendiente,
  verificado,
  rechazado;

  static EstadoVerificacion fromJson(String value) {
    switch (value) {
      case 'no_verificado': return EstadoVerificacion.noVerificado;
      case 'pendiente': return EstadoVerificacion.pendiente;
      case 'verificado': return EstadoVerificacion.verificado;
      case 'rechazado': return EstadoVerificacion.rechazado;
      default: return EstadoVerificacion.noVerificado;
    }
  }
}

enum TipoProducto {
  digital,
  fisico,
}

enum TipoMensaje {
  usuarioNormal,
  sistemaAutomatico,
  admin;
  
  static TipoMensaje fromJson(String value) {
    switch (value) {
      case 'usuario_normal': return TipoMensaje.usuarioNormal;
      case 'sistema_automatico': return TipoMensaje.sistemaAutomatico;
      case 'admin': return TipoMensaje.admin;
      default: return TipoMensaje.usuarioNormal;
    }
  }
}

enum EstadoDisputa {
  abierta,
  enRevision,
  resueltaFavorComprador,
  resueltaFavorVendedor,
  cerrada;

  static EstadoDisputa fromJson(String value) {
    switch (value) {
      case 'abierta': return EstadoDisputa.abierta;
      case 'en_revision': return EstadoDisputa.enRevision;
      case 'resuelta_favor_comprador': return EstadoDisputa.resueltaFavorComprador;
      case 'resuelta_favor_vendedor': return EstadoDisputa.resueltaFavorVendedor;
      case 'cerrada': return EstadoDisputa.cerrada;
      default: return EstadoDisputa.abierta;
    }
  }
}

enum ReembolsoEstado {
  pendienteDevolucion,
  devuelto,
  noAplica;

  static ReembolsoEstado fromJson(String value) {
    switch (value) {
      case 'pendiente_devolucion': return ReembolsoEstado.pendienteDevolucion;
      case 'devuelto': return ReembolsoEstado.devuelto;
      case 'no_aplica': return ReembolsoEstado.noAplica;
      default: return ReembolsoEstado.noAplica;
    }
  }
}

enum EstadoPagoVendedor {
  pendienteDePago,
  pagado;

  static EstadoPagoVendedor fromJson(String value) {
     switch (value) {
       case 'pendiente_de_pago': return EstadoPagoVendedor.pendienteDePago;
       case 'pagado': return EstadoPagoVendedor.pagado;
       default: return EstadoPagoVendedor.pendienteDePago;
     }
  }
}

enum TipoPrueba {
  voucherPago,
  pruebaEnvio,
  pruebaRecepcion;

  static TipoPrueba fromJson(String value) {
     switch (value) {
       case 'voucher_pago': return TipoPrueba.voucherPago;
       case 'prueba_envio': return TipoPrueba.pruebaEnvio;
       case 'prueba_recepcion': return TipoPrueba.pruebaRecepcion;
       default: return TipoPrueba.voucherPago;
     }
  }
}

enum TipoCuenta {
  ahorros,
  corriente,
}

// MODELS

class Profile {
  final String id;
  final String nombreCompleto;
  final String? telefono;
  final String? documentoIdentidadUrl;
  final EstadoCuenta estadoCuenta;
  final EstadoVerificacion estadoVerificacion;
  final DateTime fechaRegistro;

  Profile({
    required this.id,
    required this.nombreCompleto,
    this.telefono,
    this.documentoIdentidadUrl,
    required this.estadoCuenta,
    required this.estadoVerificacion,
    required this.fechaRegistro,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'],
      nombreCompleto: json['nombre_completo'],
      telefono: json['telefono'],
      documentoIdentidadUrl: json['documento_identidad_url'],
      estadoCuenta: EstadoCuenta.fromJson(json['estado_cuenta']),
      estadoVerificacion: EstadoVerificacion.fromJson(json['estado_verificacion']),
      fechaRegistro: DateTime.parse(json['fecha_registro']),
    );
  }
}

class Transaccion {
  final String id;
  final String? vendedorId;
  final String? compradorId;
  final String tituloProducto;
  final String? descripcion;
  final TipoProducto tipoProducto;
  final double precioProducto;
  final double comisionBakan;
  final double montoALiberar;
  final EstadoTransaccion estado;
  final EstadoPagoVendedor estadoPagoVendedor;
  final String codigoInvitacion;
  final String? voucherPagoVendedorUrl;
  final DateTime fechaCreacion;

  Transaccion({
    required this.id,
    this.vendedorId,
    this.compradorId,
    required this.tituloProducto,
    this.descripcion,
    required this.tipoProducto,
    required this.precioProducto,
    required this.comisionBakan,
    required this.montoALiberar,
    required this.estado,
    required this.estadoPagoVendedor,
    required this.codigoInvitacion,
    this.voucherPagoVendedorUrl,
    required this.fechaCreacion,
  });

  factory Transaccion.fromJson(Map<String, dynamic> json) {
    return Transaccion(
      id: json['id'],
      vendedorId: json['vendedor_id'],
      compradorId: json['comprador_id'],
      tituloProducto: json['titulo_producto'],
      descripcion: json['descripcion'],
      tipoProducto: TipoProducto.values.firstWhere((e) => e.toString().split('.').last == json['tipo_producto']),
      precioProducto: (json['precio_producto'] as num).toDouble(),
      comisionBakan: (json['comision_bakan'] as num).toDouble(),
      montoALiberar: (json['monto_a_liberar'] as num).toDouble(),
      estado: EstadoTransaccion.fromJson(json['estado']),
      estadoPagoVendedor: EstadoPagoVendedor.fromJson(json['estado_pago_vendedor']),
      codigoInvitacion: json['codigo_invitacion'],
      voucherPagoVendedorUrl: json['voucher_pago_vendedor_url'],
      fechaCreacion: DateTime.parse(json['fecha_creacion']),
    );
  }
}

class Mensaje {
  final String id;
  final String transaccionId;
  final String emisorId;
  final String contenido;
  final String? urlArchivo;
  final TipoMensaje tipoMensaje;
  final DateTime timestamp;

  Mensaje({
    required this.id,
    required this.transaccionId,
    required this.emisorId,
    required this.contenido,
    this.urlArchivo,
    required this.tipoMensaje,
    required this.timestamp,
  });
  
  factory Mensaje.fromJson(Map<String, dynamic> json) {
    return Mensaje(
      id: json['id'],
      transaccionId: json['transaccion_id'],
      emisorId: json['emisor_id'],
      contenido: json['contenido'],
      urlArchivo: json['url_archivo'],
      tipoMensaje: TipoMensaje.fromJson(json['tipo_mensaje']),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class Disputa {
  final String id;
  final String transaccionId;
  final String reportanteId;
  final String motivo;
  final EstadoDisputa estadoDisputa;
  
  Disputa({
    required this.id,
    required this.transaccionId,
    required this.reportanteId,
    required this.motivo,
    required this.estadoDisputa,
  });
} 
