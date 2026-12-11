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
    final result = await showDialog<SearchApi>(
      context: context,
      builder: (_) => _ProviderConfigDialog(existing: existing),
    );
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
                          '已配置 ${providers.length} / ${SearchApi.maxProviders} 个提供服务（支持自定义 API 后端）',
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
                          '${item.authType.label} · ${item.endpoint}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: '编辑',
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

class _ProviderConfigDialog extends StatefulWidget {
  final SearchApi? existing;
  const _ProviderConfigDialog({this.existing});

  @override
  State<_ProviderConfigDialog> createState() => _ProviderConfigDialogState();
}

class _ProviderConfigDialogState extends State<_ProviderConfigDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _paramCtrl;
  late final TextEditingController _extraCtrl;
  late final TextEditingController _authKeyCtrl;
  late final TextEditingController _authSecretCtrl;
  late final TextEditingController _authHeaderCtrl;
  late final TextEditingController _resultsPathCtrl;
  late final TextEditingController _titleFieldCtrl;
  late final TextEditingController _feedUrlFieldCtrl;
  late final TextEditingController _imageFieldCtrl;
  late SearchAuthType _authType;
  String? _testStatus;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _urlCtrl = TextEditingController(text: e?.endpoint ?? '');
    _paramCtrl = TextEditingController(text: e?.queryParam ?? 'term');
    _extraCtrl = TextEditingController(
      text: (e?.extraParams ?? const {}).entries
          .map((kv) => '${kv.key}=${kv.value}')
          .join('&'),
    );
    _authType = e?.authType ?? SearchAuthType.none;
    _authKeyCtrl = TextEditingController(text: e?.authKey ?? '');
    _authSecretCtrl = TextEditingController(text: e?.authSecret ?? '');
    _authHeaderCtrl = TextEditingController(text: e?.authHeaderName ?? '');
    _resultsPathCtrl = TextEditingController(text: e?.resultsPath ?? '');
    _titleFieldCtrl = TextEditingController(text: e?.titleField ?? '');
    _feedUrlFieldCtrl = TextEditingController(text: e?.feedUrlField ?? '');
    _imageFieldCtrl = TextEditingController(text: e?.imageField ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    _paramCtrl.dispose();
    _extraCtrl.dispose();
    _authKeyCtrl.dispose();
    _authSecretCtrl.dispose();
    _authHeaderCtrl.dispose();
    _resultsPathCtrl.dispose();
    _titleFieldCtrl.dispose();
    _feedUrlFieldCtrl.dispose();
    _imageFieldCtrl.dispose();
    super.dispose();
  }

  void _applyTemplate(String id) {
    setState(() {
      _testStatus = null;
      switch (id) {
        case 'podcastIndex1':
          _nameCtrl.text = 'PodcastIndex 1.0';
          _urlCtrl.text = 'https://api.podcastindex.org/api/1.0/search/byterm';
          _paramCtrl.text = 'q';
          _extraCtrl.text = 'max=25';
          _authType = SearchAuthType.podcastIndex;
          _authHeaderCtrl.clear();
          _resultsPathCtrl.text = 'feeds';
          _titleFieldCtrl.text = 'title';
          _feedUrlFieldCtrl.text = 'url';
          _imageFieldCtrl.text = 'image';
        case 'itunes':
          _nameCtrl.text = 'iTunes';
          _urlCtrl.text = 'https://itunes.apple.com/search';
          _paramCtrl.text = 'term';
          _extraCtrl.text = 'media=podcast&limit=25';
          _authType = SearchAuthType.none;
          _authKeyCtrl.clear();
          _authSecretCtrl.clear();
          _authHeaderCtrl.clear();
          _resultsPathCtrl.text = 'results';
          _titleFieldCtrl.text = 'collectionName';
          _feedUrlFieldCtrl.text = 'feedUrl';
          _imageFieldCtrl.text = 'artworkUrl100';
        case 'fyyd':
          _nameCtrl.text = 'Fyyd';
          _urlCtrl.text = 'https://api.fyyd.de/0.2/search/podcast';
          _paramCtrl.text = 'title';
          _extraCtrl.text = 'count=25';
          _authType = SearchAuthType.none;
          _authKeyCtrl.clear();
          _authSecretCtrl.clear();
          _authHeaderCtrl.clear();
          _resultsPathCtrl.text = 'data';
          _titleFieldCtrl.text = 'title';
          _feedUrlFieldCtrl.text = 'xmlURL';
          _imageFieldCtrl.text = 'imgURL';
        case 'listenNotes':
          _nameCtrl.text = 'ListenNotes';
          _urlCtrl.text = 'https://listen-api.listennotes.com/api/v2/search';
          _paramCtrl.text = 'q';
          _extraCtrl.text = 'type=podcast';
          _authType = SearchAuthType.customHeader;
          _authHeaderCtrl.text = 'X-ListenAPI-Key';
          _authSecretCtrl.clear();
          _resultsPathCtrl.text = 'results';
          _titleFieldCtrl.text = 'title_original';
          _feedUrlFieldCtrl.text = 'rss';
          _imageFieldCtrl.text = 'image';
      }
    });
  }

  Map<String, String> _parseExtraParams() {
    final map = <String, String>{};
    for (final part in _extraCtrl.text.split('&')) {
      final idx = part.indexOf('=');
      if (idx > 0) {
        final k = part.substring(0, idx).trim();
        final v = part.substring(idx + 1).trim();
        if (k.isNotEmpty) map[k] = v;
      }
    }
    return map;
  }

  SearchApi _buildCandidate() => SearchApi(
    serial:
        widget.existing?.serial ??
        'custom_${DateTime.now().millisecondsSinceEpoch}',
    name: _nameCtrl.text.trim(),
    endpoint: _urlCtrl.text.trim(),
    queryParam: _paramCtrl.text.trim().isEmpty ? 'term' : _paramCtrl.text.trim(),
    extraParams: _parseExtraParams(),
    authType: _authType,
    authKey: _authKeyCtrl.text.trim(),
    authSecret: _authSecretCtrl.text.trim(),
    authHeaderName: _authHeaderCtrl.text.trim(),
    resultsPath: _resultsPathCtrl.text.trim(),
    titleField: _titleFieldCtrl.text.trim(),
    feedUrlField: _feedUrlFieldCtrl.text.trim(),
    imageField: _imageFieldCtrl.text.trim(),
  );

  Future<void> _testBackend() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _testing = true;
      _testStatus = null;
    });
    try {
      final items = await _buildCandidate().fetchPodcasts('podcast');
      if (mounted) {
        setState(() {
          _testStatus = '测试成功：解析到 ${items.length} 个播客结果';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _testStatus = '测试失败：$e';
        });
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? '编写 API 搜索后端' : '编辑 API 搜索后端'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('PodcastIndex 1.0'),
                      onPressed: () => _applyTemplate('podcastIndex1'),
                    ),
                    ActionChip(
                      label: const Text('iTunes'),
                      onPressed: () => _applyTemplate('itunes'),
                    ),
                    ActionChip(
                      label: const Text('Fyyd'),
                      onPressed: () => _applyTemplate('fyyd'),
                    ),
                    ActionChip(
                      label: const Text('ListenNotes'),
                      onPressed: () => _applyTemplate('listenNotes'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: '服务名称',
                    hintText: '例如 PodcastIndex 1.0',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '请输入服务名称' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'API 地址 (支持 {query} 占位符)',
                    hintText: 'https://api.podcastindex.org/api/1.0/search/byterm',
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _paramCtrl,
                        decoration: const InputDecoration(
                          labelText: '查询参数名',
                          hintText: 'q / term',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _extraCtrl,
                        decoration: const InputDecoration(
                          labelText: '附加参数',
                          hintText: 'media=podcast&limit=25',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<SearchAuthType>(
                  initialValue: _authType,
                  decoration: const InputDecoration(labelText: '鉴权方式'),
                  items: SearchAuthType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.label, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _authType = v);
                  },
                ),
                if (_authType == SearchAuthType.customHeader) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _authHeaderCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Header 名称',
                      hintText: 'X-ListenAPI-Key',
                    ),
                  ),
                ],
                if (_authType != SearchAuthType.none) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _authKeyCtrl,
                    decoration: InputDecoration(
                      labelText: _authType == SearchAuthType.podcastIndex
                          ? 'API Key (X-Auth-Key)'
                          : 'API Key / Token',
                    ),
                  ),
                ],
                if (_authType == SearchAuthType.podcastIndex) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _authSecretCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'API Secret (自动计算 SHA-1 签名)',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'JSON 响应字段映射（留空自动适配常见字段）',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _resultsPathCtrl,
                        decoration: const InputDecoration(
                          labelText: '列表路径',
                          hintText: 'feeds / results',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _titleFieldCtrl,
                        decoration: const InputDecoration(
                          labelText: '标题字段',
                          hintText: 'title',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _feedUrlFieldCtrl,
                        decoration: const InputDecoration(
                          labelText: 'RSS 字段',
                          hintText: 'url / feedUrl',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _imageFieldCtrl,
                        decoration: const InputDecoration(
                          labelText: '封面字段',
                          hintText: 'image',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _testing ? null : _testBackend,
                  icon: _testing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bolt, size: 18),
                  label: Text(_testing ? '正在测试...' : '测试 API 后端'),
                ),
                if (_testStatus != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _testStatus!,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: _testStatus!.startsWith('测试成功')
                          ? Colors.green
                          : context.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.s.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(_buildCandidate());
          },
          child: Text(context.s.confirm),
        ),
      ],
    );
  }
}
