// Conditional export for fruit screen based on platform
export 'fruit_screen_web.dart' if (dart.library.io) 'fruit_screen_native.dart';
