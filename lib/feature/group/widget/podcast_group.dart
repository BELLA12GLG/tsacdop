import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/extension/extension_helper.dart';
import '../../../core/misc/general_dialog.dart';
import '../../../core/route/hide_player_route.dart';
import '../../podcast/state/podcast_state.dart';
import '../../podcast/widget/podcast_detail.dart';
import '../../podcast/widget/podcast_settings.dart';

class PodcastGroupList extends StatelessWidget {
  final String groupId;
  const PodcastGroupList({required this.groupId, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.accentBackgroundWeak,
      child: Selector<PodcastState, List<String>>(
        selector: (_, pState) => pState.getGroupById(groupId).podcastIds,
        builder: (context, podcastIds, _) => ReorderableListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          onReorder: (oldIndex, newIndex) {
            if (newIndex > oldIndex) newIndex -= 1;
            context.podcastState
                .getGroupById(groupId)
                .reorderGroup(oldIndex, newIndex);
            Fluttertoast.showToast(
              msg: context.s.toastSettingSaved,
              gravity: ToastGravity.BOTTOM,
            );
          },
          children: podcastIds.map<Widget>((podcastId) {
            return Container(
              key: ObjectKey(podcastId),
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: context.surface,
                borderRadius: context.radiusMedium,
                border: Border.all(
                  color: context.colorScheme.outlineVariant.withValues(
                    alpha: 0.35,
                  ),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _PodcastCard(podcastId: podcastId),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _PodcastCard extends StatelessWidget {
  final String podcastId;
  const _PodcastCard({required this.podcastId});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final pState = context.podcastState;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          HidePlayerRoute(PodcastDetail(podcastId: podcastId)),
        ),
        child: SizedBox(
          height: 84,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              const SizedBox(width: 8),
              Selector<PodcastState, Color>(
                selector: (_, pState) => pState[podcastId].primaryColor,
                builder: (context, color, _) =>
                    Icon(Icons.unfold_more, color: color),
              ),
              const SizedBox(width: 6),
              Selector<PodcastState, ImageProvider>(
                selector: (_, pState) => pState[podcastId].avatarImage,
                builder: (context, avatarImage, _) =>
                    CircleAvatar(radius: 24, backgroundImage: avatarImage),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Selector<PodcastState, String>(
                  selector: (_, pState) => pState[podcastId].title,
                  builder: (context, title, _) => Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                splashRadius: 20,
                tooltip: s.groups(2),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _GroupPickerDialog(podcastId: podcastId),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert),
                splashRadius: 20,
                tooltip: s.menu,
                onPressed: () => showGeneralSheet(
                  context,
                  title: pState[podcastId].title,
                  child: PodcastSetting(podcastId: podcastId),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupPickerDialog extends StatefulWidget {
  final String podcastId;
  const _GroupPickerDialog({required this.podcastId});

  @override
  State<_GroupPickerDialog> createState() => _GroupPickerDialogState();
}

class _GroupPickerDialogState extends State<_GroupPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final pState = context.podcastState;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: context.radiusMedium),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      title: Text(
        pState[widget.podcastId].title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.textTheme.titleMedium,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                hintText: s.search,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: context.radiusSmall,
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Selector<PodcastState, List<String>>(
              selector: (_, state) => state.groupIds,
              builder: (context, allGroupIds, _) {
                final filtered = allGroupIds.where((id) {
                  if (_query.isEmpty) return true;
                  return pState
                      .getGroupById(id)
                      .name
                      .toLowerCase()
                      .contains(_query);
                }).toList();

                if (filtered.isEmpty) {
                  return SizedBox(
                    height: 112,
                    child: Center(
                      child: Text(
                        s.noPodcastGroup,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                // Default viewport height shows 5 group rows (5 * 56.0 = 280px).
                return SizedBox(
                  height: 280,
                  child: ListView.builder(
                    itemExtent: 56,
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final groupId = filtered[index];
                      return Selector<PodcastState, (String, bool, int)>(
                        selector: (_, state) {
                          final g = state.getGroupById(groupId);
                          return (
                            g.name,
                            g.podcastIds.contains(widget.podcastId),
                            g.podcastIds.length,
                          );
                        },
                        builder: (context, data, _) => CheckboxListTile(
                          dense: true,
                          value: data.$2,
                          title: Text(
                            data.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('${data.$3}'),
                          controlAffinity: ListTileControlAffinity.trailing,
                          onChanged: (value) {
                            if (value == true) {
                              pState.addPodcastToGroup(
                                podcastId: widget.podcastId,
                                groupId: groupId,
                              );
                            } else {
                              final currentGroups = pState.findPodcastGroups(
                                widget.podcastId,
                              );
                              if (currentGroups.length > 1) {
                                pState.removePodcastFromGroup(
                                  podcastId: widget.podcastId,
                                  groupId: groupId,
                                );
                                Fluttertoast.showToast(
                                  msg: s.toastSettingSaved,
                                  gravity: ToastGravity.BOTTOM,
                                );
                              } else {
                                Fluttertoast.showToast(
                                  msg: s.toastOneGroup,
                                  gravity: ToastGravity.BOTTOM,
                                );
                              }
                            }
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.confirm),
        ),
      ],
    );
  }
}

class RenameGroup extends StatefulWidget {
  final String groupId;
  const RenameGroup({required this.groupId, super.key});
  @override
  State<RenameGroup> createState() => _RenameGroupState();
}

class _RenameGroupState extends State<RenameGroup> {
  late final TextEditingController _controller = TextEditingController(
    text: context.podcastState.getGroupById(widget.groupId).name,
  );
  String? _newName;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor:
            Theme.of(context).brightness == Brightness.light
            ? const Color.fromRGBO(113, 113, 113, 1)
            : const Color.fromRGBO(5, 5, 5, 1),
      ),
      child: AlertDialog(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        elevation: 1,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        titlePadding: const EdgeInsets.all(20),
        actionsPadding: EdgeInsets.zero,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.cancel, style: TextStyle(color: Colors.grey[600])),
          ),
          TextButton(
            onPressed: () async {
              if (_newName != null) {
                context.podcastState.modifyGroup(
                  widget.groupId,
                  (group) => group.copyWith(name: _newName),
                );

                Navigator.of(context).pop();
              }
            },
            child: Text(
              s.confirm,
              style: TextStyle(color: context.primaryColor),
            ),
          ),
        ],
        title: SizedBox(
          width: context.width - 160,
          child: Text(s.editGroupName),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                hintStyle: const TextStyle(fontSize: 18),
                filled: true,
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: context.primaryColor,
                    width: 2.0,
                  ),
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: context.primaryColor,
                    width: 2.0,
                  ),
                ),
              ),
              cursorRadius: const Radius.circular(2),
              autofocus: true,
              maxLines: 1,
              controller: _controller,
              onChanged: (value) {
                _newName = value;
              },
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                s.groupExisted,
                style: TextStyle(color: Colors.red[400]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
