import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/extension/extension_helper.dart';
import '../../settings/state/setting_state.dart';
import '../state/search_api.dart';

Future<void> showSearchProvidersEditor(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => const _SearchProvidersEditorSheet(),
  );
}

class _SearchProvidersEditorSheet extends StatefulWidget {
  const _SearchProvidersEditorSheet();

  @override
  State<_SearchProvidersEditorSheet> createState() =>
      _SearchProvidersEditorSheetState();
}

class _SearchProvidersEditorSheetState
    extends State<_SearchProvidersEditorSheet> {
  Future<void> _saveProviders(List<SearchApi> next) async {
    final settings = context.settingState;
    final capped = next.take(SearchApi.maxProviders).toList();
    await settings.searchProviders.set(capped);
    final current = settings.searchApi.get();
    final matched = capped.where((e) => e.serial == current.serial).firstOrNull;
    if (matched == null && capped.isNotEmpty) {
      await settings.searchApi.set(capped.first);
    } else if (matched != null && matched != current) {
      await settings.searchApi.set(matched);
    }
  }

  Future<void> _openProviderDialog({
    required List<SearchApi> providers,
    int? editIndex,
  }) async {
    final existing = editIndex != null ? providers[editIndex] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final urlCtrl = TextEditingController(text: existing?.endpoint ?? '');
    final paramCtrl = TextEditingController(
      text: existing?.queryParam ?? 'term',
    );
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<SearchApi>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: Text(existing == null ? '添加搜索服务' : '编辑搜索服务'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: '服务名称',
                    hintText: '例如 PodcastIndex / iTunes',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入服务名称' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'API 地址',
                    hintText: 'https://api.podcastindex.org/search',
                  ),
                  keyboardType: TextInputType.url,
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    final uri = Uri.tryParse(text);
                    if (text.isEmpty ||
                        uri == null ||
                        (!uri.isScheme('http') && !uri.isScheme('https'))) {
                      return '请输入有效的 http/https 地址';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: paramCtrl,
                  decoration: const InputDecoration(
                    labelText: '查询参数名 (或 URL 中使用 {query})',
                    hintText: 'term',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(),
            child: Text(context.s.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final serial =
                  existing?.serial ??
                  'custom_${DateTime.now().millisecondsSinceEpoch}';
              final param = paramCtrl.text.trim().isEmpty
                  ? 'term'
                  : paramCtrl.text.trim();
              Navigator.of(dlgCtx).pop(
                SearchApi(
                  serial: serial,
                  name: nameCtrl.text.trim(),
                  endpoint: urlCtrl.text.trim(),
                  queryParam: param,
                  extraParams: existing?.extraParams ?? const {},
                ),
              );
            },
            child: Text(context.s.confirm),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    urlCtrl.dispose();
    paramCtrl.dispose();

    if (result != null && mounted) {
      final updated = [...providers];
      if (editIndex != null) {
        updated[editIndex] = result;
      } else if (updated.length < SearchApi.maxProviders) {
        updated.add(result);
      }
      await _saveProviders(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Selector<SettingState, List<SearchApi>>(
      selector: (_, settings) => settings.searchProviders.get(),
      builder: (context, providers, _) {
        final canAdd = providers.length < SearchApi.maxProviders;
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.s.searchApi,
                          style: context.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '已配置 ${providers.length} / ${SearchApi.maxProviders} 个提供服务',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _saveProviders(SearchApi.defaults),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: Text(context.s.settingsReset),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: providers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = providers[index];
                    return Card(
                      elevation: 0,
                      color: context.colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: context.radiusSmall,
                        side: BorderSide(
                          color: context.colorScheme.outlineVariant.withValues(
                            alpha: 0.4,
                          ),
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: context.colorScheme.primaryContainer,
                          foregroundColor:
                              context.colorScheme.onPrimaryContainer,
                          child: item.icon,
                        ),
                        title: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          item.endpoint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: context.s.edit,
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _openProviderDialog(
                                providers: providers,
                                editIndex: index,
                              ),
                            ),
                            IconButton(
                              tooltip: context.s.delete,
                              icon: Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: providers.length > 1
                                    ? context.colorScheme.error
                                    : context.colorScheme.onSurface.withValues(
                                        alpha: 0.3,
                                      ),
                              ),
                              onPressed: providers.length > 1
                                  ? () async {
                                      final next = [...providers]
                                        ..removeAt(index);
                                      await _saveProviders(next);
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: canAdd
                    ? () => _openProviderDialog(providers: providers)
                    : null,
                icon: const Icon(Icons.add),
                label: Text(
                  canAdd
                      ? '添加搜索服务 (${providers.length}/${SearchApi.maxProviders})'
                      : '已达上限 (${SearchApi.maxProviders}/${SearchApi.maxProviders})',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
