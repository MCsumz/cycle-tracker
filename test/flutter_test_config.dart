import 'dart:async';

import 'package:cycle_tracker/widgets/motion.dart';

/// Dauerbewegungen aus, sonst endet kein pumpAndSettle.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  standingMotion = false;
  await testMain();
}
