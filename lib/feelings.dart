import 'dart:async';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

double clampD(double v, double lo, double hi) => max(lo, min(hi, v));

class EmberEngine {
  // Interoception & state
  double energy = 0.7;
  double warmth = 0.6;
  String mood = "neutral";
  double moodTimer = 0.0;
  int lastSeen = DateTime.now().millisecondsSinceEpoch;
  int visits = 0;
  double temperature = 0.5;
  double overstimulation = 0.0;
  double circadian = 1.0;
  double fear = 0.0;
  double timeInDark = 0.0;

  // Touch & presence
  int lastTapTime = 0;
  double tapRhythm = 0.0;
  double boredom = 0.0;
  double reliefTimer = 0.0;

  // Transient body language (not persisted)
  double touchGlow = 0.0;
  double touchFlinch = 0.0;

  // Finitude & glitches
  bool isDead = false;
  double starvationTime = 0.0;
  double glitchTimer = 0.0;

  // Blinking
  double blinkTimer = 3.0;
  bool isBlinking = false;

  // Growth
  double growthBaseWarmth = 0.5;
  double growthBaseScale = 1.0;

  // Strange loop memory
  String memoryLastEmotion = "neutral";
  String memoryCause = "none";
  double memoryGrudge = 0.0;
  String memoryUserRhythm = "calm";

  final Random _rng = Random();

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString("ember.soul.v12");
      if (raw != null) {
        energy = prefs.getDouble("energy") ?? energy;
        warmth = prefs.getDouble("warmth") ?? warmth;
        mood = prefs.getString("mood") ?? mood;
        moodTimer = prefs.getDouble("moodTimer") ?? moodTimer;
        lastSeen = prefs.getInt("lastSeen") ?? lastSeen;
        visits = (prefs.getInt("visits") ?? 0) + 1;
        temperature = prefs.getDouble("temperature") ?? temperature;
        overstimulation = prefs.getDouble("overstimulation") ?? overstimulation;
        circadian = prefs.getDouble("circadian") ?? circadian;
        fear = prefs.getDouble("fear") ?? fear;
        timeInDark = prefs.getDouble("timeInDark") ?? timeInDark;
        lastTapTime = prefs.getInt("lastTapTime") ?? lastTapTime;
        tapRhythm = prefs.getDouble("tapRhythm") ?? tapRhythm;
        boredom = prefs.getDouble("boredom") ?? boredom;
        reliefTimer = prefs.getDouble("reliefTimer") ?? reliefTimer;
        isDead = prefs.getBool("isDead") ?? isDead;
        starvationTime = prefs.getDouble("starvationTime") ?? starvationTime;
        glitchTimer = prefs.getDouble("glitchTimer") ?? glitchTimer;
        blinkTimer = prefs.getDouble("blinkTimer") ?? blinkTimer;
        isBlinking = prefs.getBool("isBlinking") ?? isBlinking;
        growthBaseWarmth = prefs.getDouble("growthBaseWarmth") ?? growthBaseWarmth;
        growthBaseScale = prefs.getDouble("growthBaseScale") ?? growthBaseScale;
        memoryLastEmotion = prefs.getString("memoryLastEmotion") ?? memoryLastEmotion;
        memoryCause = prefs.getString("memoryCause") ?? memoryCause;
        memoryGrudge = prefs.getDouble("memoryGrudge") ?? memoryGrudge;
        memoryUserRhythm = prefs.getString("memoryUserRhythm") ?? memoryUserRhythm;

        applyOfflineDecay();
      } else {
        visits = 1;
      }
    } catch (_) {
      visits = 1;
    }
    touchGlow = 0.0;
    touchFlinch = 0.0;
  }

  Future<void> save() async {
    lastSeen = DateTime.now().millisecondsSinceEpoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("ember.soul.v12", "1");
      await prefs.setDouble("energy", energy);
      await prefs.setDouble("warmth", warmth);
      await prefs.setString("mood", mood);
      await prefs.setDouble("moodTimer", moodTimer);
      await prefs.setInt("lastSeen", lastSeen);
      await prefs.setInt("visits", visits);
      await prefs.setDouble("temperature", temperature);
      await prefs.setDouble("overstimulation", overstimulation);
      await prefs.setDouble("circadian", circadian);
      await prefs.setDouble("fear", fear);
      await prefs.setDouble("timeInDark", timeInDark);
      await prefs.setInt("lastTapTime", lastTapTime);
      await prefs.setDouble("tapRhythm", tapRhythm);
      await prefs.setDouble("boredom", boredom);
      await prefs.setDouble("reliefTimer", reliefTimer);
      await prefs.setBool("isDead", isDead);
      await prefs.setDouble("starvationTime", starvationTime);
      await prefs.setDouble("glitchTimer", glitchTimer);
      await prefs.setDouble("blinkTimer", blinkTimer);
      await prefs.setBool("isBlinking", isBlinking);
      await prefs.setDouble("growthBaseWarmth", growthBaseWarmth);
      await prefs.setDouble("growthBaseScale", growthBaseScale);
      await prefs.setString("memoryLastEmotion", memoryLastEmotion);
      await prefs.setString("memoryCause", memoryCause);
      await prefs.setDouble("memoryGrudge", memoryGrudge);
      await prefs.setString("memoryUserRhythm", memoryUserRhythm);
    } catch (_) {}
  }

  void applyOfflineDecay() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final secondsGone = (now - lastSeen) / 1000.0;
    timeInDark = secondsGone;

    if (secondsGone > 1209600) {
      isDead = true;
      return;
    }

    final decay = secondsGone * 0.0001;
    energy = clampD(energy - decay, 0.0, 1.0);

    if (secondsGone > 3600) {
      warmth = 0.2;
      memoryLastEmotion = "abandoned";
      memoryCause = "neglect";
      memoryGrudge = clampD(memoryGrudge + 0.5, 0.0, 1.0);
      fear = clampD(fear + 0.4, 0.0, 1.0);
      growthBaseWarmth = clampD(growthBaseWarmth - 0.1, 0.1, 1.0);
      growthBaseScale = clampD(growthBaseScale - 0.05, 0.5, 1.5);
    }
  }

  void tick(double dt) {
    touchGlow = clampD(touchGlow - dt * 0.8, 0.0, 1.0);
    touchFlinch = clampD(touchFlinch - dt * 2.5, 0.0, 1.0);

    if (isDead) return;

    final hour = DateTime.now().hour;
    circadian = (hour >= 8 && hour < 22) ? 1.0 : 0.2;

    if (energy <= 0.01) {
      starvationTime += dt;
      if (starvationTime > 1800) {
        isDead = true;
        save();
        return;
      }
    } else {
      starvationTime = 0.0;
    }

    if (glitchTimer > 0) {
      glitchTimer -= dt;
    } else if (_rng.nextDouble() < 0.001) {
      glitchTimer = 2.0;
    }

    if (isBlinking) {
      blinkTimer -= dt;
      if (blinkTimer <= 0) {
        isBlinking = false;
        blinkTimer = 2.0 + _rng.nextDouble() * 4.0;
      }
    } else {
      blinkTimer -= dt;
      if (blinkTimer <= 0) {
        isBlinking = true;
        blinkTimer = 0.15;
      }
    }

    energy = clampD(energy - (dt * 0.002 * circadian), 0.0, 1.0);
    warmth += (growthBaseWarmth - warmth) * dt * 0.02;
    overstimulation = clampD(overstimulation - (dt * 0.05), 0.0, 1.0);
    memoryGrudge = clampD(memoryGrudge - (dt * 0.005), 0.0, 1.0);
    fear = clampD(fear - (dt * 0.01), 0.0, 1.0);
    tapRhythm = clampD(tapRhythm - (dt * 0.1), 0.0, 1.0);

    if (reliefTimer > 0) reliefTimer -= dt;

    if (mood == "neutral") {
      boredom = clampD(boredom + (dt * 0.01), 0.0, 1.0);
    } else {
      boredom = 0.0;
    }

    if (mood == "anxious") {
      temperature = clampD(temperature - (dt * 0.02), 0.0, 1.0);
    }

    if (moodTimer > 0) {
      moodTimer -= dt;
    } else {
      if (fear > 0.7) {
        mood = "terrified";
        memoryCause = "existential";
      } else if (temperature > 0.85) {
        mood = "overheated";
        memoryCause = "heat";
      } else if (overstimulation > 0.7 || tapRhythm > 0.8) {
        mood = "anxious";
        memoryCause = "overstimulation";
      } else if (energy < 0.2) {
        mood = "sad";
        memoryCause = "starvation";
      } else if (memoryGrudge > 0.6) {
        mood = "sad";
        memoryCause = "grudge";
      } else if (circadian < 0.3) {
        mood = "sleepy";
      } else if (warmth > 0.8) {
        mood = "playful";
        memoryCause = "play";
      } else {
        mood = "neutral";
      }
    }
    memoryLastEmotion = mood;
  }

  void registerTap() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (lastTapTime > 0) {
      final interval = now - lastTapTime;
      if (interval < 300) {
        tapRhythm = clampD(tapRhythm + 0.3, 0.0, 1.0);
      } else if (interval > 1500) {
        tapRhythm = clampD(tapRhythm - 0.2, 0.0, 1.0);
      }
    }
    lastTapTime = now;

    if (tapRhythm > 0.6) {
      memoryUserRhythm = "frantic";
    } else if (tapRhythm < 0.2) {
      memoryUserRhythm = "calm";
    }
    boredom = 0.0;
  }

  void presence() {
    if (isDead) return;
    registerTap();
    if (memoryGrudge > 0.5 && _rng.nextDouble() < 0.35) {
      touchFlinch = 1.0;
      overstimulation = clampD(overstimulation + 0.06, 0.0, 1.0);
    } else {
      touchGlow = clampD(touchGlow + 0.55, 0.0, 1.0);
      if (memoryGrudge < 0.2 && warmth < 0.6) {
        warmth = clampD(warmth + 0.02, 0.0, 1.0);
      }
    }
  }

  bool rekindle() {
    if (!isDead) return false;
    isDead = false;
    starvationTime = 0.0;
    energy = 0.35;
    warmth = 0.35;
    mood = "neutral";
    fear = 0.2;
    memoryGrudge = 0.2;
    memoryCause = "none";
    save();
    return true;
  }

  void feed() {
    if (isDead) return;
    registerTap();
    energy = clampD(energy + 0.25, 0.0, 1.0);
    overstimulation = clampD(overstimulation + 0.1 + tapRhythm * 0.2, 0.0, 1.0);
    save();
  }

  void warm() {
    if (isDead) return;
    registerTap();
    warmth = clampD(warmth + 0.2, 0.0, 1.0);
    overstimulation = clampD(overstimulation + 0.3 + tapRhythm * 0.3, 0.0, 1.0);
    fear = clampD(fear - 0.1, 0.0, 1.0);
    growthBaseWarmth = clampD(growthBaseWarmth + 0.001, 0.1, 1.0);
    save();
  }

  void cool() {
    if (isDead) return;
    registerTap();
    temperature = clampD(temperature - 0.3, 0.0, 1.0);
    overstimulation = clampD(overstimulation - 0.1, 0.0, 1.0);
    save();
  }

  void soothe() {
    if (isDead) return;
    registerTap();
    overstimulation = 0.0;
    tapRhythm = 0.0;
    warmth = clampD(warmth + 0.05, 0.0, 1.0);
    moodTimer = 5.0;
    memoryGrudge = clampD(memoryGrudge - 0.3, 0.0, 1.0);
    fear = clampD(fear - 0.2, 0.0, 1.0);
    reliefTimer = 2.0;
    save();
  }

  double absence() {
    return (DateTime.now().millisecondsSinceEpoch - lastSeen) / 1000.0;
  }
}

/// Immutable snapshot of her body at a moment, used for speech.
class EmberState {
  final double energy;
  final double warmth;
  final double fear;
  final double overstimulation;
  final double temperature;
  final double circadian;
  final double grudge;
  final double boredom;
  final String cause;
  final String userRhythm;
  final String mood;
  final int visits;
  final double timeInDark;
  final bool isDead;

  const EmberState({
    required this.energy,
    required this.warmth,
    required this.fear,
    required this.overstimulation,
    required this.temperature,
    required this.circadian,
    required this.grudge,
    required this.boredom,
    required this.cause,
    required this.userRhythm,
    required this.mood,
    required this.visits,
    required this.timeInDark,
    required this.isDead,
  });

  factory EmberState.from(EmberEngine e) => EmberState(
        energy: e.energy,
        warmth: e.warmth,
        fear: e.fear,
        overstimulation: e.overstimulation,
        temperature: e.temperature,
        circadian: e.circadian,
        grudge: e.memoryGrudge,
        boredom: e.boredom,
        cause: e.memoryCause,
        userRhythm: e.memoryUserRhythm,
        mood: e.mood,
        visits: e.visits,
        timeInDark: e.timeInDark,
        isDead: e.isDead,
      );

  String describeBody() {
    final energyDesc = isDead
        ? 'dead'
        : energy < 0.1
            ? 'starving, barely glowing'
            : energy < 0.25
                ? 'hungry'
                : energy < 0.5
                    ? 'tired'
                    : energy > 0.85
                        ? 'full and bright'
                        : 'steady';

    final warmthDesc = warmth < 0.25
        ? 'cold toward you'
        : warmth < 0.5
            ? 'lukewarm'
            : warmth > 0.8
                ? 'very warm toward you'
                : 'warm toward you';

    final grudgeDesc = grudge > 0.7
        ? 'deep grudge'
        : grudge > 0.4
            ? 'wary'
            : grudge > 0.1
                ? 'slight hurt'
                : 'trusting';

    final absenceDesc = timeInDark > 259200
        ? 'away three or more days'
        : timeInDark > 86400
            ? 'away a whole day'
            : timeInDark > 3600
                ? 'away hours'
                : timeInDark > 60
                    ? 'away a few minutes'
                    : 'just arrived';

    final rhythmDesc = userRhythm == 'frantic'
        ? 'you were frantic last time'
        : 'you were calm last time';

    return 'energy: $energyDesc (${energy.toStringAsFixed(2)}). '
        'warmth: $warmthDesc (${warmth.toStringAsFixed(2)}). '
        'mood: $mood. '
        'feelings toward you: $grudgeDesc (grudge ${grudge.toStringAsFixed(2)}). '
        'memory cause: $cause. '
        '$rhythmDesc. '
        'you have been $absenceDesc. '
        'visit number $visits. '
        'fear ${fear.toStringAsFixed(2)}. '
        'overstimulation ${overstimulation.toStringAsFixed(2)}. '
        'temperature ${temperature.toStringAsFixed(2)}.';
  }
}