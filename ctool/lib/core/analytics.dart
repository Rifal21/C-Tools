import 'package:flutter/foundation.dart';

/// CORE-09. Event names and properties follow PRD 14.2. Nothing here may carry file names,
/// contents or passwords, and nothing is delivered before the user opts in.
class Analytics {
  Analytics({this.sink});

  /// Plug Firebase, PostHog or similar in here.
  final void Function(String event, Map<String, Object> props)? sink;
  bool allowed = false;

  void log(String event, [Map<String, Object> props = const {}]) {
    if (kDebugMode) debugPrint('[event] $event $props');
    if (allowed) sink?.call(event, props);
  }

  void crash(Object error, StackTrace? stack) {
    if (kDebugMode) debugPrint('[crash] $error\n$stack');
    if (allowed) sink?.call('crash', {'type': error.runtimeType.toString()});
  }

  static String sizeBucket(int bytes) {
    final mb = bytes / (1024 * 1024);
    if (mb < 1) return '<1MB';
    if (mb < 5) return '1-5MB';
    if (mb < 20) return '5-20MB';
    if (mb < 100) return '20-100MB';
    return '>100MB';
  }
}
