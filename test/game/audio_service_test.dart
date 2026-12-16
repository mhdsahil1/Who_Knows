import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:who_knows/game/game_engine.dart';
import 'package:who_knows/game/role_manager.dart';
import 'package:who_knows/game/win_condition.dart';
import 'package:who_knows/game/word_manager.dart';
import 'package:who_knows/models/enums.dart';
import 'package:who_knows/models/game_settings.dart';
import 'package:who_knows/services/audio_service.dart';
import 'package:who_knows/services/storage_service.dart';

class _FakeAudioPlayerHandle implements AudioPlayerHandle {
  final String assetPath;
  bool initialized = false;
  bool looping = false;
  double volume = 1.0;
  bool playing = false;
  bool paused = false;
  bool disposed = false;
  VoidCallback? _onComplete;

  _FakeAudioPlayerHandle(this.assetPath);

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<void> setLooping(bool looping) async {
    this.looping = looping;
  }

  @override
  Future<void> setVolume(double volume) async {
    this.volume = volume;
  }

  @override
  Future<void> play() async {
    playing = true;
    paused = false;
  }

  @override
  Future<void> pause() async {
    playing = false;
    paused = true;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    playing = false;
  }

  @override
  void setOnComplete(VoidCallback onComplete) {
    _onComplete = onComplete;
  }

  void triggerComplete() {
    _onComplete?.call();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioService & Settings Tests', () {
    late List<_FakeAudioPlayerHandle> createdPlayers;
    late AudioService audioService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      createdPlayers = [];
      audioService = AudioService(
        random: Random(42),
        playerFactory: (assetPath) {
          final handle = _FakeAudioPlayerHandle(assetPath);
          createdPlayers.add(handle);
          return handle;
        },
      );
      await audioService.initialize();
    });

    tearDown(() async {
      await audioService.dispose();
    });

    test('GameEngine plays theme music in lobby/setup, discussion music in discussion, and random reveal effect on gameOver', () async {
      final engine = GameEngine(
        wordManager: WordManager(random: Random(42)),
        roleManager: RoleManager(random: Random(42)),
        winCondition: const WinCondition(),
        audioService: audioService,
      );

      // App opens in lobby -> theme music
      audioService.syncForPhase(engine.state.phase);
      await Future<void>.delayed(Duration.zero);
      expect(audioService.activeTrack, AudioTrack.theme);
      expect(createdPlayers.last.assetPath, AudioService.themeMusicAsset);
      expect(createdPlayers.last.looping, isTrue);
      expect(createdPlayers.last.playing, isTrue);

      // Enter player setup -> theme music keeps playing without restarting
      final countBeforeSetup = createdPlayers.length;
      engine.startNewGame();
      await Future<void>.delayed(Duration.zero);
      expect(audioService.activeTrack, AudioTrack.theme);
      expect(createdPlayers.length, countBeforeSetup);

      engine.addPlayer('Alice');
      engine.addPlayer('Bob');
      engine.addPlayer('Charlie');

      // Start game (roleReveal) -> stops theme music
      expect(engine.startGame(), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(audioService.activeTrack, AudioTrack.none);
      expect(createdPlayers.first.disposed, isTrue);

      // Transition to discussion -> plays discussion music
      engine.completeRoleReveal();
      await Future<void>.delayed(Duration.zero);
      expect(audioService.activeTrack, AudioTrack.discussion);
      expect(createdPlayers.last.assetPath, AudioService.discussionMusicAsset);
      expect(createdPlayers.last.looping, isTrue);
      expect(createdPlayers.last.playing, isTrue);

      // Start voting -> stops discussion music
      engine.startVoting();
      await Future<void>.delayed(Duration.zero);
      expect(audioService.activeTrack, AudioTrack.none);

      // Eliminate a civilian to trigger imposter win (3 players -> 1 imposter vs 1 civilian)
      final civilian = engine.state.activePlayers.firstWhere((p) => !p.isImposter);
      engine.selectAccusedPlayer(civilian.id);
      engine.confirmGroupVote();
      expect(engine.state.phase, GamePhase.voteResult);
      engine.proceedFromVoteResult();
      await Future<void>.delayed(Duration.zero);

      expect(engine.state.phase, GamePhase.gameOver);
      expect(engine.state.winner, Winner.imposters);
      expect(audioService.lastPlayedRevealSound, isNotNull);
      expect(
        audioService.lastPlayedRevealSound,
        startsWith(AudioService.revealingSoundsPrefix),
      );
      expect(createdPlayers.last.assetPath, audioService.lastPlayedRevealSound);
      expect(createdPlayers.last.looping, isFalse);
      expect(createdPlayers.last.playing, isTrue);
    });

    test('Music toggle, effects toggle, and volume slider update active playback', () async {
      final engine = GameEngine(audioService: audioService);
      audioService.syncForPhase(engine.state.phase);
      await Future<void>.delayed(Duration.zero);

      expect(audioService.activeTrack, AudioTrack.theme);
      final themePlayer = createdPlayers.last;

      // Update volume live
      engine.updateSettings(engine.state.settings.copyWith(volume: 0.35));
      await Future<void>.delayed(Duration.zero);
      expect(themePlayer.volume, closeTo(0.35, 0.001));

      // Turn music off -> stops active music
      engine.updateSettings(engine.state.settings.copyWith(musicEnabled: false));
      await Future<void>.delayed(Duration.zero);
      expect(audioService.activeTrack, AudioTrack.none);
      expect(themePlayer.disposed, isTrue);

      // Turn music back on -> resumes theme music at saved volume
      engine.updateSettings(engine.state.settings.copyWith(musicEnabled: true));
      await Future<void>.delayed(Duration.zero);
      expect(audioService.activeTrack, AudioTrack.theme);
      expect(createdPlayers.last.volume, closeTo(0.35, 0.001));
      expect(createdPlayers.last.playing, isTrue);

      // Turn sound effects off -> reveal sound does not play
      final countBeforeSfx = createdPlayers.length;
      engine.updateSettings(engine.state.settings.copyWith(soundEnabled: false));
      audioService.playRandomRevealEffect();
      await Future<void>.delayed(Duration.zero);
      expect(createdPlayers.length, countBeforeSfx);
    });

    test('playRandomRevealEffect avoids repeating the same effect back-to-back', () async {
      final seen = <String>[];
      for (var i = 0; i < 6; i++) {
        audioService.playRandomRevealEffect();
        await Future<void>.delayed(Duration.zero);
        final current = audioService.lastPlayedRevealSound!;
        if (seen.isNotEmpty) {
          expect(current, isNot(equals(seen.last)));
        }
        seen.add(current);
      }
      expect(audioService.revealingSoundAssets.length, 16);
    });

    test('AppLifecycleState pauses and resumes background music', () async {
      audioService.playDiscussionMusic();
      await Future<void>.delayed(Duration.zero);
      final player = createdPlayers.last;
      expect(player.playing, isTrue);

      audioService.handleAppLifecycleState(AppLifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      expect(player.paused, isTrue);

      audioService.handleAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      expect(player.playing, isTrue);
    });

    test('StorageService persists soundEnabled, musicEnabled, and volume', () async {
      final storage = StorageService();
      final settings = GameSettings(
        soundEnabled: false,
        musicEnabled: false,
        volume: 0.45,
      );

      await storage.saveSettings(settings);
      final loaded = await storage.loadSettings();

      expect(loaded.soundEnabled, isFalse);
      expect(loaded.musicEnabled, isFalse);
      expect(loaded.volume, closeTo(0.45, 0.001));
    });
  });
}
