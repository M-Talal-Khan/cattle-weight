import 'dart:js_interop';

@JS('document')
external _JSDocument get _document;

extension type _JSDocument._(JSObject _) implements JSObject {
  external _JSBody? get body;
  external _JSAnchorElement createElement(String tagName);
}

extension type _JSBody._(JSObject _) implements JSObject {
  external void appendChild(JSObject node);
  external void removeChild(JSObject node);
}

extension type _JSAnchorElement._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external set rel(String value);
  external set target(String value);
  external void click();
}

/// Triggers a native browser file download for the standalone Android `.apk`.
bool triggerBrowserApkDownload({
  required String url,
  String fileName = 'KiloMoo.apk',
}) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  final anchor = _document.createElement('a')
    ..href = trimmed
    ..download = fileName
    ..rel = 'noopener';
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    anchor.target = '_blank';
  }
  final body = _document.body;
  body?.appendChild(anchor);
  anchor.click();
  body?.removeChild(anchor);
  return true;
}
