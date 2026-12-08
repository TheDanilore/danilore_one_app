import 'package:go_router/go_router.dart';

/// Ayudante centralizado para resolver títulos y migas de pan automáticas
/// a partir de la ruta actual de GoRouter.
class AdminShellHelper {
  static const Map<String, String> breadcrumbMap = {
    '/purchase-orders/form': 'Inicio  ›  Órdenes de Compra  ›  Nueva Orden',
    '/purchase-orders': 'Inicio  ›  Órdenes de Compra',
    '/inventory-entries/form':
        'Inicio  ›  Entradas de Inventario  ›  Nueva Entrada',
    '/inventory-entries': 'Inicio  ›  Entradas de Inventario',
    '/inventory-exits/form':
        'Inicio  ›  Salidas de Inventario  ›  Nueva Salida',
    '/inventory-exits': 'Inicio  ›  Salidas de Inventario',
    '/products/product-form': 'Inicio  ›  Productos  ›  Formulario',
    '/products': 'Inicio  ›  Productos',
    '/catalog': 'Inicio  ›  Catálogo',
    '/': 'Inicio  ›  Dashboard',
    '/users/form': 'Inicio  ›  Usuarios  ›  Formulario Usuario',
    '/users': 'Inicio  ›  Usuarios',
    '/roles': 'Inicio  ›  Roles y Permisos',
    '/customer-credit-movements':
        'Inicio  ›  Créditos Clientes  ›  Movimientos',
    '/customer-credits': 'Inicio  ›  Créditos Clientes',
    '/customers/customer-detail': 'Inicio  ›  Clientes  ›  Detalle',
    '/customers': 'Inicio  ›  Clientes',
    '/supplier-credit-movements':
        'Inicio  ›  Créditos Proveedores  ›  Movimientos',
    '/supplier-credits': 'Inicio  ›  Créditos Proveedores',
    '/suppliers': 'Inicio  ›  Proveedores',
    '/orders': 'Inicio  ›  Pedidos',
    '/kardex': 'Inicio  ›  Kardex',
    '/financial-accounts': 'Inicio  ›  Cuentas Financieras',
    '/categories': 'Inicio  ›  Categorías',
    '/brands': 'Inicio  ›  Marcas',
    '/warehouses': 'Inicio  ›  Almacenes',
    '/attributes': 'Inicio  ›  Atributos',
    '/active-ingredients': 'Inicio  ›  Ingredientes Activos',
    '/business-info': 'Inicio  ›  Información de la Empresa',
    '/points-settings': 'Inicio  ›  Ajustes de Puntos',
    '/inventory': 'Inicio  ›  Inventario',
    '/dashboard': 'Inicio  ›  Dashboard',
    '/all-cash-shifts': 'Inicio  ›  Caja POS  ›  Historial de Turnos',
    '/profile': 'Inicio  ›  Mi Perfil',
  };

  static const Map<String, String> titleMap = {
    '/purchase-orders/form': 'Nueva Orden de Compra',
    '/purchase-orders': 'Órdenes de Compra',
    '/inventory-entries/form': 'Nueva Entrada de Inventario',
    '/inventory-entries': 'Entradas de Inventario',
    '/inventory-exits/form': 'Nueva Salida de Inventario',
    '/inventory-exits': 'Salidas de Inventario',
    '/products/product-form': 'Formulario de Producto',
    '/products': 'Catálogo de Productos',
    '/catalog': 'Catálogo de Productos',
    '/': 'Dashboard General',
    '/users/form': 'Formulario de Usuario',
    '/users': 'Gestión de Usuarios',
    '/roles': 'Roles y Permisos Granulares',
    '/customer-credit-movements': 'Movimientos de Crédito Clientes',
    '/customer-credits': 'Créditos de Clientes',
    '/customers/customer-detail': 'Detalle de Cliente',
    '/customers': 'Directorio de Clientes',
    '/supplier-credit-movements': 'Movimientos de Crédito Proveedores',
    '/supplier-credits': 'Créditos de Proveedores',
    '/suppliers': 'Directorio de Proveedores',
    '/orders': 'Gestión de Pedidos',
    '/kardex': 'Kardex de Inventario',
    '/financial-accounts': 'Cuentas Financieras',
    '/categories': 'Categorías de Productos',
    '/brands': 'Marcas de Productos',
    '/warehouses': 'Gestión de Almacenes',
    '/attributes': 'Atributos de Producto',
    '/active-ingredients': 'Ingredientes Activos',
    '/business-info': 'Información de la Empresa',
    '/points-settings': 'Ajustes de Fidelización',
    '/inventory': 'Stock e Inventario',
    '/dashboard': 'Dashboard General',
    '/all-cash-shifts': 'Historial de Turnos de Caja',
    '/profile': 'Mi Perfil',
  };

  static String resolveBreadcrumb(String path) {
    if (path.isEmpty || path == '/') return '';
    for (final entry in breadcrumbMap.entries) {
      if (entry.key == '/') continue;
      if (path == entry.key || path.startsWith('${entry.key}/')) {
        return entry.value;
      }
    }
    return '';
  }

  static String resolveTitle(String path) {
    if (path.isEmpty || path == '/') return 'Dashboard General';
    for (final entry in titleMap.entries) {
      if (entry.key == '/') continue;
      if (path == entry.key || path.startsWith('${entry.key}/')) {
        return entry.value;
      }
    }
    return '';
  }

  /// Resuelve la ruta activa real del router, incluyendo navegaciones
  /// imperativas mediante `context.push(...)` ([ImperativeRouteMatch]).
  static String resolvePathFromConfiguration(RouteMatchList? config) {
    if (config == null) return '';
    final last = config.lastOrNull;
    if (last is ImperativeRouteMatch) {
      return last.matches.uri.path;
    }
    return config.uri.path;
  }

  static String resolveCurrentPath(GoRouter? router) {
    if (router == null) return '';
    return resolvePathFromConfiguration(
      router.routerDelegate.currentConfiguration,
    );
  }
}
