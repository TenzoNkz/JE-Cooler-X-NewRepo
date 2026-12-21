import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/ble/flutter_blue_plus_transport.dart';
import 'data/ble/je_ble_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = JeBleRepository(transport: FlutterBluePlusTransport());
  runApp(JeCoolerApp(controller: buildDefaultController(repository: repository)));
}
