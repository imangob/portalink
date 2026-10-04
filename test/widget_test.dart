import 'package:flutter_test/flutter_test.dart';
import 'package:lab_access_upjr/core/constants/bloques_horario.dart';
import 'package:lab_access_upjr/models/cuatrimestre.dart';
import 'package:lab_access_upjr/models/laboratorio.dart';
import 'package:lab_access_upjr/models/reserva.dart';
import 'package:lab_access_upjr/services/registro_semanal.dart';

// Ejecuta con:  flutter test
void main() {
  final cuatri = Cuatrimestre(
    id: 'prueba',
    nombre: 'Septiembre - Diciembre',
    anio: 2026,
    fechaInicio: DateTime(2026, 9, 7),
  );

  test('13 bloques de 07:10 a 18:00, igual que los formatos', () {
    expect(Horario.bloques.length, 13);
    expect(Horario.bloques.first.etiqueta, '07:10 - 08:00');
    expect(Horario.bloques.last.fin, '18:00');
    expect(Horario.bloques[Horario.indiceCierre].etiqueta, '14:40 - 15:30');
  });

  test('El cuatrimestre dura 15 semanas', () {
    expect(cuatri.semanaDe(DateTime(2026, 9, 7, 8)), 1);
    expect(cuatri.semanaDe(DateTime(2026, 9, 24, 12)), 3);
    expect(cuatri.fechaFin, DateTime(2026, 12, 18));
    expect(cuatri.semanaDe(DateTime(2026, 12, 21)), isNull);
  });

  test('AF-RG-02: las casillas vacías se tachan cuando pasa la hora', () {
    const lab = Laboratorio(
      id: 'lab',
      nombre: 'Laboratorio de Redes',
      carreraId: 'itiid',
      responsable: 'Responsable',
    );
    final reserva = Reserva(
      id: 'r1',
      laboratorioId: 'lab',
      docenteId: 'doc-270',
      cuatrimestreId: cuatri.id,
      dia: 1,
      bloque: 0,
      asignatura: 'Redes',
      gradoGrupo: '4-A',
      programaEducativo: 'ITIID',
      creadaEn: DateTime(2026, 9, 1),
    );
    final registro = RegistroSemanal(
      laboratorio: lab,
      cuatrimestre: cuatri,
      semana: 1,
      reservas: [reserva],
      sesiones: const [],
      ahora: DateTime(2026, 9, 7, 12), // lunes 12:00
    );

    // Clase programada sin registro: se tachan Estudiantado y Rúbrica.
    expect(registro.celda(1, 0).tacharValores, isTrue);
    // Hora vacía que ya pasó: se tacha completa.
    expect(registro.celda(1, 1).tacharTodo, isTrue);
    // 13:50 todavía no pasa.
    expect(registro.celda(1, 8).tacharTodo, isFalse);
    // El martes aún no llega.
    expect(registro.celda(2, 0).tacharTodo, isFalse);
  });
}
