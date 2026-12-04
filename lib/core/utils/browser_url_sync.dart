import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Sincroniza la URL del navegador de forma segura cuando hay un [GoRouter] activo.
class BrowserUrlSync {
  BrowserUrlSync._();

  static void replace(BuildContext context, String location) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final currentUri = router.routeInformationProvider.value.uri;
    if (currentUri.toString() == location) return;
    router.replace(location);
  }
}
