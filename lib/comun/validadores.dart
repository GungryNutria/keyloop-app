/// Reglas de la contraseña (REQ-R21): de 8 a 128 caracteres y al menos un número.
({bool largo, bool numero}) reglasContrasena(String c) => (
  largo: c.length >= 8 && c.length <= 128,
  numero: c.contains(RegExp(r'\d')),
);
