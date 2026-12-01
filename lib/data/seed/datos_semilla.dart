import '../../models/carrera.dart';
import '../../models/cuatrimestre.dart';
import '../../models/docente.dart';
import '../../models/laboratorio.dart';
import '../../models/reserva.dart';

/// Datos de prueba mientras se conecta la base de datos.
/// Docente de trabajo: usuario 270, contraseña 027, credencial "270".
class DatosSemilla {
  DatosSemilla._();

  static const carreras = <Carrera>[
    Carrera(
      id: 'itiid',
      nombre:
          'Ingeniería en Tecnologías de la Información e Innovación Digital',
      siglas: 'ITIID',
    ),
    // Carrera de ejemplo para comprobar que cada docente solo ve la suya.
    Carrera(
      id: 'isa',
      nombre: 'Ingeniería en Sistemas Automotrices',
      siglas: 'ISA',
    ),
  ];

  static const laboratorios = <Laboratorio>[
    Laboratorio(
      id: 'lab-moviles',
      nombre: 'Laboratorio de Aplicaciones Móviles',
      carreraId: 'itiid',
      responsable: 'Responsable de Aplicaciones Móviles',
      lectorId: 'LECTOR-MOVILES',
    ),
    Laboratorio(
      id: 'lab-electronica',
      nombre: 'Laboratorio de Electrónica',
      carreraId: 'itiid',
      responsable: 'Responsable de Electrónica',
      lectorId: 'LECTOR-ELECTRONICA',
    ),
    Laboratorio(
      id: 'lab-telematica',
      nombre: 'Laboratorio de Telemática',
      carreraId: 'itiid',
      responsable: 'Responsable de Telemática',
      lectorId: 'LECTOR-TELEMATICA',
    ),
    Laboratorio(
      id: 'lab-redes',
      nombre: 'Laboratorio de Redes',
      carreraId: 'itiid',
      responsable: 'Responsable de Redes',
      lectorId: 'LECTOR-REDES',
    ),
    Laboratorio(
      id: 'lab-manufactura',
      nombre: 'Laboratorio de Manufactura (ejemplo)',
      carreraId: 'isa',
      responsable: 'Responsable de Manufactura',
      lectorId: 'LECTOR-MANUFACTURA',
    ),
  ];

  static const docentes = <Docente>[
    Docente(
      id: 'doc-270',
      usuario: '270',
      contrasena: '027',
      rfidUid: '270',
      nombreCompleto: 'Erick Fernando Montecillo Olivares',
      carreraId: 'itiid',
    ),
    Docente(
      id: 'doc-271',
      usuario: '271',
      contrasena: '172',
      rfidUid: '271',
      nombreCompleto: 'Jorge Luis Ramírez Soto',
      carreraId: 'itiid',
    ),
    Docente(
      id: 'doc-300',
      usuario: '300',
      contrasena: '003',
      rfidUid: '300',
      nombreCompleto: 'Ana Sofía Mendoza Ríos',
      carreraId: 'isa',
    ),
  ];

  static final cuatrimestre = Cuatrimestre(
    id: 'sep-dic-2026',
    nombre: 'Septiembre - Diciembre',
    anio: 2026,
    fechaInicio: DateTime(2026, 9, 7),
  );

  static List<Reserva> reservas() {
    final creada = DateTime(2026, 9, 1);
    Reserva r(String id, String lab, String doc, int dia, int bloque,
            String asig, String grupo) =>
        Reserva(
          id: id,
          laboratorioId: lab,
          docenteId: doc,
          cuatrimestreId: cuatrimestre.id,
          dia: dia,
          bloque: bloque,
          asignatura: asig,
          gradoGrupo: grupo,
          programaEducativo: lab == 'lab-manufactura' ? 'ISA' : 'ITIID',
          creadaEn: creada,
        );
    return [
      // Docente 270: martes y jueves 08:50 - 10:30
      for (final dia in [2, 4])
        for (final b in [2, 3])
          r('s-270-$dia-$b', 'lab-moviles', 'doc-270', dia, b,
              'Desarrollo de Aplicaciones Móviles', '7-A'),
      // Docente 271: lunes y miércoles 07:10 - 08:50
      for (final dia in [1, 3])
        for (final b in [0, 1])
          r('s-271-$dia-$b', 'lab-redes', 'doc-271', dia, b,
              'Redes de Computadoras', '4-A'),
      r('s-271-2-5', 'lab-moviles', 'doc-271', 2, 5, 'Programación Web', '4-B'),
      // Docente de otra carrera
      r('s-300-1-4', 'lab-manufactura', 'doc-300', 1, 4,
          'Procesos de Manufactura', '3-A'),
    ];
  }
}
