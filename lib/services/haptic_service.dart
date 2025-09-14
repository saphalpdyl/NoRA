import 'package:vibration/vibration.dart';
import 'websocket_service.dart';

class HapticService {
  static const int _shortBuzz = 200;
  static const int _longBuzz = 500;
  static const int _pauseBetweenBuzzes = 100;

  /// Check if device supports vibration
  Future<bool> hasVibrator() async {
    return await Vibration.hasVibrator();
  }

  /// Check if device supports custom vibration patterns
  Future<bool> hasCustomVibrationsSupport() async {
    return await Vibration.hasCustomVibrationsSupport();
  }

  /// Provide haptic feedback based on haptic triggers from backend
  Future<void> provideFeedback(List<HapticTrigger> triggers) async {
    for (final trigger in triggers) {
      await _handleHapticTrigger(trigger);
    }
  }

  /// Handle individual haptic trigger
  Future<void> _handleHapticTrigger(HapticTrigger trigger) async {
    switch (trigger.pattern) {
      // Legacy patterns (still supported)
      case 'off_track':
        await _offTrackVibration();
        break;
      case 'back_on_track':
        await _backOnTrackVibration();
        break;
      case 'progress_25':
        await _progressVibration(25.0);
        break;
      case 'progress_50':
        await _progressVibration(50.0);
        break;
      case 'progress_75':
        await _progressVibration(75.0);
        break;
      case 'progress_100':
        await _progressVibration(100.0);
        break;

      // New enhanced patterns
      case 'urgent_cover_key_points':
        await _urgentCoverKeyPointsVibration();
        break;
      case 'gentle_redirect':
        await _gentleRedirectVibration();
        break;
      case 'time_to_move_on':
        await _timeToMoveOnVibration();
        break;
      case 'ahead_of_schedule':
        await _aheadOfScheduleVibration();
        break;
      case 'on_track_good_pace':
        await _onTrackGoodPaceVibration();
        break;
      case 'missing_key_concepts':
        await _missingKeyConceptsVibration();
        break;

      // Time warning patterns
      case 'time_warning_30s':
        await _timeWarning30sVibration();
        break;
      case 'time_warning_10s':
        await _timeWarning10sVibration();
        break;
      case 'time_limit_exceeded':
        await _timeLimitExceededVibration();
        break;

      default:
        await _defaultVibration();
        break;
    }
  }

  /// Off-track vibration pattern: 3 short buzzes
  Future<void> _offTrackVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      // Custom pattern: buzz-pause-buzz-pause-buzz
      await Vibration.vibrate(
        pattern: [0, _shortBuzz, _pauseBetweenBuzzes, _shortBuzz, _pauseBetweenBuzzes, _shortBuzz],
        intensities: [0, 255, 0, 255, 0, 255],
      );
    } else {
      // Fallback: simple vibrations with delays
      for (int i = 0; i < 3; i++) {
        await Vibration.vibrate(duration: _shortBuzz);
        if (i < 2) {
          await Future.delayed(Duration(milliseconds: _pauseBetweenBuzzes));
        }
      }
    }
  }

  /// Progress milestone vibration pattern: varies based on percentage
  Future<void> _progressVibration(double? percent) async {
    if (!await hasVibrator()) return;

    if (percent == null) {
      // Default single buzz for unknown progress
      await Vibration.vibrate(duration: _shortBuzz);
      return;
    }

    // Different patterns based on progress milestones
    if (percent >= 100) {
      // 100% completion: 1 long celebratory buzz
      await _completionVibration();
    } else if (percent >= 75) {
      // 75%: 3 medium buzzes
      await _milestoneVibration(3, _shortBuzz + 100);
    } else if (percent >= 50) {
      // 50%: 2 medium buzzes
      await _milestoneVibration(2, _shortBuzz + 100);
    } else if (percent >= 25) {
      // 25%: 1 medium buzz
      await _milestoneVibration(1, _shortBuzz + 100);
    } else {
      // Less than 25%: single short buzz
      await Vibration.vibrate(duration: _shortBuzz);
    }
  }

  /// Milestone vibration with specified count and duration
  Future<void> _milestoneVibration(int count, int duration) async {
    if (await hasCustomVibrationsSupport()) {
      List<int> pattern = [0]; // Start with no vibration
      List<int> intensities = [0];

      for (int i = 0; i < count; i++) {
        pattern.addAll([duration, _pauseBetweenBuzzes]);
        intensities.addAll([200, 0]); // Medium intensity
      }

      // Remove the last pause
      if (pattern.length > 1) {
        pattern.removeLast();
        intensities.removeLast();
      }

      await Vibration.vibrate(pattern: pattern, intensities: intensities);
    } else {
      // Fallback for devices without custom vibration support
      for (int i = 0; i < count; i++) {
        await Vibration.vibrate(duration: duration);
        if (i < count - 1) {
          await Future.delayed(Duration(milliseconds: _pauseBetweenBuzzes));
        }
      }
    }
  }

  /// Back on track vibration: single gentle buzz
  Future<void> _backOnTrackVibration() async {
    await Vibration.vibrate(duration: _shortBuzz);
  }

  /// Default vibration for unknown patterns
  Future<void> _defaultVibration() async {
    await Vibration.vibrate(duration: _shortBuzz);
  }

  /// Completion vibration: long celebratory buzz
  Future<void> _completionVibration() async {
    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, _longBuzz],
        intensities: [0, 255], // Maximum intensity
      );
    } else {
      await Vibration.vibrate(duration: _longBuzz);
    }
  }

  /// Test vibration for settings/debugging
  Future<void> testVibration() async {
    await Vibration.vibrate(duration: _shortBuzz);
  }

  /// Cancel any ongoing vibration
  Future<void> cancel() async {
    await Vibration.cancel();
  }

  // New enhanced haptic patterns

  /// Urgent cover key points: Strong, repetitive pattern
  Future<void> _urgentCoverKeyPointsVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 300, 100, 300, 100, 300],
        intensities: [0, 255, 0, 255, 0, 255], // Maximum intensity
      );
    } else {
      for (int i = 0; i < 3; i++) {
        await Vibration.vibrate(duration: 300);
        if (i < 2) {
          await Future.delayed(Duration(milliseconds: 100));
        }
      }
    }
  }

  /// Gentle redirect: Single soft vibration
  Future<void> _gentleRedirectVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 150],
        intensities: [0, 128], // Medium intensity
      );
    } else {
      await Vibration.vibrate(duration: 150);
    }
  }

  /// Time to move on: Clear transition pattern
  Future<void> _timeToMoveOnVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 200, 50, 400],
        intensities: [0, 180, 0, 220],
      );
    } else {
      await Vibration.vibrate(duration: 200);
      await Future.delayed(Duration(milliseconds: 50));
      await Vibration.vibrate(duration: 400);
    }
  }

  /// Ahead of schedule: Positive ascending pattern
  Future<void> _aheadOfScheduleVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 100, 30, 150, 30, 200],
        intensities: [0, 100, 0, 150, 0, 200],
      );
    } else {
      await Vibration.vibrate(duration: 100);
      await Future.delayed(Duration(milliseconds: 30));
      await Vibration.vibrate(duration: 150);
      await Future.delayed(Duration(milliseconds: 30));
      await Vibration.vibrate(duration: 200);
    }
  }

  /// On track good pace: Encouraging double tap
  Future<void> _onTrackGoodPaceVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 120, 80, 120],
        intensities: [0, 160, 0, 160],
      );
    } else {
      await Vibration.vibrate(duration: 120);
      await Future.delayed(Duration(milliseconds: 80));
      await Vibration.vibrate(duration: 120);
    }
  }

  /// Missing key concepts: Attention-getting pattern
  Future<void> _missingKeyConceptsVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 250, 150, 250],
        intensities: [0, 200, 0, 200],
      );
    } else {
      await Vibration.vibrate(duration: 250);
      await Future.delayed(Duration(milliseconds: 150));
      await Vibration.vibrate(duration: 250);
    }
  }

  // Time warning haptic patterns

  /// 30-second warning: 4 consecutive buzzes (medium intensity)
  Future<void> _timeWarning30sVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 200, 100, 200, 100, 200, 100, 200],
        intensities: [0, 180, 0, 180, 0, 180, 0, 180],
      );
    } else {
      for (int i = 0; i < 4; i++) {
        await Vibration.vibrate(duration: 200);
        if (i < 3) {
          await Future.delayed(Duration(milliseconds: 100));
        }
      }
    }
  }

  /// 10-second warning: 4 consecutive buzzes (high intensity, faster)
  Future<void> _timeWarning10sVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 300, 80, 300, 80, 300, 80, 300],
        intensities: [0, 255, 0, 255, 0, 255, 0, 255],
      );
    } else {
      for (int i = 0; i < 4; i++) {
        await Vibration.vibrate(duration: 300);
        if (i < 3) {
          await Future.delayed(Duration(milliseconds: 80));
        }
      }
    }
  }

  /// Time limit exceeded: Strong final notification
  Future<void> _timeLimitExceededVibration() async {
    if (!await hasVibrator()) return;

    if (await hasCustomVibrationsSupport()) {
      await Vibration.vibrate(
        pattern: [0, 500, 200, 500],
        intensities: [0, 255, 0, 255],
      );
    } else {
      await Vibration.vibrate(duration: 500);
      await Future.delayed(Duration(milliseconds: 200));
      await Vibration.vibrate(duration: 500);
    }
  }
}
