class Transaccion {
  final int id;
  final double monto;
  final String tipo; // 'ingreso' | 'egreso'
  final String conceptoDetalle;
  final String estadoPago; // 'completado' | 'pendiente' | 'fallido'
  final int? pedidoId;
  final int? comercianteId;
  final int? repartidorId;
  final int? clienteId;
  final DateTime? fechaRegistro;

  const Transaccion({
    required this.id,
    required this.monto,
    required this.tipo,
    required this.conceptoDetalle,
    required this.estadoPago,
    this.pedidoId,
    this.comercianteId,
    this.repartidorId,
    this.clienteId,
    this.fechaRegistro,
  });

  bool get esIngreso => tipo == 'ingreso';

  factory Transaccion.fromMap(Map<String, dynamic> m) => Transaccion(
        id:               (m['id'] as num).toInt(),
        monto:            (m['monto'] as num).toDouble(),
        tipo:             m['tipo']?.toString() ?? 'ingreso',
        conceptoDetalle:  m['concepto_detalle']?.toString() ?? '',
        estadoPago:       m['estado_pago']?.toString() ?? 'completado',
        pedidoId:         (m['pedido_id'] as num?)?.toInt(),
        comercianteId:    (m['comerciante_id'] as num?)?.toInt(),
        repartidorId:     (m['repartidor_id'] as num?)?.toInt(),
        clienteId:        (m['cliente_id'] as num?)?.toInt(),
        fechaRegistro:    m['fecha_registro'] != null
            ? DateTime.tryParse(m['fecha_registro'].toString())
            : null,
      );
}

class ResumenFinanciero {
  final double balanceTotal;
  final double totalIngresos;
  final double totalEgresos;
  final double ingresosMes;
  final double egresosMes;
  final double balanceMes;
  final int conteoIngresos;
  final int conteoEgresos;

  const ResumenFinanciero({
    required this.balanceTotal,
    required this.totalIngresos,
    required this.totalEgresos,
    required this.ingresosMes,
    required this.egresosMes,
    required this.balanceMes,
    required this.conteoIngresos,
    required this.conteoEgresos,
  });

  factory ResumenFinanciero.fromMap(Map<String, dynamic> m) => ResumenFinanciero(
        balanceTotal:   (m['balance_total']  as num?)?.toDouble() ?? 0,
        totalIngresos:  (m['total_ingresos'] as num?)?.toDouble() ?? 0,
        totalEgresos:   (m['total_egresos']  as num?)?.toDouble() ?? 0,
        ingresosMes:    (m['ingresos_mes']   as num?)?.toDouble() ?? 0,
        egresosMes:     (m['egresos_mes']    as num?)?.toDouble() ?? 0,
        balanceMes:     (m['balance_mes']    as num?)?.toDouble() ?? 0,
        conteoIngresos: (m['conteo_ingresos'] as num?)?.toInt() ?? 0,
        conteoEgresos:  (m['conteo_egresos']  as num?)?.toInt() ?? 0,
      );

  factory ResumenFinanciero.vacio() => const ResumenFinanciero(
        balanceTotal: 0, totalIngresos: 0, totalEgresos: 0,
        ingresosMes: 0, egresosMes: 0, balanceMes: 0,
        conteoIngresos: 0, conteoEgresos: 0,
      );
}
