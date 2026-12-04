import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/data/user.dart';
import '../../auth/state/auth_state.dart';
import '../../cart/state/cart_state.dart';
import '../../orders/data/orders_service.dart';
import '../../orders/presentation/order_history_list.dart';

/// Perfil de la persona usuaria con su historial de compras (CA-17).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthState authState = context.watch<AuthState>();
    final OrdersService ordersService = context.read<OrdersService>();
    final AppUser? user = authState.user;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primarySoft,
                    child: Text(
                      user?.inicial ?? '?',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          user?.nombre.isNotEmpty == true
                              ? user!.nombre
                              : 'Invitado',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email.isNotEmpty == true ? user!.email : '—',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            user?.rolLabel ?? 'Cliente',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Historial de compras', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            OrderHistoryList(ordersService: ordersService, shrinkWrap: true),
            const SizedBox(height: 24),
            Text('Cuenta', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: authState.isLoading
                  ? null
                  : () => showDialog<bool>(
                      context: context,
                      builder: (BuildContext context) =>
                          const _DeleteAccountDialog(),
                    ),
              icon: const Icon(Icons.delete_forever_outlined, size: 18),
              label: const Text('Eliminar mi cuenta'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(
                  color: AppColors.danger.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.button),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: authState.isLoading
                  ? null
                  : () {
                      context.read<CartState>().clear();
                      context.read<AuthState>().logout();
                    },
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Cerrar sesión'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.button),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'PaperControl Móvil · Versión 1.0.0',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Diálogo de confirmación con contraseña para eliminar la propia cuenta.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final TextEditingController _passwordController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String password = _passwordController.text;
    if (password.isEmpty) {
      setState(() => _error = 'Ingresa tu contraseña actual.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final AuthState authState = context.read<AuthState>();
    final bool eliminada = await authState.eliminarCuenta(password: password);
    if (!mounted) return;

    if (!eliminada) {
      setState(() {
        _submitting = false;
        _error = authState.errorMessage ?? 'No se pudo eliminar la cuenta.';
      });
      return;
    }

    context.read<CartState>().clear();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('¿Eliminar tu cuenta?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Se desactivará tu cuenta y se borrarán tus datos personales. '
              'Tus pedidos quedarán registrados de forma anónima. '
              'Esta acción no se puede deshacer.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              enabled: !_submitting,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Contraseña actual',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              onSubmitted: (_) => _submitting ? null : _submit(),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Eliminar cuenta'),
        ),
      ],
    );
  }
}
