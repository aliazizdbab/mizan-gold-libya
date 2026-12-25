import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'ui/core/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initialize();
  runApp(MizanGoldApp(controller: controller));
}
