int _contador = 0;

/// Id local único. Cuando exista la base de datos, el id lo dará ella.
String nuevoId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
    '${(_contador++).toRadixString(36)}';
