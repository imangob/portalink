import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/fechas.dart';
import '../../../state/app_controller.dart';
import '../../widgets/panel.dart';

/// Solo con AppConfig.modoPruebas = true. Sirve para probar sin ESP32 ni
/// base de datos: mover la hora, pasar credenciales y ver cómo se llenan y
/// tachan los formatos.
class PruebasScreen extends StatefulWidget {
  const PruebasScreen({super.key});

  @override
  State<PruebasScreen> createState() => _PruebasScreenState();
}

class _PruebasScreenState extends State<PruebasScreen> {
  final _uid = TextEditingController(text: '270');
  String? _lector;

  @override
  void dispose() {
    _uid.dispose();
    super.dispose();
  }

  Future<void> _fijarFechaHora(AppController c) async {
    final ahora = c.reloj.ahora();
    final cuatri = c.cuatrimestre;
    final fecha = await showDatePicker(
      context: context,
      initialDate: ahora,
      firstDate: sumarDias(cuatri.fechaInicio, -30),
      lastDate: sumarDias(cuatri.fechaFin, 30),
    );
    if (fecha == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(ahora),
    );
    if (hora == null) return;
    c.reloj.fijar(
        DateTime(fecha.year, fecha.month, fecha.day, hora.hour, hora.minute));
  }

  void _irA(AppController c, int dia, int hora, int minuto) {
    final cuatri = c.cuatrimestre;
    final semana = c.semanaActual ?? 1;
    final f = cuatri.fechaDe(semana, dia);
    c.reloj.fijar(DateTime(f.year, f.month, f.day, hora, minuto));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final ahora = c.reloj.ahora();
    final cuatri = c.cuatrimestre;

    return ContenidoCentrado(
      children: [
        Panel(
          titulo: 'Reloj de la app',
          icono: Icons.schedule,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${fmtFechaLarga(ahora)} · ${fmtHora(ahora)}'
                '${c.reloj.simulado ? '  (simulada)' : ''}',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.azulMarino),
              ),
              Text(
                c.semanaActual == null
                    ? 'Fuera del cuatrimestre'
                    : 'Semana ${c.semanaActual} de ${cuatri.semanas}',
                style: const TextStyle(color: AppColors.gris),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => _fijarFechaHora(c),
                    icon: const Icon(Icons.edit_calendar),
                    label: const Text('Fijar fecha y hora'),
                  ),
                  OutlinedButton(
                    onPressed: () =>
                        c.reloj.avanzar(const Duration(minutes: 50)),
                    child: const Text('+50 min'),
                  ),
                  OutlinedButton(
                    onPressed: () => c.reloj.avanzar(const Duration(days: 1)),
                    child: const Text('+1 día'),
                  ),
                  OutlinedButton(
                    onPressed: () => c.reloj.avanzar(const Duration(days: 7)),
                    child: const Text('+1 semana'),
                  ),
                  TextButton.icon(
                    onPressed: c.reloj.restablecer,
                    icon: const Icon(Icons.restore),
                    label: const Text('Hora real'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Escenarios rápidos (semana actual)',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.login, size: 18),
                    label: const Text('Martes 08:55 (clase del 270)'),
                    onPressed: () => _irA(c, 2, 8, 55),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.logout, size: 18),
                    label: const Text('Martes 10:25'),
                    onPressed: () => _irA(c, 2, 10, 25),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.lock_clock, size: 18),
                    label: const Text('Viernes 18:05 (cierre de semana)'),
                    onPressed: () => _irA(c, 5, 18, 5),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.flag, size: 18),
                    label: const Text('Fin del cuatrimestre'),
                    onPressed: () => c.reloj.fijar(cuatri
                        .cierreSemana(cuatri.semanas)
                        .add(const Duration(minutes: 5))),
                  ),
                ],
              ),
            ],
          ),
        ),
        Panel(
          titulo: 'Simular credencial RFID',
          icono: Icons.contactless,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hace lo mismo que la ESP32: manda el identificador de la '
                'tarjeta y el lector (laboratorio) que la leyó.',
                style: TextStyle(color: AppColors.gris),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 160,
                    child: TextField(
                      controller: _uid,
                      decoration: const InputDecoration(labelText: 'UID tarjeta'),
                    ),
                  ),
                  DropdownButton<String?>(
                    value: _lector,
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('Cualquier laboratorio')),
                      for (final l in c.catalogo.laboratorios)
                        if (l.lectorId != null)
                          DropdownMenuItem<String?>(
                              value: l.lectorId, child: Text(l.nombre)),
                    ],
                    onChanged: (v) => setState(() => _lector = v),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        c.rfidSimulado.simular(_uid.text, lectorId: _lector),
                    icon: const Icon(Icons.nfc),
                    label: const Text('Pasar credencial'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in c.catalogo.docentes)
                    ActionChip(
                      label: Text('${d.rfidUid} · ${d.nombreCorto}'),
                      onPressed: () =>
                          c.rfidSimulado.simular(d.rfidUid, lectorId: _lector),
                    ),
                  ActionChip(
                    label: const Text('999 · desconocida'),
                    onPressed: () =>
                        c.rfidSimulado.simular('999', lectorId: _lector),
                  ),
                ],
              ),
            ],
          ),
        ),
        Panel(
          titulo: 'Usuarios de prueba',
          icono: Icons.badge,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Docente')),
                DataColumn(label: Text('Usuario')),
                DataColumn(label: Text('Contraseña')),
                DataColumn(label: Text('Credencial')),
                DataColumn(label: Text('Carrera')),
              ],
              rows: [
                for (final d in c.catalogo.docentes)
                  DataRow(cells: [
                    DataCell(Text(d.nombreCompleto)),
                    DataCell(Text(d.usuario)),
                    DataCell(Text(d.contrasena)),
                    DataCell(Text(d.rfidUid)),
                    DataCell(Text(c.catalogo.carrera(d.carreraId)?.siglas ?? '')),
                  ]),
              ],
            ),
          ),
        ),
        Panel(
          titulo: 'Datos locales',
          icono: Icons.storage,
          acento: AppColors.error,
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              onPressed: () async {
                final si = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('¿Borrar todo?'),
                    content: const Text(
                        'Se borran horarios, registros y documentos guardados '
                        'en este equipo y se cargan los datos de ejemplo. '
                        'Se cerrará la sesión.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Borrar')),
                    ],
                  ),
                );
                if (si == true) {
                  await c.reiniciarDatos();
                  c.reloj.restablecer();
                }
              },
              icon: const Icon(Icons.delete_forever),
              label: const Text('Reiniciar datos de prueba'),
            ),
          ),
        ),
      ],
    );
  }
}
