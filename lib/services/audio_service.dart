import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../models/enums.dart';
import '../models/game_settings.dart';

/// Background music tracks managed by [AudioService].
enum AudioTrack {
  none,
  theme,
  discussion,
}

/// Minimal abstraction over a media player instance for audio playback.
abstract class AudioPlayerHandle {
  Future<void> initialize();
  Future<void> setLooping(bool looping);
  Future<void> setVolume(double volume);
  Future<void> play();
  Future<void> pause();
  Future<void> dispose();
  void setOnComplete(VoidCallback onComplete);
}

class _VideoAudioPlayerHandle implements AudioPlayerHandle {
  final VideoPlayerController _controller;
  VoidCallback? _onComplete;
  bool _completedNotified = false;
  bool _disposed = false;

  _VideoAudioPlayerHandle(String assetPath)
      : _controller = VideoPlayerController.asset(
          _resolveAssetPath(assetPath),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );

  static String _resolveAssetPath(String assetPath) {
    // Flutter bundles asset filenames with spaces as '%20' in APK assets,
    // while Media3 AssetDataSource calls Uri.getPath() which URL-decodes once.
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        assetPath.contains(' ')) {
      return assetPath.replaceAll(' ', '%2520');
    }
    return assetPath;
  }

  @override
  Future<void> initialize() async {
    await _controller.initialize();
    _controller.addListener(_handleControllerUpdate);
  }

  void _handleControllerUpdate() {
    if (_disposed || _completedNotified) return;
    final value = _controller.value;
    if (!value.isLooping && value.isCompleted) {
      _completedNotified = true;
      _onComplete?.call();
    }
  }

  @override
  Future<void> setLooping(bool looping) => _controller.setLooping(looping);

  @override
  Future<void> setVolume(double volume) => _controller.setVolume(volume);

  @override
  Future<void> play() => _controller.play();

  @override
  Future<void> pause() => _controller.pause();

  @override
  void setOnComplete(VoidCallback onComplete) {
    _onComplete = onComplete;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _controller.removeListener(_handleControllerUpdate);
    await _controller.dispose();
  }
}

typedef AudioPlayerFactory = AudioPlayerHandle Function(String assetPath);

/// Manages background music (theme & discussion) and winner-reveal sound effects.
class AudioService {
  static final AudioService instance = AudioService();

  static const String themeMusicAsset = 'assets/sounds/who knows!_theme_song.mpeg';
  static const String discussionMusicAsset =
      'assets/sounds/Who Knows!_discussion_music.mpeg';
  static const String revealingSoundsPrefix = 'assets/sounds/RevealingSounds/';

  static const List<String> _fallbackRevealingSounds = [
    'assets/sounds/RevealingSounds/alex_jauk-funny-fart-216687.mp3',
    'assets/sounds/RevealingSounds/alexis_gaming_cam-alerte-346112 (1).mp3',
    'assets/sounds/RevealingSounds/alexis_gaming_cam-alerte-346112.mp3',
    'assets/sounds/RevealingSounds/dragon-studio-thud-sound-effect-405470.mp3',
    'assets/sounds/RevealingSounds/eritnhut1992-funny-sounds-363152.mp3',
    'assets/sounds/RevealingSounds/freesound_community-sooo-funny-82640.mp3',
    'assets/sounds/RevealingSounds/lagzjackson-funny-laughing-sound-effect-205565.mp3',
    'assets/sounds/RevealingSounds/mangaletp-funny-laughing-406018.mp3',
    'assets/sounds/RevealingSounds/playzz-fah-491090.mp3',
    'assets/sounds/RevealingSounds/shelvis_makes_games-sus-meme-sound-181271.mp3',
    'assets/sounds/RevealingSounds/shrek_30-pop-wow-323262.mp3',
    'assets/sounds/RevealingSounds/u_60prvfn0xb-thud-sound-effect-319090.mp3',
    'assets/sounds/RevealingSounds/u_a7pk5xrn16-waterphone-174768.mp3',
    'assets/sounds/RevealingSounds/universfield-funny-child-laughter-117727.mp3',
    'assets/sounds/RevealingSounds/universfield-funny-male-scream-122084.mp3',
    'assets/sounds/RevealingSounds/universfield-funny-men-laughing-567230.mp3',
  ];

  static const Set<String> _audioExtensions = {
    '.mp3',
    '.mpeg',
    '.wav',
    '.ogg',
    '.m4a',
    '.aac',
  };

  final Random _random;
  final AudioPlayerFactory _playerFactory;

  bool _soundEnabled = true;
  bool _musicEnabled = true;
  double _volume = 1.0;
  bool _initialized = false;
  bool _isAppPaused = false;

  AudioTrack _desiredTrack = AudioTrack.none;
  AudioTrack _activeTrack = AudioTrack.none;
  String? _lastPlayedRevealSound;

  AudioPlayerHandle? _musicPlayer;
  AudioPlayerHandle? _sfxPlayer;
  int _musicRequestId = 0;
  int _sfxRequestId = 0;

  List<String> _revealingSoundAssets = List<String>.unmodifiable(_fallbackRevealingSounds);

  AudioService({
    Random? random,
    AudioPlayerFactory? playerFactory,
  })  : _random = random ?? Random(),
        _playerFactory = playerFactory ?? _defaultPlayerFactory;

  static AudioPlayerHandle _defaultPlayerFactory(String assetPath) =>
      _VideoAudioPlayerHandle(assetPath);

  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;
  double get volume => _volume;
  bool get isInitialized => _initialized;
  AudioTrack get desiredTrack => _desiredTrack;
  AudioTrack get activeTrack => _activeTrack;
  String? get lastPlayedRevealSound => _lastPlayedRevealSound;
  List<String> get revealingSoundAssets => _revealingSoundAssets;

  /// Initializes asset discovery for sound playback.
  Future<void> initialize({AssetBundle? bundle}) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle ?? rootBundle);
      final discovered = manifest
          .listAssets()
          .where((key) =>
              key.startsWith(revealingSoundsPrefix) &&
              _audioExtensions.any((ext) => key.toLowerCase().endsWith(ext)))
          .toList()
        ..sort();

      if (discovered.isNotEmpty) {
        _revealingSoundAssets = List<String>.unmodifiable(discovered);
      }
    } catch (e) {
      debugPrint('AudioService: using fallback revealing sounds list ($e)');
    }

    _initialized = true;
  }

  /// Syncs all audio preferences from [GameSettings].
  void applySettings(GameSettings settings) {
    final prevSound = _soundEnabled;
    final prevMusic = _musicEnabled;
    final prevVolume = _volume;

    _soundEnabled = settings.soundEnabled;
    _musicEnabled = settings.musicEnabled;
    _volume = settings.volume.clamp(0.0, 1.0);

    if (prevSound && !_soundEnabled) {
      unawaited(stopEffects());
    }

    if (prevVolume != _volume) {
      unawaited(_applyVolumeToActivePlayers());
    }

    if (prevMusic != _musicEnabled) {
      if (_musicEnabled) {
        if (_desiredTrack != AudioTrack.none && !_isAppPaused) {
          unawaited(_startMusicTrack(_desiredTrack));
        }
      } else {
        unawaited(_stopMusicPlayer());
      }
    }
  }

  void setSoundEnabled(bool enabled) {
    if (_soundEnabled == enabled) return;
    _soundEnabled = enabled;
    if (!enabled) {
      unawaited(stopEffects());
    }
  }

  void setMusicEnabled(bool enabled) {
    if (_musicEnabled == enabled) return;
    _musicEnabled = enabled;
    if (enabled) {
      if (_desiredTrack != AudioTrack.none && !_isAppPaused) {
        unawaited(_startMusicTrack(_desiredTrack));
      }
    } else {
      unawaited(_stopMusicPlayer());
    }
  }

  void setVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if (_volume == clamped) return;
    _volume = clamped;
    unawaited(_applyVolumeToActivePlayers());
  }

  /// Synchronizes background music to match the given [GamePhase].
  void syncForPhase(GamePhase phase, {GamePhase? previousPhase}) {
    switch (phase) {
      case GamePhase.lobby:
      case GamePhase.playerSetup:
        if (previousPhase == GamePhase.gameOver) {
          unawaited(stopEffects());
        }
        playThemeMusic();
        break;
      case GamePhase.discussion:
        playDiscussionMusic();
        break;
      case GamePhase.gameOver:
        stopMusic();
        if (previousPhase != GamePhase.gameOver) {
          playRandomRevealEffect();
        }
        break;
      case GamePhase.roleReveal:
      case GamePhase.countdown:
      case GamePhase.voting:
      case GamePhase.voteResult:
      case GamePhase.finalGuess:
        stopMusic();
        break;
    }
  }

  /// Plays the looping theme song (lobby and game configuration screens).
  void playThemeMusic() {
    _desiredTrack = AudioTrack.theme;
    if (!_musicEnabled || !_initialized || _isAppPaused) return;
    if (_activeTrack == AudioTrack.theme && _musicPlayer != null) return;
    unawaited(_startMusicTrack(AudioTrack.theme));
  }

  /// Plays the looping discussion music during the discussion phase.
  void playDiscussionMusic() {
    _desiredTrack = AudioTrack.discussion;
    if (!_musicEnabled || !_initialized || _isAppPaused) return;
    if (_activeTrack == AudioTrack.discussion && _musicPlayer != null) return;
    unawaited(_startMusicTrack(AudioTrack.discussion));
  }

  /// Stops any active background music.
  void stopMusic() {
    _desiredTrack = AudioTrack.none;
    unawaited(_stopMusicPlayer());
  }

  /// Stops any active sound effect.
  Future<void> stopEffects() async {
    _sfxRequestId++;
    final player = _sfxPlayer;
    _sfxPlayer = null;
    if (player != null) {
      try {
        await player.pause();
        await player.dispose();
      } catch (e) {
        debugPrint('AudioService: error stopping SFX ($e)');
      }
    }
  }

  /// Picks and plays a random sound effect from the RevealingSounds folder.
  void playRandomRevealEffect() {
    if (_revealingSoundAssets.isEmpty) return;

    final asset = _pickRandomRevealAsset();
    _lastPlayedRevealSound = asset;

    if (!_soundEnabled || !_initialized || _isAppPaused) return;
    unawaited(_playSfxAsset(asset));
  }

  /// Handles app lifecycle changes so audio pauses when backgrounded.
  void handleAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        if (_isAppPaused) return;
        _isAppPaused = true;
        unawaited(_pauseActivePlayers());
        break;
      case AppLifecycleState.resumed:
        if (!_isAppPaused) return;
        _isAppPaused = false;
        if (_musicEnabled && _desiredTrack != AudioTrack.none) {
          unawaited(_resumeOrStartMusic());
        }
        break;
    }
  }

  String _pickRandomRevealAsset() {
    if (_revealingSoundAssets.length == 1) {
      return _revealingSoundAssets.first;
    }

    final candidates = _lastPlayedRevealSound == null
        ? _revealingSoundAssets
        : _revealingSoundAssets
            .where((asset) => asset != _lastPlayedRevealSound)
            .toList();
    final pool = candidates.isNotEmpty ? candidates : _revealingSoundAssets;
    return pool[_random.nextInt(pool.length)];
  }

  Future<void> _startMusicTrack(AudioTrack track) async {
    if (track == AudioTrack.none) {
      await _stopMusicPlayer();
      return;
    }

    final assetPath =
        track == AudioTrack.theme ? themeMusicAsset : discussionMusicAsset;
    final requestId = ++_musicRequestId;

    await _disposeMusicPlayerOnly();

    if (requestId != _musicRequestId ||
        !_musicEnabled ||
        _isAppPaused ||
        _desiredTrack != track) {
      return;
    }

    AudioPlayerHandle? player;
    try {
      player = _playerFactory(assetPath);
      await player.initialize();

      if (requestId != _musicRequestId ||
          !_musicEnabled ||
          _isAppPaused ||
          _desiredTrack != track) {
        await player.dispose();
        return;
      }

      await player.setLooping(true);
      await player.setVolume(_volume);
      await player.play();

      _musicPlayer = player;
      _activeTrack = track;
    } catch (e) {
      debugPrint('AudioService: failed to play music $assetPath ($e)');
      try {
        await player?.dispose();
      } catch (_) {}
      if (_musicPlayer == player) {
        _musicPlayer = null;
        _activeTrack = AudioTrack.none;
      }
    }
  }

  Future<void> _stopMusicPlayer() async {
    _musicRequestId++;
    await _disposeMusicPlayerOnly();
  }

  Future<void> _disposeMusicPlayerOnly() async {
    final player = _musicPlayer;
    _musicPlayer = null;
    _activeTrack = AudioTrack.none;
    if (player != null) {
      try {
        await player.pause();
        await player.dispose();
      } catch (e) {
        debugPrint('AudioService: error disposing music player ($e)');
      }
    }
  }

  Future<void> _playSfxAsset(String assetPath) async {
    final requestId = ++_sfxRequestId;
    final previous = _sfxPlayer;
    _sfxPlayer = null;
    if (previous != null) {
      try {
        await previous.pause();
        await previous.dispose();
      } catch (_) {}
    }

    if (requestId != _sfxRequestId || !_soundEnabled || _isAppPaused) {
      return;
    }

    AudioPlayerHandle? player;
    try {
      player = _playerFactory(assetPath);
      await player.initialize();

      if (requestId != _sfxRequestId || !_soundEnabled || _isAppPaused) {
        await player.dispose();
        return;
      }

      player.setOnComplete(() {
        if (_sfxPlayer == player) {
          _sfxPlayer = null;
          Future.microtask(() async {
            try {
              await player?.dispose();
            } catch (_) {}
          });
        }
      });

      await player.setLooping(false);
      await player.setVolume(_volume);
      await player.play();

      _sfxPlayer = player;
    } catch (e) {
      debugPrint('AudioService: failed to play SFX $assetPath ($e)');
      try {
        await player?.dispose();
      } catch (_) {}
      if (_sfxPlayer == player) {
        _sfxPlayer = null;
      }
    }
  }

  Future<void> _applyVolumeToActivePlayers() async {
    try {
      await _musicPlayer?.setVolume(_volume);
    } catch (_) {}
    try {
      await _sfxPlayer?.setVolume(_volume);
    } catch (_) {}
  }

  Future<void> _pauseActivePlayers() async {
    try {
      await _musicPlayer?.pause();
    } catch (_) {}
    try {
      await _sfxPlayer?.pause();
    } catch (_) {}
  }

  Future<void> _resumeOrStartMusic() async {
    if (!_musicEnabled || _desiredTrack == AudioTrack.none || !_initialized) {
      return;
    }
    if (_musicPlayer != null && _activeTrack == _desiredTrack) {
      try {
        await _musicPlayer!.setVolume(_volume);
        await _musicPlayer!.play();
        return;
      } catch (_) {
        await _disposeMusicPlayerOnly();
      }
    }
    await _startMusicTrack(_desiredTrack);
  }

  // Legacy convenience hooks retained for compatibility.
  void playButtonTap() {}
  void playRoleReveal() {}
  void playCountdown() {}
  void playVoting() {}
  void playElimination() {}
  void playImposterCaught() {}
  void playVictory() => playRandomRevealEffect();
  void playDefeat() => playRandomRevealEffect();

  Future<void> dispose() async {
    await _stopMusicPlayer();
    await stopEffects();
    _initialized = false;
  }
}
