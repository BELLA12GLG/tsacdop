import 'package:material_ui/material_ui.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:provider/provider.dart';
import '../../../player/state/audio_state.dart';
import '../../../settings/state/setting_state.dart';
import '../../../../core/extension/extension_helper.dart';

class ShowNote extends StatelessWidget {
  final int episodeId;
  const ShowNote({required this.episodeId, super.key});

  @override
  Widget build(BuildContext context) {
    final audio = context.audioState;
    final eState = context.episodeState;
    final s = context.s;
    final description = eState[episodeId].showNotes;
    if (description.isNotEmpty) {
      return Selector<AudioState, int?>(
        selector: (_, audio) => audio.episodeId,
        builder: (_, playEpisodeId, __) {
          return Selector<SettingState, TextStyle>(
            selector: (_, settings) => settings.showNotesFont.get(),
            builder: (context, value, __) => SelectionArea(
              child: Html(
                style: {
                  'html':
                      Style.fromTextStyle(
                        value.copyWith(fontSize: 14, height: 1.8),
                      ).copyWith(
                        padding: HtmlPaddings.symmetric(horizontal: 12),
                        color: eState[episodeId].colorScheme(context).onSurface,
                      ),
                  'a': Style(
                    color: context.primaryColor,
                    textDecoration: TextDecoration.none,
                  ),
                },
                data: description,
                onLinkTap: (url, _, __) {
                  if (url == null || url.isEmpty) return;
                  if (url.startsWith('#t=')) {
                    final seconds = _getTimeStamp(url);
                    if (seconds != null && playEpisodeId == episodeId) {
                      audio.seekTo(seconds * 1000);
                    }
                  } else {
                    url.launchUrl();
                  }
                },
              ),
            ),
          );
        },
      );
    } else {
      return Container(
        height: context.width,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Image(image: AssetImage('assets/shownote.png'), height: 100.0),
            Padding(padding: EdgeInsets.all(5.0)),
            Text(
              s.noShownote,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.textColor.withValues(alpha: 0.5)),
            ),
          ],
        ),
      );
    }
  }

  int? _getTimeStamp(String url) {
    if (!url.startsWith('#t=')) return null;
    final time = url.substring(3).trim();
    final data = time.split(':');
    if (data.length == 3) {
      final h = int.tryParse(data[0]);
      final m = int.tryParse(data[1]);
      final s = int.tryParse(data[2]);
      if (h != null && m != null && s != null) {
        return h * 3600 + m * 60 + s;
      }
    } else if (data.length == 2) {
      final m = int.tryParse(data[0]);
      final s = int.tryParse(data[1]);
      if (m != null && s != null) {
        return m * 60 + s;
      }
    }
    return null;
  }
}
