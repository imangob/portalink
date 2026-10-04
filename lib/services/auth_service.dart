import '../data/repositories/catalogo_repository.dart';
import '../models/docente.dart';

class AuthService {
  AuthService(this._catalogo);

  final CatalogoRepository _catalogo;

  /// TODO(BD): validar contra la base de datos con contraseña hasheada.
  Docente? conCredenciales(String usuario, String contrasena) {
    final d = _catalogo.docentePorUsuario(usuario);
    if (d == null || d.contrasena != contrasena.trim()) return null;
    return d;
  }

  Docente? conRfid(String uid) => _catalogo.docentePorRfid(uid);
}
