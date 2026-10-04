extension PrimeroDonde<T> on Iterable<T> {
  T? primeroDonde(bool Function(T) prueba) {
    for (final e in this) {
      if (prueba(e)) return e;
    }
    return null;
  }
}
