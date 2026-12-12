import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:html/parser.dart';

import '../../../core/service/database.dart';

class FiresideData {
  final String? id;
  final String? link;

  FiresideData(this.id, this.link);

  final DBHelper _dbHelper = DBHelper();

  String? parseLink(String? link) {
    if (link == "http://www.shengfm.cn/") {
      return "https://guiguzaozhidao.fireside.fm/";
    } else {
      return link;
    }
  }

  Future fatchData() async {
    var options = BaseOptions(
      connectTimeout: Duration(seconds: 20),
      receiveTimeout: Duration(seconds: 20),
    );

    var response = await Dio(options).get(parseLink(link)!);
    if (response.statusCode == 200) {
      var doc = parse(response.data);
      var reg = RegExp(r'https(.+)jpg');
      final body = doc.body;
      if (body == null) return;
      final heroAttrs = body
          .getElementsByClassName('hero-background')
          .firstOrNull
          ?.attributes
          .toString();
      var backgroundImage = heroAttrs != null ? reg.stringMatch(heroAttrs) : null;
      var ul = body.getElementsByClassName('episode-hosts').firstOrNull?.children ?? const [];
      var hosts = <PodcastHost>[];
      for (var element in ul) {
        PodcastHost host;
        var name = element.text.trim();
        var image = element.children.firstOrNull?.children.firstOrNull?.attributes.toString() ?? '';
        host = PodcastHost(
          name,
          reg.stringMatch(image) ??
              'https://fireside.fm/assets/default/avatar_small'
                  '-170afdc2be97fc6148b283083942d82c101d4c1061f6b28f87c8958b52664af9.jpg',
        );

        hosts.add(host);
      }
      var data = <String?>[
        id,
        backgroundImage,
        json.encode({'hosts': hosts.map((host) => host.toJson()).toList()}),
      ];
      await _dbHelper.saveFiresideData(data);
    }
  }
}

class PodcastHost {
  final String? image;
  final String? name;
  PodcastHost(this.name, this.image);

  Map<String, Object?> toJson() {
    return {'name': name, 'image': image};
  }

  static PodcastHost fromJson(Map<String, dynamic> json) {
    return PodcastHost(json['name'] as String?, json['image'] as String?);
  }
}
