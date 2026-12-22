import 'dart:math';

import 'package:android_tool/page/aquarium/aquarium_models.dart';

/* ─────────────────────────── 缸体 / 灯光 / 皮肤 ─────────────────────────── */

class BiomeSpec {
  final String id;
  final String title;
  final String subtitle;
  final bool isTopDown;
  final double baseTempC;
  final String accentColor;
  final String background;

  const BiomeSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.isTopDown,
    required this.baseTempC,
    required this.accentColor,
    required this.background,
  });
}

const List<BiomeSpec> BIOMES = [
  BiomeSpec(
    id: 'marine_reef',
    title: '海水珊瑚礁',
    subtitle: '真 3D 蓝海光束 · 礁鱼与大白鲨奇遇',
    isTopDown: false,
    baseTempC: 25.5,
    accentColor: '#38BDF8',
    background: 'bg_marine_reef.jpg',
  ),
  BiomeSpec(
    id: 'freshwater_planted',
    title: '淡水自然草缸',
    subtitle: 'ADA 溪流森景 · 灯鱼群游与水草氧珠',
    isTopDown: false,
    baseTempC: 24.0,
    accentColor: '#34D399',
    background: 'bg_freshwater.jpg',
  ),
  BiomeSpec(
    id: 'koi_pond',
    title: '中式锦鲤池',
    subtitle: '俯视柔性脊柱 · 睡莲涟漪与落枫细雨',
    isTopDown: true,
    baseTempC: 20.5,
    accentColor: '#FB7185',
    background: 'bg_koi_pond.jpg',
  ),
];

BiomeSpec biomeFromId(String? raw) {
  for (final b in BIOMES) {
    if (b.id == raw) return b;
  }
  return BIOMES[0];
}

class LightingModeSpec {
  final String id;
  final String label;
  const LightingModeSpec(this.id, this.label);
}

const List<LightingModeSpec> LIGHTING_MODES = [
  LightingModeSpec('auto_clock', '跟随真实时间'),
  LightingModeSpec('daylight', '清透日光'),
  LightingModeSpec('dusk', '黄昏余晖'),
  LightingModeSpec('night_lamp', '深夜蓝灯'),
];

const Map<String, Map<String, String>> SKIN_LABELS = {
  'realistic': {'label': '高清拟真', 'short': '拟真'},
  'cartoon': {'label': '清透卡通', 'short': '卡通'},
};

const Map<String, String> TIME_PHASE_LABELS = {
  'DAWN': '清晨微光',
  'DAY': '晴朗日照',
  'DUSK': '黄昏琥珀',
  'NIGHT': '静谧夜灯',
};

String resolveTimePhase(String mode, [int? nowMs]) {
  if (mode == 'daylight') return 'DAY';
  if (mode == 'dusk') return 'DUSK';
  if (mode == 'night_lamp') return 'NIGHT';
  final hour = DateTime.fromMillisecondsSinceEpoch(nowMs ?? DateTime.now().millisecondsSinceEpoch).hour;
  if (hour >= 5 && hour <= 8) return 'DAWN';
  if (hour >= 9 && hour <= 16) return 'DAY';
  if (hour >= 17 && hour <= 19) return 'DUSK';
  return 'NIGHT';
}

/* ─────────────────────────── 物种图鉴 ─────────────────────────── */

class FishSpeciesSpec {
  final String id;
  final String biome;
  final String name;
  final String englishName;
  final String shape;
  final String rarity;
  final int price;
  final String primaryColor;
  final String secondaryColor;
  final String accentColor;
  final String variantName;
  final String variantPrimaryColor;
  final String variantSecondaryColor;
  final String variantAccentColor;
  final double cruiseSpeed;
  final bool schooling;
  final bool isBottomDweller;
  final bool isJelly;
  final double minYRatio;
  final double maxYRatio;
  final double baseSize;
  final double lifespanDays;
  final String description;

  const FishSpeciesSpec({
    required this.id,
    required this.biome,
    required this.name,
    required this.englishName,
    required this.shape,
    required this.rarity,
    required this.price,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.variantName,
    required this.variantPrimaryColor,
    required this.variantSecondaryColor,
    required this.variantAccentColor,
    required this.cruiseSpeed,
    required this.schooling,
    required this.isBottomDweller,
    this.isJelly = false,
    required this.minYRatio,
    required this.maxYRatio,
    required this.baseSize,
    required this.lifespanDays,
    required this.description,
  });
}

const Map<String, Map<String, String>> RARITY = {
  'COMMON': {'label': '常见', 'color': '#94A3B8'},
  'UNCOMMON': {'label': '雅致', 'color': '#38BDF8'},
  'RARE': {'label': '珍稀', 'color': '#C084FC'},
  'LEGENDARY': {'label': '传说变异', 'color': '#FBBF24'},
};

const List<FishSpeciesSpec> FISH_SPECIES = [
  // ── 海水珊瑚礁缸（9 种）────────────────────────────────────
  FishSpeciesSpec(
    id: 'marine_clownfish', biome: 'marine_reef', name: '公子小丑鱼', englishName: 'Ocellaris Clownfish',
    shape: 'CLOWNFISH', rarity: 'COMMON', price: 35,
    primaryColor: '#FF6B1A', secondaryColor: '#FDF8F5', accentColor: '#1F1612',
    variantName: '黑冰雪印小丑', variantPrimaryColor: '#232730', variantSecondaryColor: '#F4F9FF', variantAccentColor: '#FF8E3C',
    cruiseSpeed: 48, schooling: false, isBottomDweller: false,
    minYRatio: 0.28, maxYRatio: 0.76, baseSize: 1.0, lifespanDays: 22,
    description: '爱在海葵附近摇摇摆摆，好奇心重，是海缸里最亲人的小太阳。',
  ),
  FishSpeciesSpec(
    id: 'marine_blue_tang', biome: 'marine_reef', name: '蓝倒吊', englishName: 'Regal Blue Tang',
    shape: 'TANG', rarity: 'UNCOMMON', price: 65,
    primaryColor: '#1D6CE0', secondaryColor: '#111827', accentColor: '#FACC15',
    variantName: '星夜靛蓝吊', variantPrimaryColor: '#312E81', variantSecondaryColor: '#38BDF8', variantAccentColor: '#FEF08A',
    cruiseSpeed: 62, schooling: false, isBottomDweller: false,
    minYRatio: 0.16, maxYRatio: 0.62, baseSize: 1.24, lifespanDays: 26,
    description: '标志性宝石蓝配亮黄尾鳍，游速轻快，据说记忆真的只有七秒。',
  ),
  FishSpeciesSpec(
    id: 'marine_yellow_tang', biome: 'marine_reef', name: '黄金吊', englishName: 'Yellow Tang',
    shape: 'TANG', rarity: 'UNCOMMON', price: 60,
    primaryColor: '#FDE047', secondaryColor: '#F59E0B', accentColor: '#FFFEF0',
    variantName: '白金柠檬吊', variantPrimaryColor: '#FEF9C3', variantSecondaryColor: '#FBBF24', variantAccentColor: '#38BDF8',
    cruiseSpeed: 58, schooling: false, isBottomDweller: false,
    minYRatio: 0.20, maxYRatio: 0.68, baseSize: 1.18, lifespanDays: 25,
    description: '像一片在蓝海里飘动的柠檬阳光，爱啄食微藻，是天然除藻小帮手。',
  ),
  FishSpeciesSpec(
    id: 'marine_emperor_angel', biome: 'marine_reef', name: '帝王神仙', englishName: 'Emperor Angelfish',
    shape: 'ANGELFISH', rarity: 'RARE', price: 120,
    primaryColor: '#2563EB', secondaryColor: '#FACC15', accentColor: '#0F172A',
    variantName: '蓝金御纹神仙', variantPrimaryColor: '#1E3A8A', variantSecondaryColor: '#67E8F9', variantAccentColor: '#FDE047',
    cruiseSpeed: 46, schooling: false, isBottomDweller: false,
    minYRatio: 0.24, maxYRatio: 0.72, baseSize: 1.38, lifespanDays: 30,
    description: '自带王者气场的独行侠，细密蓝黄条纹在丁达尔光束下熠熠生辉。',
  ),
  FishSpeciesSpec(
    id: 'marine_royal_gramma', biome: 'marine_reef', name: '双色草莓', englishName: 'Royal Gramma',
    shape: 'TETRA', rarity: 'COMMON', price: 45,
    primaryColor: '#A855F7', secondaryColor: '#FACC15', accentColor: '#F472B6',
    variantName: '极光紫霞草莓', variantPrimaryColor: '#EC4899', variantSecondaryColor: '#38BDF8', variantAccentColor: '#FEF08A',
    cruiseSpeed: 52, schooling: false, isBottomDweller: false,
    minYRatio: 0.36, maxYRatio: 0.80, baseSize: 0.94, lifespanDays: 20,
    description: '前半身霓虹紫、后半身明亮黄，仿佛把海边日落穿在了身上。',
  ),
  FishSpeciesSpec(
    id: 'marine_firefish', biome: 'marine_reef', name: '紫雷达', englishName: 'Purple Firefish',
    shape: 'GUPPY', rarity: 'UNCOMMON', price: 75,
    primaryColor: '#F8FAFC', secondaryColor: '#C026D3', accentColor: '#FB7185',
    variantName: '流光霓虹雷达', variantPrimaryColor: '#E0F2FE', variantSecondaryColor: '#6366F1', variantAccentColor: '#2DD4BF',
    cruiseSpeed: 56, schooling: false, isBottomDweller: false,
    minYRatio: 0.22, maxYRatio: 0.65, baseSize: 1.02, lifespanDays: 21,
    description: '高挑背鳍像一根优雅的小天线，受惊时会闪电般一窜，平时爱静静悬停。',
  ),
  FishSpeciesSpec(
    id: 'marine_moon_jelly', biome: 'marine_reef', name: '月光水母', englishName: 'Moon Jellyfish',
    shape: 'JELLYFISH', rarity: 'RARE', price: 135,
    primaryColor: '#7DD3FC', secondaryColor: '#E879F9', accentColor: '#F0F9FF',
    variantName: '深海星辰水母', variantPrimaryColor: '#2DD4BF', variantSecondaryColor: '#FDE047', variantAccentColor: '#FFFFFF',
    cruiseSpeed: 24, schooling: false, isBottomDweller: false, isJelly: true,
    minYRatio: 0.14, maxYRatio: 0.68, baseSize: 1.18, lifespanDays: 28,
    description: '随着伞盖轻柔收缩在水中脉动浮沉，夜灯下泛出梦幻微光，大白鲨都不敢惹。',
  ),
  FishSpeciesSpec(
    id: 'marine_blood_shrimp', biome: 'marine_reef', name: '火焰白袜虾', englishName: 'Fire Cleaner Shrimp',
    shape: 'SHRIMP', rarity: 'UNCOMMON', price: 58,
    primaryColor: '#DC2626', secondaryColor: '#F8FAFC', accentColor: '#FCA5A5',
    variantName: '星尘琉璃白袜虾', variantPrimaryColor: '#FB7185', variantSecondaryColor: '#E0F2FE', variantAccentColor: '#FDE047',
    cruiseSpeed: 34, schooling: false, isBottomDweller: true,
    minYRatio: 0.64, maxYRatio: 0.77, baseSize: 0.96, lifespanDays: 20,
    description: '穿着雪白长袜和长触须的海缸小医生，最爱在珊瑚礁缝间漫步清理。',
  ),
  FishSpeciesSpec(
    id: 'marine_reef_crab', biome: 'marine_reef', name: '珊瑚红礁蟹', englishName: 'Red Reef Crab',
    shape: 'CRAB', rarity: 'UNCOMMON', price: 52,
    primaryColor: '#EA580C', secondaryColor: '#FB923C', accentColor: '#FED7AA',
    variantName: '琉璃紫礁蟹', variantPrimaryColor: '#9333EA', variantSecondaryColor: '#C084FC', variantAccentColor: '#FDE047',
    cruiseSpeed: 26, schooling: false, isBottomDweller: true,
    minYRatio: 0.73, maxYRatio: 0.78, baseSize: 0.95, lifespanDays: 24,
    description: '举着一对小钳子在白沙上横着走的礁石管家，看到大白鲨会飞速横向开溜。',
  ),

  // ── 淡水自然草缸（8 种）────────────────────────────────────
  FishSpeciesSpec(
    id: 'fresh_neon_tetra', biome: 'freshwater_planted', name: '红绿灯鱼', englishName: 'Neon Tetra',
    shape: 'TETRA', rarity: 'COMMON', price: 25,
    primaryColor: '#00E5FF', secondaryColor: '#FF3B5C', accentColor: '#E0F7FA',
    variantName: '钻石冰蓝灯鱼', variantPrimaryColor: '#7DD3FC', variantSecondaryColor: '#A855F7', variantAccentColor: '#FFFFFF',
    cruiseSpeed: 58, schooling: true, isBottomDweller: false,
    minYRatio: 0.24, maxYRatio: 0.68, baseSize: 0.78, lifespanDays: 18,
    description: '天生的群游小精灵，三五成群穿梭在水草间，电光蓝红带如流水星河。',
  ),
  FishSpeciesSpec(
    id: 'fresh_discus', biome: 'freshwater_planted', name: '七彩神仙', englishName: 'Turquoise Discus',
    shape: 'DISCUS', rarity: 'RARE', price: 125,
    primaryColor: '#06B6D4', secondaryColor: '#F97316', accentColor: '#EF4444',
    variantName: '冰蓝松石七彩', variantPrimaryColor: '#38BDF8', variantSecondaryColor: '#E0F2FE', variantAccentColor: '#FBBF24',
    cruiseSpeed: 38, schooling: true, isBottomDweller: false,
    minYRatio: 0.22, maxYRatio: 0.66, baseSize: 1.36, lifespanDays: 30,
    description: '热带观赏鱼之王，身形圆润如满月，在水草清影间从容巡游。',
  ),
  FishSpeciesSpec(
    id: 'fresh_angelfish', biome: 'freshwater_planted', name: '银翼燕鱼', englishName: 'Freshwater Angelfish',
    shape: 'ANGELFISH', rarity: 'UNCOMMON', price: 68,
    primaryColor: '#E2E8F0', secondaryColor: '#1E293B', accentColor: '#F59E0B',
    variantName: '三色大理石燕鱼', variantPrimaryColor: '#FEF3C7', variantSecondaryColor: '#0F172A', variantAccentColor: '#EA580C',
    cruiseSpeed: 42, schooling: false, isBottomDweller: false,
    minYRatio: 0.18, maxYRatio: 0.64, baseSize: 1.28, lifespanDays: 26,
    description: '高挑飘逸如水上风帆，性格优雅克制，偶尔会盯着玻璃外的你发呆。',
  ),
  FishSpeciesSpec(
    id: 'fresh_guppy', biome: 'freshwater_planted', name: '火焰孔雀鱼', englishName: 'Sunset Guppy',
    shape: 'GUPPY', rarity: 'COMMON', price: 32,
    primaryColor: '#38BDF8', secondaryColor: '#FF6B35', accentColor: '#FDE047',
    variantName: '紫罗兰礼服孔雀', variantPrimaryColor: '#312E81', variantSecondaryColor: '#E879F9', variantAccentColor: '#67E8F9',
    cruiseSpeed: 52, schooling: true, isBottomDweller: false,
    minYRatio: 0.16, maxYRatio: 0.56, baseSize: 0.92, lifespanDays: 16,
    description: '拖着半透明火焰大尾裙的活跃小生，最容易在草缸里开枝散叶繁殖鱼苗。',
  ),
  FishSpeciesSpec(
    id: 'fresh_panda_cory', biome: 'freshwater_planted', name: '熊猫鼠鱼', englishName: 'Panda Corydoras',
    shape: 'CORYDORAS', rarity: 'UNCOMMON', price: 52,
    primaryColor: '#F5EFE6', secondaryColor: '#1E293B', accentColor: '#FDA4AF',
    variantName: '黄金白化鼠鱼', variantPrimaryColor: '#FEF3C7', variantSecondaryColor: '#F59E0B', variantAccentColor: '#F472B6',
    cruiseSpeed: 44, schooling: true, isBottomDweller: true,
    minYRatio: 0.72, maxYRatio: 0.90, baseSize: 0.90, lifespanDays: 22,
    description: '长着熊猫黑眼圈的底栖清道夫，整天贴着细沙拱来拱去，蠢萌又敬业。',
  ),
  FishSpeciesSpec(
    id: 'fresh_ranchu', biome: 'freshwater_planted', name: '樱花兰寿', englishName: 'Sakura Ranchu',
    shape: 'CLOWNFISH', rarity: 'RARE', price: 110,
    primaryColor: '#FFF5F5', secondaryColor: '#FB7185', accentColor: '#F97316',
    variantName: '朱顶玉脂兰寿', variantPrimaryColor: '#FFFFFF', variantSecondaryColor: '#EF4444', variantAccentColor: '#FDE047',
    cruiseSpeed: 36, schooling: false, isBottomDweller: false,
    minYRatio: 0.28, maxYRatio: 0.74, baseSize: 1.24, lifespanDays: 28,
    description: '圆滚滚摇尾扭臀的樱花胖金鱼，看到手指贴玻璃就会拼命游过来讨吃。',
  ),
  FishSpeciesSpec(
    id: 'fresh_crystal_shrimp', biome: 'freshwater_planted', name: '红白水晶虾', englishName: 'Crystal Red Shrimp',
    shape: 'SHRIMP', rarity: 'UNCOMMON', price: 46,
    primaryColor: '#DC2626', secondaryColor: '#FDFBF7', accentColor: '#FCA5A5',
    variantName: '黑白金刚水晶虾', variantPrimaryColor: '#18181B', variantSecondaryColor: '#FFFFFF', variantAccentColor: '#38BDF8',
    cruiseSpeed: 30, schooling: false, isBottomDweller: true,
    minYRatio: 0.64, maxYRatio: 0.77, baseSize: 0.88, lifespanDays: 18,
    description: '草缸界的瓷器小精灵，红白相间如锦鲤微缩版，最爱抱在莫斯水草上啃微藻。',
  ),
  FishSpeciesSpec(
    id: 'fresh_fire_red_shrimp', biome: 'freshwater_planted', name: '极火虾', englishName: 'Painted Fire Red Shrimp',
    shape: 'SHRIMP', rarity: 'COMMON', price: 34,
    primaryColor: '#EF4444', secondaryColor: '#DC2626', accentColor: '#FCA5A5',
    variantName: '蓝丝绒琉璃虾', variantPrimaryColor: '#2563EB', variantSecondaryColor: '#60A5FA', variantAccentColor: '#BAE6FD',
    cruiseSpeed: 32, schooling: false, isBottomDweller: true,
    minYRatio: 0.64, maxYRatio: 0.77, baseSize: 0.86, lifespanDays: 18,
    description: '通体饱满如烤漆宝石红的草缸爆缸明星，勤快除藻、繁殖力满满！',
  ),

  // ── 中式庭院锦鲤池（6 大品系）───────────────────────────────
  FishSpeciesSpec(
    id: 'koi_kohaku', biome: 'koi_pond', name: '红白锦鲤', englishName: 'Kohaku Koi',
    shape: 'KOI_TOPDOWN', rarity: 'COMMON', price: 45,
    primaryColor: '#FDFBF7', secondaryColor: '#E6392E', accentColor: '#FFA585',
    variantName: '丹顶御红白', variantPrimaryColor: '#FFFFFF', variantSecondaryColor: '#DC2626', variantAccentColor: '#FDE047',
    cruiseSpeed: 44, schooling: true, isBottomDweller: false,
    minYRatio: 0.12, maxYRatio: 0.88, baseSize: 1.12, lifespanDays: 30,
    description: '“始于红白，终于红白”的锦鲤正统，纯雪白底配朱砂绯斑，游姿气度非凡。',
  ),
  FishSpeciesSpec(
    id: 'koi_sanke', biome: 'koi_pond', name: '大正三色', englishName: 'Taisho Sanke',
    shape: 'KOI_TOPDOWN', rarity: 'UNCOMMON', price: 72,
    primaryColor: '#FDFBF7', secondaryColor: '#EA4335', accentColor: '#1A1D24',
    variantName: '墨韵翡翠三色', variantPrimaryColor: '#F8FAFC', variantSecondaryColor: '#F97316', variantAccentColor: '#0F172A',
    cruiseSpeed: 42, schooling: true, isBottomDweller: false,
    minYRatio: 0.12, maxYRatio: 0.88, baseSize: 1.18, lifespanDays: 30,
    description: '白底红斑上点缀如水墨落点的黑墨斑，宛如一幅在青泉里流动的国画。',
  ),
  FishSpeciesSpec(
    id: 'koi_showa', biome: 'koi_pond', name: '昭和三色', englishName: 'Showa Sanshoku',
    shape: 'KOI_TOPDOWN', rarity: 'RARE', price: 115,
    primaryColor: '#1F242D', secondaryColor: '#E6392E', accentColor: '#F8FAFC',
    variantName: '赤焰玄金昭和', variantPrimaryColor: '#111827', variantSecondaryColor: '#FB923C', variantAccentColor: '#FDE047',
    cruiseSpeed: 46, schooling: false, isBottomDweller: false,
    minYRatio: 0.12, maxYRatio: 0.88, baseSize: 1.24, lifespanDays: 32,
    description: '玄墨为底、绯红雪白交错，沉稳威严，在暗青色池水中极具张力。',
  ),
  FishSpeciesSpec(
    id: 'koi_yamabuki', biome: 'koi_pond', name: '山吹黄金', englishName: 'Yamabuki Ogon',
    shape: 'KOI_TOPDOWN', rarity: 'UNCOMMON', price: 80,
    primaryColor: '#FACC15', secondaryColor: '#F59E0B', accentColor: '#FEF9C3',
    variantName: '鎏金龙凤锦鲤', variantPrimaryColor: '#FDE047', variantSecondaryColor: '#FFB703', variantAccentColor: '#FFFFFF',
    cruiseSpeed: 45, schooling: true, isBottomDweller: false,
    minYRatio: 0.12, maxYRatio: 0.88, baseSize: 1.16, lifespanDays: 30,
    description: '通体熠熠生辉的琉璃金鳞，游过睡莲叶下如同一道招财纳福的暖光。',
  ),
  FishSpeciesSpec(
    id: 'koi_platinum', biome: 'koi_pond', name: '白金锦鲤', englishName: 'Platinum Ogon',
    shape: 'KOI_TOPDOWN', rarity: 'RARE', price: 128,
    primaryColor: '#F1F5F9', secondaryColor: '#CBD5E1', accentColor: '#BAE6FD',
    variantName: '月华银纱锦鲤', variantPrimaryColor: '#FFFFFF', variantSecondaryColor: '#7DD3FC', variantAccentColor: '#E0F2FE',
    cruiseSpeed: 43, schooling: false, isBottomDweller: false,
    minYRatio: 0.12, maxYRatio: 0.88, baseSize: 1.20, lifespanDays: 32,
    description: '银雪素裹、泛着淡淡珍珠光泽，月夜池塘中宛若一尾游动的清冷月光。',
  ),
  FishSpeciesSpec(
    id: 'koi_asagi', biome: 'koi_pond', name: '浅黄锦鲤', englishName: 'Asagi Koi',
    shape: 'KOI_TOPDOWN', rarity: 'RARE', price: 105,
    primaryColor: '#60A5FA', secondaryColor: '#F97316', accentColor: '#E0F2FE',
    variantName: '天青胭脂鲤', variantPrimaryColor: '#38BDF8', variantSecondaryColor: '#FB7185', variantAccentColor: '#FFFFFF',
    cruiseSpeed: 44, schooling: true, isBottomDweller: false,
    minYRatio: 0.12, maxYRatio: 0.88, baseSize: 1.15, lifespanDays: 30,
    description: '背部呈清雅天青网鳞，腹侧与胸鳍根部染着一抹胭脂绯红，古韵十足。',
  ),
];

final Map<String, FishSpeciesSpec> _speciesById = {
  for (final s in FISH_SPECIES) s.id: s,
};

FishSpeciesSpec getSpecies(String id) => _speciesById[id] ?? FISH_SPECIES[0];

List<FishSpeciesSpec> speciesForBiome(String biome) =>
    FISH_SPECIES.where((s) => s.biome == biome).toList();

/// 物种贴图文件名（与 images/aquarium 目录一致）
const Map<String, String> _SPECIES_SPRITE = {
  'marine_clownfish': 'fish_marine_clownfish.png',
  'marine_blue_tang': 'fish_marine_blue_tang.png',
  'marine_yellow_tang': 'fish_marine_yellow_tang.png',
  'marine_emperor_angel': 'fish_marine_emperor_angel.png',
  'marine_royal_gramma': 'fish_marine_royal_gramma.png',
  'marine_firefish': 'fish_marine_firefish.png',
  'marine_moon_jelly': 'fish_marine_moon_jelly.png',
  'marine_blood_shrimp': 'fish_marine_blood_shrimp.png',
  'marine_reef_crab': 'benthic_crab.png',
  'fresh_neon_tetra': 'fish_fresh_neon_tetra.png',
  'fresh_discus': 'fish_fresh_discus.png',
  'fresh_angelfish': 'fish_fresh_angelfish.png',
  'fresh_guppy': 'fish_fresh_guppy.png',
  'fresh_panda_cory': 'fish_fresh_panda_cory.png',
  'fresh_ranchu': 'fish_fresh_ranchu.png',
  'fresh_crystal_shrimp': 'fish_fresh_crystal_shrimp.png',
  'fresh_fire_red_shrimp': 'fish_fresh_fire_red_shrimp.png',
  'koi_kohaku': 'koi_kohaku.png',
  'koi_sanke': 'koi_sanke.png',
  'koi_showa': 'koi_showa.png',
  'koi_yamabuki': 'koi_yamabuki.png',
  'koi_platinum': 'koi_platinum.png',
  'koi_asagi': 'koi_asagi.png',
};

String? speciesSpriteFile(String speciesId) => _SPECIES_SPRITE[speciesId];

String? koiFinFile(String speciesId) {
  final sprite = speciesSpriteFile(speciesId);
  if (sprite == null || !sprite.startsWith('koi_')) return null;
  return sprite.replaceAll('.png', '_fin.png');
}

/* ─────────────────────────── 性格 / 成长阶段 / 疾病 ─────────────────────────── */

class PersonalitySpec {
  final String label;
  final String tagline;
  const PersonalitySpec(this.label, this.tagline);
}

const Map<String, PersonalitySpec> PERSONALITIES = {
  'philosopher': PersonalitySpec('摸鱼哲学家', '每三秒悟一次鱼生，第四秒忘掉'),
  'foodie': PersonalitySpec('干饭王', '水面一响，冲锋第一名'),
  'poet': PersonalitySpec('水草诗人', '喜欢盯着光束和泡泡写短句'),
  'shy': PersonalitySpec('社恐慢热鱼', '敲玻璃会躲，但偷偷在看你'),
  'critic': PersonalitySpec('毒舌评委', '对水质、造景和你的作息很有意见'),
  'lucky': PersonalitySpec('锦鲤锦囊', '自带好运 buff，总想给你打气'),
};

const List<String> PERSONALITY_IDS = [
  'philosopher',
  'foodie',
  'poet',
  'shy',
  'critic',
  'lucky',
];

class LifeStageSpec {
  final String label;
  final double sizeMultiplier;
  const LifeStageSpec(this.label, this.sizeMultiplier);
}

const Map<String, LifeStageSpec> LIFE_STAGES = {
  'FRY': LifeStageSpec('鱼苗', 0.56),
  'JUVENILE': LifeStageSpec('幼鱼', 0.78),
  'ADULT': LifeStageSpec('成年', 1.0),
  'PRIME': LifeStageSpec('壮年', 1.15),
  'ELDER': LifeStageSpec('暮年', 1.12),
};

class IllnessSpec {
  final String label;
  final String symptomHint;
  const IllnessSpec(this.label, this.symptomHint);
}

const Map<String, IllnessSpec> ILLNESSES = {
  'none': IllnessSpec('健康', '活力充沛'),
  'lethargy': IllnessSpec('有点打蔫', '水温或水质波动，换水或喂鱼药可很快恢复'),
  'white_spot': IllnessSpec('小白点', '身上沾了小雪点，点一下净水/鱼药即可治愈'),
  'overfed': IllnessSpec('吃撑了', '刚才抢食太猛，稍作消化或换水就好'),
};

/* ─────────────────────────── 造景目录 ─────────────────────────── */

class DecorSpec {
  final String id;
  final String biome;
  final String name;
  final String preferredSlot;
  final int price;
  final String primaryColor;
  final String secondaryColor;
  final String bonusType;
  final int bonusPercent;
  final String description;

  const DecorSpec({
    required this.id,
    required this.biome,
    required this.name,
    required this.preferredSlot,
    required this.price,
    required this.primaryColor,
    required this.secondaryColor,
    required this.bonusType,
    required this.bonusPercent,
    required this.description,
  });
}

const List<Map<String, String>> DECOR_SLOTS = [
  {'id': 'back_left', 'label': '后景左'},
  {'id': 'back_center', 'label': '后景中'},
  {'id': 'back_right', 'label': '后景右'},
  {'id': 'front_left', 'label': '前景左'},
  {'id': 'front_right', 'label': '前景右'},
];

const Map<String, String> DECOR_BONUS_LABELS = {
  'WATER_STABILITY': '稳水质',
  'BREED_CHANCE': '促繁殖',
  'BUBBLE_OXYGEN': '增氧气泡',
  'SHELL_INCOME': '贝壳加成',
};

const List<DecorSpec> DECOR_CATALOG = [
  // 海水造景
  DecorSpec(id: 'decor_marine_acropora', biome: 'marine_reef', name: '珊瑚鹿角丛', preferredSlot: 'back_left', price: 0, primaryColor: '#FB7185', secondaryColor: '#FDA4AF', bonusType: 'WATER_STABILITY', bonusPercent: 12, description: '鲜活的粉红鹿角珊瑚，为礁鱼提供天然庇护与净水微生态。'),
  DecorSpec(id: 'decor_marine_seafan', biome: 'marine_reef', name: '紫霓海扇', preferredSlot: 'back_right', price: 0, primaryColor: '#A855F7', secondaryColor: '#C084FC', bonusType: 'BREED_CHANCE', bonusPercent: 15, description: '随洋流轻轻舒展的扇形软珊瑚，深受小丑鱼与神仙鱼喜爱。'),
  DecorSpec(id: 'decor_marine_anemone', biome: 'marine_reef', name: '荧光奶嘴海葵', preferredSlot: 'front_left', price: 55, primaryColor: '#34D399', secondaryColor: '#F472B6', bonusType: 'BREED_CHANCE', bonusPercent: 22, description: '触手如绸缎般轻晃，是小丑鱼最钟爱的产卵温柔乡。'),
  DecorSpec(id: 'decor_marine_shipwreck', biome: 'marine_reef', name: '微缩沉船古堡', preferredSlot: 'back_center', price: 95, primaryColor: '#785A46', secondaryColor: '#2DD4BF', bonusType: 'SHELL_INCOME', bonusPercent: 20, description: '长满青苔的古老船骸，偶尔能翻出亮晶晶的贝壳币。'),
  DecorSpec(id: 'decor_marine_pearl_clam', biome: 'marine_reef', name: '吐泡珍珠贝群', preferredSlot: 'front_right', price: 65, primaryColor: '#FDE68A', secondaryColor: '#E0F2FE', bonusType: 'BUBBLE_OXYGEN', bonusPercent: 25, description: '周期开合吐出通透珍珠气泡，给整缸带来生机。'),
  DecorSpec(id: 'decor_marine_volcano', biome: 'marine_reef', name: '海底气泡火山', preferredSlot: 'back_center', price: 110, primaryColor: '#475569', secondaryColor: '#38BDF8', bonusType: 'BUBBLE_OXYGEN', bonusPercent: 35, description: '源源不断冒出细密微泡的迷你海山，显著提升鱼群活力。'),
  // 淡水造景
  DecorSpec(id: 'decor_fresh_driftwood', biome: 'freshwater_planted', name: 'ADA 枯木造景', preferredSlot: 'back_left', price: 0, primaryColor: '#6B4F3B', secondaryColor: '#4ADE80', bonusType: 'WATER_STABILITY', bonusPercent: 15, description: '自然沉水杜鹃根，缠绕翠绿莫斯，构建经典溪流骨架。'),
  DecorSpec(id: 'decor_fresh_valisneria', biome: 'freshwater_planted', name: '翠波水榕丛', preferredSlot: 'back_right', price: 0, primaryColor: '#22C55E', secondaryColor: '#86EFAC', bonusType: 'WATER_STABILITY', bonusPercent: 18, description: '随滤水轻轻摇曳的修长水草，持续净化水质并释放氧珠。'),
  DecorSpec(id: 'decor_fresh_red_rotala', biome: 'freshwater_planted', name: '宫廷红草林', preferredSlot: 'back_center', price: 60, primaryColor: '#FB7185', secondaryColor: '#4ADE80', bonusType: 'BREED_CHANCE', bonusPercent: 20, description: '在光照下泛出暖红叶尖的茂密水草，鱼苗最爱藏身其中。'),
  DecorSpec(id: 'decor_fresh_moss_stone', biome: 'freshwater_planted', name: '青龙莫斯石', preferredSlot: 'front_left', price: 48, primaryColor: '#64748B', secondaryColor: '#34D399', bonusType: 'WATER_STABILITY', bonusPercent: 14, description: '覆满绒绿莫斯的青龙溪石，熊猫鼠鱼特别爱在旁边歇脚。'),
  DecorSpec(id: 'decor_fresh_airstone', biome: 'freshwater_planted', name: '细雾氧气石', preferredSlot: 'front_right', price: 55, primaryColor: '#CBD5E1', secondaryColor: '#7DD3FC', bonusType: 'BUBBLE_OXYGEN', bonusPercent: 30, description: '稳定释放如香槟般细腻的上升微泡，整缸看着都解压。'),
  DecorSpec(id: 'decor_fresh_shrine_arch', biome: 'freshwater_planted', name: '溪涧青石拱桥', preferredSlot: 'back_center', price: 90, primaryColor: '#94A3B8', secondaryColor: '#10B981', bonusType: 'SHELL_INCOME', bonusPercent: 18, description: '鱼群穿梭于石拱门下的雅致景致，让草缸平添一分灵气。'),
  // 锦鲤池造景
  DecorSpec(id: 'decor_koi_lotus_pink', biome: 'koi_pond', name: '粉荷睡莲群', preferredSlot: 'back_right', price: 0, primaryColor: '#22C55E', secondaryColor: '#F9A8D4', bonusType: 'BREED_CHANCE', bonusPercent: 18, description: '浮于池面的睡莲与田田荷叶，锦鲤拂过时会轻轻摇曳。'),
  DecorSpec(id: 'decor_koi_taihu_rock', biome: 'koi_pond', name: '太湖青假山', preferredSlot: 'back_left', price: 0, primaryColor: '#64748B', secondaryColor: '#4ADE80', bonusType: 'WATER_STABILITY', bonusPercent: 16, description: '苏式园林太湖叠石配青苔，为锦鲤池定下山水气韵。'),
  DecorSpec(id: 'decor_koi_white_lotus', biome: 'koi_pond', name: '素白玉睡莲', preferredSlot: 'front_left', price: 58, primaryColor: '#16A34A', secondaryColor: '#FFFBEB', bonusType: 'WATER_STABILITY', bonusPercent: 18, description: '清雅白莲浮水而开，夜灯微照时格外静谧治愈。'),
  DecorSpec(id: 'decor_koi_stone_lantern', biome: 'koi_pond', name: '池畔石灯笼', preferredSlot: 'front_right', price: 88, primaryColor: '#78716C', secondaryColor: '#FDE047', bonusType: 'SHELL_INCOME', bonusPercent: 22, description: '傍晚与深夜自动点亮一盏暖黄纸灯，映照锦鲤粼粼波影。'),
  DecorSpec(id: 'decor_koi_maple_branch', biome: 'koi_pond', name: '探水红枫枝', preferredSlot: 'back_center', price: 78, primaryColor: '#DC2626', secondaryColor: '#FB923C', bonusType: 'BREED_CHANCE', bonusPercent: 20, description: '一枝红枫探入水面，微风吹过便有枫叶飘落生涟漪。'),
  DecorSpec(id: 'decor_koi_bamboo_spout', biome: 'koi_pond', name: '竹筒惊鹿泉', preferredSlot: 'back_right', price: 105, primaryColor: '#65A30D', secondaryColor: '#BAE6FD', bonusType: 'BUBBLE_OXYGEN', bonusPercent: 30, description: '青竹引泉缓缓落水，持续荡出清冽涟漪并稳住满池活水。'),
];

final Map<String, DecorSpec> _decorById = {
  for (final d in DECOR_CATALOG) d.id: d,
};

DecorSpec? getDecor(String id) => _decorById[id];

List<DecorSpec> decorForBiome(String biome) =>
    DECOR_CATALOG.where((d) => d.biome == biome).toList();

/* ─────────────────────────── 鱼粮 / 道具 / 奇遇 ─────────────────────────── */

class FoodSpec {
  final String id;
  final String label;
  final int price;
  final double satietyGain;
  final double growthBoostMinutes;
  final double moodGain;
  final double breedBoost;
  final String color;
  final String description;
  final String? shopItemId;

  const FoodSpec({
    required this.id,
    required this.label,
    required this.price,
    required this.satietyGain,
    required this.growthBoostMinutes,
    required this.moodGain,
    required this.breedBoost,
    required this.color,
    required this.description,
    this.shopItemId,
  });
}

const List<FoodSpec> FOODS = [
  FoodSpec(
    id: 'basic_flake', label: '基础薄片粮', price: 0, satietyGain: 18, growthBoostMinutes: 45,
    moodGain: 6, breedBoost: 0, color: '#EAB308',
    description: '无限供应的日常鱼粮，随时点水面即可投喂。',
  ),
  FoodSpec(
    id: 'brine_shrimp', label: '营养丰年虾', price: 18, satietyGain: 32, growthBoostMinutes: 180,
    moodGain: 14, breedBoost: 0.25, color: '#FB7185', shopItemId: 'item_brine_shrimp',
    description: '高蛋白鲜虾粮，大幅加速鱼苗成长并提升成鱼繁殖欲。',
  ),
  FoodSpec(
    id: 'spirulina_gold', label: '增色螺旋藻', price: 24, satietyGain: 28, growthBoostMinutes: 140,
    moodGain: 18, breedBoost: 0.15, color: '#34D399', shopItemId: 'item_spirulina',
    description: '精品天然藻粮，让鱼鳞色泽更透亮，还能轻微减少水质负担。',
  ),
];

final Map<String, FoodSpec> FOOD_MAP = {for (final f in FOODS) f.id: f};

FoodSpec foodFromId(String? raw) => FOOD_MAP[raw] ?? FOODS[0];

class ShopItemSpec {
  final String id;
  final String label;
  final int price;
  final int packCount;
  final String icon;
  final String description;

  const ShopItemSpec({
    required this.id,
    required this.label,
    required this.price,
    required this.packCount,
    required this.icon,
    required this.description,
  });
}

const List<ShopItemSpec> SHOP_ITEMS = [
  ShopItemSpec(id: 'item_brine_shrimp', label: '营养丰年虾 ×5', price: 18, packCount: 5, icon: '🦐', description: '加速成长 + 提升求偶繁殖概率的高营养鱼粮'),
  ShopItemSpec(id: 'item_spirulina', label: '增色螺旋藻 ×5', price: 24, packCount: 5, icon: '🌿', description: '高心情值 + 温和低污染精品鱼粮'),
  ShopItemSpec(id: 'item_purifier', label: '净水精华 ×3', price: 20, packCount: 3, icon: '💧', description: '瞬间让整缸恢复 100% 透亮活水并抚平鱼群情绪'),
  ShopItemSpec(id: 'item_medicine', label: '温柔鱼药 ×3', price: 22, packCount: 3, icon: '💊', description: '温和治愈全缸打蔫、白点与撑肚，恢复满满活力'),
  ShopItemSpec(id: 'item_breed_essence', label: '促繁水草露 ×2', price: 38, packCount: 2, icon: '🌸', description: '若缸内有同种健康成年鱼，立即促成一次浪漫求偶产卵'),
  ShopItemSpec(id: 'item_starlight_charm', label: '星光守护符 ×1', price: 98, packCount: 1, icon: '🌟', description: '佩戴给最爱的一条鱼，使其永久定格壮年，不再老去'),
];

final Map<String, ShopItemSpec> SHOP_ITEM_MAP = {
  for (final i in SHOP_ITEMS) i.id: i,
};

class WonderSpec {
  final String id;
  final String biome;
  final String title;
  final String subtitle;
  final int rewardShells;
  final String icon;

  const WonderSpec({
    required this.id,
    required this.biome,
    required this.title,
    required this.subtitle,
    required this.rewardShells,
    required this.icon,
  });
}

const List<WonderSpec> WONDER_EVENTS = [
  WonderSpec(id: 'wonder_shark_prowl', biome: 'marine_reef', title: '大白鲨巡游', subtitle: '霸主掠过珊瑚礁，引发鱼群惊散与喷泉式重聚（绝不伤你的鱼）', rewardShells: 12, icon: '🦈'),
  WonderSpec(id: 'wonder_whale_shark', biome: 'marine_reef', title: '深海鲸鲨过境', subtitle: '温柔巨物缓缓划过远海深蓝，洒下星点浮光', rewardShells: 18, icon: '🐋'),
  WonderSpec(id: 'wonder_oxygen_pearling', biome: 'freshwater_planted', title: '水草光合氧珠浴', subtitle: '阳光穿透水草叶尖，整缸升起绵密银亮氧珠', rewardShells: 12, icon: '🫧'),
  WonderSpec(id: 'wonder_maple_drift', biome: 'koi_pond', title: '红枫落池', subtitle: '数片秋日红枫悠悠飘落水面，锦鲤好奇围拢轻啄', rewardShells: 12, icon: '🍁'),
  WonderSpec(id: 'wonder_courtyard_rain', biome: 'koi_pond', title: '庭院细雨涟漪', subtitle: '丝丝细雨点破静谧池面，层层双圈涟漪交织晕开', rewardShells: 15, icon: '🌧️'),
];

List<WonderSpec> wondersForBiome(String biome) =>
    WONDER_EVENTS.where((w) => w.biome == biome).toList();

/* ─────────────────────────── 语录 / 命名 ─────────────────────────── */

const Map<String, List<String>> DEFAULT_NAMES = {
  'marine_reef': ['橘宝', '蓝胖子', '泡芙', '波子汽水', '小珊瑚', '海盐', '柠萌', '星仔', '阿礁', '浪花', '蓝莓', '霓虹'],
  'freshwater_planted': ['灯仔', '清溪', '青团', '小薄荷', '糯米团', '翠芽', '浮萍', '滚滚', '莫斯', '小七', '阿榕', '溪溪'],
  'koi_pond': ['朱砂', '太白', '阿锦', '绯云', '踏雪', '流金', '青岚', '荷露', '墨羽', '丹顶', '岁岁', '长安'],
};

String pickDefaultName(String biome, Iterable<String> existingNames) {
  final pool = DEFAULT_NAMES[biome] ?? ['小鱼'];
  final used = existingNames.toSet();
  final unused = pool.where((n) => !used.contains(n)).toList();
  if (unused.isNotEmpty) {
    return unused[Random().nextInt(unused.length)];
  }
  final base = pool[Random().nextInt(pool.length)];
  return '$base${Random().nextInt(97) + 2}';
}

const List<String> FAREWELL_LINES = [
  '谢谢你每天来看我，水里的日子因为有你而闪闪发光。',
  '我要顺着月光游回大海啦，别难过，我留了一枚星光鳞片给你。',
  '这一生游过很多礁石与睡莲，最开心的还是遇见你。',
  '尾巴已经摇不动啦，但每一次投喂我都记得，再会。',
  '下辈子还想做一条在你这缸里游来游去的小鱼。',
];

String farewellQuote(String name) {
  final line = FAREWELL_LINES[Random().nextInt(FAREWELL_LINES.length)];
  return '$name：$line';
}

/* ─────────────────────────── 鱼实体派生属性 ─────────────────────────── */

double lifeProgress(FishEntity fish) {
  if (fish.lifespanDays <= 0) return 0;
  return min(1.2, max(0, fish.ageHours / (fish.lifespanDays * 24)));
}

String lifeStageOf(FishEntity fish) {
  if (fish.growthHours < 8) return 'FRY';
  if (fish.growthHours < 30) return 'JUVENILE';
  if (fish.hasStarlightCharm) return 'PRIME';
  final p = lifeProgress(fish);
  if (p < 0.58) return 'ADULT';
  if (p < 0.84) return 'PRIME';
  return 'ELDER';
}

int companionDaysOf(FishEntity fish) {
  return max(1, (fish.ageHours / 24).floor());
}

int remainingDaysOf(FishEntity fish) {
  if (fish.hasStarlightCharm) return 999;
  return max(0, ((fish.lifespanDays * 24 - fish.ageHours) / 24).round());
}

bool isBreedable(FishEntity fish) {
  final stage = lifeStageOf(fish);
  return (stage == 'ADULT' || stage == 'PRIME') &&
      fish.illnessId == 'none' &&
      fish.satiety >= 60 &&
      fish.health >= 75 &&
      fish.breedCooldownHours <= 0;
}

/// HEX 颜色字符串解析（#RRGGBB / #RGB）
int hexToArgb(String hex, [double alpha = 1.0]) {
  var h = hex.replaceAll('#', '');
  if (h.length == 3) {
    h = '${h[0]}${h[0]}${h[1]}${h[1]}${h[2]}${h[2]}';
  }
  final n = int.tryParse(h, radix: 16) ?? 0xFFFFFF;
  final a = (alpha.clamp(0.0, 1.0) * 255).round();
  return (a << 24) | (n & 0xFFFFFF);
}

String biomeTitle(String biomeId) {
  if (biomeId == 'marine_reef') return '海水珊瑚礁';
  if (biomeId == 'freshwater_planted') return '淡水自然草缸';
  return '中式锦鲤池';
}
