{{flutter_js}}
{{flutter_build_config}}

(function () {
  function withVersion(path, v) {
    if (!path || !v || path.indexOf('?') !== -1) return path;
    return path + '?v=' + v;
  }

  var wasmHashes =
    (_flutter &&
      _flutter.buildConfig &&
      _flutter.buildConfig.wasmHashes) ||
    {};
  var versionToken = (wasmHashes['main.dart.wasm'] || '').slice(0, 12);
  var builds =
    (_flutter && _flutter.buildConfig && _flutter.buildConfig.builds) || [];

  if (versionToken) {
    for (var i = 0; i < builds.length; i++) {
      var b = builds[i];
      if (b.mainWasmPath) {
        b.mainWasmPath = withVersion(b.mainWasmPath, versionToken);
      }
      if (b.jsSupportRuntimePath) {
        b.jsSupportRuntimePath = withVersion(
          b.jsSupportRuntimePath,
          versionToken
        );
      }
      if (b.mainJsPath) {
        b.mainJsPath = withVersion(b.mainJsPath, versionToken);
      }
    }
  }

  async function cleanupLegacyServiceWorkers() {
    try {
      if (
        'serviceWorker' in navigator &&
        navigator.serviceWorker.getRegistrations
      ) {
        var regs = await navigator.serviceWorker.getRegistrations();
        await Promise.all(
          regs.map(function (reg) {
            return reg.unregister().catch(function () {
              return false;
            });
          })
        );
      }
      if ('caches' in window && caches.keys) {
        var keys = await caches.keys();
        await Promise.all(
          keys
            .filter(function (k) {
              return k.indexOf('flutter-') === 0;
            })
            .map(function (k) {
              return caches.delete(k).catch(function () {
                return false;
              });
            })
        );
      }
    } catch (_) {
      // No bloquear el arranque si el navegador restringe CacheStorage o SW.
    }
  }

  var cleanupWithTimeout = Promise.race([
    cleanupLegacyServiceWorkers(),
    new Promise(function (resolve) {
      setTimeout(resolve, 1500);
    })
  ]);

  cleanupWithTimeout
    .then(function () {
      return _flutter.loader.load({
        onEntrypointLoaded: async function (engineInitializer) {
          var appRunner = await engineInitializer.initializeEngine();
          await appRunner.runApp();
        }
      });
    })
    .catch(function (err) {
      console.error('Error iniciando Danilore One Web:', err);
      if (typeof window.__daniloreShowBootError === 'function') {
        window.__daniloreShowBootError(
          err && err.message ? err.message : String(err)
        );
      }
    });
})();
