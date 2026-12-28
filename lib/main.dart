import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import 'app/app_model.dart';
import 'app/widget_sync.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final model = await AppModel.load();
  WidgetSync(model).push();
  runApp(AlmanacApp(model: model));
  model.refresh();
}

class AlmanacApp extends StatelessWidget {
  const AlmanacApp({super.key, required this.model});

  final AppModel model;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      model: model,
      child: const UiApp(
        title: 'Panchang',
        accent: Color(0xFFC2410C),
        home: HomeScreen(),
      ),
    );
  }
}
