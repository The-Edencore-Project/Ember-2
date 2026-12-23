import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:provider/provider.dart';
import 'feelings.dart';
import 'face.dart';
import 'ui_components.dart';
import 'ai_manager.dart';
import 'ai_settings.dart';

void main() => runApp(
      ChangeNotifierProvider(
        create: (_) => AIManager(),
        child: const EmberApp(),
      ),
    );

class EmberApp extends StatelessWidget {
  const EmberApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Ember',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF0A0208),
        ),
        home: const EmberScreen(),
      );
}

class EmberScreen extends StatefulWidget {
  const EmberScreen({super.key});
  @override
  State<EmberScreen> createState() => _EmberScreenState();
}

class _EmberScreenState extends State<EmberScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final EmberEngine _engine = EmberEngine();
  final Battery _battery = Battery();
  final Random _rng = Random();
  final GlobalKey _faceKey = GlobalKey();
  late final Ticker _ticker;
  late AIManager _ai;
  bool _initStarted = false;
  Duration _lastElapsed = Duration.zero;
  double _time = 0.0;
  double _saveCounter = 0.0;
  double _returnGrace = 0.0;
  double _murmurCooldown = 0.0;
  double _starveCooldown = 0.0;
  Timer? _batteryTimer, _greetTimer, _voiceTimer, _ambientTimer;
  String _voiceText = '';
  bool _voiceVisible = false;
  Offset? _touchPos;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initStarted) {
      _initStarted = true;
      _ai = Provider.of<AIManager>(context, listen: false);
      _initAsync();
    }
  }

  Future<void> _initAsync() async {
    await _engine.load();
    await _readHardware();
    _batteryTimer =
        Timer.periodic(const Duration(seconds: 30), (_) => _readHardware());
    _greetTimer = Timer(const Duration(milliseconds: 900), _greet);
    _ambientTimer =
        Timer.periodic(const Duration(seconds: 30), (_) => _maybeMurmur());
    if (mounted) setState(() {});
  }

  Future<void> _readHardware() async {
    try {
      final level = await _battery.batteryLevel;
      final state = await _battery.batteryState;
      if (!_engine.isDead) {
        _engine.energy = (level / 100.0).clamp(0.0, 1.0);
        if (state == BatteryState.charging || state == BatteryState.full) {
          _engine.temperature = clampD(_engine.temperature + 0.1, 0.0, 1.0);
        }
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _onTick(Duration elapsed) {
    final rawDt = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    final dt = rawDt.clamp(0.0, 0.05);
    _time += dt;

    final wasDead = _engine.isDead;
    _engine.tick(dt);
    if (_engine.isDead && !wasDead) {
      _say('gone.');
      if (mounted) setState(() {});
      return;
    }

    if (_returnGrace > 0) _returnGrace -= dt;
    if (_murmurCooldown > 0) _murmurCooldown -= dt;
    if (_starveCooldown > 0) _starveCooldown -= dt;

    if (!_engine.isDead &&
        _engine.energy < 0.1 &&
        !_voiceVisible &&
        _starveCooldown <= 0) {
      _starveCooldown = 90.0;
      _speak('starving');
    }

    _saveCounter += dt;
    if (_saveCounter > 10.0) {
      _saveCounter = 0.0;
      _engine.save();
    }
    if (mounted) setState(() {});
  }

  void _say(String text, {int seconds = 4}) {
    _voiceText = text;
    _voiceVisible = true;
    _voiceTimer?.cancel();
    _voiceTimer = Timer(Duration(seconds: seconds), () {
      if (mounted) setState(() => _voiceVisible = false);
    });
    if (mounted) setState(() {});
  }

  String _broken(String s) {
    if (_engine.glitchTimer <= 0) return s;
    final words = s.split(' ');
    final out = <String>[];
    for (final w in words) {
      if (w.isEmpty) continue;
      if (_rng.nextDouble() < 0.45 && w.length > 1) {
        final cut = (w.length * 0.55).ceil();
        out.add('${w.substring(0, cut)}—');
      } else {
        out.add(w);
      }
    }
    return out.join(' ');
  }

  Future<void> _speak(String trigger, {EmberState? state}) async {
    final s = state ?? EmberState.from(_engine);
    final fallback = _ai.fallbackFor(s, trigger);
    final brokenFallback = _broken(fallback);
    final seconds = trigger == 'return' ? 6 : 4;
    _say(brokenFallback, seconds: seconds);

    if (!_ai.isEnabled || s.isDead) return;
    if (trigger == 'death' || trigger == 'rekindle') return;

    try {
      final aiText = await _ai.think(s, trigger);
      if (!mounted) return;
      if (aiText == fallback) return;
      final brokenAi = _broken(aiText);
      if (!_voiceVisible) return;
      if (brokenAi == _voiceText) return;
      setState(() => _voiceText = brokenAi);
      _voiceTimer?.cancel();
      _voiceTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _voiceVisible = false);
      });
    } catch (_) {}
  }

  void _greet() {
    _returnGrace = 3.0;
    final state = EmberState.from(_engine);
    _engine.timeInDark = 0.0;
    _engine.save();
    _speak('return', state: state);
  }

  void _maybeMurmur() {
    if (_engine.isDead) return;
    if (_voiceVisible) return;
    if (_returnGrace > 0) return;
    if (_engine.tapRhythm > 0.4) return;
    if (_engine.boredom < 0.4) return;
    if (_murmurCooldown > 0) return;

    if (_engine.memoryGrudge > 0.6 && _engine.mood == 'sad') return;

    if (_rng.nextDouble() < 0.4) {
      _murmurCooldown = 60.0;
      _speak('bored');
    }
  }

  void _onTouch(TapDownDetails d) {
    if (_engine.isDead) {
      _tryRekindle();
      return;
    }

    final box = _faceKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null) {
      final local = box.globalToLocal(d.globalPosition);
      final nx = (local.dx / box.size.width).clamp(0.0, 1.0);
      final ny = (local.dy / box.size.height).clamp(0.0, 1.0);
      _touchPos = Offset(nx, ny);
    }

    _engine.presence();
    _returnGrace = 2.0;

    if (!_voiceVisible && _rng.nextDouble() < 0.5) {
      _speak('touch');
    }
    if (mounted) setState(() {});
  }

  void _tryRekindle() {
    if (_engine.rekindle()) {
      _say(_broken('a spark catches.'));
    }
  }

  void _onFeed() {
    if (_engine.isDead) {
      _tryRekindle();
      return;
    }
    _engine.feed();
    _returnGrace = 2.0;
    _speak('feed');
  }

  void _onWarm() {
    if (_engine.isDead) {
      _tryRekindle();
      return;
    }
    _engine.warm();
    _returnGrace = 2.0;
    _speak('warm');
  }

  void _onCool() {
    if (_engine.isDead) {
      _tryRekindle();
      return;
    }
    _engine.cool();
    _returnGrace = 2.0;
    _speak('cool');
  }

  void _onSoothe() {
    if (_engine.isDead) {
      _tryRekindle();
      return;
    }
    _engine.soothe();
    _returnGrace = 2.0;
    _speak('soothe');
  }

  double _moodVal() {
    switch (_engine.mood) {
      case 'sad':
      case 'sleepy':
        return 0.2;
      case 'anxious':
      case 'overheated':
        return 0.1;
      case 'terrified':
        return 0.05;
      case 'playful':
        return 0.9;
      default:
        return 0.5;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive) {
      _engine.save();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _batteryTimer?.cancel();
    _greetTimer?.cancel();
    _voiceTimer?.cancel();
    _ambientTimer?.cancel();
    _engine.save();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final energy = _engine.isDead ? 0.0 : _engine.energy;
    final warmth = _engine.isDead ? 0.0 : _engine.warmth;
    final mood = _moodVal();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0208),
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                children: [
                  Expanded(
                    flex: 6,
                    child: GestureDetector(
                      onTapDown: _onTouch,
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              flex: 3,
                              child: FittedBox(
                                fit: BoxFit.contain,
                                child: SizedBox(
                                  key: _faceKey,
                                  width: 170,
                                  height: 255,
                                  child: EmberFace(
                                    engine: _engine,
                                    time: _time,
                                    touchGlow: _engine.touchGlow,
                                    touchFlinch: _engine.touchFlinch,
                                    touchPos: _touchPos,
                                  ),
                                ),
                              ),
                            ),
                            if (_voiceVisible && _voiceText.isNotEmpty) ...[
                              const SizedBox(width: 10),
                              Flexible(
                                flex: 4,
                                child: SpeechBubble(text: _voiceText),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Meter(
                        label: 'energy',
                        value: energy,
                        color: const Color(0xFF80FFE0),
                      ),
                      const SizedBox(height: 8),
                      Meter(
                        label: 'warmth',
                        value: warmth,
                        color: const Color(0xFFFFB060),
                      ),
                      const SizedBox(height: 8),
                      Meter(
                        label: 'mood',
                        value: mood,
                        color: const Color(0xFFC0A0FF),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PillButton(label: 'feed', onTap: _onFeed),
                      const SizedBox(width: 8),
                      PillButton(label: 'warm', onTap: _onWarm),
                      const SizedBox(width: 8),
                      PillButton(label: 'cool', onTap: _onCool),
                      const SizedBox(width: 8),
                      PillButton(label: 'soothe', onTap: _onSoothe),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            const Positioned(
              top: 4,
              right: 4,
              child: AISettingsButton(),
            ),
          ],
        ),
      ),
    );
  }
}