import 'package:flutter/widgets.dart';
import 'package:we_can/app/bootstrap.dart';
import 'package:we_can/core/config/app_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  bootstrap(AppConfig.fromEnvironment());
}
