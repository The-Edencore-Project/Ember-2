import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:battery_plus/battery_plus.dart';
import 'feelings.dart';
import 'face.dart';
import 'ui_components.dart';

void main() => runApp(const EmberApp());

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
  Duration _lastElapsed = Duration.zero;
  double _time = 0.0;
  double _saveCounter = 0.0;
  double _returnGrace = 0.0;
  Timer? _batteryTimer, _greetTimer, _voiceTimer, _ambientTimer;
  String _voiceText = '';
  bool _voiceVisible = false;
  Offset? _touchPos;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initAsync();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _initAsync() async {
    await _engine.load();
    await _readHardware();
    _batteryTimer =
        Timer.periodic(const Duration(seconds: 30), (_) => _readHardware());
    _greetTimer = Timer(const Duration(milliseconds: 900), _greet);
    _ambientTimer =
        Timer.periodic(const Duration(seconds: 25), (_) => _maybeMurmur());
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
    _engine.tick(dt);
    if (_returnGrace > 0) _returnGrace -= dt;
    _saveCounter += dt;
    if (_saveCounter > 10.0) {
      _saveCounter = 0.0;
      _engine.save();
    }
    if (mounted) setState(() {});
  }

  /// Speak once. Applies glitch breaking if she's glitching.
  void _say(String text) {
    _voiceText = _broken(text);
    _voiceVisible = true;
    _voiceTimer?.cancel();
    _voiceTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _voiceVisible = false);
    });
    if (mounted) setState(() {});
  }

  /// When glitching, words truncate with an em-dash.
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

  void _greet() {
    _returnGrace = 3.0;

    if (_engine.isDead) {
      _say('The light is gone.');
      return;
    }

    final v = _engine.visits;
    final dark = _engine.timeInDark;
    final grudge = _engine.memoryGrudge;
    final cause = _engine.memoryCause;

    // Reset the absence clock now that she's acknowledged it.
    _engine.timeInDark = 0.0;
    _engine.save();

    if (v <= 1) {
      _say("She's here.");
      return;
    }
    if (grudge > 0.5 && cause == 'neglect') {
      _say('You left me alone.');
      return;
    }
    if (grudge > 0.5 && cause == 'overstimulation') {
      _say('You hurt me last time.');
      return;
    }
    if (dark > 259200) {
      _say("It's been so long.");
      return;
    }
    if (dark > 86400) {
      _say('A whole day.');
      return;
    }
    if (_engine.memoryUserRhythm == 'frantic') {
      _say('You were frantic last time.');
      return;
    }
    if (v >= 10) {
      _say('You always come back.');
      return;
    }
    if (v >= 5) {
      _say('Back again.');
      return;
    }
    _say("She's here.");
  }

  List<String> _murmurs() {
    final e = _engine;
    if (e.energy < 0.15) return ['fading...', 'so dim...', 'hungry...'];
    if (e.mood == 'sad') return ['...', 'oh', 'hmm'];
    if (e.mood == 'sleepy') return ['...', 'mmh', '...tired...'];
    if (e.mood == 'playful') return ['flicker', 'warmer', 'again', 'hihi'];
    if (e.mood == 'anxious') return ['too much', 'slow...', 'stop'];
    if (e.mood == 'overheated') return ['too hot', 'burning', 'ahh'];
    if (e.mood == 'terrified') return ['please', 'no', 'afraid'];
    if (e.boredom > 0.5) {
      return ['still here.', 'the light...', 'waiting...', 'quiet.'];
    }
    return ['mm.', '...', 'here.'];
  }

  /// Unprompted murmur. Deliberately sparse. Silence is a choice.
  void _maybeMurmur() {
    if (_engine.isDead) return;
    if (_voiceVisible) return;
    if (_returnGrace > 0) return;
    if (_engine.tapRhythm > 0.4) return;

    if (_engine.energy < 0.12) {
      _say('fading...');
      return;
    }

    // She's upset — she withholds. Honest silence.
    if (_engine.memoryGrudge > 0.6 && _engine.mood == 'sad') return;

    if (_rng.nextDouble() < 0.35) {
      final m = _murmurs();
      _say(m[_rng.nextInt(m.length)]);
    }
  }

  void _onTouch(TapDownDetails d) {
    if (_engine.isDead) {
      if (_engine.rekindle()) _say('A spark catches.');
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

    if (!_voiceVisible && _rng.nextDouble() < 0.4) {
      final m = _murmurs();
      _say(m[_rng.nextInt(m.length)]);
    }
    if (mounted) setState(() {});
  }

  void _tryRekindle() {
    if (_engine.rekindle()) _say('A spark catches.');
  }

  void _onFeed() {
    if (_engine.isDead) { _tryRekindle(); return; }
    _engine.feed();
    _say(_engine.energy >= 0.95 ? "She's full." : 'She flares.');
    _returnGrace = 2.0;
  }

  void _onWarm() {
    if (_engine.isDead) { _tryRekindle(); return; }
    _engine.warm();
    if (_engine.tapRhythm > 0.7) {
      _say('Too fast.');
    } else if (_engine.mood == 'terrified') {
      _say('She clings.');
    } else if (_engine.memoryGrudge > 0.4) {
      _say('She flinches.');
    } else {
      _say('Warmer.');
    }
    _returnGrace = 2.0;
  }

  void _onCool() {
    if (_engine.isDead) { _tryRekindle(); return; }
    _engine.cool();
    if (_engine.memoryUserRhythm == 'frantic') {
      _say('Breathe.');
    } else {
      _say('She exhales.');
    }
    _returnGrace = 2.0;
  }

  void _onSoothe() {
    if (_engine.isDead) { _tryRekindle(); return; }
    _engine.soothe();
    _say('Calmer.');
    _returnGrace = 2.0;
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
        child: Padding(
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
      ),
    );
  }
}