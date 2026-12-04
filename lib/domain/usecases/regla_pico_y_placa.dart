/// Rotación del pico y placa como datos. Cuando cambie el semestre, se
/// agrega una regla nueva abajo y se cambia [reglaVigente]; el caso de uso
/// no se toca. No hay API oficial de la rotación: la Alcaldía la publica
/// como noticia, imagen y decreto en PDF.
class ReglaPicoYPlaca {
  ReglaPicoYPlaca({
    required this.vigenteDesde,
    required this.vigenteHasta,
    required this.digitosPorDia,
    required this.horario,
    required this.fuente,
  });

  final DateTime vigenteDesde;
  final DateTime vigenteHasta;

  /// Clave: [DateTime.monday] a [DateTime.friday]. Valor: dígitos restringidos.
  final Map<int, List<int>> digitosPorDia;

  final String horario;
  final String fuente;

  /// Si la regla cubre [fecha], comparando solo el día (sin la hora).
  bool cubre(DateTime fecha) {
    final dia = DateTime(fecha.year, fecha.month, fecha.day);
    return !dia.isBefore(vigenteDesde) && !dia.isAfter(vigenteHasta);
  }

  List<int> digitosDe(int diaDeLaSemana) =>
      digitosPorDia[diaDeLaSemana] ?? const [];
}

/// Medellín y el Valle de Aburrá, segundo semestre de 2026. Rige desde el
/// lunes 3 de agosto; las sanciones económicas desde el 10 de agosto.
/// Carros, camperos, motocarros y cuatrimotos: último dígito de la placa.
/// Motos: primer número de la placa. Exentos: eléctricos de cero emisiones,
/// a gas e híbridos registrados en el RUNT (no se modelan en la app).
final reglaMedellinSegundoSemestre2026 = ReglaPicoYPlaca(
  vigenteDesde: DateTime(2026, 8, 3),
  // Supuesto: el semestre termina con el año. Confirmar en el decreto.
  vigenteHasta: DateTime(2026, 12, 31),
  digitosPorDia: const {
    DateTime.monday: [5, 8],
    DateTime.tuesday: [1, 4],
    DateTime.wednesday: [0, 2],
    DateTime.thursday: [3, 6],
    DateTime.friday: [7, 9],
  },
  horario: 'lunes a viernes, de 5:00 a. m. a 8:00 p. m.',
  fuente: 'Alcaldía de Medellín, Secretaría de Movilidad, "La nueva rotación '
      'del Pico y Placa en Medellín comenzará a regir a partir del lunes 3 de '
      'agosto", 24 de julio de 2026; Decreto 1720211767 de 2026. '
      'https://www.medellin.gov.co/es/sala-de-prensa/noticias/'
      'la-nueva-rotacion-del-pico-y-placa-en-medellin-comenzara-a-regir-a-'
      'partir-del-lunes-3-de-agosto/',
);

/// La regla que usa la app.
final ReglaPicoYPlaca reglaVigente = reglaMedellinSegundoSemestre2026;
