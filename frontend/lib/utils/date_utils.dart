class FechaUtil {
  static final _meses = [
    '', 'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
    'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
  ];

  static final _mesesCompletos = [
    '', 'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  static final _dias = [
    '', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo',
  ];

  /// "Hoy", "Ayer", "Mañana", o "Lun 15 Jun"
  static String relativa(DateTime? fecha) {
    if (fecha == null) return '—';
    final hoy = DateTime.now();
    final f = DateTime(fecha.year, fecha.month, fecha.day);
    final h = DateTime(hoy.year, hoy.month, hoy.day);
    final diff = f.difference(h).inDays;

    if (diff == 0) return 'Hoy';
    if (diff == -1) return 'Ayer';
    if (diff == 1) return 'Mañana';
    if (diff == -2) return 'Antier';
    if (diff > 1 && diff <= 6) return 'En $diff días';
    if (diff < -2 && diff >= -6) return 'Hace ${-diff} días';

    return '${f.day} ${_meses[f.month]} ${f.year}';
  }

  /// "Hoy 14:30", "Ayer 09:15", "15 Jun 12:00"
  static String relativaConHora(DateTime? fecha) {
    if (fecha == null) return '—';
    final hora = '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
    return '${relativa(fecha)} $hora';
  }

  /// "15/06/2026"
  static String corta(DateTime? fecha) {
    if (fecha == null) return '—';
    return '${fecha.day.toString().padLeft(2, '0')}/'
           '${fecha.month.toString().padLeft(2, '0')}/'
           '${fecha.year}';
  }

  /// "15/06/2026 14:30"
  static String cortaConHora(DateTime? fecha) {
    if (fecha == null) return '—';
    return '${corta(fecha)} ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
  }

  /// "15 de Junio, 2026"
  static String larga(DateTime? fecha) {
    if (fecha == null) return '—';
    return '${fecha.day} de ${_mesesCompletos[fecha.month]}, ${fecha.year}';
  }

  /// "Miércoles, 15 de Junio"
  static String largaConDia(DateTime? fecha) {
    if (fecha == null) return '—';
    return '${_dias[fecha.weekday]}, ${fecha.day} de ${_mesesCompletos[fecha.month]}';
  }

  /// Parsea un string ISO o fecha genérica, devuelve null si falla
  static DateTime? parsear(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    try {
      return DateTime.parse(raw.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  /// "Hace 5 min", "Hace 2 h", "Hace 3 días"
  static String tiempoTranscurrido(DateTime? fecha) {
    if (fecha == null) return '—';
    final diff = DateTime.now().difference(fecha);
    if (diff.inSeconds < 60) return 'Hace un momento';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    return corta(fecha);
  }
}
