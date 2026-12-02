import 'dart:js_interop';

@JS('matchMedia')
external _MediaQueryList _matchMedia(String query);

extension type _MediaQueryList(JSObject _) implements JSObject {
  external bool get matches;
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
}

void Function() watchBrowserMotion(void Function(bool) onChanged) {
  final preference = _matchMedia('(prefers-reduced-motion: reduce)');
  final listener = ((JSObject _) => onChanged(preference.matches)).toJS;
  preference.addEventListener('change', listener);
  onChanged(preference.matches);
  return () => preference.removeEventListener('change', listener);
}
