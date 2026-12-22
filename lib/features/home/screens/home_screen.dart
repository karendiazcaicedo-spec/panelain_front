import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/status_badges.dart';
import '../../auth/models/usuario.dart';
import '../../auth/screens/login_screen.dart';
import '../../auth/screens/usuarios_screen.dart';
import '../../inventario/screens/inventario_screen.dart';
import '../../panelas/screens/panelas_screen.dart';
import '../../produccion/screens/produccion_list_screen.dart';

class _HomeTab {
  const _HomeTab({
    required this.title,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
  });

  final String title;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;
}

/// Contenedor principal con navegación dinámica según el rol del usuario.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  List<_HomeTab> _buildTabs(Usuario usuario) {
    final rol = usuario.rol;
    return [
      _HomeTab(
        title: 'Catálogo de Panelas',
        label: 'Panelas',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory_2_rounded,
        builder: (_) => const PanelasScreen(),
      ),
      if (rol.canAccessProduccion)
        _HomeTab(
          title: 'Producción',
          label: 'Producción',
          icon: Icons.factory_outlined,
          selectedIcon: Icons.factory_rounded,
          builder: (_) => const ProduccionListScreen(),
        ),
      if (rol.canAccessInventario)
        _HomeTab(
          title: 'Inventario',
          label: 'Inventario',
          icon: Icons.warehouse_outlined,
          selectedIcon: Icons.warehouse_rounded,
          builder: (_) => const InventarioScreen(),
        ),
      if (rol.canManageUsers)
        _HomeTab(
          title: 'Usuarios y Roles',
          label: 'Usuarios',
          icon: Icons.group_outlined,
          selectedIcon: Icons.group_rounded,
          builder: (_) => const UsuariosScreen(),
        ),
    ];
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Cerrar sesión',
      content:
          'Se cerrará tu sesión en el servidor y se eliminará el token guardado en este dispositivo.',
      confirmLabel: 'Cerrar sesión',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    await AppScope.of(context).sessionController.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _openProfileSheet(Usuario usuario) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ProfileSheet(
        onLogout: () {
          Navigator.of(context).pop();
          _confirmLogout();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionController = AppScope.of(context).sessionController;

    return ListenableBuilder(
      listenable: sessionController,
      builder: (context, _) {
        final usuario = sessionController.currentUser;
        if (usuario == null) {
          return const LoginScreen();
        }

        final tabs = _buildTabs(usuario);
        final safeIndex = _selectedIndex.clamp(0, tabs.length - 1);
        final currentTab = tabs[safeIndex];

        return Scaffold(
          appBar: AppBar(
            title: Text(currentTab.title),
            actions: [
              IconButton(
                tooltip: 'Mi perfil',
                onPressed: () => _openProfileSheet(usuario),
                icon: const Icon(Icons.account_circle_outlined),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          body: KeyedSubtree(
            key: ValueKey('${usuario.rol.apiValue}-$safeIndex'),
            child: currentTab.builder(context),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: safeIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: tabs
                .map(
                  (tab) => NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selectedIcon),
                    label: tab.label,
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet({required this.onLogout});

  final VoidCallback onLogout;

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  bool _isRefreshing = false;
  bool _isCheckingHealth = false;

  Future<void> _refreshProfile() async {
    setState(() => _isRefreshing = true);
    try {
      await AppScope.of(context).sessionController.refreshProfile();
      if (!mounted) return;
      showSuccessSnackBar(context, 'Perfil actualizado desde /auth/me.');
    } on ApiException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _checkHealth() async {
    setState(() => _isCheckingHealth = true);
    try {
      final status = await AppScope.of(context).healthService.checkHealth();
      if (!mounted) return;
      if (status.isHealthy) {
        showSuccessSnackBar(
          context,
          '${status.app}: API ${status.status} · BD ${status.database}',
        );
      } else {
        showErrorSnackBar(
          context,
          'Estado incompleto: API ${status.status} · BD ${status.database}',
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showErrorSnackBar(context, e.message);
    } finally {
      if (mounted) {
        setState(() => _isCheckingHealth = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = AppScope.of(context).sessionController.currentUser;
    if (usuario == null) return const SizedBox.shrink();

    final rol = usuario.rol;
    final permissions = [
      ('Ver catálogo de panelas', rol.canViewPanelas),
      ('Crear, editar y desactivar panelas', rol.canManagePanelas),
      ('Registrar y consultar producción', rol.canAccessProduccion),
      ('Ver inventario y movimientos', rol.canAccessInventario),
      ('Ajustes manuales de inventario', rol.canCreateAjuste),
      ('Gestionar usuarios y roles', rol.canManageUsers),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.14),
                  child: Text(
                    usuario.nombre.isNotEmpty
                        ? usuario.nombre[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        usuario.nombre,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        usuario.correo,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 6),
                      RoleBadge(rol: rol),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            Text(
              'Permisos habilitados para tu rol',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...permissions.map(
              (perm) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(
                      perm.$2
                          ? Icons.check_circle_rounded
                          : Icons.cancel_outlined,
                      size: 18,
                      color: perm.$2
                          ? const Color(0xFF2E6B3E)
                          : Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        perm.$1,
                        style: TextStyle(
                          color: perm.$2
                              ? Theme.of(context).colorScheme.onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isRefreshing ? null : _refreshProfile,
                    icon: _isRefreshing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Actualizar perfil'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isCheckingHealth ? null : _checkHealth,
                    icon: _isCheckingHealth
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.monitor_heart_outlined, size: 18),
                    label: const Text('Servidor'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
                minimumSize: const Size.fromHeight(46),
              ),
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
