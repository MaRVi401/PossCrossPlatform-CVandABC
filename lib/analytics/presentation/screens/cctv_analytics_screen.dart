import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/di/injection.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/main_drawer.dart';

// ==========================================================
// MODEL
// ==========================================================

class CctvStats {
  final int total;
  final int male;
  final int female;
  final double avgHeight;

  const CctvStats({
    required this.total,
    required this.male,
    required this.female,
    required this.avgHeight,
  });

  static const empty = CctvStats(total: 0, male: 0, female: 0, avgHeight: 0);

  factory CctvStats.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => (v as num?)?.toInt() ?? 0;

    return CctvStats(
      total: toInt(json['detected_count'] ?? json['total_detected']),
      male: toInt(json['male_count']),
      female: toInt(json['female_count']),
      avgHeight: (json['avg_height_cm'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CctvStats &&
      other.total == total &&
      other.male == male &&
      other.female == female &&
      other.avgHeight == avgHeight;

  @override
  int get hashCode => Object.hash(total, male, female, avgHeight);
}

class _Density {
  final String label;
  final Color color;
  final Color bg;
  final IconData icon;

  const _Density(this.label, this.color, this.bg, this.icon);
}

// ==========================================================
// SCREEN (1 layar penuh, tanpa scroll)
// ==========================================================

class CCTVAnalyticsScreen extends StatefulWidget {
  const CCTVAnalyticsScreen({super.key});

  @override
  State<CCTVAnalyticsScreen> createState() => _CCTVAnalyticsScreenState();
}

class _CCTVAnalyticsScreenState extends State<CCTVAnalyticsScreen>
    with WidgetsBindingObserver {
  static const _primaryColor = Color(0xFF1E1B4B);
  static const _pollSeconds = 2;
  static const _maxPollSeconds = 10;
  static const _historyLength = 60; // 60 titik x 2 detik = 2 menit
  static const _moderateThreshold = 5;
  static const _highThreshold = 10;

  final Dio _cctvDio = sl<ApiClient>().cctvClient;
  final CancelToken _cancelToken = CancelToken();

  late final MjpegController _stream;

  Timer? _pollTimer;
  bool _fetching = false;
  bool _inBackground = false;
  int _failures = 0;

  CctvStats _stats = CctvStats.empty;
  bool _isLoading = true;
  bool _statsOnline = true;
  bool _streamPaused = false;
  int _peak = 0;
  DateTime? _lastUpdated;
  final List<int> _history = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _stream = MjpegController(
      url: '${ApiClient.cctvBaseUrl}/video_feed',
      headers: const {'ngrok-skip-browser-warning': 'true'},
    )..connect();

    _fetchStats();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _inBackground = true;
      _pollTimer?.cancel();
      _stream.pause();
    } else if (state == AppLifecycleState.resumed && _inBackground) {
      _inBackground = false;
      _failures = 0;
      if (!_streamPaused) _stream.resume();
      _fetchStats();
    }
  }

  Future<void> _fetchStats() async {
    if (_fetching || !mounted) return;
    _fetching = true;
    _pollTimer?.cancel();

    try {
      final response = await _cctvDio.get(
        '/api/stats',
        cancelToken: _cancelToken,
        options: Options(receiveTimeout: const Duration(seconds: 4)),
      );

      final raw = response.data;
      if (response.statusCode != 200 || raw is! Map) {
        throw const FormatException('Respons /api/stats tidak valid');
      }

      final newStats = CctvStats.fromJson(Map<String, dynamic>.from(raw));
      _failures = 0;

      if (!mounted) return;

      _history.add(newStats.total);
      if (_history.length > _historyLength) _history.removeAt(0);

      setState(() {
        _stats = newStats;
        _isLoading = false;
        _statsOnline = true;
        _lastUpdated = DateTime.now();
        _peak = math.max(_peak, newStats.total);
      });
    } catch (_) {
      if (_cancelToken.isCancelled) return;
      _failures++;
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statsOnline = false;
        });
      }
    } finally {
      _fetching = false;
      _scheduleNextPoll();
    }
  }

  void _scheduleNextPoll() {
    if (!mounted || _inBackground) return;

    // Exponential backoff saat server bermasalah: 2s -> 4s -> 8s -> 10s
    final seconds = math.min(
      _maxPollSeconds,
      _pollSeconds * (1 << math.min(_failures, 3)),
    );
    _pollTimer = Timer(Duration(seconds: seconds), _fetchStats);
  }

  Future<void> _manualRefresh() async {
    _failures = 0;
    await _fetchStats();
  }

  void _toggleStream() {
    setState(() => _streamPaused = !_streamPaused);
    _streamPaused ? _stream.pause() : _stream.resume();
  }

  void _openFullscreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullscreenStreamPage(controller: _stream),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _cancelToken.cancel();
    _stream.dispose();
    // Dio TIDAK di-close karena dibagikan lewat dependency injection
    super.dispose();
  }

  // ---------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'CCTV Analytics (YOLOv8)',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Data Manual',
            onPressed: _manualRefresh,
          ),
        ],
      ),
      drawer: const MainDrawer(currentRoute: 'cctv'),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: OrientationBuilder(
            builder: (context, orientation) {
              if (orientation == Orientation.landscape) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Center(child: _buildStreamCard()),
                    ),
                    const SizedBox(width: 12),
                    Expanded(flex: 4, child: _buildStatsPanel()),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildStreamCard(),
                  const SizedBox(height: 10),
                  Expanded(child: _buildStatsPanel()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // STREAM
  // ---------------------------------------------------------

  Widget _buildStreamCard() {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Card(
        elevation: 4,
        margin: EdgeInsets.zero,
        color: Colors.black,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            MjpegView(controller: _stream),
            Positioned(
              top: 10,
              left: 10,
              child: StreamStatusBadge(controller: _stream),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: FpsBadge(controller: _stream),
            ),
            Positioned(
              bottom: 6,
              right: 6,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(140),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: _streamPaused ? 'Lanjutkan' : 'Jeda',
                      icon: Icon(
                        _streamPaused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: _toggleStream,
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Layar penuh',
                      icon: const Icon(
                        Icons.fullscreen_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: _openFullscreen,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // PANEL STATISTIK (mengisi sisa layar)
  // ---------------------------------------------------------

  Widget _buildStatsPanel() {
    return LayoutBuilder(
      builder: (context, c) {
        // Grafik tren hanya ditampilkan jika ruang cukup
        final showTrend = c.maxHeight >= 400;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatsHeader(),
            const SizedBox(height: 8),

            // 2 x 2 kartu metrik: mengisi sisa tinggi
            Expanded(
              flex: 5,
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Pengunjung',
                            value: '${_stats.total}',
                            unit: 'Orang',
                            icon: Icons.people_alt_outlined,
                            color: Colors.indigo.shade700,
                            bgColor: Colors.indigo.shade50,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Rata-Rata Tinggi',
                            value: _stats.avgHeight.toStringAsFixed(1),
                            unit: 'cm',
                            icon: Icons.straighten_rounded,
                            color: Colors.purple.shade700,
                            bgColor: Colors.purple.shade50,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Laki-Laki (Est.)',
                            value: '${_stats.male}',
                            unit: 'Orang',
                            icon: Icons.male_rounded,
                            color: Colors.blue.shade700,
                            bgColor: Colors.blue.shade50,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildMetricCard(
                            title: 'Perempuan (Est.)',
                            value: '${_stats.female}',
                            unit: 'Orang',
                            icon: Icons.female_rounded,
                            color: Colors.pink.shade700,
                            bgColor: Colors.pink.shade50,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Rasio gender + status kepadatan (tinggi tetap, ringkas)
            SizedBox(
              height: 86,
              child: Row(
                children: [
                  Expanded(child: _buildGenderRatioCard()),
                  const SizedBox(width: 8),
                  Expanded(child: _buildDensityStatusCard()),
                ],
              ),
            ),

            if (showTrend) ...[
              const SizedBox(height: 8),
              Expanded(flex: 2, child: _buildTrendCard()),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStatsHeader() {
    return Row(
      children: [
        const Flexible(
          child: Text(
            'Statistik Real-time',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
        if (!_statsOnline) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(
              'API Offline',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade700,
              ),
            ),
          ),
        ],
        const Spacer(),
        if (_lastUpdated != null)
          Text(
            DateFormat('HH:mm:ss').format(_lastUpdated!),
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
              Icon(icon, color: color, size: 16),
            ],
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _isLoading
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: color,
                      ),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            transitionBuilder: (child, anim) =>
                                FadeTransition(opacity: anim, child: child),
                            child: Text(
                              value,
                              key: ValueKey(value),
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            unit,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: color.withAlpha(200),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      );

  Widget _buildGenderRatioCard() {
    final total = _stats.male + _stats.female;
    final malePct = total == 0 ? 0 : (_stats.male / total * 100).round();
    final femalePct = total == 0 ? 0 : 100 - malePct;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rasio Gender (Est.)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
              child: total == 0
                  ? Container(color: Colors.grey.shade300)
                  : Row(
                      children: [
                        if (_stats.male > 0)
                          Expanded(
                            flex: _stats.male,
                            child: Container(color: Colors.blue.shade600),
                          ),
                        if (_stats.female > 0)
                          Expanded(
                            flex: _stats.female,
                            child: Container(color: Colors.pink.shade400),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'L $malePct%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
              Text(
                'P $femalePct%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.pink.shade700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Statistik Pengunjung',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Puncak: $_peak',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo.shade700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _history.length < 2
                ? Center(
                    child: Text(
                      'Mengumpulkan data...',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  )
                : SizedBox.expand(
                    child: CustomPaint(
                      painter: _SparklinePainter(
                        data: List<int>.of(_history),
                        color: Colors.indigo.shade600,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  _Density _density() {
    if (_stats.total > _highThreshold) {
      return _Density(
        'Sangat Ramai',
        Colors.red.shade700,
        Colors.red.shade50,
        Icons.warning_amber_rounded,
      );
    }
    if (_stats.total > _moderateThreshold) {
      return _Density(
        'Sedang',
        Colors.orange.shade800,
        Colors.orange.shade50,
        Icons.info_outline_rounded,
      );
    }
    return _Density(
      'Normal',
      Colors.green.shade700,
      Colors.green.shade50,
      Icons.check_circle_outline_rounded,
    );
  }

  Widget _buildDensityStatusCard() {
    final d = _density();
    final progress = math.min(1.0, _stats.total / _highThreshold);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: d.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: d.color.withAlpha(60)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kepadatan Area',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(d.icon, color: d.color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  d.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: d.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation<Color>(d.color),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// SPARKLINE (tanpa package chart)
// ==========================================================

class _SparklinePainter extends CustomPainter {
  final List<int> data;
  final Color color;

  _SparklinePainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final maxV = math.max(1, data.reduce(math.max)).toDouble();
    final dx = size.width / (data.length - 1);

    Offset pointAt(int i) => Offset(
          i * dx,
          size.height - (data[i] / maxV) * (size.height - 6) - 3,
        );

    final line = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (int i = 1; i < data.length; i++) {
      final p = pointAt(i);
      line.lineTo(p.dx, p.dy);
    }

    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withAlpha(70), color.withAlpha(0)],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(pointAt(data.length - 1), 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.data.length != data.length ||
      old.color != color ||
      (data.isNotEmpty && old.data.isNotEmpty && old.data.last != data.last);
}

// ==========================================================
// FULLSCREEN (berbagi 1 koneksi stream yang sama)
// ==========================================================

class _FullscreenStreamPage extends StatefulWidget {
  final MjpegController controller;

  const _FullscreenStreamPage({required this.controller});

  @override
  State<_FullscreenStreamPage> createState() => _FullscreenStreamPageState();
}

class _FullscreenStreamPageState extends State<_FullscreenStreamPage> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const []); // kembalikan ke default
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: MjpegView(controller: widget.controller),
          ),
          SafeArea(
            child: Stack(
              children: [
                Positioned(
                  top: 8,
                  left: 12,
                  child: StreamStatusBadge(controller: widget.controller),
                ),
                Positioned(
                  top: 8,
                  left: 140,
                  child: FpsBadge(controller: widget.controller),
                ),
                Positioned(
                  top: 0,
                  right: 8,
                  child: IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// MJPEG ENGINE
// ==========================================================

enum StreamStatus { connecting, live, reconnecting, offline, paused }

/// Mengelola satu koneksi MJPEG: parsing frame, auto-reconnect dengan
/// exponential backoff, watchdog stream macet, dan penghitung FPS.
class MjpegController {
  final String url;
  final Map<String, String> headers;

  final ValueNotifier<Uint8List?> frame = ValueNotifier<Uint8List?>(null);
  final ValueNotifier<StreamStatus> status =
      ValueNotifier<StreamStatus>(StreamStatus.connecting);
  final ValueNotifier<double> fps = ValueNotifier<double>(0);

  static const _maxBuffer = 4 * 1024 * 1024; // batas aman 4 MB
  static const _offlineAfterRetries = 3;
  static const _staleTimeout = Duration(seconds: 8);

  HttpClient? _client;
  StreamSubscription<List<int>>? _sub;
  Timer? _retryTimer;
  late final Timer _ticker;

  Uint8List _buf = Uint8List(256 * 1024);
  int _len = 0;
  int _eoiFrom = 2;

  int _retry = 0;
  int _frames = 0;
  DateTime _lastFrameAt = DateTime.now();
  bool _paused = false;
  bool _disposed = false;

  MjpegController({required this.url, this.headers = const {}}) {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      fps.value = status.value == StreamStatus.live ? _frames.toDouble() : 0;
      _frames = 0;

      // Watchdog: koneksi hidup tapi tidak ada frame -> sambung ulang
      if (status.value == StreamStatus.live &&
          DateTime.now().difference(_lastFrameAt) > _staleTimeout) {
        _scheduleRetry();
      }
    });
  }

  Future<void> connect() async {
    if (_disposed || _paused) return;
    _teardown();

    if (status.value != StreamStatus.offline) {
      status.value =
          _retry == 0 ? StreamStatus.connecting : StreamStatus.reconnecting;
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5);
    _client = client;

    try {
      final request = await client.getUrl(Uri.parse(url));
      headers.forEach(request.headers.add);

      final response =
          await request.close().timeout(const Duration(seconds: 10));

      // Koneksi sudah digantikan / controller sudah dibuang
      if (_disposed || _paused || !identical(_client, client)) {
        client.close(force: true);
        return;
      }

      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }

      _retry = 0;
      _lastFrameAt = DateTime.now();
      status.value = StreamStatus.live;

      _sub = response.listen(
        _onData,
        onError: (_) => _scheduleRetry(),
        onDone: _scheduleRetry,
        cancelOnError: true,
      );
    } catch (_) {
      if (identical(_client, client)) _scheduleRetry();
    }
  }

  void _onData(List<int> data) {
    _append(data);

    Uint8List? latest;

    while (true) {
      var s = _find(0xD8, 0);

      if (s < 0) {
        // Simpan 1 byte terakhir jika 0xFF (penanda bisa terpotong antar-chunk)
        if (_len > 0 && _buf[_len - 1] == 0xFF) {
          _buf[0] = 0xFF;
          _len = 1;
        } else {
          _len = 0;
        }
        _eoiFrom = 2;
        break;
      }

      if (s > 0) {
        _discard(s); // buang header multipart sebelum JPEG
        s = 0;
      }

      final e = _find(0xD9, math.max(_eoiFrom, 2));

      if (e < 0) {
        _eoiFrom = math.max(2, _len - 1);
        break;
      }

      latest = _buf.sublist(0, e + 2); // salinan 1x per frame
      _discard(e + 2);
      _frames++;
    }

    // Jika ada beberapa frame dalam satu chunk, tampilkan yang terbaru saja
    if (latest != null) {
      _lastFrameAt = DateTime.now();
      frame.value = latest;
    }
  }

  int _find(int marker, int from) {
    for (int i = from; i < _len - 1; i++) {
      if (_buf[i] == 0xFF && _buf[i + 1] == marker) return i;
    }
    return -1;
  }

  void _append(List<int> data) {
    if (_len + data.length > _maxBuffer) {
      // Buffer membengkak (stream rusak) -> reset
      _len = 0;
      _eoiFrom = 2;
      if (data.length > _maxBuffer) return;
    }

    if (_len + data.length > _buf.length) {
      final next = Uint8List(math.max(_buf.length * 2, _len + data.length));
      next.setRange(0, _len, _buf);
      _buf = next;
    }

    _buf.setRange(_len, _len + data.length, data);
    _len += data.length;
  }

  void _discard(int n) {
    _buf.setRange(0, _len - n, _buf, n);
    _len -= n;
    _eoiFrom = 2;
  }

  void _scheduleRetry() {
    if (_disposed || _paused) return;
    _teardown();

    _retry++;
    status.value = _retry >= _offlineAfterRetries
        ? StreamStatus.offline
        : StreamStatus.reconnecting;

    // Exponential backoff: 2s, 4s, 8s, 15s, 15s ...
    final seconds = math.min(15, 1 << math.min(_retry, 4));
    _retryTimer = Timer(Duration(seconds: seconds), connect);
  }

  void _teardown() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _sub?.cancel();
    _sub = null;
    _client?.close(force: true);
    _client = null;
    _len = 0;
    _eoiFrom = 2;
  }

  /// Coba lagi manual (reset backoff)
  void reconnect() {
    if (_disposed) return;
    _paused = false;
    _retry = 0;
    connect();
  }

  void pause() {
    if (_disposed) return;
    _paused = true;
    _teardown();
    status.value = StreamStatus.paused;
  }

  void resume() {
    if (_disposed) return;
    _paused = false;
    _retry = 0;
    connect();
  }

  void dispose() {
    _disposed = true;
    _ticker.cancel();
    _teardown();
    frame.dispose();
    status.dispose();
    fps.dispose();
  }
}

// ==========================================================
// MJPEG WIDGETS
// ==========================================================

class MjpegView extends StatelessWidget {
  final MjpegController controller;
  final BoxFit fit;

  const MjpegView({
    super.key,
    required this.controller,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Hanya layer gambar yang rebuild saat frame baru datang
        ValueListenableBuilder<Uint8List?>(
          valueListenable: controller.frame,
          builder: (_, bytes, __) {
            if (bytes == null) return const SizedBox.shrink();
            return RepaintBoundary(
              child: Image.memory(
                bytes,
                fit: fit,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            );
          },
        ),
        ListenableBuilder(
          listenable: Listenable.merge([controller.status, controller.frame]),
          builder: (_, __) => _buildOverlay(controller.status.value),
        ),
      ],
    );
  }

  Widget _buildOverlay(StreamStatus status) {
    final hasFrame = controller.frame.value != null;

    Widget loading(String text) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                text,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        );

    switch (status) {
      case StreamStatus.live:
        return hasFrame ? const SizedBox.shrink() : loading('Menunggu frame...');

      case StreamStatus.connecting:
        return loading('Memuat Stream CCTV (YOLOv8)...');

      case StreamStatus.reconnecting:
        return Container(
          color: hasFrame ? Colors.black54 : Colors.transparent,
          child: loading('Menyambung ulang...'),
        );

      case StreamStatus.paused:
        return Container(
          color: Colors.black54,
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.pause_circle_filled_rounded,
                    color: Colors.white70, size: 48),
                SizedBox(height: 8),
                Text(
                  'Stream Dihentikan (Paused)',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
          ),
        );

      case StreamStatus.offline:
        return Container(
          color: hasFrame ? Colors.black87 : Colors.transparent,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.videocam_off,
                    size: 40, color: Colors.redAccent),
                const SizedBox(height: 8),
                const Text(
                  'Gagal Terhubung ke Stream CCTV',
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: controller.reconnect,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text(
                    'Coba Lagi',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }
}

class StreamStatusBadge extends StatelessWidget {
  final MjpegController controller;

  const StreamStatusBadge({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<StreamStatus>(
      valueListenable: controller.status,
      builder: (_, status, __) {
        late final Color color;
        late final String label;

        switch (status) {
          case StreamStatus.live:
            color = const Color(0xFF10B981);
            label = 'LIVE FEED';
            break;
          case StreamStatus.connecting:
            color = Colors.amber;
            label = 'CONNECTING';
            break;
          case StreamStatus.reconnecting:
            color = Colors.orangeAccent;
            label = 'RECONNECTING';
            break;
          case StreamStatus.offline:
            color = Colors.redAccent;
            label = 'OFFLINE';
            break;
          case StreamStatus.paused:
            color = Colors.grey;
            label = 'PAUSED';
            break;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(160),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class FpsBadge extends StatelessWidget {
  final MjpegController controller;

  const FpsBadge({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: controller.fps,
      builder: (_, fps, __) {
        if (fps <= 0) return const SizedBox.shrink();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(160),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${fps.toStringAsFixed(0)} FPS',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
    );
  }
}