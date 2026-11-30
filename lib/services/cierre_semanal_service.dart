import 'package:flutter/foundation.dart';

import '../core/services/reloj.dart';
import '../data/local/almacen_local.dart';
import '../data/repositories/catalogo_repository.dart';
import '../models/documento_generado.dart';
import 'documentos_service.dart';

/// Al terminar cada semana (viernes 18:00) genera el AF-RG-02 de cada
/// laboratorio con las casillas vacías tachadas y lo manda al servidor.
/// Al terminar la semana 15 genera el AF-RG-01 final de cada laboratorio.
/// Si la app estuvo apagada, se pone al corriente al abrirla.
class CierreSemanalService {
  CierreSemanalService({
    required this.catalogo,
    required this.documentos,
    required this.almacen,
    required this.reloj,
  });

  final CatalogoRepository catalogo;
  final DocumentosService documentos;
  final AlmacenLocal almacen;
  final Reloj reloj;
  bool _trabajando = false;

  Future<List<DocumentoGenerado>> revisar() async {
    if (_trabajando) return const [];
    _trabajando = true;
    final generados = <DocumentoGenerado>[];
    try {
      final c = catalogo.cuatrimestreActual;
      final ahora = reloj.ahora();
      // En web no se descargan en automático para no llenar el navegador.
      const descargar = !kIsWeb;

      for (var semana = 1; semana <= c.semanas; semana++) {
        if (!ahora.isAfter(c.cierreSemana(semana))) break;
        for (final lab in catalogo.laboratorios) {
          final clave = 'af02_${c.id}_${lab.id}_$semana';
          if (almacen.leerBandera(clave)) continue;
          generados.add(
              await documentos.publicarAfRg02(lab, semana, descargar: descargar));
          await almacen.fijarBandera(clave, true);
        }
      }

      if (c.terminado(ahora)) {
        final clave = 'af01_final_${c.id}';
        if (!almacen.leerBandera(clave)) {
          for (final lab in catalogo.laboratorios) {
            generados
                .add(await documentos.publicarAfRg01(lab, descargar: descargar));
          }
          await almacen.fijarBandera(clave, true);
        }
      }
    } finally {
      _trabajando = false;
    }
    return generados;
  }
}
