{{flutter_js}}
{{flutter_build_config}}

// Glyphs missing from the bundled fonts are never fetched from Google
// (visual-identity V11; REQ-FONT-5, REQ-FONT-6). The path holds no fonts
// on our own origin.
_flutter.loader.load({
  config: { fontFallbackBaseUrl: "/no-font-fallback/" },
});
