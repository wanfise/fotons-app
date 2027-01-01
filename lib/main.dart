import 'package:flutter/material.dart';

import 'src/app.dart';
import 'src/config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.carregar();
  runApp(const FotonsApp());
}
