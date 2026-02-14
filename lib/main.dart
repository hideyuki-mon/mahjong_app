import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';

/// Gemini APIキー（Google AI Studioで取得: https://aistudio.google.com/apikey）
/// 以下を実際のAPIキーに置き換えてください。
const String _geminiApiKey = 'AIzaSyCIzqFDqIIIQ5eZN5UL3cwT3yOXgJu97UU';

/// 麻雀牌の一覧（選択式UI用）
const List<String> _allMahjongTiles = [
  '1萬', '2萬', '3萬', '4萬', '5萬', '6萬', '7萬', '8萬', '9萬',
  '1筒', '2筒', '3筒', '4筒', '5筒', '6筒', '7筒', '8筒', '9筒',
  '1索', '2索', '3索', '4索', '5索', '6索', '7索', '8索', '9索',
  '東', '南', '西', '北', '白', '發', '中',
];

/// 麻雀のゲーム条件（点数計算用）
class GameCondition {
  const GameCondition({
    required this.jikaze,
    required this.bakaze,
    required this.isOya,
    required this.nakiTypes,
    required this.machiType,
    required this.doraCount,
    required this.isTsumo,
  });

  final String jikaze; // 自風: 東/南/西/北
  final String bakaze; // 場風: 東/南/西/北
  final bool isOya; // 親（true）or 子（false）
  final List<String> nakiTypes; // 鳴き: チー, ポン, カン（空なら門前）
  final String machiType; // 待ちの形
  final int doraCount; // ドラの枚数
  final bool isTsumo; // ツモ（true）or ロン（false）

  bool get isMenzen => nakiTypes.isEmpty;

  String toPromptContext() {
    final nakiStr = isMenzen
        ? '門前'
        : '鳴き（${nakiTypes.join('、')}）';
    return '【ゲーム条件】'
        '自風: $jikaze, 場風: $bakaze, '
        '${isOya ? "親" : "子"}, '
        '$nakiStr, '
        '待ち: $machiType, '
        'ドラ: ${doraCount}枚, '
        '${isTsumo ? "ツモ和了" : "ロン和了"}。';
  }
}

void main() {
  runApp(const MahjongScoreApp());
}

/// 麻雀点数計算カメラアプリのルートウィジェット
class MahjongScoreApp extends StatelessWidget {
  const MahjongScoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '麻雀点数計算',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green.shade700),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

/// ホーム画面：カメラ起動・撮影開始
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('麻雀点数計算'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.camera_alt,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                '手牌を撮影して\n役と点数を計算',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 48),
              FilledButton.icon(
                onPressed: () => _pickImage(context, ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('カメラで撮影'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _pickImage(context, ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('ギャラリーから選択'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: source);

    if (context.mounted && image != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PhotoConfirmationScreen(image: image),
        ),
      );
    }
  }
}

/// 撮影した写真の確認画面
class PhotoConfirmationScreen extends StatelessWidget {
  const PhotoConfirmationScreen({
    super.key,
    required this.image,
  });

  final XFile image;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('写真確認'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: FutureBuilder(
                  future: image.readAsBytes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData && snapshot.data != null) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          snapshot.data!,
                          fit: BoxFit.contain,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Text('画像の読み込みに失敗しました: ${snapshot.error}');
                    }
                    return const CircularProgressIndicator();
                  },
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lightbulb_outline,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '読み取り精度UP: 明るい場所で、牌が正面からはっきり写るように撮影してください',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (context) =>
                                ConditionSelectionScreen(image: image),
                          ),
                        );
                      },
                      icon: const Icon(Icons.settings),
                      label: const Text('条件を選択して解析'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 条件選択画面
class ConditionSelectionScreen extends StatefulWidget {
  const ConditionSelectionScreen({
    super.key,
    required this.image,
  });

  final XFile image;

  @override
  State<ConditionSelectionScreen> createState() =>
      _ConditionSelectionScreenState();
}

class _ConditionSelectionScreenState extends State<ConditionSelectionScreen> {
  String _jikaze = '東';
  String _bakaze = '東';
  bool _isOya = false;
  final List<String> _nakiTypes = [];
  String _machiType = '不明';
  int _doraCount = 0;
  bool _isTsumo = true;

  static const _jikazeOptions = ['東', '南', '西', '北'];
  static const _bakazeOptions = ['東', '南', '西', '北'];
  static const _machiOptions = [
    '不明',
    '単騎',
    '両面',
    '嵌張',
    '辺張',
    '双碰',
    '多面待ち',
  ];

  void _toggleNaki(String type) {
    setState(() {
      if (_nakiTypes.contains(type)) {
        _nakiTypes.remove(type);
      } else {
        _nakiTypes.add(type);
      }
    });
  }

  GameCondition _buildCondition() {
    return GameCondition(
      jikaze: _jikaze,
      bakaze: _bakaze,
      isOya: _isOya,
      nakiTypes: List.from(_nakiTypes),
      machiType: _machiType,
      doraCount: _doraCount,
      isTsumo: _isTsumo,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('条件選択'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: SizedBox(
              height: 120,
              child: FutureBuilder(
                future: widget.image.readAsBytes(),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data != null) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        snapshot.data!,
                        fit: BoxFit.contain,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('場の状況'),
                  _buildChipRow(
                    label: '親/子',
                    options: const ['子', '親'],
                    selected: _isOya ? '親' : '子',
                    onSelect: (v) => setState(() => _isOya = v == '親'),
                  ),
                  _buildChipRow(
                    label: '自風',
                    options: _jikazeOptions,
                    selected: _jikaze,
                    onSelect: (v) => setState(() => _jikaze = v),
                  ),
                  _buildChipRow(
                    label: '場風',
                    options: _bakazeOptions,
                    selected: _bakaze,
                    onSelect: (v) => setState(() => _bakaze = v),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionTitle('鳴き（チー・ポン・カン）'),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('門前'),
                        selected: _nakiTypes.isEmpty,
                        onSelected: (_) =>
                            setState(() => _nakiTypes.clear()),
                      ),
                      FilterChip(
                        label: const Text('チー'),
                        selected: _nakiTypes.contains('チー'),
                        onSelected: (_) => _toggleNaki('チー'),
                      ),
                      FilterChip(
                        label: const Text('ポン'),
                        selected: _nakiTypes.contains('ポン'),
                        onSelected: (_) => _toggleNaki('ポン'),
                      ),
                      FilterChip(
                        label: const Text('カン'),
                        selected: _nakiTypes.contains('カン'),
                        onSelected: (_) => _toggleNaki('カン'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildSectionTitle('待ちの形'),
                  _buildChipRow(
                    label: '',
                    options: _machiOptions,
                    selected: _machiType,
                    onSelect: (v) => setState(() => _machiType = v),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionTitle('ドラ'),
                  Row(
                    children: [
                      Text('$_doraCount 枚',
                          style: Theme.of(context).textTheme.titleMedium),
                      Expanded(
                        child: Slider(
                          value: _doraCount.toDouble(),
                          min: 0,
                          max: 5,
                          divisions: 5,
                          label: '$_doraCount枚',
                          onChanged: (v) =>
                              setState(() => _doraCount = v.round()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildSectionTitle('和了方法'),
                  _buildChipRow(
                    label: '',
                    options: const ['ツモ', 'ロン'],
                    selected: _isTsumo ? 'ツモ' : 'ロン',
                    onSelect: (v) => setState(() => _isTsumo = v == 'ツモ'),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (context) => TileEditScreen(
                              image: widget.image,
                              condition: _buildCondition(),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('牌を読み取って修正'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _buildChipRow({
    required String label,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelect,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Text(label,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          Wrap(
            spacing: 8,
            children: options.map((opt) {
              final isSelected = opt == selected;
              return FilterChip(
                label: Text(opt),
                selected: isSelected,
                onSelected: (_) => onSelect(opt),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// 牌リストの読み取り・手動修正画面
class TileEditScreen extends StatefulWidget {
  const TileEditScreen({
    super.key,
    required this.image,
    required this.condition,
  });

  final XFile image;
  final GameCondition condition;

  @override
  State<TileEditScreen> createState() => _TileEditScreenState();
}

class _TileEditScreenState extends State<TileEditScreen> {
  bool _isLoading = true;
  List<String> _selectedTiles = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchTilesFromImage();
  }

  List<String> _parseTileString(String s) {
    if (s.isEmpty) return [];
    return s.split(RegExp(r'[,\s、]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }

  String _normalizeTile(String t) {
    if (t == '発') return '發';
    return t;
  }

  List<String> _filterValidTiles(List<String> tiles) {
    return tiles.map(_normalizeTile).where((t) => _allMahjongTiles.contains(t)).toList();
  }

  void _addTile(String tile) {
    setState(() {
      final count = _selectedTiles.where((t) => t == tile).length;
      if (count < 4) _selectedTiles = [..._selectedTiles, tile]..sort(_tileSortOrder);
    });
  }

  void _removeTileAt(int index) {
    setState(() => _selectedTiles = [..._selectedTiles]..removeAt(index));
  }

  int _tileSortOrder(String a, String b) {
    final ai = _allMahjongTiles.indexOf(a);
    final bi = _allMahjongTiles.indexOf(b);
    return ai.compareTo(bi);
  }

  Future<void> _fetchTilesFromImage() async {
    if (_geminiApiKey.isEmpty ||
        _geminiApiKey.contains('ここにあなたのキーを貼り付け')) {
      setState(() {
        _isLoading = false;
        _selectedTiles = [];
        _errorMessage = 'APIキーが設定されていません。';
      });
      return;
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-2.0-flash',
        apiKey: _geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.1,
          maxOutputTokens: 256,
        ),
      );

      final imageBytes = await widget.image.readAsBytes();
      const promptText = '''この麻雀牌の画像に写っている全ての牌を識別してください。

【出力形式】以下の形式で、カンマ区切りで1行のみ出力してください。他に説明文は不要です。
形式例: 1萬,2萬,3萬,4筒,5筒,6筒,白,白,白,發,發,東,東,東

牌の表記ルール:
- 萬子: 1萬,2萬,...9萬
- 筒子: 1筒,2筒,...9筒
- 索子: 1索,2索,...9索
- 字牌: 東,南,西,北,白,發,中

画像に写っている牌を全て、上記形式で1行で出力してください。''';

      final response = await model.generateContent([
        Content.multi([
          TextPart(promptText),
          DataPart('image/jpeg', imageBytes),
        ]),
      ]);

      final text = response.text?.trim() ?? '';
      final parsed = _parseTileString(text);
      final valid = _filterValidTiles(parsed);
      valid.sort(_tileSortOrder);

      if (mounted) {
        setState(() {
          _isLoading = false;
          _selectedTiles = valid;
          _errorMessage = valid.isEmpty ? '牌の読み取りに失敗しました。' : null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _selectedTiles = [];
          _errorMessage = '読み取り中にエラーが発生しました:\n$e';
        });
      }
    }
  }

  void _onCalculate() {
    if (_selectedTiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('牌を選択してください')),
      );
      return;
    }
    final tileListStr = _selectedTiles.join(',');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ResultScreen(
          tileList: tileListStr,
          condition: widget.condition,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('牌の確認・修正'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          if (!_isLoading && _selectedTiles.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _fetchTilesFromImage();
              },
              tooltip: '再読み取り',
            ),
        ],
      ),
      body: _isLoading ? _buildLoading() : _buildEditor(),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 24),
          Text('画像から牌を読み取り中...'),
        ],
      ),
    );
  }

  Widget _buildEditor() {
    if (_errorMessage != null && _selectedTiles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64,
                  color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 16),
              Text(_errorMessage!, textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
              const SizedBox(height: 24),
              FilledButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('再試行'),
                onPressed: () {
                  setState(() => _isLoading = true);
                  _fetchTilesFromImage();
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.grid_view),
                label: const Text('牌から選択して入力'),
                onPressed: () {
                  setState(() {
                    _errorMessage = null;
                    _selectedTiles = [];
                  });
                },
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('手牌（${_selectedTiles.length}枚）',
                      style: Theme.of(context).textTheme.titleSmall),
                  if (_selectedTiles.isNotEmpty)
                    TextButton.icon(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('全てクリア'),
                      onPressed: () => setState(() => _selectedTiles = []),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _selectedTiles.asMap().entries.map((e) {
                    return InputChip(
                      label: Text(e.value),
                      onDeleted: () => _removeTileAt(e.key),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Text('牌をタップして追加',
              style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTileGroup('萬子', _allMahjongTiles.take(9).toList()),
                _buildTileGroup('筒子', _allMahjongTiles.skip(9).take(9).toList()),
                _buildTileGroup('索子', _allMahjongTiles.skip(18).take(9).toList()),
                _buildTileGroup('字牌', _allMahjongTiles.skip(27).take(7).toList()),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _selectedTiles.isEmpty ? null : _onCalculate,
                icon: const Icon(Icons.analytics),
                label: const Text('役と点数を計算する'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTileGroup(String label, List<String> tiles) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: tiles.map((tile) {
              final count = _selectedTiles.where((t) => t == tile).length;
              final canAdd = count < 4;
              return FilterChip(
                label: Text('$tile${count > 0 ? ' ($count)' : ''}'),
                selected: count > 0,
                onSelected: canAdd ? (_) => _addTile(tile) : null,
                showCheckmark: false,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// AI解析結果を表示する画面
class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.tileList,
    required this.condition,
  });

  final String tileList;
  final GameCondition condition;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _isLoading = true;
  String? _result;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _analyzeFromTileList();
  }

  Future<void> _analyzeFromTileList() async {
    if (_geminiApiKey.isEmpty ||
        _geminiApiKey.contains('ここにあなたのキーを貼り付け')) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'APIキーが設定されていません。\nmain.dart の _geminiApiKey にGemini APIキーを設定してください。';
      });
      return;
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-2.0-flash',
        apiKey: _geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.1,
          topK: 32,
          topP: 0.9,
          maxOutputTokens: 2048,
        ),
      );

      final conditionContext = widget.condition.toPromptContext();
      final promptText = '''あなたは日本麻雀の専門家です。以下の手牌（ユーザーが確認・修正済み）に基づき、役と点数を計算してください。

## 手牌
${widget.tileList}

## ゲーム条件
$conditionContext

## 重要な手順（必ずこの順で実行）

### ステップ1: 手牌の構成の整理
- 上記の手牌を萬子・筒子・索子・字牌に分類し、枚数を含めて整理して記載してください
- 手牌は14枚（和了形）または13枚（待ち）である必要があります。枚数が不正な場合はその旨を明記してください
- 役の判定前に、手牌からメンツ（順子・刻子・槓子・対子）の組み合わせを明確にしてください

### ステップ2: 役の判定
- 上記のゲーム条件を厳密に考慮してください
- 門前でない場合（鳴きあり）は、役が限られることに注意（断幺九、役牌など）
- 成立する役をすべて列挙し、翻数を明記してください
- 不成立の役で迷いやすいものは、成立理由または不成立理由を簡潔に記載してください

#### 重要：一盃口（イーペイコー）の判定ルール
- **門前のみ成立**。チー・ポン・カンが1つでもあれば一盃口は不成立
- 同じ種類の数牌で、**完全に同じ**順子が2組あること（例：2萬3萬4萬 + 2萬3萬4萬）
- 一盃口は1種類の順子の重複が1組のみ

#### 重要：二盃口（リャンペイコー）の判定ルール【厳格に確認】
- 二盃口は**一盃口が2つ**ある場合のみ成立。つまり、**異なる2種類の順子**がそれぞれ2組ずつ（計4組の順子）必要
- 成立例：①2萬3萬4萬×2 + 5筒6筒7筒×2（234萬の重複 + 567筒の重複）
- 成立例：②2萬3萬4萬×2 + 2筒3筒4筒×2（234萬の重複 + 234筒の重複＝異なる suit での重複）
- **不成立例**：2萬3萬4萬 + 2筒3筒4筒 + 2索3索4索 → これは三色同順であり二盃口ではない（同じ数値だが種類が3つで揃っており、重複ではない）
- **不成立例**：2萬3萬4萬×2 のみ → 一盃口1つのみ。二盃口には順子4組のうち2種類が各2組必要
- 二盃口と判定する前に入っている順子を全て列挙し、本当に「同じ順子のペア」が2組あるか必ず確認すること

#### 重要：三色同順（サンショクドウジュン）の判定ルール
- 萬子・筒子・索子の3種類で、同じ数値の順子が各1組ずつあること
- 例：2萬3萬4萬 + 2筒3筒4筒 + 2索3索4索
- 鳴いても成立する（1翻）。門前なら2翻

### ステップ3: 点数計算
- 役の翻数、符計算（飜数＋符）、および親/子・ツモ/ロンの別に従い、正確な点数を計算してください
- 符の計算：副底20符＋メンツの符（中張暗刻4符、幺九暗刻8符等）＋雀頭の符＋待ちの符＋ツモ2符
- ツモ和了の場合、子のロンは捨牌者から全額、親のロンは放銃者から全額、ツモの場合は各家からの点数配分を記載してください

## 出力形式
Markdown形式で見やすくまとめてください。役の判定理由を簡潔に記載し、点数計算の内訳も明示してください。''';

      final response = await model.generateContent([Content.text(promptText)]);

      final text = response.text;

      if (mounted) {
        setState(() {
          _isLoading = false;
          _result = text ?? '解析結果が取得できませんでした。';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = '解析中にエラーが発生しました:\n$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('解析結果'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 24),
            Text('AIが画像を解析中...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Markdown(
      data: _result ?? '',
      selectable: true,
      padding: const EdgeInsets.all(16.0),
    );
  }
}
