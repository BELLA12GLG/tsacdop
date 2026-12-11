// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh_Hans locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'zh_Hans';

  static String m_dlDirEp(count) => "共 ${count} 集";

  static String m0(groupName, count) =>
      "${Intl.plural(count, zero: '', other: '${groupName}分组${count}集节目添加到播放列表')}";

  static String m1(count) =>
      "${Intl.plural(count, zero: '', other: '${count}集节目添加到播放列表')}";

  static String m2(count) =>
      "${Intl.plural(count, zero: '今天', other: '${count}天前')}";

  static String m3(count) =>
      "${Intl.plural(count, zero: '从不', other: '${count}天')}";

  static String m4(count) => "${Intl.plural(count, zero: '', other: '节目')}";

  static String m5(type) => "${type}筛选";

  static String m6(time) => "自${time}";

  static String m7(icon) => "点击 ${icon} 搜索播客";

  static String m8(count) => "${Intl.plural(count, zero: '分组', other: '分组')}";

  static String m9(host) => "平台 ${host}";

  static String m10(count) =>
      "${Intl.plural(count, zero: '刚刚', other: '${count}小时前')}";

  static String m11(count) =>
      "${Intl.plural(count, zero: '0小时', other: '${count} 小时')}";

  static String m12(service) => "绑定 ${service}";

  static String m13(filePath) => "位于 ${filePath} 的本地单集";

  static String m14(userName) => "使用${userName}登入";

  static String m15(count) =>
      "${Intl.plural(count, zero: '刚刚', other: '${count}分钟前')}";

  static String m16(count) =>
      "${Intl.plural(count, zero: '0分钟', other: '${count}分钟')}";

  static String m17(count) => "${Intl.plural(count, zero: '${count} 个月', one: '${count} 个月', other: '${count} 个月')}";

  static String m18(title) => "获取数据 ${title}";

  static String m19(title) => "订阅失败，网络错误 ${title}";

  static String m20(title) => "订阅 ${title}";

  static String m21(title) => "订阅失败，播客已存在 ${title}";

  static String m22(title) => "订阅成功 ${title}";

  static String m23(title) => "更新 ${title}";

  static String m24(title) => "更新失败 ${title}";

  static String m25(count) => "${Intl.plural(count, zero: '', other: '播客')}";

  static String m26(date) => "${date}上线";

  static String m27(date) => "${date}移除";

  static String m28(start, end) => "定时计划：${start} - ${end}";

  static String m29(count) =>
      "${Intl.plural(count, zero: '0 秒', other: '${count} 秒')}";

  static String m30(count) =>
      "${Intl.plural(count, zero: '刚刚', other: '${count}秒前')}";

  static String m31(count) => "已选择 ${count} 项";

  static String m32(time) => "上次播放${time}";

  static String m33(time) => "剩余 ${time}";

  static String m34(time) => "到${time}";

  static String m35(count) =>
      "${Intl.plural(count, zero: '未有更新', other: '更新 ${count} 集节目')}";

  static String m36(version) => "版本：${version}";

  static String m37(count) => "${Intl.plural(count, zero: '${count} 周', one: '${count} 周', other: '${count} 周')}";

  static String m38(count) => "${Intl.plural(count, zero: '${count} 年', one: '${count} 年', other: '${count} 年')}";
  static String m39(index) => "选择按钮 ${index}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "aboutDes": MessageLookupByLibrary.simpleMessage("Tsacdop-Fork 是一款使用 Flutter 构建的优雅且高度可定制的播客播放器。"),
    "add": MessageLookupByLibrary.simpleMessage("订阅"),
    "addEpisodeGroup": m0,
    "addNewEpisodeAll": m1,
    "addNewEpisodeTooltip": MessageLookupByLibrary.simpleMessage("添加更新节目到播放列表"),
    "addSomeGroups": MessageLookupByLibrary.simpleMessage("请添加分组"),
    "after": MessageLookupByLibrary.simpleMessage("之后"),
    "all": MessageLookupByLibrary.simpleMessage("全部"),
    "apiSearch": MessageLookupByLibrary.simpleMessage("API 搜索"),
    "autoDownload": MessageLookupByLibrary.simpleMessage("自动下载"),
    "back": MessageLookupByLibrary.simpleMessage("返回"),
    "before": MessageLookupByLibrary.simpleMessage("之前"),
    "between": MessageLookupByLibrary.simpleMessage("介于"),
    "boostVolume": MessageLookupByLibrary.simpleMessage("增强声音"),
    "buffering": MessageLookupByLibrary.simpleMessage("缓冲中"),
    "cancel": MessageLookupByLibrary.simpleMessage("取消"),
    "capitalDefault": MessageLookupByLibrary.simpleMessage("默认"),
    "cellularConfirm": MessageLookupByLibrary.simpleMessage("流量确认"),
    "cellularConfirmDes": MessageLookupByLibrary.simpleMessage("您确定使用流量下载吗"),
    "changeLayout": MessageLookupByLibrary.simpleMessage("修改布局"),
    "changelog": MessageLookupByLibrary.simpleMessage("更新日志"),
    "chooseA": MessageLookupByLibrary.simpleMessage("选择"),
    "clear": MessageLookupByLibrary.simpleMessage("清除"),
    "clearAll": MessageLookupByLibrary.simpleMessage("清除全部"),
    "close": MessageLookupByLibrary.simpleMessage("关闭"),
    "color": MessageLookupByLibrary.simpleMessage("颜色"),
    "confirm": MessageLookupByLibrary.simpleMessage("确认"),
    "confirmation": MessageLookupByLibrary.simpleMessage("确认"),
    "contribute": MessageLookupByLibrary.simpleMessage("参与贡献"),
    "createNewPlaylist": MessageLookupByLibrary.simpleMessage("创建播放列表"),
    "darkMode": MessageLookupByLibrary.simpleMessage("夜晚模式"),
    "daysAgo": m2,
    "daysCount": m3,
    "defaultQueueReminder": MessageLookupByLibrary.simpleMessage(
      "此为默认播放列表，无法删除。",
    ),
    "defaultSearchEngine": MessageLookupByLibrary.simpleMessage("默认播客搜索引擎"),
    "defaultSearchEngineDes": MessageLookupByLibrary.simpleMessage(
      "选择默认播客搜索引擎",
    ),
    "delete": MessageLookupByLibrary.simpleMessage("删除"),
    "deleted": MessageLookupByLibrary.simpleMessage("已删除"),
    "deletedEpisodeDesc": MessageLookupByLibrary.simpleMessage("该单集已从数据库中删除"),
    "deletedPodcastDesc": MessageLookupByLibrary.simpleMessage("该播客已从数据库中删除"),
    "deselectAll": MessageLookupByLibrary.simpleMessage("取消全选"),
    "details": MessageLookupByLibrary.simpleMessage("详情"),
    "developer": MessageLookupByLibrary.simpleMessage("关于我"),
    "developerOriginal": MessageLookupByLibrary.simpleMessage("原作者"),
    "deviceStorage": MessageLookupByLibrary.simpleMessage("设备存储"),
    "disabled": MessageLookupByLibrary.simpleMessage("已禁用"),
    "dismiss": MessageLookupByLibrary.simpleMessage("忽略"),
    "displayVersion": MessageLookupByLibrary.simpleMessage("显示版本"),
    "done": MessageLookupByLibrary.simpleMessage("完成"),
    "download": MessageLookupByLibrary.simpleMessage("下载"),
    "downloadDate": MessageLookupByLibrary.simpleMessage("下载日期"),
    "downloadRemovedToast": MessageLookupByLibrary.simpleMessage("下载已删除"),
    "downloadStart": MessageLookupByLibrary.simpleMessage("下载中"),
    "downloaded": MessageLookupByLibrary.simpleMessage("已下载"),
    "downloading": MessageLookupByLibrary.simpleMessage("正在下载"),
    "duration": MessageLookupByLibrary.simpleMessage("时长"),
    "editGroupName": MessageLookupByLibrary.simpleMessage("修改组名"),
    "endOfEpisode": MessageLookupByLibrary.simpleMessage("节目结束"),
    "episode": m4,
    "fastForward": MessageLookupByLibrary.simpleMessage("快进"),
    "fastRewind": MessageLookupByLibrary.simpleMessage("快退"),
    "featureDiscoveryEditGroup": MessageLookupByLibrary.simpleMessage("点击修改分组"),
    "featureDiscoveryEditGroupDes": MessageLookupByLibrary.simpleMessage(
      "您可以修改分组名或者删除分组，注意 Home 分组无法修改，也不能被删除。",
    ),
    "featureDiscoveryEpisode": MessageLookupByLibrary.simpleMessage("节目界面"),
    "featureDiscoveryEpisodeDes": MessageLookupByLibrary.simpleMessage(
      "您可以长按播放节目或者添加节目到播放列表。",
    ),
    "featureDiscoveryEpisodeTitle": MessageLookupByLibrary.simpleMessage(
      "您可以长按快速播放节目",
    ),
    "featureDiscoveryGroup": MessageLookupByLibrary.simpleMessage("点击添加分组"),
    "featureDiscoveryGroupDes": MessageLookupByLibrary.simpleMessage(
      "新订阅播客默认分组为 Home，您可以添加新的分组，移动播客到新的分组，每个播客可以被添加到多个分组。",
    ),
    "featureDiscoveryGroupPodcast": MessageLookupByLibrary.simpleMessage(
      "长按可以移动播客位置",
    ),
    "featureDiscoveryGroupPodcastDes": MessageLookupByLibrary.simpleMessage(
      "您可以点击对播客进行设置，或者长按重新排序。",
    ),
    "featureDiscoveryOMPL": MessageLookupByLibrary.simpleMessage("点击导入 OPML"),
    "featureDiscoveryOMPLDes": MessageLookupByLibrary.simpleMessage(
      "在这里您可以导入OPML文件，打开设置页面，或者刷新所有播客。",
    ),
    "featureDiscoveryPlaylist": MessageLookupByLibrary.simpleMessage(
      "点击打开播放列表",
    ),
    "featureDiscoveryPlaylistDes": MessageLookupByLibrary.simpleMessage(
      "您可以添加节目到播放列表，节目在播放后将会从播放列表自动移除。",
    ),
    "featureDiscoveryPodcast": MessageLookupByLibrary.simpleMessage("播客界面"),
    "featureDiscoveryPodcastDes": MessageLookupByLibrary.simpleMessage(
      "您可以点击“查看所有”新增或管理分组。",
    ),
    "featureDiscoveryPodcastTitle": MessageLookupByLibrary.simpleMessage(
      "您可以通过上下滑动切换分组",
    ),
    "featureDiscoverySearch": MessageLookupByLibrary.simpleMessage("点击搜索播客"),
    "featureDiscoverySearchDes": MessageLookupByLibrary.simpleMessage(
      "您可以通过搜索播客名称、关键字或者RSS链接订阅播客。",
    ),
    "feedbackEmail": MessageLookupByLibrary.simpleMessage("发送邮件"),
    "feedbackGithub": MessageLookupByLibrary.simpleMessage("提交Issue"),
    "feedbackPlay": MessageLookupByLibrary.simpleMessage("Play评价"),
    "feedbackTelegram": MessageLookupByLibrary.simpleMessage("加入小组"),
    "filter": MessageLookupByLibrary.simpleMessage("过滤"),
    "filterType": m5,
    "fontStyle": MessageLookupByLibrary.simpleMessage("字体风格"),
    "fonts": MessageLookupByLibrary.simpleMessage("字体"),
    "forward": MessageLookupByLibrary.simpleMessage("快进"),
    "from": m6,
    "getStarted": MessageLookupByLibrary.simpleMessage("开始使用"),
    "getStartedDes": m7,
    "globallyDisabled": MessageLookupByLibrary.simpleMessage("全局已禁用"),
    "goodNight": MessageLookupByLibrary.simpleMessage("晚安"),
    "gpodderLoginDes": MessageLookupByLibrary.simpleMessage(
      "恭喜！您已经成功绑定 gpodder.net 账号，Tsacdop 将会自动同步您的订阅到 gpodder.net 账户。",
    ),
    "groupExisted": MessageLookupByLibrary.simpleMessage("组名已使用"),
    "groupRemoveConfirm": MessageLookupByLibrary.simpleMessage(
      "您确认要移除该分组吗？播客将被移动到 Home 分组。",
    ),
    "groups": m8,
    "haptics": MessageLookupByLibrary.simpleMessage("触感反馈"),
    "hapticsDes": MessageLookupByLibrary.simpleMessage("开关触感反馈并调整反馈强度。（需要设备支持）"),
    "hideListenedSetting": MessageLookupByLibrary.simpleMessage("隐藏已收听"),
    "hidePodcastDiscovery": MessageLookupByLibrary.simpleMessage("隐藏播客推荐"),
    "hidePodcastDiscoveryDes": MessageLookupByLibrary.simpleMessage(
      "在搜索页面隐藏播客推荐",
    ),
    "homeGroupsSeeAll": MessageLookupByLibrary.simpleMessage("查看全部"),
    "homeMenuPlaylist": MessageLookupByLibrary.simpleMessage("播放列表"),
    "homeSubMenuSortBy": MessageLookupByLibrary.simpleMessage("排序"),
    "homeTabMenuFavotite": MessageLookupByLibrary.simpleMessage("收藏"),
    "homeTabMenuRecent": MessageLookupByLibrary.simpleMessage("最近更新"),
    "homeToprightMenuAbout": MessageLookupByLibrary.simpleMessage("关于"),
    "homeToprightMenuImportOMPL": MessageLookupByLibrary.simpleMessage(
      "导入OPML",
    ),
    "homeToprightMenuRefreshAll": MessageLookupByLibrary.simpleMessage("全部刷新"),
    "hostedOn": m9,
    "hoursAgo": m10,
    "hoursCount": m11,
    "import": MessageLookupByLibrary.simpleMessage("导入"),
    "importingOpml": MessageLookupByLibrary.simpleMessage("正在导入 OPML 文件。"),
    "interaction": MessageLookupByLibrary.simpleMessage("交互"),
    "intergateWith": m12,
    "introFourthPage": MessageLookupByLibrary.simpleMessage("您可以长按节目打开快捷菜单。"),
    "introSecondPage": MessageLookupByLibrary.simpleMessage(
      "您可以通过搜索订阅播客，也可以直接导入OPML文件。",
    ),
    "introThirdPage": MessageLookupByLibrary.simpleMessage("您可以创建分组，上下滑动切换分组。"),
    "invalidName": MessageLookupByLibrary.simpleMessage("用户名错误"),
    "keepAndroidOpen": MessageLookupByLibrary.simpleMessage("Google 正试图限制你在手机上可以安装哪些应用。"),
    "keepAndroidOpenDes": MessageLookupByLibrary.simpleMessage("前往 keepandroidopen.org 了解更多并发出你的声音。"),
    "lastUpdate": MessageLookupByLibrary.simpleMessage("最近更新"),
    "later": MessageLookupByLibrary.simpleMessage("稍后"),
    "lightMode": MessageLookupByLibrary.simpleMessage("明亮模式"),
    "like": MessageLookupByLibrary.simpleMessage("喜欢"),
    "likeDate": MessageLookupByLibrary.simpleMessage("收藏日期"),
    "liked": MessageLookupByLibrary.simpleMessage("已收藏"),
    "listen": MessageLookupByLibrary.simpleMessage("收听"),
    "listened": MessageLookupByLibrary.simpleMessage("已收听"),
    "loadAllSelected": MessageLookupByLibrary.simpleMessage("加载全部已选"),
    "loadMore": MessageLookupByLibrary.simpleMessage("加载更多"),
    "loading": MessageLookupByLibrary.simpleMessage("正在加载"),
    "localEpisodeDescription": m13,
    "localFolder": MessageLookupByLibrary.simpleMessage("本地文件夹"),
    "localFolderDescription": MessageLookupByLibrary.simpleMessage("用于归集导入的本地音频文件的虚拟播客。"),
    "localizationWeblate": MessageLookupByLibrary.simpleMessage("得益于托管 Weblate 对开源项目的支持，你可以在上面协助完善本应用的本地化翻译。"),
    "loggedInAs": m14,
    "login": MessageLookupByLibrary.simpleMessage("登入"),
    "loginFailed": MessageLookupByLibrary.simpleMessage("登入失败"),
    "logout": MessageLookupByLibrary.simpleMessage("注销"),
    "mark": MessageLookupByLibrary.simpleMessage("标记"),
    "markConfirm": MessageLookupByLibrary.simpleMessage("确认标记"),
    "markConfirmContent": MessageLookupByLibrary.simpleMessage(
      "是否确认标记全部节目为已收听？",
    ),
    "markListened": MessageLookupByLibrary.simpleMessage("标记已收听"),
    "markNotListened": MessageLookupByLibrary.simpleMessage("标记为未收听"),
    "menu": MessageLookupByLibrary.simpleMessage("菜单"),
    "menuAllPodcasts": MessageLookupByLibrary.simpleMessage("所有订阅"),
    "menuMarkAllListened": MessageLookupByLibrary.simpleMessage("标记所有已收听"),
    "menuViewRSS": MessageLookupByLibrary.simpleMessage("查看 RSS"),
    "menuVisitSite": MessageLookupByLibrary.simpleMessage("访问网站"),
    "minsAgo": m15,
    "minsCount": m16,
    "mobileData": MessageLookupByLibrary.simpleMessage("移动数据"),
    "monthsCount": m17,
    "moreOptions": MessageLookupByLibrary.simpleMessage("更多选项"),
    "network": MessageLookupByLibrary.simpleMessage("网络"),
    "networkErrorDNS": MessageLookupByLibrary.simpleMessage("网络错误（DNS 问题）"),
    "neverAutoUpdate": MessageLookupByLibrary.simpleMessage("无需自动更新"),
    "neverAutoUpdateDes": MessageLookupByLibrary.simpleMessage("仍可单独手动同步该播客。"),
    "newGroup": MessageLookupByLibrary.simpleMessage("创建分组"),
    "newPlain": MessageLookupByLibrary.simpleMessage("新"),
    "newPlaylist": MessageLookupByLibrary.simpleMessage("新建播放列表"),
    "newestFirst": MessageLookupByLibrary.simpleMessage("由新到旧"),
    "next": MessageLookupByLibrary.simpleMessage("下一步"),
    "noEpisodesFound": MessageLookupByLibrary.simpleMessage("未找到符合当前筛选条件的单集"),
    "noPodcastGroup": MessageLookupByLibrary.simpleMessage("分组无播客"),
    "noShownote": MessageLookupByLibrary.simpleMessage("节目简介暂未收到。"),
    "none": MessageLookupByLibrary.simpleMessage("无"),
    "notificaitonFatch": m18,
    "notificationAddingGroups": MessageLookupByLibrary.simpleMessage("正在添加并整理分组。"),
    "notificationNetworkError": m19,
    "notificationSubscribe": m20,
    "notificationSubscribeExisted": m21,
    "notificationSubscribing": MessageLookupByLibrary.simpleMessage("正在订阅播客。"),
    "notificationSuccess": m22,
    "notificationUpdate": m23,
    "notificationUpdateError": m24,
    "oldestFirst": MessageLookupByLibrary.simpleMessage("由旧到新"),
    "opmlFile": MessageLookupByLibrary.simpleMessage("OPML 文件"),
    "passwdRequired": MessageLookupByLibrary.simpleMessage("密码为空"),
    "password": MessageLookupByLibrary.simpleMessage("密码"),
    "pause": MessageLookupByLibrary.simpleMessage("暂停"),
    "play": MessageLookupByLibrary.simpleMessage("播放"),
    "playNext": MessageLookupByLibrary.simpleMessage("下一首"),
    "playNextDes": MessageLookupByLibrary.simpleMessage("添加节目到播放列表的顶部"),
    "playback": MessageLookupByLibrary.simpleMessage("播放控制"),
    "player": MessageLookupByLibrary.simpleMessage("播放器"),
    "playerHeightMed": MessageLookupByLibrary.simpleMessage("中"),
    "playerHeightShort": MessageLookupByLibrary.simpleMessage("低"),
    "playerHeightTall": MessageLookupByLibrary.simpleMessage("高"),
    "playing": MessageLookupByLibrary.simpleMessage("正在播放"),
    "playlistExists": MessageLookupByLibrary.simpleMessage("播放列表已存在"),
    "playlistNameEmpty": MessageLookupByLibrary.simpleMessage("播放列表名为空"),
    "playlists": MessageLookupByLibrary.simpleMessage("播放列表"),
    "plugins": MessageLookupByLibrary.simpleMessage("插件"),
    "podcast": m25,
    "podcastList": MessageLookupByLibrary.simpleMessage("播客列表"),
    "podcastSubscribed": MessageLookupByLibrary.simpleMessage("播客已订阅"),
    "popupMenuDownloadDes": MessageLookupByLibrary.simpleMessage("下载节目"),
    "popupMenuLaterDes": MessageLookupByLibrary.simpleMessage("添加到播放列表"),
    "popupMenuLikeDes": MessageLookupByLibrary.simpleMessage("添加到收藏"),
    "popupMenuMarkDes": MessageLookupByLibrary.simpleMessage("设置为已收听"),
    "popupMenuPlayDes": MessageLookupByLibrary.simpleMessage("播放节目"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("隐私条款"),
    "publishDate": MessageLookupByLibrary.simpleMessage("发布日期"),
    "published": m26,
    "publishedDaily": MessageLookupByLibrary.simpleMessage("每日更新"),
    "publishedMonthly": MessageLookupByLibrary.simpleMessage("每月更新"),
    "publishedWeekly": MessageLookupByLibrary.simpleMessage("每周更新"),
    "publishedYearly": MessageLookupByLibrary.simpleMessage("每年更新"),
    "queue": MessageLookupByLibrary.simpleMessage("队列"),
    "random": MessageLookupByLibrary.simpleMessage("随机"),
    "recoverSubscribe": MessageLookupByLibrary.simpleMessage("恢复订阅"),
    "refresh": MessageLookupByLibrary.simpleMessage("刷新"),
    "refreshArtwork": MessageLookupByLibrary.simpleMessage("更新头像"),
    "remove": MessageLookupByLibrary.simpleMessage("移除"),
    "removeConfirm": MessageLookupByLibrary.simpleMessage("取消订阅"),
    "removeDownload": MessageLookupByLibrary.simpleMessage("移除下载"),
    "removeNewMark": MessageLookupByLibrary.simpleMessage("移除New标记"),
    "removePodcastDes": MessageLookupByLibrary.simpleMessage("您确认要取消订阅吗？"),
    "removedAt": m27,
    "restartAppForEffect": MessageLookupByLibrary.simpleMessage("重启应用以使更改生效。"),
    "satellite": MessageLookupByLibrary.simpleMessage("卫星网络"),
    "save": MessageLookupByLibrary.simpleMessage("保存"),
    "schedule": MessageLookupByLibrary.simpleMessage("定时"),
    "scheduleDisabled": MessageLookupByLibrary.simpleMessage("定时计划已禁用。"),
    "scheduleTime": m28,
    "search": MessageLookupByLibrary.simpleMessage("搜索"),
    "searchApi": MessageLookupByLibrary.simpleMessage("搜索 API"),
    "searchEngine": MessageLookupByLibrary.simpleMessage("搜索引擎"),
    "searchEpisode": MessageLookupByLibrary.simpleMessage("搜索节目"),
    "searchHelper": MessageLookupByLibrary.simpleMessage("请输入播客名，关键字或者RSS链接。"),
    "searchInstructions": MessageLookupByLibrary.simpleMessage("输入 RSS 订阅链接，或搜索播客后打开其 RSS 订阅源进行订阅。"),
    "searchInvalidRss": MessageLookupByLibrary.simpleMessage("RSS 链接错误"),
    "searchPodcast": MessageLookupByLibrary.simpleMessage("搜索播客"),
    "searchWeb": MessageLookupByLibrary.simpleMessage("网页搜索"),
    "secCount": m29,
    "secondsAgo": m30,
    "selectMode": MessageLookupByLibrary.simpleMessage("选择模式"),
    "selected": m31,
    "settingStorage": MessageLookupByLibrary.simpleMessage("储存空间"),
    "settings": MessageLookupByLibrary.simpleMessage("设置"),
    "settingsAccentColor": MessageLookupByLibrary.simpleMessage("次要颜色"),
    "settingsAppIntro": MessageLookupByLibrary.simpleMessage("引导页"),
    "settingsAppearance": MessageLookupByLibrary.simpleMessage("界面"),
    "settingsAppearanceDes": MessageLookupByLibrary.simpleMessage("颜色与主题"),
    "settingsAudioCache": MessageLookupByLibrary.simpleMessage("播放缓存"),
    "settingsAudioCacheDes": MessageLookupByLibrary.simpleMessage("播放缓存设置"),
    "settingsAutoDelete": MessageLookupByLibrary.simpleMessage("自动删除下载节目"),
    "settingsAutoDeleteAfterPlayed": MessageLookupByLibrary.simpleMessage("删除已播放的下载"),
    "settingsAutoDeleteAfterTime": MessageLookupByLibrary.simpleMessage("删除旧下载"),
    "settingsAutoDeleteAfterTimeDes": MessageLookupByLibrary.simpleMessage("删除早于以下时间的下载…"),
    "settingsAutoDeleteDes": MessageLookupByLibrary.simpleMessage("默认 30 天"),
    "settingsAutoDeleteOldestIfTotalAbove": MessageLookupByLibrary.simpleMessage("限制下载存储上限"),
    "settingsAutoDeleteOldestIfTotalAboveDes": MessageLookupByLibrary.simpleMessage("当已下载音频总大小超过此上限时，将自动删除最旧的下载文件。"),
    "settingsAutoDownload": MessageLookupByLibrary.simpleMessage("全局自动下载"),
    "settingsAutoDownloadDes": MessageLookupByLibrary.simpleMessage("当播客开启自动下载时，在同步后自动下载标记为“新”的单集。"),
    "settingsAutoDownloadNewPodcast": MessageLookupByLibrary.simpleMessage("默认自动下载"),
    "settingsAutoDownloadNewPodcastDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsAutoDownloadOnForbidden": MessageLookupByLibrary.simpleMessage("在受限网络下自动下载"),
    "settingsAutoDownloadOnForbiddenDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsAutoPlayDes": MessageLookupByLibrary.simpleMessage("自动播放下一节目"),
    "settingsAutoSync": MessageLookupByLibrary.simpleMessage("自动同步"),
    "settingsAutoSyncDes": MessageLookupByLibrary.simpleMessage("定期在后台刷新所有播客以获取最新单集。"),
    "settingsBackup": MessageLookupByLibrary.simpleMessage("备份"),
    "settingsBackupCategories": MessageLookupByLibrary.simpleMessage("分类"),
    "settingsBackupCategoriesDes": MessageLookupByLibrary.simpleMessage("选择要导出、导入或重置的设置分类。"),
    "settingsBackupCategoriesImportDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsBackupConfirmationDatabaseOverwrite": MessageLookupByLibrary.simpleMessage("确定要清空所选数据库分类并替换为备份数据吗？"),
    "settingsBackupConfirmationDatabaseReset": MessageLookupByLibrary.simpleMessage("确定要重置所选数据库分类吗？"),
    "settingsBackupConfirmationSettingsOverwrite": MessageLookupByLibrary.simpleMessage("确定要覆盖所选分类的当前设置吗？"),
    "settingsBackupConfirmationSettingsReset": MessageLookupByLibrary.simpleMessage("确定要将所选分类的设置恢复为默认值吗？"),
    "settingsBackupDatabase": MessageLookupByLibrary.simpleMessage("数据库"),
    "settingsBackupDatabaseBackupFile": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsBackupDatabaseBackupFileDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsBackupDatabaseCategoriesDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsBackupDatabaseHistory": MessageLookupByLibrary.simpleMessage("播放与订阅历史"),
    "settingsBackupDatabasePlaylists": MessageLookupByLibrary.simpleMessage("播放列表"),
    "settingsBackupDatabasePodcasts": MessageLookupByLibrary.simpleMessage("播客、单集与分组"),
    "settingsBackupDes": MessageLookupByLibrary.simpleMessage("备份应用数据"),
    "settingsBackupFile": MessageLookupByLibrary.simpleMessage("设置备份文件"),
    "settingsBackupLegacyFile": MessageLookupByLibrary.simpleMessage("旧版设置备份文件"),
    "settingsBackupLegacyFileDes": MessageLookupByLibrary.simpleMessage("导入 v0.10 之前创建的备份。"),
    "settingsBackupPassword": MessageLookupByLibrary.simpleMessage("备份密码"),
    "settingsBackupPasswordDes": MessageLookupByLibrary.simpleMessage("可选密码，用于导出时加密备份或在导入时解密。"),
    "settingsBoostVolume": MessageLookupByLibrary.simpleMessage("声音增强水平"),
    "settingsBoostVolumeDes": MessageLookupByLibrary.simpleMessage("修改声音增强水平"),
    "settingsColors": MessageLookupByLibrary.simpleMessage("颜色"),
    "settingsDefaultFilterAndroidAuto": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsDefaultFilterAndroidAutoDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsDefaultFilters": MessageLookupByLibrary.simpleMessage("默认筛选器"),
    "settingsDefaultGrid": MessageLookupByLibrary.simpleMessage("默认布局"),
    "settingsDefaultGridDownload": MessageLookupByLibrary.simpleMessage("下载页"),
    "settingsDefaultGridFavorite": MessageLookupByLibrary.simpleMessage("收藏页"),
    "settingsDefaultGridPodcast": MessageLookupByLibrary.simpleMessage("播客页"),
    "settingsDefaultGridRecent": MessageLookupByLibrary.simpleMessage("最近页"),
    "settingsDiscovery": MessageLookupByLibrary.simpleMessage("再次功能介绍"),
    "settingsDiscoveryDes": MessageLookupByLibrary.simpleMessage("确定要重新启用“发现功能”吗？"),
    "settingsDownloadAskOnForbidden": MessageLookupByLibrary.simpleMessage("在受限网络下开始下载前询问"),
    "settingsDownloadAskOnForbiddenDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsDownloadPosition": MessageLookupByLibrary.simpleMessage("下载位置"),
    "settingsDownloads": MessageLookupByLibrary.simpleMessage("下载"),
    "settingsDownloadsDes": MessageLookupByLibrary.simpleMessage("自动下载、自动删除与受限网络规则"),
    "settingsEpisodeManagement": MessageLookupByLibrary.simpleMessage("单集管理"),
    "settingsExportDes": MessageLookupByLibrary.simpleMessage("导出及恢复所有设置项"),
    "settingsFastForwardSec": MessageLookupByLibrary.simpleMessage("快进时间"),
    "settingsFastForwardSecDes": MessageLookupByLibrary.simpleMessage(
      "修改播放器快进时间",
    ),
    "settingsFeedback": MessageLookupByLibrary.simpleMessage("反馈"),
    "settingsFeedbackDes": MessageLookupByLibrary.simpleMessage("意见与建议"),
    "settingsForbiddenDownloadConnections": MessageLookupByLibrary.simpleMessage("禁止下载的网络连接"),
    "settingsForbiddenDownloadConnectionsDes": MessageLookupByLibrary.simpleMessage("根据上述规则，在所选网络连接下禁止下载。"),
    "settingsFullStop": MessageLookupByLibrary.simpleMessage("完全停止"),
    "settingsFullStopDes": MessageLookupByLibrary.simpleMessage("按下停止按钮时彻底结束应用进程。"),
    "settingsGeneral": MessageLookupByLibrary.simpleMessage("通用"),
    "settingsHistory": MessageLookupByLibrary.simpleMessage("历史记录"),
    "settingsHistoryDes": MessageLookupByLibrary.simpleMessage("收听记录"),
    "settingsHomeTabAdd": MessageLookupByLibrary.simpleMessage("添加新标签页"),
    "settingsHomeTabName": MessageLookupByLibrary.simpleMessage("标签页名称"),
    "settingsHomeTabNew": MessageLookupByLibrary.simpleMessage("新标签页"),
    "settingsHomeTabs": MessageLookupByLibrary.simpleMessage("首页标签页"),
    "settingsInfo": MessageLookupByLibrary.simpleMessage("信息"),
    "settingsInterface": MessageLookupByLibrary.simpleMessage("界面"),
    "settingsInterfaceDes": MessageLookupByLibrary.simpleMessage("界面默认选项"),
    "settingsLanguage": MessageLookupByLibrary.simpleMessage("语言"),
    "settingsLegacy": MessageLookupByLibrary.simpleMessage("设置（旧版）"),
    "settingsLibraries": MessageLookupByLibrary.simpleMessage("开源"),
    "settingsLibrariesDes": MessageLookupByLibrary.simpleMessage("开源项目使用"),
    "settingsLookAndFeel": MessageLookupByLibrary.simpleMessage("外观与体验"),
    "settingsLookAndFeelDes": MessageLookupByLibrary.simpleMessage("颜色、字体与触感反馈"),
    "settingsManageDownload": MessageLookupByLibrary.simpleMessage("下载管理"),
    "settingsManageDownloadDes": MessageLookupByLibrary.simpleMessage(
      "管理下载节目文件",
    ),
    "settingsManufacturerNotificationLayout": MessageLookupByLibrary.simpleMessage("厂商通知栏布局"),
    "settingsMarkListenedSkip": MessageLookupByLibrary.simpleMessage(
      "跳过后标记为已收听",
    ),
    "settingsMarkListenedSkipDes": MessageLookupByLibrary.simpleMessage(
      "当节目被跳过时自动标记为已收听",
    ),
    "settingsMediaControls": MessageLookupByLibrary.simpleMessage("通知栏媒体控制"),
    "settingsMediaControlsDes": MessageLookupByLibrary.simpleMessage("按钮的排列位置可能因 Android 发行版、系统版本及所选按钮而异。"),
    "settingsMenuAutoPlay": MessageLookupByLibrary.simpleMessage("自动播放下一节目"),
    "settingsNetworkCellular": MessageLookupByLibrary.simpleMessage("蜂窝数据确认"),
    "settingsNetworkCellularDes": MessageLookupByLibrary.simpleMessage(
      "在使用蜂窝数据下载前确认",
    ),
    "settingsNewEpisodes": MessageLookupByLibrary.simpleMessage("新单集"),
    "settingsNewEpisodesDes": MessageLookupByLibrary.simpleMessage("新单集判定条件。"),
    "settingsNewEpisodesMark": MessageLookupByLibrary.simpleMessage("标记为新单集"),
    "settingsNewEpisodesMarkAge": MessageLookupByLibrary.simpleMessage("最大发布时间"),
    "settingsNewEpisodesMarkAgeDes": MessageLookupByLibrary.simpleMessage("发布日期晚于…"),
    "settingsNewEpisodesMarkDes": MessageLookupByLibrary.simpleMessage("同步后将单集标记为“新”的条件。"),
    "settingsNewEpisodesMarkDuplicate": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsNewEpisodesMarkDuplicateDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsNewEpisodesMarkNewPodcast": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsNewEpisodesMarkNewPodcastDes": MessageLookupByLibrary.simpleMessage("首次订阅播客时可将其单集标记为新单集。"),
    "settingsNewEpisodesMarkUnseen": MessageLookupByLibrary.simpleMessage("未见过"),
    "settingsNewEpisodesMarkUnseenDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsNewEpisodesUnmark": MessageLookupByLibrary.simpleMessage("取消新单集标记"),
    "settingsNewEpisodesUnmarkAge": MessageLookupByLibrary.simpleMessage("最小发布时间"),
    "settingsNewEpisodesUnmarkAgeDes": MessageLookupByLibrary.simpleMessage("发布日期早于…"),
    "settingsNewEpisodesUnmarkDes": MessageLookupByLibrary.simpleMessage("自动移除单集“新”标记的条件。"),
    "settingsNewEpisodesUnmarkInteracted": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsNewEpisodesUnmarkInteractedDes": MessageLookupByLibrary.simpleMessage("已打开单集详情或选中过该单集。"),
    "settingsNewEpisodesUnmarkPlayed": MessageLookupByLibrary.simpleMessage("已播放"),
    "settingsNewEpisodesUnmarkPlayedDes": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsNewEpisodesUnmarkWaitSync": MessageLookupByLibrary.simpleMessage(
      "",
    ),
    "settingsNewEpisodesUnmarkWaitSyncDes": MessageLookupByLibrary.simpleMessage("仅在同步期间移除“新”标记。"),
    "settingsPauseDownloadOnForbiddenConnected": MessageLookupByLibrary.simpleMessage("按网络状态暂停和恢复下载"),
    "settingsPauseDownloadOnForbiddenConnectedDes": MessageLookupByLibrary.simpleMessage("当网络切换为受限连接时暂停所有下载；当受限连接结束时自动恢复。"),
    "settingsPlayback": MessageLookupByLibrary.simpleMessage("播放"),
    "settingsPlaybackDes": MessageLookupByLibrary.simpleMessage("播放行为设置"),
    "settingsPlayerState": MessageLookupByLibrary.simpleMessage("音频播放器状态"),
    "settingsPopupMenu": MessageLookupByLibrary.simpleMessage("节目弹出菜单"),
    "settingsPopupMenuDes": MessageLookupByLibrary.simpleMessage("修改节目弹出菜单"),
    "settingsPrefrence": MessageLookupByLibrary.simpleMessage("首选项"),
    "settingsRequirements": MessageLookupByLibrary.simpleMessage("条件组合"),
    "settingsRequirementsAll": MessageLookupByLibrary.simpleMessage("全部满足"),
    "settingsRequirementsAny": MessageLookupByLibrary.simpleMessage("满足任一"),
    "settingsRequirementsDes": MessageLookupByLibrary.simpleMessage("除上述条件外，需全部满足或满足以下任一条件。"),
    "settingsReset": MessageLookupByLibrary.simpleMessage("重置"),
    "settingsRewindSec": MessageLookupByLibrary.simpleMessage("快退时间"),
    "settingsRewindSecDes": MessageLookupByLibrary.simpleMessage("修改播放器快退时间"),
    "settingsSTAuto": MessageLookupByLibrary.simpleMessage("自动睡眠模式"),
    "settingsSTAutoDes": MessageLookupByLibrary.simpleMessage("定期开启睡眠模式"),
    "settingsSTDefaultTime": MessageLookupByLibrary.simpleMessage("默认时长"),
    "settingsSTDefautTimeDes": MessageLookupByLibrary.simpleMessage("睡眠模式默认时长"),
    "settingsSTMode": MessageLookupByLibrary.simpleMessage("自动睡眠模式默认时长"),
    "batchDelete": MessageLookupByLibrary.simpleMessage("批量删除"),
    "batchDownload": MessageLookupByLibrary.simpleMessage("批量下载"),
    "batchPause": MessageLookupByLibrary.simpleMessage("批量暂停"),
    "batchResume": MessageLookupByLibrary.simpleMessage("批量继续"),
    "deselectAll": MessageLookupByLibrary.simpleMessage("取消全选"),
    "downloadDirectoryEpisodes": m_dlDirEp,
    "downloadTabAvailable": MessageLookupByLibrary.simpleMessage("未下载单集"),
    "downloadTabDownloaded": MessageLookupByLibrary.simpleMessage("已下载与任务"),
    "pauseAll": MessageLookupByLibrary.simpleMessage("全部暂停"),
    "resumeAll": MessageLookupByLibrary.simpleMessage("全部继续"),
    "selectAll": MessageLookupByLibrary.simpleMessage("全选"),
    "settingsSTKillApp": MessageLookupByLibrary.simpleMessage("定时结束后关闭应用"),
    "settingsSTKillAppDes": MessageLookupByLibrary.simpleMessage(
      "睡眠定时器倒计时结束并暂停后，保存播放进度并彻底关闭进程以节省电量。",
    ),
    "settingsSTWaitEpisodeEnd": MessageLookupByLibrary.simpleMessage("播完当前集后停止"),
    "settingsSTWaitEpisodeEndDes": MessageLookupByLibrary.simpleMessage("睡眠定时器到期后，等待当前播放的单集结束后再停止播放。"),
    "settingsSearchApi": MessageLookupByLibrary.simpleMessage("默认搜索 API"),
    "settingsSearchEngine": MessageLookupByLibrary.simpleMessage("默认网页搜索引擎"),
    "settingsSearchMode": MessageLookupByLibrary.simpleMessage("默认使用网页搜索"),
    "settingsSpeeds": MessageLookupByLibrary.simpleMessage("播放速度"),
    "settingsSpeedsDes": MessageLookupByLibrary.simpleMessage("设置播放速度选项"),
    "settingsSyncing": MessageLookupByLibrary.simpleMessage("同步"),
    "settingsSyncingDes": MessageLookupByLibrary.simpleMessage("在后台更新播客"),
    "settingsSyncingInterval": MessageLookupByLibrary.simpleMessage("同步间隔"),
    "settingsTapToOpenPopupMenu": MessageLookupByLibrary.simpleMessage(
      "轻点打开弹出菜单",
    ),
    "settingsTapToOpenPopupMenuDes": MessageLookupByLibrary.simpleMessage(
      "开启后您需长按打开节目页",
    ),
    "settingsTheme": MessageLookupByLibrary.simpleMessage("主题"),
    "settingsTrueBlack": MessageLookupByLibrary.simpleMessage("纯黑模式"),
    "settingsTrueBlackDes": MessageLookupByLibrary.simpleMessage("在深色主题下使用纯黑背景表面"),
    "settingsUseSystemAccentColor": MessageLookupByLibrary.simpleMessage("使用系统强调色"),
    "share": MessageLookupByLibrary.simpleMessage("分享"),
    "showNotesFonts": MessageLookupByLibrary.simpleMessage("节目简介字体"),
    "size": MessageLookupByLibrary.simpleMessage("大小"),
    "skipSecondsAtEnd": MessageLookupByLibrary.simpleMessage("结束跳过秒数"),
    "skipSecondsAtStart": MessageLookupByLibrary.simpleMessage("开头跳过秒数"),
    "skipSilence": MessageLookupByLibrary.simpleMessage("跳过无声"),
    "skipToNext": MessageLookupByLibrary.simpleMessage("下一首"),
    "skipToPrevious": MessageLookupByLibrary.simpleMessage("跳到上一集"),
    "sleepTimer": MessageLookupByLibrary.simpleMessage("睡眠模式"),
    "sleepTimerCancel": MessageLookupByLibrary.simpleMessage("取消定时器"),
    "sleepTimerExpireAt": MessageLookupByLibrary.simpleMessage("到期时间"),
    "sleepTimerStart": MessageLookupByLibrary.simpleMessage("启动定时器"),
    "sleepTimerWait": MessageLookupByLibrary.simpleMessage("等待单集播完"),
    "sleepTimerWaitFor": MessageLookupByLibrary.simpleMessage("等待时长（分钟）"),
    "sortBy": MessageLookupByLibrary.simpleMessage("排序方式"),
    "sortOrder": MessageLookupByLibrary.simpleMessage("排序顺序"),
    "status": MessageLookupByLibrary.simpleMessage("状态"),
    "statusAuthError": MessageLookupByLibrary.simpleMessage("验证错误"),
    "statusFail": MessageLookupByLibrary.simpleMessage("失败"),
    "statusSuccess": MessageLookupByLibrary.simpleMessage("成功"),
    "stop": MessageLookupByLibrary.simpleMessage("停止"),
    "subscribe": MessageLookupByLibrary.simpleMessage("订阅"),
    "subscribeExportDes": MessageLookupByLibrary.simpleMessage("导出 OPML 文件"),
    "subscribed": MessageLookupByLibrary.simpleMessage("已订阅"),
    "suggestName": MessageLookupByLibrary.simpleMessage("为 Tsacdop-Fork 提议新名称！"),
    "sync": MessageLookupByLibrary.simpleMessage("同步"),
    "syncFinished": MessageLookupByLibrary.simpleMessage("同步完成"),
    "syncNow": MessageLookupByLibrary.simpleMessage("立即同步"),
    "syncStarted": MessageLookupByLibrary.simpleMessage("同步已开始"),
    "systemDefault": MessageLookupByLibrary.simpleMessage("系统默认"),
    "timeLastPlayed": m32,
    "timeLeft": m33,
    "to": m34,
    "toastAddPlaylist": MessageLookupByLibrary.simpleMessage("添加到播放列表"),
    "toastBackupRestoreFailure": MessageLookupByLibrary.simpleMessage("备份恢复失败！"),
    "toastBackupRestoreSuccess": MessageLookupByLibrary.simpleMessage("备份恢复成功！"),
    "toastDiscovery": MessageLookupByLibrary.simpleMessage("重启应用后可查看"),
    "toastFileError": MessageLookupByLibrary.simpleMessage("文件错误，导入失败"),
    "toastFileNotValid": MessageLookupByLibrary.simpleMessage("文件错误"),
    "toastHomeGroupNotSupport": MessageLookupByLibrary.simpleMessage(
      "Home 分组不支持此功能",
    ),
    "toastImportSettingsSuccess": MessageLookupByLibrary.simpleMessage(
      "导入设置成功",
    ),
    "toastOneGroup": MessageLookupByLibrary.simpleMessage("请至少选择一个分组"),
    "toastPodcastRecovering": MessageLookupByLibrary.simpleMessage("恢复中，请稍后"),
    "toastReadFile": MessageLookupByLibrary.simpleMessage("读取文件成功"),
    "toastRecoverFailed": MessageLookupByLibrary.simpleMessage("恢复订阅失败"),
    "toastRemovePlaylist": MessageLookupByLibrary.simpleMessage("从播放列表移除"),
    "toastResetSuccessful": MessageLookupByLibrary.simpleMessage("重置成功！"),
    "toastRestart": MessageLookupByLibrary.simpleMessage("请立即重启应用。"),
    "toastSettingSaved": MessageLookupByLibrary.simpleMessage("设置已保存"),
    "toastTimeEqualEnd": MessageLookupByLibrary.simpleMessage("与结束时刻相同"),
    "toastTimeEqualStart": MessageLookupByLibrary.simpleMessage("与起始时刻相同"),
    "translate": MessageLookupByLibrary.simpleMessage("翻译"),
    "translators": MessageLookupByLibrary.simpleMessage("翻译者"),
    "understood": MessageLookupByLibrary.simpleMessage("了解"),
    "undo": MessageLookupByLibrary.simpleMessage("撤销"),
    "unlike": MessageLookupByLibrary.simpleMessage("取消喜欢"),
    "unliked": MessageLookupByLibrary.simpleMessage("从收藏移除"),
    "unsupported": MessageLookupByLibrary.simpleMessage("不支持"),
    "updateDate": MessageLookupByLibrary.simpleMessage("更新日期"),
    "updateEpisodesCount": m35,
    "updateFailed": MessageLookupByLibrary.simpleMessage("更新失败"),
    "username": MessageLookupByLibrary.simpleMessage("用户名"),
    "usernameRequired": MessageLookupByLibrary.simpleMessage("用户名为空"),
    "version": m36,
    "vpn": MessageLookupByLibrary.simpleMessage("VPN"),
    "weeksCount": m37,
    "welcome": MessageLookupByLibrary.simpleMessage("欢迎使用 Tsacdop！"),
    "wifi": MessageLookupByLibrary.simpleMessage("Wi-Fi"),
    "yearsCount": m38,
    "settingsBackupOPMLCategoriesDes": MessageLookupByLibrary.simpleMessage("选择要导出的 OPML 文件分类。"),
    "settingsBackupOPMLCategoriesGroupedPodcasts": MessageLookupByLibrary.simpleMessage("按分组整理的播客"),
    "settingsBackupOPMLCategoriesGroupedPodcastsDes": MessageLookupByLibrary.simpleMessage("大多数播放器不支持分组，导入时可能会导致播客重复出现。"),
    "settingsBackupOPMLCategoriesPlainPodcasts": MessageLookupByLibrary.simpleMessage("播客列表"),
    "settingsBackupOPMLCategoriesPlainPodcastsDes": MessageLookupByLibrary.simpleMessage("适合不支持递归解析分组的播放器的纯播客列表。"),
    "settingsDownloadPositionDes": MessageLookupByLibrary.simpleMessage("保存新下载文件的文件夹："),
    "exportSyncLogs": MessageLookupByLibrary.simpleMessage("导出同步日志"),
    "deleteLogs": MessageLookupByLibrary.simpleMessage("删除日志"),
    "saveLoggerLog": MessageLookupByLibrary.simpleMessage("保存运行日志"),
    "playlistEmpty": MessageLookupByLibrary.simpleMessage("播放列表为空"),
    "playlistOptionEmpty": MessageLookupByLibrary.simpleMessage("空白列表"),
    "playlistOptionEmptyDes": MessageLookupByLibrary.simpleMessage("稍后手动添加单集"),
    "playlistOptionRandom10": MessageLookupByLibrary.simpleMessage("随机 10 集"),
    "playlistOptionRandom10Des": MessageLookupByLibrary.simpleMessage("随机添加 10 集单集到播放列表"),
    "playlistOptionLatest10": MessageLookupByLibrary.simpleMessage("最新 10 集"),
    "playlistOptionLatest10Des": MessageLookupByLibrary.simpleMessage("添加最新更新的 10 集单集到播放列表"),
    "playlistOptionLocalFolderDes": MessageLookupByLibrary.simpleMessage("选择一个本地文件夹"),
    "link": MessageLookupByLibrary.simpleMessage("链接"),
    "donate": MessageLookupByLibrary.simpleMessage("赞赏"),
    "visit": MessageLookupByLibrary.simpleMessage("访问"),
    "total": MessageLookupByLibrary.simpleMessage("共 "),
    "gpodderStatusSucceeded": MessageLookupByLibrary.simpleMessage("成功"),
    "gpodderStatusFailed": MessageLookupByLibrary.simpleMessage("失败"),
    "gpodderStatusUnauthorized": MessageLookupByLibrary.simpleMessage("未授权"),
    "gpodderStatusUnknown": MessageLookupByLibrary.simpleMessage("未知"),
    "logoutSuccessfully": MessageLookupByLibrary.simpleMessage("已退出登录"),
    "deviceId": MessageLookupByLibrary.simpleMessage("设备 ID"),
    "deviceName": MessageLookupByLibrary.simpleMessage("设备名称"),
    "visitGpodder": MessageLookupByLibrary.simpleMessage("访问 gpodder.net"),
    "manageSubscriptionsOnline": MessageLookupByLibrary.simpleMessage("在线管理订阅"),
    "fullSync": MessageLookupByLibrary.simpleMessage("完全同步"),
    "fullSyncDes": MessageLookupByLibrary.simpleMessage("同步出错时使用"),
    "pickButton": m39,
  };
}
