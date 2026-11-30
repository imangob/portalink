import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/bloques_horario.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensiones.dart';
import '../../../models/docente.dart';
import '../../../models/laboratorio.dart';
import '../../../services/registro_semanal.dart';
import '../../../state/app_controller.dart';
import '../../widgets/dialogo_documento.dart';
import '../../widgets/dialogo_estudiantado.dart';
import '../../widgets/panel.dart';
import '../../widgets/rejilla_semanal.dart';
import '../../widgets/selector_laboratorio.dart';
import '../../widgets/selector_semana.dart';
import '../pdf/vista_previa_pdf_screen.dart';

/// AF-RG-02: una hoja por laboratorio y por semana (1 a 15). Las casillas se
/// llenan solas al pasar la credencial y las que quedan vacías se tachan al
/// pasar la hora. Al cerrar la semana (viernes 18:00) se genera el PDF y se
/// guarda en el servidor sin intervención.
class RegistroSemanalScreen extends StatefulWidget {
  const RegistroSemanalScreen({super.key});

  @override
  State<RegistroSemanalScreen> createState() => _RegistroSemanalScreenState();
}

class _RegistroSemanalScreenState extends State<RegistroSemanalScreen> {
  String? _labId;
  int? _semana;
  bool _publicando = false;

  Future<void> _publicar(Laboratorio lab, int semana) async {
    setState(() => _publicando = true);
    final doc = await context.read<AppController>().publicarAfRg02(lab, semana);
    if (!mounted) return;
    setState(() => _publicando = false);
    await mostrarDialogoDocumento(context, doc);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final d = c.docente!;
    final labs = c.laboratoriosDocente;
    final lab = labs.primeroDonde((l) => l.id == _labId) ??
        (labs.isEmpty ? null : labs.first);
    final cuatri = c.cuatrimestre;
    final ahora = c.reloj.ahora();
    final actual = c.semanaActual;
    final semana =
        _semana ?? actual ?? (cuatri.terminado(ahora) ? cuatri.semanas : 1);

    if (lab == null) {
      return ContenidoCentrado(children: [
        Panel(
          titulo: 'Registro semanal',
          child: SelectorLaboratorio(
              laboratorios: labs, seleccionado: null, alCambiar: (_) {}),
        ),
      ]);
    }

    final registro = c.documentos.registroSemanal(lab, semana);
    final docentes = {for (final x in c.catalogo.docentes) x.id: x};

    final (String estado, Color colorEstado, IconData iconoEstado) =
        registro.cerrada
            ? (
                'Semana cerrada: el PDF se generó y se subió solo',
                AppColors.azulMarino,
                Icons.lock
              )
            : registro.esActual
                ? ('Semana en curso', AppColors.exito, Icons.play_circle)
                : ('Semana por venir', AppColors.gris, Icons.schedule);

    return ContenidoCentrado(
      children: [
        Panel(
          titulo: 'Laboratorio y semana',
          icono: Icons.tune,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectorLaboratorio(
                laboratorios: labs,
                seleccionado: lab,
                alCambiar: (l) => setState(() => _labId = l.id),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SelectorSemana(
                    cuatrimestre: cuatri,
                    semana: semana,
                    semanaActual: actual,
                    alCambiar: (s) => setState(() => _semana = s),
                  ),
                  Etiqueta(estado, color: colorEstado, icono: iconoEstado),
                ],
              ),
            ],
          ),
        ),
        Panel(
          titulo: 'AF-RG-02 · Semana $semana de ${cuatri.semanas}',
          icono: Icons.fact_check,
          acciones: [
            OutlinedButton.icon(
              onPressed: () => VistaPreviaPdfScreen.abrir(
                context,
                titulo: 'AF-RG-02 · ${lab.nombre} · semana $semana',
                nombreArchivo: c.documentos.nombreAfRg02(lab, semana),
                generar: () => c.documentos.pdfAfRg02(lab, semana),
              ),
              icon: const Icon(Icons.visibility),
              label: const Text('Vista previa'),
            ),
            FilledButton.icon(
              onPressed: _publicando ? null : () => _publicar(lab, semana),
              icon: const Icon(Icons.cloud_upload),
              label: const Text('Descargar y guardar en el servidor'),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DatosFormato(datos: [
                ('Nombre del laboratorio', lab.nombre),
                ('Persona responsable', lab.responsable),
                ('Cuatrimestre', cuatri.nombre),
                ('Año', '${cuatri.anio}'),
                ('Semana', '$semana de ${cuatri.semanas}'),
              ]),
              const SizedBox(height: 10),
              const Leyenda(elementos: [
                (Color(0xFFE8F5E9), null, 'Clase registrada', false),
                (AppColors.naranjaPapel, null, 'Hora no programada', false),
                (AppColors.azulHielo, null, 'Programada (por venir)', false),
                (Colors.white, null, 'Programada sin registro', true),
                (Colors.white, null, 'Vacía (tachada)', true),
              ]),
              const SizedBox(height: 12),
              RejillaSemanal(
                altoFila: 84,
                fechas: [for (var dia = 1; dia <= 5; dia++) registro.fechaDe(dia)],
                diaResaltado: registro.esActual && ahora.weekday <= 5
                    ? ahora.weekday
                    : null,
                construirCelda: (dia, bloque) => _celda(
                    context, registro.celda(dia, bloque), docentes, d.id),
              ),
              const SizedBox(height: 8),
              const Text(
                'Toca una clase tuya para capturar el estudiantado. '
                'La rúbrica se llena con tus iniciales y las horas de entrada '
                'y salida que registró el lector.',
                style: TextStyle(fontSize: 12, color: AppColors.gris),
              ),
            ],
          ),
        ),
        _TablaKpis(registro: registro),
      ],
    );
  }

  DatosCelda _celda(BuildContext context, CeldaSemanal celda,
      Map<String, Docente> docentes, String docenteId) {
    final s = celda.sesion;
    final quien = celda.docenteId == null ? null : docentes[celda.docenteId];
    final nombre = quien?.nombreCompleto ?? '';

    if (s != null) {
      final rubrica = quien == null ? '' : s.rubrica(quien);
      final IconData icono;
      if (s.enCurso) {
        icono = Icons.play_circle_fill;
      } else if (s.salidaAutomatica) {
        icono = Icons.timer_off_outlined;
      } else {
        icono = s.programado ? Icons.verified : Icons.more_time;
      }
      return DatosCelda(
        lineas: [
          celda.textoAsignatura,
          nombre,
          'Est. ${s.estudiantado} · $rubrica',
        ],
        fondo: s.programado ? const Color(0xFFE8F5E9) : AppColors.naranjaPapel,
        icono: icono,
        tooltip: s.salidaAutomatica
            ? 'Salida automática al terminar el horario'
            : (s.enCurso ? 'Clase en curso' : 'Registrada'),
        alTocar: s.docenteId == docenteId
            ? () => mostrarDialogoEstudiantado(context, s)
            : null,
      );
    }
    if (celda.reserva != null) {
      return DatosCelda(
        lineas: [
          celda.textoAsignatura,
          nombre,
          if (celda.tacharValores) 'Sin registro' else 'Programada',
        ],
        fondo: celda.tacharValores ? Colors.white : AppColors.azulHielo,
        tachaParcial: celda.tacharValores,
      );
    }
    return DatosCelda(tachada: celda.tacharTodo);
  }
}

/// "Seguimiento a Indicadores clave de desempeño KPIs" del AF-RG-02.
class _TablaKpis extends StatelessWidget {
  const _TablaKpis({required this.registro});

  final RegistroSemanal registro;

  @override
  Widget build(BuildContext context) {
    final k = registro.kpis;
    final filas = <(String, String Function(KpisDia))>[
      ('Estudiantado atendido', (x) => '${x.estudiantado}'),
      ('Horas programadas realizadas', (x) => '${x.horasProgramadas}'),
      ('Horas no programadas realizadas', (x) => '${x.horasNoProgramadas}'),
      ('Horas de auto-acceso (AF-RG-03)', (x) => '${x.horasAutoacceso}'),
      ('Horas de uso total', (x) => '${x.horasTotales}'),
      ('Porcentaje de uso', (x) => '${x.porcentaje.toStringAsFixed(1)} %'),
      ('Observaciones', (x) => x.observaciones.join('; ')),
    ];

    return Panel(
      titulo: 'Seguimiento a indicadores clave (KPIs)',
      icono: Icons.insights,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: const WidgetStatePropertyAll(AppColors.azulMarino),
          headingTextStyle: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700),
          dataRowMinHeight: 40,
          dataRowMaxHeight: 72,
          columnSpacing: 18,
          columns: [
            const DataColumn(label: Text('Indicador')),
            for (var dia = 1; dia <= 5; dia++)
              DataColumn(label: Text(Horario.dias[dia - 1])),
          ],
          rows: [
            for (final (etiqueta, valor) in filas)
              DataRow(cells: [
                DataCell(Text(etiqueta,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
                for (var dia = 1; dia <= 5; dia++)
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        registro.diaIniciado(dia) ? valor(k[dia - 1]) : '—',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
              ]),
          ],
        ),
      ),
    );
  }
}
