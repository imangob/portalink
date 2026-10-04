import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';

/// Apartados de la interfaz del docente.
enum Seccion {
  inicio('Inicio', Icons.home_outlined, Icons.home),
  reservar('Elegir horario', Icons.edit_calendar_outlined, Icons.edit_calendar),
  horario('Horario (AF-RG-01)', Icons.calendar_view_week_outlined,
      Icons.calendar_view_week),
  registro('Registro semanal (AF-RG-02)', Icons.fact_check_outlined,
      Icons.fact_check),
  estudiantado('Estudiantado', Icons.groups_outlined, Icons.groups),
  documentos('Documentos', Icons.folder_outlined, Icons.folder),
  pruebas('Pruebas', Icons.science_outlined, Icons.science);

  const Seccion(this.titulo, this.icono, this.iconoActivo);

  final String titulo;
  final IconData icono;
  final IconData iconoActivo;

  static List<Seccion> get visibles => [
        for (final s in values)
          if (s != Seccion.pruebas || AppConfig.modoPruebas) s,
      ];
}
