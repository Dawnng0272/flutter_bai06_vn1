import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'package:just_audio/just_audio.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  runApp(const MusicPlayerApp());
}

class MusicPlayerApp extends StatelessWidget {
  const MusicPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Music Player',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF1A0020),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE91E8C),
          secondary: Color(0xFFE91E8C),
        ),
      ),
      home: const MusicPlayerHome(),
    );
  }
}

// ─── Data model ──────────────────────────────────────────────────────────────

class Song {
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final Color color;

  const Song({
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.color,
  });
}

final List<Song> demoPlaylist = [
  Song(title: 'Midnight Glow', artist: 'Neon Pulse', album: 'Dark Orbit', duration: const Duration(minutes: 3, seconds: 21), color: const Color(0xFFE91E8C)),
  Song(title: 'Electric Dreams', artist: 'Synth Wave', album: 'Dark Orbit', duration: const Duration(minutes: 3, seconds: 45), color: const Color(0xFFAA00FF)),
  Song(title: 'Purple Haze', artist: 'Violet Storm', album: 'Dark Orbit', duration: const Duration(minutes: 4, seconds: 2), color: const Color(0xFFE91E8C)),
  Song(title: 'Neon City', artist: 'City Lights', album: 'Dark Orbit', duration: const Duration(minutes: 3, seconds: 58), color: const Color(0xFFFF1493)),
  Song(title: 'Dark Matter', artist: 'Cosmic Ray', album: 'Dark Orbit', duration: const Duration(minutes: 3, seconds: 10), color: const Color(0xFFE91E8C)),
  Song(title: 'Shadow Dance', artist: 'Phantom', album: 'Dark Orbit', duration: const Duration(minutes: 5, seconds: 0), color: const Color(0xFFAA00FF)),
  Song(title: 'Laser Light', artist: 'Beam Caster', album: 'Dark Orbit', duration: const Duration(minutes: 3, seconds: 33), color: const Color(0xFFE91E8C)),
];

// ─── Colors ──────────────────────────────────────────────────────────────────

const kBg = Color(0xFF180020);
const kBgLight = Color(0xFF2A0035);
const kPink = Color(0xFFE91E8C);
const kPinkDark = Color(0xFF9C0050);
const kPurple = Color(0xFF6A0080);
const kSurface = Color(0xFF220030);
const kTextDim = Color(0xFF9E6B99);

// ─── Home: split view ─────────────────────────────────────────────────────────

class MusicPlayerHome extends StatefulWidget {
  const MusicPlayerHome({super.key});

  @override
  State<MusicPlayerHome> createState() => _MusicPlayerHomeState();
}

class _MusicPlayerHomeState extends State<MusicPlayerHome> {
  int _currentIndex = 0;
  bool _isPlaying = false;
  bool _isFavorite = false;
  Duration _position = Duration.zero;
  final AudioPlayer _player = AudioPlayer();
  late PageController _pageController;

  Song get currentSong => demoPlaylist[_currentIndex];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _player.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _togglePlay() => setState(() => _isPlaying = !_isPlaying);
  void _toggleFavorite() => setState(() => _isFavorite = !_isFavorite);

  void _selectSong(int index) {
    setState(() {
      _currentIndex = index;
      _position = Duration.zero;
      _isPlaying = true;
    });
  }

  void _previous() {
    if (_currentIndex > 0) _selectSong(_currentIndex - 1);
  }

  void _next() {
    if (_currentIndex < demoPlaylist.length - 1) _selectSong(_currentIndex + 1);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 600;

    return Scaffold(
      backgroundColor: kBg,
      body: isWide
          ? Row(children: [
              Expanded(child: _buildPlayerPanel()),
              Container(width: 1, color: kPurple.withOpacity(0.4)),
              Expanded(child: _buildPlaylistPanel()),
            ])
          : _buildMobileView(),
    );
  }

  // ── Mobile: bottom sheet swipe ───────────────────────────────────────────

  Widget _buildMobileView() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Expanded(
            child: TabBarView(
              children: [_buildPlayerPanel(), _buildPlaylistPanel()],
            ),
          ),
          Container(
            color: kSurface,
            child: const TabBar(
              indicatorColor: kPink,
              labelColor: kPink,
              unselectedLabelColor: kTextDim,
              tabs: [
                Tab(icon: Icon(Icons.album), text: 'Player'),
                Tab(icon: Icon(Icons.queue_music), text: 'Playlist'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── LEFT: Player panel ────────────────────────────────────────────────────

  Widget _buildPlayerPanel() {
    final progress = currentSong.duration.inMilliseconds > 0
        ? _position.inMilliseconds / currentSong.duration.inMilliseconds
        : 0.0;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF250030), kBg, Color(0xFF1A0028)],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            // Album label
            Text(
              currentSong.album.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 32),

            // Vinyl disc
            Expanded(
              child: Center(child: _VinylDisc(isPlaying: _isPlaying)),
            ),

            const SizedBox(height: 24),

            // Song info
            Text(
              currentSong.title.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              currentSong.artist.toUpperCase(),
              style: const TextStyle(color: kTextDim, fontSize: 12, letterSpacing: 2),
            ),

            const SizedBox(height: 24),

            // Controls bar
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 0),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              decoration: const BoxDecoration(
                color: Color(0xFFF5F0F8),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  // Progress
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                      activeTrackColor: kPinkDark,
                      inactiveTrackColor: Colors.grey.shade300,
                      thumbColor: kPinkDark,
                    ),
                    child: Slider(
                      value: progress.clamp(0.0, 1.0),
                      onChanged: (v) {
                        setState(() {
                          _position = Duration(
                            milliseconds: (v * currentSong.duration.inMilliseconds).round(),
                          );
                        });
                      },
                    ),
                  ),
                  // Time labels
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_formatDuration(_position), style: const TextStyle(color: Colors.black54, fontSize: 11)),
                        Text(_formatDuration(currentSong.duration), style: const TextStyle(color: Colors.black54, fontSize: 11)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous),
                        color: Colors.black54,
                        iconSize: 28,
                        onPressed: _previous,
                      ),
                      IconButton(
                        icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border),
                        color: kPinkDark,
                        iconSize: 28,
                        onPressed: _toggleFavorite,
                      ),
                      _PlayButton(isPlaying: _isPlaying, onTap: _togglePlay),
                      IconButton(
                        icon: const Icon(Icons.skip_next),
                        color: Colors.black54,
                        iconSize: 28,
                        onPressed: _next,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Expand handle
                  Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade400),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── RIGHT: Playlist panel ─────────────────────────────────────────────────

  Widget _buildPlaylistPanel() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF220030), kBg],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            // Header
            Text(
              currentSong.title.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              currentSong.artist.toUpperCase(),
              style: const TextStyle(color: kTextDim, fontSize: 12, letterSpacing: 2),
            ),
            const SizedBox(height: 16),

            // Mini progress + controls
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      activeTrackColor: kPink,
                      inactiveTrackColor: kPurple.withOpacity(0.5),
                      thumbColor: kPink,
                    ),
                    child: Slider(
                      value: (currentSong.duration.inMilliseconds > 0
                              ? _position.inMilliseconds / currentSong.duration.inMilliseconds
                              : 0.0)
                          .clamp(0.0, 1.0),
                      onChanged: (v) {
                        setState(() {
                          _position = Duration(
                            milliseconds: (v * currentSong.duration.inMilliseconds).round(),
                          );
                        });
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous),
                        color: Colors.white70,
                        onPressed: _previous,
                      ),
                      _PlayButton(isPlaying: _isPlaying, onTap: _togglePlay, small: true),
                      IconButton(
                        icon: const Icon(Icons.skip_next),
                        color: Colors.white70,
                        onPressed: _next,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),
            Divider(color: kPurple.withOpacity(0.3)),

            // Song list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: demoPlaylist.length,
                itemBuilder: (ctx, i) => _SongTile(
                  index: i,
                  song: demoPlaylist[i],
                  isActive: i == _currentIndex,
                  isPlaying: i == _currentIndex && _isPlaying,
                  formatDuration: _formatDuration,
                  onTap: () => _selectSong(i),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Vinyl disc widget ────────────────────────────────────────────────────────

class _VinylDisc extends StatefulWidget {
  final bool isPlaying;
  const _VinylDisc({required this.isPlaying});

  @override
  State<_VinylDisc> createState() => _VinylDiscState();
}

class _VinylDiscState extends State<_VinylDisc> with SingleTickerProviderStateMixin {
  late AnimationController _rotCtrl;

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat();
    if (!widget.isPlaying) _rotCtrl.stop();
  }

  @override
  void didUpdateWidget(_VinylDisc old) {
    super.didUpdateWidget(old);
    if (widget.isPlaying && !_rotCtrl.isAnimating) {
      _rotCtrl.repeat();
    } else if (!widget.isPlaying && _rotCtrl.isAnimating) {
      _rotCtrl.stop();
    }
  }

  @override
  void dispose() {
    _rotCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _rotCtrl,
      child: CustomPaint(
        size: const Size(220, 220),
        painter: _VinylPainter(),
        child: SizedBox(
          width: 220,
          height: 220,
          child: Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: kPink.withOpacity(0.4), blurRadius: 20, spreadRadius: 4),
                ],
              ),
              child: const Icon(Icons.play_arrow, color: kPink, size: 36),
            ),
          ),
        ),
      ),
    );
  }
}

class _VinylPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    // Outer dark ring
    final bgPaint = Paint()..color = const Color(0xFF1A0020);
    canvas.drawCircle(center, r, bgPaint);

    // Arc rings
    final ringColors = [
      const Color(0xFF3A0050),
      const Color(0xFF2A0038),
      const Color(0xFF350045),
      const Color(0xFF280035),
    ];
    for (int i = 0; i < ringColors.length; i++) {
      final rr = r - 8 - i * 14.0;
      final p = Paint()
        ..color = ringColors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10;
      canvas.drawCircle(center, rr, p);
    }

    // Pink arc highlight
    final arcPaint = Paint()
      ..shader = const SweepGradient(
        colors: [kPink, Colors.transparent, Colors.transparent],
        stops: [0.0, 0.25, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r - 8))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r - 12),
      -math.pi / 2,
      2 * math.pi * 0.85,
      false,
      arcPaint,
    );

    // White dot on arc
    final dotAngle = -math.pi / 2 + 2 * math.pi * 0.85;
    final dotPos = Offset(
      center.dx + (r - 12) * math.cos(dotAngle),
      center.dy + (r - 12) * math.sin(dotAngle),
    );
    canvas.drawCircle(dotPos, 6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ─── Play button ──────────────────────────────────────────────────────────────

class _PlayButton extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;
  final bool small;

  const _PlayButton({required this.isPlaying, required this.onTap, this.small = false});

  @override
  Widget build(BuildContext context) {
    final size = small ? 44.0 : 52.0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [kPink, kPinkDark],
          ),
          boxShadow: [
            BoxShadow(color: kPink.withOpacity(0.5), blurRadius: 12, spreadRadius: 2),
          ],
        ),
        child: Icon(
          isPlaying ? Icons.pause : Icons.play_arrow,
          color: Colors.white,
          size: small ? 22 : 28,
        ),
      ),
    );
  }
}

// ─── Song tile ────────────────────────────────────────────────────────────────

class _SongTile extends StatelessWidget {
  final int index;
  final Song song;
  final bool isActive;
  final bool isPlaying;
  final String Function(Duration) formatDuration;
  final VoidCallback onTap;

  const _SongTile({
    required this.index,
    required this.song,
    required this.isActive,
    required this.isPlaying,
    required this.formatDuration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isActive ? kPink.withOpacity(0.12) : Colors.transparent,
          border: isActive
              ? Border.all(color: kPink.withOpacity(0.3), width: 1)
              : Border.all(color: Colors.transparent),
        ),
        child: Row(
          children: [
            // Index or playing indicator
            SizedBox(
              width: 24,
              child: isActive
                  ? _WaveIndicator(isPlaying: isPlaying)
                  : Text(
                      '${index + 1}.',
                      style: const TextStyle(color: kTextDim, fontSize: 13),
                    ),
            ),
            const SizedBox(width: 10),
            // Thumbnail
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [song.color, song.color.withOpacity(0.5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(Icons.music_note, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            // Title + artist
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: TextStyle(
                      color: isActive ? kPink : Colors.white,
                      fontSize: 13,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    style: const TextStyle(color: kTextDim, fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Duration
            Text(
              formatDuration(song.duration),
              style: const TextStyle(color: kTextDim, fontSize: 12),
            ),
            const SizedBox(width: 4),
            // More button
            Icon(Icons.more_vert, color: kTextDim.withOpacity(0.7), size: 18),
          ],
        ),
      ),
    );
  }
}

// ─── Wave animation indicator ─────────────────────────────────────────────────

class _WaveIndicator extends StatefulWidget {
  final bool isPlaying;
  const _WaveIndicator({required this.isPlaying});

  @override
  State<_WaveIndicator> createState() => _WaveIndicatorState();
}

class _WaveIndicatorState extends State<_WaveIndicator> with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (i) {
      final ctrl = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 400 + i * 100),
      );
      if (widget.isPlaying) ctrl.repeat(reverse: true);
      return ctrl;
    });
    _animations = _controllers
        .map((c) => Tween<double>(begin: 0.2, end: 1.0).animate(c))
        .toList();
  }

  @override
  void didUpdateWidget(_WaveIndicator old) {
    super.didUpdateWidget(old);
    for (final c in _controllers) {
      if (widget.isPlaying && !c.isAnimating) c.repeat(reverse: true);
      if (!widget.isPlaying && c.isAnimating) c.stop();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _animations[i],
          builder: (_, __) => Container(
            width: 3,
            height: 14 * _animations[i].value,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: kPink,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}