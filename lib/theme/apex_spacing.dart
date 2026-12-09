import 'package:material_ui/material_ui.dart';

/// 全站间距刻度（单位：逻辑像素）。
///
/// 页面与组件里的内边距、间隙统一从这里取值：数值集中写在一处，
/// 后续要整体收紧或放宽页面密度，只改本文件即可。
abstract final class ApexSpacing {
  /// 0 —— 不留白。
  static const double gap0 = 0;

  /// 2 —— 标签内的最小间隙。
  static const double gap2 = 2;

  /// 3 —— 行内元素之间的最小间隙。
  static const double gap3 = 3;

  /// 4 —— 图标与文字、徽标内边距。
  static const double gap4 = 4;

  /// 5 —— 胶囊标签的纵向内边距。
  static const double gap5 = 5;

  /// 6 —— 紧凑控件与小徽标的内边距。
  static const double gap6 = 6;

  /// 7 —— 窄屏紧凑布局的内边距。
  static const double gap7 = 7;

  /// 8 —— 列表项与卡片之间的标准间距。
  static const double gap8 = 8;

  /// 9 —— 胶囊标签的横向内边距。
  static const double gap9 = 9;

  /// 10 —— 列表项内的纵向内边距。
  static const double gap10 = 10;

  /// 12 —— 卡片内的标准内边距。
  static const double gap12 = 12;

  /// 14 —— 行内标签的纵向内边距。
  static const double gap14 = 14;

  /// 16 —— 区块内的标准内边距。
  static const double gap16 = 16;

  /// 18 —— 内容卡片的内边距。
  static const double gap18 = 18;

  /// 20 —— 大区块与独立卡片的内边距。
  static const double gap20 = 20;

  /// 22 —— 首页大卡片的内边距。
  static const double gap22 = 22;

  /// 24 —— 页面级区块的内边距。
  static const double gap24 = 24;

  /// 28 —— 大页面区块的内边距。
  static const double gap28 = 28;

  /// 32 —— 空状态与居中内容的内边距。
  static const double gap32 = 32;

}

/// 页面级内边距预设。
///
/// 各页面主体滚动区的留白规则一致，这里集中定义，
/// 避免同一份留白在多个页面各写一遍数字。
abstract final class ApexInsets {
  /// 页面主体：左右 20、上 8、下 32。
  static const EdgeInsets page = EdgeInsets.fromLTRB(20, 8, 20, 32);

  /// 页面主体（底部留白收紧版）：左右 20、上 8、下 28。
  static const EdgeInsets pageCompact = EdgeInsets.fromLTRB(20, 8, 20, 28);

  /// 页面主体（顶部带标题区）：左右 20、上 12、下 32。
  static const EdgeInsets pageHeader = EdgeInsets.fromLTRB(20, 12, 20, 32);

  /// 页面主体（窄留白）：左右 16、上 8、下 32。
  static const EdgeInsets pageNarrow = EdgeInsets.fromLTRB(16, 8, 16, 32);

  /// 页面主体（窄留白 + 顶部标题区）：左右 16、上 12、下 32。
  static const EdgeInsets pageNarrowHeader = EdgeInsets.fromLTRB(16, 12, 16, 32);
}
