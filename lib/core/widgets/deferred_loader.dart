import 'package:flutter/material.dart';

/// Cargador diferido para módulos pesados en Web (`deferred as`), cacheando
/// el [Future] de `loadLibrary()` para evitar múltiples disparos en rebuilds.
class DeferredWidgetLoader extends StatefulWidget {
  final Future<void> Function() loadLibrary;
  final WidgetBuilder builder;

  const DeferredWidgetLoader({
    super.key,
    required this.loadLibrary,
    required this.builder,
  });

  @override
  State<DeferredWidgetLoader> createState() => _DeferredWidgetLoaderState();
}

class _DeferredWidgetLoaderState extends State<DeferredWidgetLoader> {
  late final Future<void> _loadFuture = widget.loadLibrary();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(title: const Text('Error de carga')),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No se pudo cargar el módulo: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }
          return widget.builder(context);
        }
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
