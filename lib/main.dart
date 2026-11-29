import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';

/// Cold-start order (PRD §8.6): error handlers first, then locale data, then the
/// app. Non-critical maintenance (trash retention sweep) is deferred so it can
/// never delay the first frame.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // A bundled font is only ship-safe with its license text registered here.
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/RobotoFlex-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(<String>['Roboto Flex'], license);
  });

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled error: $error\n$stack');
    return true;
  };

  await initializeDateFormatting();

  runApp(const ProviderScope(child: PageLogApp()));
}
