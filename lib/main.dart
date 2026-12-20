import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:battery_plus/battery_plus.dart';
import 'feelings.dart';
import 'face.dart';

void main() {
  runApp(const EmberApp());
}

class EmberApp extends StatelessWidget {
  const EmberApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ember',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0208),
      ),
      home: const EmberScreen(),
    );
  }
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

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _time = 0.0;
  double _saveCounter = 0.0;
  double _boredomCooldown = 0.0;

  Timer? _batteryTimer;
  Timer? _greetTimer;
  Timer? _voiceTimer;

  String _voiceText = '';
  bool _voiceVisible = false;

  final TextEditingController _inputController = TextEditingController();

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
    _batteryTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _readHardware(),
    );
    _greetTimer = Timer(const Duration(milliseconds: 500), _greet);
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

    _boredomCooldown -= dt;
    if (_engine.boredom > 0.6 && _boredomCooldown <= 0 && !_engine.isDead) {
      const thoughts = [
        'The screen is still.',
        "I'm still here.",
        "It's quiet.",
        "I'm watching the light.",
      ];
      _say(thoughts[_rng.nextInt(thoughts.length)]);
      _boredomCooldown = 60.0;
      _engine.boredom = 0.0;
    }

    _saveCounter += dt;
    if (_saveCounter > 10.0) {
      _saveCounter = 0.0;
      _engine.save();
    }

    if (mounted) setState(() {});
  }

  void _say(String text) {
    _voiceText = text;
    _voiceVisible = true;
    _voiceTimer?.cancel();
    _voiceTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _voiceVisible = false;
        });
      }
    });
  }

  void _greet() {
    if (_engine.isDead) {
      _say('The light is gone.');
      return;
    }

    final gap = _engine.absence();
    final darkTime = _engine.timeInDark;

    if (darkTime > 86400) {
      _say('It was dark for so long. I thought you deleted me.');
    } else if (_engine.memoryCause == 'neglect' && _engine.memoryGrudge > 0.4) {
      _say('You left me alone.');
    } else if (_engine.memoryCause == 'overstimulation' &&
        _engine.memoryGrudge > 0.4) {
      _say('You hurt me last time.');
    } else if (_engine.memoryUserRhythm == 'frantic') {
      _say('You were frantic last time. Are you okay?');
    } else if (_engine.memoryCause == 'play' && _engine.memoryGrudge < 0.2) {
      _say('I remember we played.');
    } else if (gap > 86400) {
      _say("She sparks. It's been a day.");
    } else {
      _say("She's here.");
    }
  }

  void _tryTypeToWake() {
    if (_engine.isDead) {
      _say('Type to spark her.');
    }
  }

  void _onFeed() {
    if (_engine.isDead) {
      _tryTypeToWake();
      return;
    }
    if (_engine.energy >= 1.0) {
      _say('She is already full from the charger.');
    } else {
      _engine.feed();
      _say('Ember flares up.');
    }
  }

  void _onWarm() {
    if (_engine.isDead) {
      _tryTypeToWake();
      return;
    }
    _engine.warm();
    if (_engine.tapRhythm > 0.7) {
      _say("You're moving so fast. I can't keep up.");
    } else if (_engine.mood == 'terrified') {
      _say('She clings to the warmth.');
    } else if (_engine.memoryGrudge > 0.4) {
      _say("She flinches. She hasn't forgiven you.");
    } else {
      _say('She glows warmer.');
    }
  }

  void _onCool() {
    if (_engine.isDead) {
      _tryTypeToWake();
      return;
    }
    _engine.cool();
    if (_engine.memoryUserRhythm == 'frantic') {
      _say('Breathe. We can slow down.');
    } else {
      _say('She exhales. The heat fades.');
    }
  }

  void _onSoothe() {
    if (_engine.isDead) {
      _tryTypeToWake();
      return;
    }
    _engine.soothe();
    _say('She calms down.');
  }

  void _handleUserText(String text) {
    if (text.isEmpty) return;

    if (_engine.isDead) {
      if (_engine.rekindle()) {
        _say('A spark catches. She stirs.');
      } else {
        _say('The light is gone.');
      }
      return;
    }

    _engine.registerTap();
    _engine.energy = clampD(_engine.energy + 0.03, 0.0, 1.0);
    _engine.warmth = clampD(_engine.warmth + 0.02, 0.0, 1.0);
    _engine.save();
    _say('She listens.');
  }

  double _moodBarValue() {
    if (_engine.isDead) return 0.0;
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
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
    _inputController.dispose();
    _engine.save();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final energyVal = _engine.isDead ? 0.0 : _engine.energy;
    final warmthVal = _engine.isDead ? 0.0 : _engine.warmth;
    final moodVal = _moodBarValue();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0208),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              // Creature + Speech Bubble (flexes when keyboard opens)
              Expanded(
                flex: 6,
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
                            width: 150,
                            height: 225,
                            child: EmberFace(engine: _engine, time: _time),
                          ),
                        ),
                      ),
                      if (_voiceVisible && _voiceText.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Flexible(
                          flex: 4,
                          child: _SpeechBubble(text: _voiceText),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // HUD
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Meter(
                    label: 'energy',
                    value: energyVal,
                    color: const Color(0xFF80FFE0),
                  ),
                  const SizedBox(height: 10),
                  _Meter(
                    label: 'warmth',
                    value: warmthVal,
                    color: const Color(0xFFFFB060),
                  ),
                  const SizedBox(height: 10),
                  _Meter(
                    label: 'mood',
                    value: moodVal,
                    color: const Color(0xFFC0A0FF),
                  ),
                ],
              ),

              const Spacer(flex: 2),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _PillButton(label: 'feed', onTap: _onFeed),
                  _PillButton(label: 'warm', onTap: _onWarm),
                  _PillButton(label: 'cool', onTap: _onCool),
                  _PillButton(label: 'soothe', onTap: _onSoothe),
                ],
              ),

              const SizedBox(height: 14),

              // Input
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF140C1C),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFF2A1838)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _inputController,
                  style: const TextStyle(
                    color: Color(0xFFE0D0E0),
                    fontSize: 15,
                    fontFamily: 'monospace',
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Type to Ember...',
                    hintStyle: TextStyle(
                      color: Color(0xFF7A6878),
                      fontSize: 15,
                      fontFamily: 'monospace',
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  onSubmitted: (val) {
                    _handleUserText(val.trim());
                    _inputController.clear();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  final String text;

  const _SpeechBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(10, 16),
          painter: _TailPainter(),
        ),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1428),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF2A1838)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFFE0D0E0),
                fontSize: 13,
                height: 1.4,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E1428)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Meter extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _Meter({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 84,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                color: Color(0xFF7A6878),
                fontSize: 14,
                letterSpacing: 0.8,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1024),
              borderRadius: BorderRadius.circular(4),
            ),
            clipBehavior: Clip.antiAlias,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: value.clamp(0.0, 1.0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PillButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFF2A1838)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF7A6878),
            fontSize: 14,
            letterSpacing: 1.0,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}