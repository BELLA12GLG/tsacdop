import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:line_icons/line_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/extension/extension_helper.dart';
import '../../../core/misc/general_dialog.dart';
import '../../../core/misc/helpers.dart';
import '../../../core/service/database.dart';
import '../../podcast/widget/opml_helper.dart';
import '../state/tsacdop_settings.dart';
import 'settings_widgets.dart';

class DataBackup extends StatefulWidget {
  const DataBackup({super.key});

  @override
  State<DataBackup> createState() => _DataBackupState();
}

class _DataBackupState extends State<DataBackup> {
  final _opmlExportOptions = OpmlExportOptions(
    includeGroups: true,
    includePlainList: true,
  );
  final _prefCategories = {...PreferenceCategory.values};
  final _databaseCategories = {...DatabaseCategory.values};
  final _settingsPasswordController = TextEditingController();
  final _databasePasswordController = TextEditingController();
  String? _busyKey;

  @override
  void dispose() {
    _settingsPasswordController.dispose();
    _databasePasswordController.dispose();
    super.dispose();
  }

  Future<void> _runAction(String key, Future<void> Function() action) async {
    if (_busyKey != null) return;
    setState(() => _busyKey = key);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  String? get _settingsPassword => _settingsPasswordController.text.isNotEmpty
      ? _settingsPasswordController.text
      : null;

  String? get _databasePassword => _databasePasswordController.text.isNotEmpty
      ? _databasePasswordController.text
      : null;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SettingsPage(
      title: s.settingsBackup,
      sections: [
        SettingsSection(
          title: s.podcastList,
          items: [
            SettingsTile(
              title: s.opmlFile,
              body: _BackupActionBar(
                busyKey: _busyKey,
                actions: [
                  _BackupActionItem(
                    id: 'opml_save',
                    label: s.save,
                    icon: LineIcons.save,
                    color: Colors.green,
                    onPressed: () => _runAction('opml_save', () async {
                      final file = await exportOpml(
                        context,
                        _opmlExportOptions,
                      );
                      await saveExternalFile(file);
                    }),
                  ),
                  _BackupActionItem(
                    id: 'opml_share',
                    label: s.share,
                    icon: Icons.share_outlined,
                    color: Colors.blue,
                    onPressed: () => _runAction('opml_share', () async {
                      final file = await exportOpml(
                        context,
                        _opmlExportOptions,
                      );
                      await shareFile(file);
                    }),
                  ),
                  _BackupActionItem(
                    id: 'opml_import',
                    label: s.import,
                    icon: LineIcons.paperclip,
                    color: Colors.amber,
                    onPressed: () => _runAction('opml_import', () async {
                      final files = await FilePicker.pickFiles(
                        type: FileType.any,
                      );
                      final path = files.firstOrNull?.path;
                      if (path != null && context.mounted) {
                        importOpml(context, File(path));
                      }
                    }),
                  ),
                ],
              ),
            ),
            SettingsTile(
              title: s.settingsBackupCategories,
              subtitle: s.settingsBackupOPMLCategoriesDes,
              onTap: (ctx) {
                if (!ctx.mounted) return;
                showGeneralSheet(
                  ctx,
                  title: s.settingsBackupCategories,
                  child: StatefulBuilder(
                    builder: (context, setSheetState) => Column(
                      children: [
                        CheckboxListTile(
                          title: Text(
                            s.settingsBackupOPMLCategoriesPlainPodcasts,
                          ),
                          subtitle: Text(
                            s.settingsBackupOPMLCategoriesPlainPodcastsDes,
                          ),
                          enabled: _opmlExportOptions.includeGroups,
                          value: _opmlExportOptions.includePlainList,
                          onChanged: (value) => setSheetState(
                            () =>
                                _opmlExportOptions.includePlainList = value!,
                          ),
                        ),
                        CheckboxListTile(
                          title: Text(
                            s.settingsBackupOPMLCategoriesGroupedPodcasts,
                          ),
                          subtitle: Text(
                            s.settingsBackupOPMLCategoriesGroupedPodcastsDes,
                          ),
                          enabled: _opmlExportOptions.includePlainList,
                          value: _opmlExportOptions.includeGroups,
                          onChanged: (value) => setSheetState(
                            () => _opmlExportOptions.includeGroups = value!,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        SettingsSection(
          title: s.settings,
          items: [
            SettingsTile(
              title: s.settingsBackupFile,
              subtitle: s.settingsExportDes,
              body: _BackupActionBar(
                busyKey: _busyKey,
                actions: [
                  _BackupActionItem(
                    id: 'settings_save',
                    label: s.save,
                    icon: LineIcons.save,
                    color: Colors.green,
                    onPressed: () => _runAction('settings_save', () async {
                      final file = await datedSaveFile('settings', 'json');
                      if (context.mounted) {
                        await context.settingState.backup(
                          file,
                          _prefCategories,
                          _settingsPassword,
                        );
                        await saveExternalFile(file);
                      }
                    }),
                  ),
                  _BackupActionItem(
                    id: 'settings_share',
                    label: s.share,
                    icon: Icons.share_outlined,
                    color: Colors.blue,
                    onPressed: () => _runAction('settings_share', () async {
                      final file = await datedSaveFile('settings', 'json');
                      if (context.mounted) {
                        await context.settingState.backup(
                          file,
                          _prefCategories,
                          _settingsPassword,
                        );
                        await shareFile(file);
                      }
                    }),
                  ),
                  _BackupActionItem(
                    id: 'settings_import',
                    label: s.import,
                    icon: LineIcons.paperclip,
                    color: Colors.amber,
                    onPressed: () => _runAction('settings_import', () async {
                      final result = await showConfirmationDialog(
                        context,
                        description:
                            s.settingsBackupConfirmationSettingsOverwrite,
                        color: Colors.amber,
                      );
                      if (!result) return;
                      final files = await FilePicker.pickFiles(
                        type: FileType.any,
                      );
                      final path = files.firstOrNull?.path;
                      if (path != null && context.mounted) {
                        final ok = await context.settingState.restore(
                          File(path),
                          _prefCategories,
                          _settingsPassword,
                        );
                        await Fluttertoast.showToast(
                          msg: ok
                              ? s.toastBackupRestoreSuccess
                              : s.toastBackupRestoreFailure,
                          gravity: ToastGravity.BOTTOM,
                          toastLength: ok ? .LENGTH_LONG : .LENGTH_SHORT,
                        );
                      }
                    }),
                  ),
                  _BackupActionItem(
                    id: 'settings_reset',
                    label: s.settingsReset,
                    icon: Icons.restore,
                    color: Colors.red,
                    onPressed: () => _runAction('settings_reset', () async {
                      final result = await showConfirmationDialog(
                        context,
                        description: s.settingsBackupConfirmationSettingsReset,
                        color: Colors.red,
                      );
                      if (result && context.mounted) {
                        await context.settingState.reset(_prefCategories);
                        await Fluttertoast.showToast(
                          msg: s.toastResetSuccessful,
                          gravity: ToastGravity.BOTTOM,
                          toastLength: .LENGTH_LONG,
                        );
                      }
                    }),
                  ),
                ],
              ),
            ),
            SettingsTile(
              title: s.settingsBackupCategories,
              subtitle: s.settingsBackupCategoriesDes,
              onTap: (ctx) => _showPrefCategoriesSheet(ctx),
            ),
            SettingsTile(
              title: s.settingsBackupPassword,
              subtitle: s.settingsBackupPasswordDes,
              body: TextFormField(
                textAlign: .center,
                decoration: InputDecoration(
                  hintText: s.password,
                  isDense: true,
                  border: InputBorder.none,
                ),
                obscureText: true,
                controller: _settingsPasswordController,
              ),
            ),
          ],
        ),
        SettingsSection(
          title: s.settingsLegacy,
          items: [
            SettingsTile(
              title: s.settingsBackupLegacyFile,
              subtitle: s.settingsBackupLegacyFileDes,
              body: _BackupActionBar(
                busyKey: _busyKey,
                actions: [
                  _BackupActionItem(
                    id: 'legacy_import',
                    label: s.import,
                    icon: LineIcons.paperclip,
                    color: Colors.amber,
                    onPressed: () => _runAction('legacy_import', () async {
                      final result = await showConfirmationDialog(
                        context,
                        description:
                            s.settingsBackupConfirmationSettingsOverwrite,
                        color: Colors.amber,
                      );
                      if (!result) return;
                      final files = await FilePicker.pickFiles(
                        type: FileType.any,
                      );
                      final path = files.firstOrNull?.path;
                      if (path != null && context.mounted) {
                        final ok = await context.settingState.restoreLegacy(
                          File(path),
                          _prefCategories,
                        );
                        await Fluttertoast.showToast(
                          msg: ok
                              ? s.toastBackupRestoreSuccess
                              : s.toastBackupRestoreFailure,
                          gravity: ToastGravity.BOTTOM,
                          toastLength: ok ? .LENGTH_LONG : .LENGTH_SHORT,
                        );
                      }
                    }),
                  ),
                ],
              ),
            ),
            SettingsTile(
              title: s.settingsBackupCategories,
              subtitle: s.settingsBackupCategoriesImportDes,
              onTap: (ctx) => _showPrefCategoriesSheet(ctx),
            ),
          ],
        ),
        SettingsSection(
          title: s.settingsBackupDatabase,
          items: [
            SettingsTile(
              title: s.settingsBackupDatabaseBackupFile,
              subtitle: s.settingsBackupDatabaseBackupFileDes,
              body: _BackupActionBar(
                busyKey: _busyKey,
                actions: [
                  _BackupActionItem(
                    id: 'db_save',
                    label: s.save,
                    icon: LineIcons.save,
                    color: Colors.green,
                    onPressed: () => _runAction('db_save', () async {
                      final file = await datedSaveFile('database', 'db3');
                      if (context.mounted) {
                        await DBHelper().backup(
                          file,
                          _databaseCategories,
                          _databasePassword,
                        );
                        await saveExternalFile(file);
                      }
                    }),
                  ),
                  _BackupActionItem(
                    id: 'db_share',
                    label: s.share,
                    icon: Icons.share_outlined,
                    color: Colors.blue,
                    onPressed: () => _runAction('db_share', () async {
                      final file = await datedSaveFile('database', 'db3');
                      if (context.mounted) {
                        await DBHelper().backup(
                          file,
                          _databaseCategories,
                          _databasePassword,
                        );
                        await shareFile(file);
                      }
                    }),
                  ),
                  _BackupActionItem(
                    id: 'db_import',
                    label: s.import,
                    icon: LineIcons.paperclip,
                    color: Colors.amber,
                    onPressed: () => _runAction('db_import', () async {
                      final result = await showConfirmationDialog(
                        context,
                        description:
                            s.settingsBackupConfirmationDatabaseOverwrite,
                        color: Colors.amber,
                      );
                      if (!result) return;
                      final files = await FilePicker.pickFiles(
                        type: FileType.any,
                      );
                      final path = files.firstOrNull?.path;
                      if (path != null && context.mounted) {
                        final ok = await DBHelper().restore(
                          File(path),
                          _databaseCategories,
                          _databasePassword,
                          context.downloadState,
                        );
                        await Fluttertoast.showToast(
                          msg: ok
                              ? s.toastBackupRestoreSuccess
                              : s.toastBackupRestoreFailure,
                          gravity: ToastGravity.BOTTOM,
                          toastLength: ok ? .LENGTH_LONG : .LENGTH_SHORT,
                        );
                        if (ok) {
                          await Fluttertoast.showToast(
                            msg: s.toastRestart,
                            gravity: ToastGravity.BOTTOM,
                            toastLength: .LENGTH_LONG,
                          );
                        }
                      }
                    }),
                  ),
                  _BackupActionItem(
                    id: 'db_reset',
                    label: s.settingsReset,
                    icon: Icons.restore,
                    color: Colors.red,
                    onPressed: () => _runAction('db_reset', () async {
                      final result = await showConfirmationDialog(
                        context,
                        description: s.settingsBackupConfirmationDatabaseReset,
                        color: Colors.red,
                      );
                      if (result && context.mounted) {
                        await DBHelper().reset(
                          _databaseCategories,
                          context.downloadState,
                        );
                        await Fluttertoast.showToast(
                          msg: s.toastResetSuccessful,
                          gravity: ToastGravity.BOTTOM,
                          toastLength: .LENGTH_LONG,
                        );
                        await Fluttertoast.showToast(
                          msg: s.toastRestart,
                          gravity: ToastGravity.BOTTOM,
                          toastLength: .LENGTH_LONG,
                        );
                      }
                    }),
                  ),
                ],
              ),
            ),
            SettingsTile(
              title: s.settingsBackupCategories,
              subtitle: s.settingsBackupDatabaseCategoriesDes,
              onTap: (ctx) {
                if (!ctx.mounted) return;
                showGeneralSheet(
                  ctx,
                  title: s.settingsBackupCategories,
                  child: StatefulBuilder(
                    builder: (context, setSheetState) => Column(
                      children: DatabaseCategory.values
                          .map((option) {
                            final title = _databaseCategoryToString(
                              context,
                              option,
                            );
                            if (title == null) return null;
                            return CheckboxListTile(
                              title: Text(title),
                              value: _databaseCategories.contains(option),
                              onChanged: (value) {
                                if (value!) {
                                  _databaseCategories.add(option);
                                } else {
                                  _databaseCategories.remove(option);
                                }
                                setSheetState(() {});
                              },
                            );
                          })
                          .nonNulls
                          .toList(),
                    ),
                  ),
                );
              },
            ),
            SettingsTile(
              title: s.settingsBackupPassword,
              subtitle: s.settingsBackupPasswordDes,
              body: TextFormField(
                textAlign: .center,
                decoration: InputDecoration(
                  hintText: s.password,
                  isDense: true,
                  border: InputBorder.none,
                ),
                obscureText: true,
                controller: _databasePasswordController,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showPrefCategoriesSheet(BuildContext ctx) {
    if (!ctx.mounted) return;
    showGeneralSheet(
      ctx,
      title: ctx.s.settingsBackupCategories,
      child: StatefulBuilder(
        builder: (context, setSheetState) => Column(
          children: PreferenceCategory.values
              .map((option) {
                final title = _prefCategoryToString(context, option);
                if (title == null) return null;
                return CheckboxListTile(
                  title: Text(title),
                  value: _prefCategories.contains(option),
                  onChanged: (value) {
                    if (value!) {
                      _prefCategories.add(option);
                    } else {
                      _prefCategories.remove(option);
                    }
                    setSheetState(() {});
                  },
                );
              })
              .nonNulls
              .toList(),
        ),
      ),
    );
  }

  String? _prefCategoryToString(
    BuildContext context,
    PreferenceCategory prefClass,
  ) => switch (prefClass) {
    .meta => null,
    .times => null,
    .general => context.s.settingsGeneral,
    .lookAndFeel => context.s.settingsLookAndFeel,
    .interface => context.s.settingsInterface,
    .playback => context.s.settingsPlayback,
    .sleepTimer => context.s.sleepTimer,
    .playerState => context.s.settingsPlayerState,
    .sync => context.s.settingsSyncing,
    .download => context.s.settingsDownloads,
  };

  String? _databaseCategoryToString(
    BuildContext context,
    DatabaseCategory prefClass,
  ) => switch (prefClass) {
    .podcasts => context.s.settingsBackupDatabasePodcasts,
    .history => context.s.settingsBackupDatabaseHistory,
    .playlists => context.s.settingsBackupDatabasePlaylists,
  };
}

class _BackupActionItem {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _BackupActionItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });
}

class _BackupActionBar extends StatelessWidget {
  final List<_BackupActionItem> actions;
  final String? busyKey;

  const _BackupActionBar({required this.actions, required this.busyKey});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: actions.map((item) {
        final isBusy = busyKey == item.id;
        final isDisabled = busyKey != null && !isBusy;
        final scheme = ColorScheme.fromSeed(seedColor: item.color, brightness: context.brightness);
        return FilledButton.tonalIcon(
          onPressed: isDisabled || isBusy ? null : item.onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: context.radiusSmall),
          ),
          icon: isBusy
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.onSecondaryContainer,
                  ),
                )
              : Icon(item.icon, size: 18),
          label: Text(item.label, style: context.textTheme.labelLarge),
        );
      }).toList(),
    );
  }
}
