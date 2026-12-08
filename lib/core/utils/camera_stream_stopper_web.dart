import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

/// En Flutter Web, recorre todos los elementos de video en el DOM y Shadow DOM
/// (incluyendo el shadowRoot de CanvasKit/SkWasm) y detiene físicamente todos
/// los tracks de cámara activos (`MediaStreamTrack.stop()`).
void stopAllWebCameraStreams() {
  _performStop();
  Timer(const Duration(milliseconds: 150), _performStop);
  Timer(const Duration(milliseconds: 400), _performStop);
}

void _performStop() {
  try {
    final doc = web.window.document;
    _traverseDocumentOrShadow(doc);
  } catch (_) {}
}

void _traverseDocumentOrShadow(web.Node root) {
  try {
    if (root.isA<web.HTMLVideoElement>()) {
      _killVideoElement(root as web.HTMLVideoElement);
    }

    if (root.isA<web.Document>()) {
      final d = root as web.Document;
      _stopVideosFromList(d.querySelectorAll('video'));
      _traverseShadowRoots(d.querySelectorAll('*'));
    } else if (root.isA<web.ShadowRoot>()) {
      final s = root as web.ShadowRoot;
      _stopVideosFromList(s.querySelectorAll('video'));
      _traverseShadowRoots(s.querySelectorAll('*'));
    } else if (root.isA<web.Element>()) {
      final el = root as web.Element;
      _stopVideosFromList(el.querySelectorAll('video'));
      _traverseShadowRoots(el.querySelectorAll('*'));
    }
  } catch (_) {}
}

void _stopVideosFromList(web.NodeList videos) {
  for (var i = 0; i < videos.length; i++) {
    final node = videos.item(i);
    if (node != null && node.isA<web.HTMLVideoElement>()) {
      _killVideoElement(node as web.HTMLVideoElement);
    }
  }
}

void _traverseShadowRoots(web.NodeList elements) {
  for (var i = 0; i < elements.length; i++) {
    final node = elements.item(i);
    if (node != null && node.isA<web.Element>()) {
      final shadow = (node as web.Element).shadowRoot;
      if (shadow != null) {
        _traverseDocumentOrShadow(shadow);
      }
    }
  }
}

void _killVideoElement(web.HTMLVideoElement video) {
  try {
    final srcObj = video.srcObject;
    if (srcObj != null && srcObj.isA<web.MediaStream>()) {
      final stream = srcObj as web.MediaStream;
      final tracks = stream.getTracks().toDart;
      for (final track in tracks) {
        try {
          track.stop();
        } catch (_) {}
      }
      video.srcObject = null;
    }
    video.pause();
  } catch (_) {}
}
