import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webfeed/webfeed.dart';

import 'package:tsacdop_fork/core/extension/extension_helper.dart';
import 'package:tsacdop_fork/core/misc/helpers.dart';
import 'package:tsacdop_fork/feature/episode/state/episode_brief.dart';
import 'package:tsacdop_fork/feature/player/model/chapter.dart';
import 'package:tsacdop_fork/feature/podcast/state/fireside_data.dart';
import 'package:tsacdop_fork/feature/podcast/widget/opml_helper.dart';

void main() {
  group('RSS pubDate timezone parsing (#37)', () {
    test('parseRssPubDate preserves numeric and named timezone offsets', () {
      final plus8 = parseRssPubDate('Mon, 15 Jan 2024 10:30:00 +0800');
      expect(plus8, DateTime.utc(2024, 1, 15, 2, 30, 0));

      final minus5 = parseRssPubDate('Mon, 15 Jan 2024 10:30:00 -0500');
      expect(minus5, DateTime.utc(2024, 1, 15, 15, 30, 0));

      final pst = parseRssPubDate('Mon, 15 Jan 2024 10:30:00 PST');
      expect(pst, DateTime.utc(2024, 1, 15, 18, 30, 0));

      final iso = parseRssPubDate('2024-01-15T10:30:00+02:00');
      expect(iso, DateTime.utc(2024, 1, 15, 8, 30, 0));
    });

    test('extractRssItemPubDates extracts per-item UTC dates from RSS XML', () {
      const xml = '''
<rss version="2.0">
  <channel>
    <title>Test Podcast</title>
    <item>
      <title>Ep 1</title>
      <pubDate>Tue, 02 Jan 2024 08:00:00 +0800</pubDate>
      <enclosure url="https://example.com/1.mp3" length="100" type="audio/mpeg"/>
    </item>
    <item>
      <title>Ep 2</title>
      <pubDate>Tue, 02 Jan 2024 08:00:00 -0500</pubDate>
      <enclosure url="https://example.com/2.mp3" length="100" type="audio/mpeg"/>
    </item>
  </channel>
</rss>
''';
      final dates = extractRssItemPubDates(xml);
      expect(dates.length, 2);
      expect(dates[0], DateTime.utc(2024, 1, 2, 0, 0, 0));
      expect(dates[1], DateTime.utc(2024, 1, 2, 13, 0, 0));

      final feed = RssFeed.parse(xml);
      final ep1 = EpisodeBrief.fromRssItem(
        feed.items![0],
        'pod-1',
        'Test Podcast',
        0,
        '',
        Colors.teal,
        parsedPubDate: dates[0],
      );
      expect(ep1.pubDate, DateTime.utc(2024, 1, 2, 0, 0, 0).millisecondsSinceEpoch);
    });
  });

  group('OPML parsing robustness', () {
    test('handles missing head/title, omitted type="rss", and text-only groups', () {
      const opml = '''
<opml version="2.0">
  <body>
    <outline text="Direct Feed" xmlUrl="https://example.com/feed.xml" />
    <outline text="Tech Group">
      <outline type="rss" text="Nested Feed" xmlUrl="https://example.com/tech.xml" />
    </outline>
  </body>
</opml>
''';
      final parsed = PodcastsBackup.parseOPML(opml);
      expect(parsed['Home']?.length, 1);
      expect(parsed['Home']?.first.xmlUrl, 'https://example.com/feed.xml');
      expect(parsed['Tech Group']?.length, 1);
      expect(parsed['Tech Group']?.first.xmlUrl, 'https://example.com/tech.xml');
    });

    test('throws FormatException when body is missing', () {
      const invalidOpml = '<opml version="2.0"><head><title>Empty</title></head></opml>';
      expect(
        () => PodcastsBackup.parseOPML(invalidOpml),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('Model and extension parsing safety', () {
    test('ChapterInfo.fromJson accepts float startTime values', () {
      final info = ChapterInfo.fromJson({
        'version': '1.2.0',
        'chapters': [
          {'title': 'Intro', 'startTime': 0.0},
          {'title': 'Main', 'startTime': 125.75},
        ],
      });
      expect(info.chapters?.length, 2);
      expect(info.chapters?[0].startTime, 0);
      expect(info.chapters?[1].startTime, 125);
    });

    test('PodcastHost.fromJson accepts Map<String, dynamic> from json.decode', () {
      final decoded = json.decode('{"hosts":[{"name":"Alice","image":"https://a.jpg"}]}')
          as Map<String, dynamic>;
      final hosts = (decoded['hosts'] as List)
          .whereType<Map<String, dynamic>>()
          .map(PodcastHost.fromJson)
          .toList();
      expect(hosts.length, 1);
      expect(hosts.first.name, 'Alice');
      expect(hosts.first.image, 'https://a.jpg');
    });

    test('toargbColor falls back safely on empty or invalid strings', () {
      expect(''.toargbColor(), Colors.teal[500]!);
      expect('not-hex'.toargbColor(), Colors.teal[500]!);
      expect('ff112233'.toargbColor(), const Color(0xff112233));
    });
  });
}
