import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/docente.dart';
import '../../../state/app_controller.dart';
import '../../widgets/reloj_en_vivo.dart';
import '../documentos/documentos_screen.dart';
import '../estudiantado/estudiantado_screen.dart';
import '../horarios/horario_laboratorio_screen.dart';
import '../horarios/reservar_horario_screen.dart';
import '../pruebas/pruebas_screen.dart';
import '../registro/registro_semanal_screen.dart';
import 'panel_inicio_view.dart';
import 'secciones.dart';

/// Interfaz del docente con sesión iniciada.
class InicioDocenteScreen extends StatefulWidget {
  const InicioDocenteScreen({super.key});

  @override
  State<InicioDocenteScreen> createState() => _InicioDocenteScreenState();
}

class _InicioDocenteScreenState extends State<InicioDocenteScreen> {
  Seccion _actual = Seccion.inicio;

  void _irA(Seccion s) => setState(() => _actual = s);

  Widget _contenido() => switch (_actual) {
        Seccion.inicio => PanelInicioView(alIr: _irA),
        Seccion.reservar => const ReservarHorarioScreen(),
        Seccion.horario => const HorarioLaboratorioScreen(),
        Seccion.registro => const RegistroSemanalScreen(),
        Seccion.estudiantado => const EstudiantadoScreen(),
        Seccion.documentos => const DocumentosScreen(),
        Seccion.pruebas => const PruebasScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final d = c.docente;
    // Mientras se anima la salida de sesión el docente ya es null.
    if (d == null) return const Scaffold(body: SizedBox.shrink());

    final ancho = MediaQuery.sizeOf(context).width;
    final amplio = ancho >= 900;
    final extendido = ancho >= 1280;
    final secciones = Seccion.visibles;
    final indice = secciones.indexOf(_actual);

    return Scaffold(
      appBar: AppBar(
        title: Text(_actual.titulo, overflow: TextOverflow.ellipsis),
        actions: [
          const RelojEnVivo(),
          const SizedBox(width: 8),
          _MenuDocente(docente: d),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: Container(height: 4, color: AppColors.naranja),
        ),
      ),
      drawer: amplio
          ? null
          : NavigationDrawer(
              selectedIndex: indice,
              onDestinationSelected: (i) {
                Navigator.pop(context);
                _irA(secciones[i]);
              },
              children: [
                _CabeceraDocente(docente: d),
                for (final s in secciones)
                  NavigationDrawerDestination(
                    icon: Icon(s.icono),
                    selectedIcon: Icon(s.iconoActivo),
                    label: Text(s.titulo),
                  ),
              ],
            ),
      body: amplio
          ? Row(
              children: [
                LayoutBuilder(
                  builder: (context, restricciones) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: restricciones.maxHeight),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          extended: extendido,
                          labelType: extendido
                              ? NavigationRailLabelType.none
                              : NavigationRailLabelType.all,
                          selectedIndex: indice,
                          onDestinationSelected: (i) => _irA(secciones[i]),
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: CircleAvatar(
                              backgroundColor: AppColors.naranja,
                              foregroundColor: Colors.white,
                              child: Text(d.inicialesCortas),
                            ),
                          ),
                          destinations: [
                            for (final s in secciones)
                              NavigationRailDestination(
                                icon: Icon(s.icono),
                                selectedIcon: Icon(s.iconoActivo),
                                label: Text(s.titulo),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _contenido()),
              ],
            )
          : _contenido(),
    );
  }
}

class _CabeceraDocente extends StatelessWidget {
  const _CabeceraDocente({required this.docente});

  final Docente docente;

  @override
  Widget build(BuildContext context) {
    final carrera = context.read<AppController>().carreraDocente;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.azulMarino, AppColors.azul]),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.naranja,
            foregroundColor: Colors.white,
            child: Text(docente.inicialesCortas),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(docente.nombreCompleto,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                if (carrera != null)
                  Text(carrera.siglas,
                      style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuDocente extends StatelessWidget {
  const _MenuDocente({required this.docente});

  final Docente docente;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final carrera = c.carreraDocente;
    final enClase = c.sesionAbierta != null;
    return PopupMenuButton<String>(
      tooltip: 'Mi sesión',
      onSelected: (v) {
        switch (v) {
          case 'salida':
            c.registrarSalida();
          case 'cerrar':
            c.cerrarSesion();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(docente.nombreCompleto,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.tinta)),
              if (carrera != null)
                Text(carrera.nombre,
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.gris)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'salida',
          enabled: enClase,
          child: const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout, color: AppColors.naranja),
            title: Text('Registrar salida del laboratorio'),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'cerrar',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.power_settings_new),
            title: Text('Cerrar sesión'),
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: CircleAvatar(
          backgroundColor: AppColors.naranja,
          foregroundColor: Colors.white,
          child: Text(docente.inicialesCortas),
        ),
      ),
    );
  }
}
