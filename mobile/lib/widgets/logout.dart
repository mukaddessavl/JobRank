import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import 'dialogs.dart';

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Çıkış yap',
    icon: const Icon(Icons.logout),
    onPressed: () async {
      final confirmed = await confirm(
        context,
        title: 'Çıkış yapılsın mı?',
        message: 'Puanların hesabında kalır.',
        action: 'Çıkış yap',
      );
      if (confirmed) await api.logout();
    },
  );
}
