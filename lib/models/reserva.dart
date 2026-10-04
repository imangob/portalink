/// Una casilla del AF-RG-01: un docente ocupa un laboratorio un día y un
/// bloque de horario durante todo el cuatrimestre.
class Reserva {
  const Reserva({
    required this.id,
    required this.laboratorioId,
    required this.docenteId,
    required this.cuatrimestreId,
    required this.dia,
    required this.bloque,
    required this.asignatura,
    required this.gradoGrupo,
    required this.programaEducativo,
    required this.creadaEn,
  });

  final String id;
  final String laboratorioId;
  final String docenteId;
  final String cuatrimestreId;

  /// 1 = lunes ... 5 = viernes
  final int dia;

  /// Índice en Horario.bloques (0 = 07:10 - 08:00)
  final int bloque;
  final String asignatura;
  final String gradoGrupo;
  final String programaEducativo;
  final DateTime creadaEn;

  /// "Asignatura (Grado-Grupo / PE)" como pide el formato.
  String get textoFormato => '$asignatura ($gradoGrupo / $programaEducativo)';

  Map<String, dynamic> toJson() => {
        'id': id,
        'laboratorioId': laboratorioId,
        'docenteId': docenteId,
        'cuatrimestreId': cuatrimestreId,
        'dia': dia,
        'bloque': bloque,
        'asignatura': asignatura,
        'gradoGrupo': gradoGrupo,
        'programaEducativo': programaEducativo,
        'creadaEn': creadaEn.toIso8601String(),
      };

  factory Reserva.fromJson(Map<String, dynamic> j) => Reserva(
        id: j['id'] as String,
        laboratorioId: j['laboratorioId'] as String,
        docenteId: j['docenteId'] as String,
        cuatrimestreId: j['cuatrimestreId'] as String,
        dia: j['dia'] as int,
        bloque: j['bloque'] as int,
        asignatura: j['asignatura'] as String,
        gradoGrupo: j['gradoGrupo'] as String,
        programaEducativo: j['programaEducativo'] as String,
        creadaEn: DateTime.parse(j['creadaEn'] as String),
      );
}
