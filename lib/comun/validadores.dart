/// Validación local del correo (REQ-R4, P-OPC-8): un solo `@`, sin espacios y un
/// dominio con punto (`maria@ejemplo` no vale). La API vuelve a validar.
bool correoValido(String texto) {
  final t = texto.trim();
  return RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$').hasMatch(t);
}

/// Reglas de la contraseña (REQ-R21): 8 o más caracteres y al menos un número.
({bool largo, bool numero}) reglasContrasena(String c) =>
    (largo: c.length >= 8, numero: c.contains(RegExp(r'\d')));
