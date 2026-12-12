import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tsacdop_fork/feature/settings/model/preference.dart';
import 'package:tsacdop_fork/feature/settings/state/key_value_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'incomplete and malformed legacy player state uses safe defaults',
    () async {
      SharedPreferences.setMockInitialValues({
        'short': <String>['playlist'],
        'invalid': <String>['playlist', 'bad', 'not-a-number'],
        'valid': <String>['playlist', '2', '1500'],
      });
      final storage = KeyValueStorage();
      expect(await storage.getPlayerState('short'), ('playlist', 0, 0));
      expect(await storage.getPlayerState('invalid'), ('playlist', 0, 0));
      expect(await storage.getPlayerState('valid'), ('playlist', 2, 1500));
      expect(await storage.getPlayerState('missing'), ('', 0, 0));
      expect(await const KeyValueStorageUnconverted('short').getPlayerState(), (
        'playlist',
        0,
        0,
      ));
    },
  );
}
