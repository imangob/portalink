import '../core/utils/fechas.dart';
import 'docente.dart';

/// Uso real del laboratorio (lo que llena el AF-RG-02). Se crea al pasar la
/// credencial y cubre uno o varios bloques seguidos de un mismo día.
class SesionLaboratorio {
  const SesionLaboratorio({
    required this.id,
    required this.laboratorioId,
    required this.docenteId,
    required this.cuatrimestreId,
    required this.semana,
    required this.fecha,
    required this.dia,
    required this.bloques,
    required this.asignatura,
    required this.gradoGrupo,
    required this.programaEducativo,
    required this.programado,
    required this.horaEntrada,
    required this.finProgramado,
    required this.medio,
    this.horaSalida,
    this.estudiantado = 0,
    this.matriculas = const [],
    this.salidaAutomatica = false,
  });

  final String id;
  final String laboratorioId;
  final String docenteId;
  final String cuatrimestreId;
  final int semana;
  final DateTime fecha;
  final int dia;
  final List<int> bloques;
  final String asignatura;
  final String gradoGrupo;
  final String programaEducativo;

  /// true = estaba en el AF-RG-01; false = hora no programada.
  final bool programado;
  final DateTime horaEntrada;
  final DateTime? horaSalida;

  /// Hora en que termina el último bloque de la clase.
  final DateTime finProgramado;

  /// 'rfid' o 'credenciales'
  final String medio;
  final int estudiantado;
  final List<String> matriculas;
  final bool salidaAutomatica;

  bool get enCurso => horaSalida == null;

  /// Lo que va en la columna "Rúbrica": iniciales y horas validadas.
  String rubrica(Docente d) {
    final salida = horaSalida == null ? '' : '-${fmtHora(horaSalida!)}';
    return '${d.iniciales} ${fmtHora(horaEntrada)}$salida';
  }

  SesionLaboratorio copyWith({
    DateTime? horaSalida,
    int? estudiantado,
    List<String>? matriculas,
    bool? salidaAutomatica,
  }) =>
      SesionLaboratorio(
        id: id,
        laboratorioId: laboratorioId,
        docenteId: docenteId,
        cuatrimestreId: cuatrimestreId,
        semana: semana,
        fecha: fecha,
        dia: dia,
        bloques: bloques,
        asignatura: asignatura,
        gradoGrupo: gradoGrupo,
        programaEducativo: programaEducativo,
        programado: programado,
        horaEntrada: horaEntrada,
        finProgramado: finProgramado,
        medio: medio,
        horaSalida: horaSalida ?? this.horaSalida,
        estudiantado: estudiantado ?? this.estudiantado,
        matriculas: matriculas ?? this.matriculas,
        salidaAutomatica: salidaAutomatica ?? this.salidaAutomatica,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'laboratorioId': laboratorioId,
        'docenteId': docenteId,
        'cuatrimestreId': cuatrimestreId,
        'semana': semana,
        'fecha': fecha.toIso8601String(),
        'dia': dia,
        'bloques': bloques,
        'asignatura': asignatura,
        'gradoGrupo': gradoGrupo,
        'programaEducativo': programaEducativo,
        'programado': programado,
        'horaEntrada': horaEntrada.toIso8601String(),
        'horaSalida': horaSalida?.toIso8601String(),
        'finProgramado': finProgramado.toIso8601String(),
        'medio': medio,
        'estudiantado': estudiantado,
        'matriculas': matriculas,
        'salidaAutomatica': salidaAutomatica,
      };

  factory SesionLaboratorio.fromJson(Map<String, dynamic> j) =>
      SesionLaboratorio(
        id: j['id'] as String,
        laboratorioId: j['laboratorioId'] as String,
        docenteId: j['docenteId'] as String,
        cuatrimestreId: j['cuatrimestreId'] as String,
        semana: j['semana'] as int,
        fecha: DateTime.parse(j['fecha'] as String),
        dia: j['dia'] as int,
        bloques: (j['bloques'] as List).cast<int>().toList(),
        asignatura: j['asignatura'] as String,
        gradoGrupo: j['gradoGrupo'] as String,
        programaEducativo: j['programaEducativo'] as String,
        programado: j['programado'] as bool,
        horaEntrada: DateTime.parse(j['horaEntrada'] as String),
        horaSalida: j['horaSalida'] == null
            ? null
            : DateTime.parse(j['horaSalida'] as String),
        finProgramado: DateTime.parse(j['finProgramado'] as String),
        medio: j['medio'] as String,
        estudiantado: j['estudiantado'] as int? ?? 0,
        matriculas: (j['matriculas'] as List? ?? const []).cast<String>().toList(),
        salidaAutomatica: j['salidaAutomatica'] as bool? ?? false,
      );
}
