import 'package:material_ui/material_ui.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:line_icons/line_icons.dart';

import '../../../core/extension/extension_helper.dart';
import '../../../core/misc/locales.dart';
import 'data_backup.dart';
import 'history.dart';
import 'interface.dart';
import 'playback.dart';
import 'settings_widgets.dart';
import 'downloads.dart';
import 'syncing.dart';
import 'appearance.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SettingsPage(
      title: s.settings,
      sections: [
        SettingsSection(
          title: s.settingsPrefrence,
          items: [
            SettingsTile(
              title: s.settingsLookAndFeel,
              subtitle: s.settingsLookAndFeelDes,
              leading: Icon(LineIcons.adjust, color: context.primaryColor),
              onTap: (context) => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AppearanceSetting()),
              ),
            ),
            SettingsTile(
              title: s.settingsInterface,
              subtitle: s.settingsInterfaceDes,
              leading: Icon(LineIcons.stopCircle, color: Colors.blueAccent),
              onTap: (context) => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => InterfaceSetting()),
              ),
            ),
            SettingsTile(
              title: s.settingsPlayback,
              subtitle: s.settingsPlaybackDes,
              leading: Icon(LineIcons.playCircle, color: Colors.redAccent),
              onTap: (context) => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => PlaybackSetting()),
              ),
            ),
            SettingsTile(
              title: s.settingsSyncing,
              subtitle: s.settingsSyncingDes,
              leading: Icon(
                LineIcons.alternateCloudDownload,
                color: Colors.yellow[700],
              ),
              onTap: (context) => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SyncingSetting()),
              ),
            ),
            SettingsTile(
              title: s.settingsDownloads,
              subtitle: s.settingsDownloadsDes,
              leading: Icon(LineIcons.save, color: Colors.green[700]),
              onTap: (context) => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DownloadsSetting()),
              ),
            ),
            SettingsTile(
              title: s.settingsHistory,
              subtitle: s.settingsHistoryDes,
              leading: Icon(Icons.update, color: Colors.indigo[700]),
              onTap: (context) => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => PlayedHistory()),
              ),
            ),
            SettingsRadioSheetTile(
              title: s.settingsLanguage,
              selector: (_, settings) => settings.localeOverride,
              valueToString: (s, value) async => localeNameOf(value, s),
              getOptions: (_) async => supportedLocales,
              leading: Icon(LineIcons.language, color: Colors.purpleAccent),
              sheetBody: ListTile(
                onTap: "https://hosted.weblate.org/projects/tsacdop-fork/"
                    .launchUrl,
                contentPadding: const EdgeInsets.only(left: 20, right: 20),
                dense: true,
                title: Align(
                  alignment: Alignment.center,
                  child: Image(
                    image: AssetImage('assets/weblate.png'),
                    height: 40,
                  ),
                ),
                subtitle: Padding(
                  padding: .only(top: 8),
                  child: Text(
                    context.s.localizationWeblate,
                    textAlign: .center,
                  ),
                ),
              ),
            ),
            SettingsTile(
              title: s.settingsBackup,
              subtitle: s.settingsBackupDes,
              leading: Icon(LineIcons.codeFile, color: Colors.lightGreen[700]),
              onTap: (context) => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => DataBackup()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
