import '../../core/utils/extensiones.dart';
import '../../models/carrera.dart';
import '../../models/cuatrimestre.dart';
import '../../models/docente.dart';
import '../../models/laboratorio.dart';
import '../seed/datos_semilla.dart';

/// Carreras, laboratorios, docentes y cuatrimestre.
/// TODO(BD): crear CatalogoRepositoryRemoto que lea de la base de datos.
abstract class CatalogoRepository {
  List<Carrera> get carreras;
  List<Laboratorio> get laboratorios;
  List<Docente> get docentes;
  Cuatrimestre get cuatrimestreActual;

  Carrera? carrera(String id);
  Laboratorio? laboratorio(String id);
  Docente? docente(String id);
  Docente? docentePorUsuario(String usuario);
  Docente? docentePorRfid(String uid);
  Laboratorio? laboratorioPorLector(String lectorId);
  List<Laboratorio> laboratoriosDeCarrera(String carreraId);
}

class CatalogoRepositoryLocal implements CatalogoRepository {
  @override
  List<Carrera> get carreras => DatosSemilla.carreras;
  @override
  List<Laboratorio> get laboratorios => DatosSemilla.laboratorios;
  @override
  List<Docente> get docentes => DatosSemilla.docentes;
  @override
  Cuatrimestre get cuatrimestreActual => DatosSemilla.cuatrimestre;

  @override
  Carrera? carrera(String id) => carreras.primeroDonde((c) => c.id == id);
  @override
  Laboratorio? laboratorio(String id) =>
      laboratorios.primeroDonde((l) => l.id == id);
  @override
  Docente? docente(String id) => docentes.primeroDonde((d) => d.id == id);
  @override
  Docente? docentePorUsuario(String usuario) =>
      docentes.primeroDonde((d) => d.usuario == usuario.trim());
  @override
  Docente? docentePorRfid(String uid) => docentes.primeroDonde(
      (d) => d.rfidUid.toUpperCase() == uid.trim().toUpperCase());
  @override
  Laboratorio? laboratorioPorLector(String lectorId) =>
      laboratorios.primeroDonde((l) => l.lectorId == lectorId);
  @override
  List<Laboratorio> laboratoriosDeCarrera(String carreraId) =>
      laboratorios.where((l) => l.carreraId == carreraId).toList();
}
