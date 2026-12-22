import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

class VideoPlayerPage extends StatefulWidget {
  final String videoUrl;
  final String title;

  const VideoPlayerPage({super.key, required this.videoUrl, required this.title});

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  static const _accent = Color(0xFF14B8A6);

  late final VideoPlayerController _controller;
  bool _isReady = false;
  bool _hasError = false;
  bool _isFullscreen = false;
  bool _showControls = true;
  double? _scrubMs; // set while the user drags the slider
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
    _controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _isReady = true);
      _controller.play();
    }).catchError((_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.dispose();
    // Always leave the screen in normal mode.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  // The player reports zero length when the file has no usable length index.
  bool get _canSeek => _controller.value.duration > Duration.zero;

  String _format(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  void _seekBy(int seconds) {
    if (!_canSeek) return;
    final duration = _controller.value.duration;
    var target = _controller.value.position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (target > duration) target = duration;
    _controller.seekTo(target);
    _pingControls();
  }

  void _togglePlay() {
    if (_controller.value.isPlaying) {
      _controller.pause();
    } else {
      _controller.play();
    }
    _pingControls();
  }

  Future<void> _setFullscreen(bool value) async {
    setState(() {
      _isFullscreen = value;
      _showControls = true;
    });
    if (value) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      _startHideTimer();
    } else {
      _hideTimer?.cancel();
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
  }

  // In fullscreen the controls fade away after a few seconds.
  void _startHideTimer() {
    _hideTimer?.cancel();
    if (!_isFullscreen) return;
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _controller.value.isPlaying) {
        setState(() => _showControls = false);
      }
    });
  }

  void _pingControls() {
    if (!_showControls) setState(() => _showControls = true);
    _startHideTimer();
  }

  Widget _buildVideo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        AspectRatio(
          aspectRatio: _controller.value.aspectRatio,
          child: VideoPlayer(_controller),
        ),
        if (_controller.value.isBuffering)
          const CircularProgressIndicator(color: Colors.white),
      ],
    );
  }

  Widget _buildProgressRow() {
    final value = _controller.value;
    final total = value.duration.inMilliseconds.toDouble();
    final current = (_scrubMs ?? value.position.inMilliseconds.toDouble())
        .clamp(0.0, total > 0 ? total : 1.0);

    return Row(
      children: [
        const SizedBox(width: 16),
        Text(
          _format(Duration(milliseconds: current.toInt())),
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            ),
            child: Slider(
              value: _canSeek ? current : 0,
              min: 0,
              max: _canSeek ? total : 1,
              activeColor: _accent,
              inactiveColor: Colors.white24,
              onChanged: _canSeek ? (v) => setState(() => _scrubMs = v) : null,
              onChangeEnd: (v) async {
                await _controller.seekTo(Duration(milliseconds: v.toInt()));
                if (mounted) setState(() => _scrubMs = null);
                _pingControls();
              },
            ),
          ),
        ),
        Text(
          _format(value.duration),
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        IconButton(
          color: Colors.white,
          tooltip: _isFullscreen ? 'Exit full screen' : 'Full screen',
          icon: Icon(_isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
          onPressed: () => _setFullscreen(!_isFullscreen),
        ),
      ],
    );
  }

  Widget _buildTransportRow() {
    final enabled = _canSeek;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          iconSize: 34,
          color: Colors.white,
          disabledColor: Colors.white24,
          icon: const Icon(Icons.replay_10),
          onPressed: enabled ? () => _seekBy(-10) : null,
        ),
        const SizedBox(width: 20),
        IconButton(
          iconSize: 56,
          color: Colors.white,
          icon: Icon(
            _controller.value.isPlaying
                ? Icons.pause_circle_filled
                : Icons.play_circle_filled,
          ),
          onPressed: _togglePlay,
        ),
        const SizedBox(width: 20),
        IconButton(
          iconSize: 34,
          color: Colors.white,
          disabledColor: Colors.white24,
          icon: const Icon(Icons.forward_10),
          onPressed: enabled ? () => _seekBy(10) : null,
        ),
      ],
    );
  }

  Widget _buildNoSeekNotice() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Text(
        'Skipping is not available for this video file. '
        'Ask the teacher to upload it again as an MP4.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFFFBBF24), fontSize: 12),
      ),
    );
  }

  Widget _buildPortraitBody() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildVideo(),
          const SizedBox(height: 8),
          _buildProgressRow(),
          _buildTransportRow(),
          if (!_canSeek) _buildNoSeekNotice(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFullscreenBody() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _showControls = !_showControls);
        if (_showControls) _startHideTimer();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(child: _buildVideo()),
          if (_showControls)
            Positioned.fill(
              child: Container(
                color: Colors.black45,
                child: SafeArea(
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          color: Colors.white,
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => _setFullscreen(false),
                        ),
                      ),
                      const Spacer(),
                      _buildTransportRow(),
                      const Spacer(),
                      _buildProgressRow(),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isFullscreen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isFullscreen) _setFullscreen(false);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: _isFullscreen
            ? null
            : AppBar(
                title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                titleTextStyle: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
        body: SafeArea(
          child: _hasError
              ? const Center(
                  child: Text(
                    'Could not load this video.',
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : (!_isReady
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : (_isFullscreen ? _buildFullscreenBody() : _buildPortraitBody())),
        ),
      ),
    );
  }
}