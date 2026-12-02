/// Persona autenticada en PaperControl.
class AppUser {
  const AppUser({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rol,
  });

  final int id;
  final String nombre;
  final String email;
  final String rol;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: (json['nombre'] ?? json['full_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      rol: (json['rol'] ?? 'cliente').toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'nombre': nombre,
    'email': email,
    'rol': rol,
  };

  bool get isAdmin => rol == 'administrador';
  bool get isVendedor => rol == 'vendedor';
  bool get isCliente => rol == 'cliente';

  String get rolLabel => switch (rol) {
    'administrador' => 'Administrador',
    'vendedor' => 'Vendedor',
    _ => 'Cliente',
  };

  String get inicial {
    final String limpio = nombre.trim();
    return limpio.isEmpty ? '?' : limpio.substring(0, 1).toUpperCase();
  }
}
