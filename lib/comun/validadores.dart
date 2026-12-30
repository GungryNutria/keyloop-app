/// Reglas de la contraseña (REQ-R21): 8 o más caracteres y al menos un número.
({bool largo, bool numero}) reglasContrasena(String c) =>
    (largo: c.length >= 8, numero: c.contains(RegExp(r'\d')));
