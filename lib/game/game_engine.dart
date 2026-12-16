import 'dart:math';

import 'package:flutter/foundation.dart';

import '../constants/game_constants.dart';
import '../data/word_database.dart';
import '../models/enums.dart';
import '../models/game_settings.dart';
import '../models/game_state.dart';
import '../models/player.dart';
import '../models/word.dart';
import '../services/associated_words_service.dart';
import '../services/audio_service.dart';
import '../services/my_words_service.dart';
import 'role_manager.dart';
import 'win_condition.dart';
import 'word_manager.dart';

/// The central game state machine for Who knows!
///
/// Only this class mutates [GameState].
/// UI calls explicit methods on this class.
class GameEngine extends ChangeNotifier {
  GameState _state;
  final WordManager _wordManager;
  final RoleManager _roleManager;
  final WinCondition _winCondition;
  final MyWordsService _myWordsService;
  final AssociatedWordsService _associatedWordsService;
  final AudioService _audioService;

  GameEngine({
    GameState? initialState,
    WordManager? wordManager,
    RoleManager? roleManager,
    WinCondition? winCondition,
    MyWordsService? myWordsService,
    AssociatedWordsService? associatedWordsService,
    AudioService? audioService,
  })  : _state = initialState ?? GameState(),
        _wordManager = wordManager ?? WordManager(),
        _roleManager = roleManager ?? RoleManager(),
        _winCondition = winCondition ?? const WinCondition(),
        _myWordsService = myWordsService ?? MyWordsService(),
        _associatedWordsService =
            associatedWordsService ?? AssociatedWordsService(),
        _audioService = audioService ?? AudioService();

  /// Read-only access to current state.
  GameState get state => _state;

  /// Access to My Words service.
  MyWordsService get myWordsService => _myWordsService;

  /// Access to Associated Words service.
  AssociatedWordsService get associatedWordsService => _associatedWordsService;

  /// Access to Audio service.
  AudioService get audioService => _audioService;

  void _setPhase(GamePhase nextPhase) {
    final prevPhase = _state.phase;
    _state.phase = nextPhase;
    _audioService.syncForPhase(nextPhase, previousPhase: prevPhase);
  }

  // ── Phase: LOBBY → PLAYER_SETUP ─────────────────────

  /// Start a new game from the lobby.
  void startNewGame() {
    final prevPhase = _state.phase;
    _state = GameState(
      phase: GamePhase.playerSetup,
      settings: _state.settings,
    );
    _wordManager.reset();
    _audioService.syncForPhase(GamePhase.playerSetup, previousPhase: prevPhase);
    notifyListeners();
  }

  // ── Phase: PLAYER_SETUP ─────────────────────────────

  /// Add a player with the given name. Returns false if invalid.
  bool addPlayer(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > GameConstants.maxNameLength) {
      return false;
    }
    if (_state.players.length >= GameConstants.maxPlayers) {
      return false;
    }
    // Check for duplicate names (case-insensitive).
    if (isNameTaken(trimmed)) {
      return false;
    }

    final id =
        'player_${_state.players.length}_${DateTime.now().millisecondsSinceEpoch}';
    _state.players.add(Player(id: id, name: trimmed));
    notifyListeners();
    return true;
  }

  /// Edit an existing player's name. Returns false if invalid or duplicate.
  bool editPlayerName(String playerId, String newName) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || trimmed.length > GameConstants.maxNameLength) {
      return false;
    }
    if (isNameTaken(trimmed, excludePlayerId: playerId)) {
      return false;
    }

    final playerIndex = _state.players.indexWhere((p) => p.id == playerId);
    if (playerIndex == -1) return false;

    _state.players[playerIndex].editName(trimmed);
    notifyListeners();
    return true;
  }

  /// Remove a player by ID.
  bool removePlayer(String playerId) {
    final lengthBefore = _state.players.length;
    _state.players.removeWhere((p) => p.id == playerId);
    notifyListeners();
    return _state.players.length < lengthBefore;
  }

  /// Reorder a player from oldIndex to newIndex.
  void reorderPlayer(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _state.players.length) return;
    var adjustedNew = newIndex;
    if (adjustedNew > oldIndex) adjustedNew--;
    if (adjustedNew < 0 || adjustedNew >= _state.players.length) return;

    final player = _state.players.removeAt(oldIndex);
    _state.players.insert(adjustedNew, player);
    notifyListeners();
  }

  /// Shuffle the player order randomly.
  void shufflePlayers() {
    _state.players.shuffle(Random());
    notifyListeners();
  }

  /// Update game settings.
  void updateSettings(GameSettings newSettings) {
    _state.settings = newSettings;
    _audioService.applySettings(newSettings);
    notifyListeners();
  }

  /// Set the number of imposters.
  void setImposterCount(int count) {
    final safeCount = count.clamp(0, GameConstants.maxPlayers);
    _state.settings = _state.settings.copyWith(
      imposterCount: safeCount,
      customImposterCount: safeCount,
      imposterMode: ImposterMode.fixed,
      wordDistribution: WordDistribution.shared,
    );
    notifyListeners();
  }

  /// Set the imposter mode (recommended, fixed, custom, chaos).
  void setImposterMode(ImposterMode mode) {
    _state.settings = _state.settings.copyWith(
      imposterMode: mode,
      wordDistribution: mode == ImposterMode.chaos
          ? _state.settings.wordDistribution
          : WordDistribution.shared,
    );
    notifyListeners();
  }

  /// Set custom imposter count.
  void setCustomImposterCount(int count) {
    final safeCount = count.clamp(0, _state.players.length);
    _state.settings = _state.settings.copyWith(
      customImposterCount: safeCount,
      imposterCount: safeCount,
      wordDistribution: _state.settings.imposterMode == ImposterMode.chaos
          ? _state.settings.wordDistribution
          : WordDistribution.shared,
    );
    notifyListeners();
  }

  /// Set game mode (normal, chaos).
  void setGameMode(GameMode mode) {
    _state.settings = _state.settings.copyWith(gameMode: mode);
    notifyListeners();
  }

  /// Set word distribution (shared, unique).
  /// Unique ("Everyone Different") only applies in Chaos Mode.
  void setWordDistribution(WordDistribution dist) {
    final effectiveDist = _state.settings.imposterMode == ImposterMode.chaos
        ? dist
        : WordDistribution.shared;
    _state.settings = _state.settings.copyWith(wordDistribution: effectiveDist);
    notifyListeners();
  }

  /// Toggle final guess rule.
  void setFinalGuessEnabled(bool enabled) {
    _state.settings = _state.settings.copyWith(finalGuessEnabled: enabled);
    notifyListeners();
  }

  /// Toggle show hint to imposter.
  void setShowHintToImposter(bool enabled) {
    _state.settings = _state.settings.copyWith(showHintToImposter: enabled);
    notifyListeners();
  }

  /// Update selected categories.
  void setSelectedCategories(Set<String> categories) {
    _state.settings = _state.settings.copyWith(selectedCategories: categories);
    notifyListeners();
  }

  /// Toggle My Words enabled.
  void setMyWordsEnabled(bool enabled) {
    _state.settings = _state.settings.copyWith(myWordsEnabled: enabled);
    notifyListeners();
  }

  /// Toggle Associated Words enabled.
  void setAssociatedWordsEnabled(bool enabled) {
    _state.settings = _state.settings.copyWith(associatedWordsEnabled: enabled);
    notifyListeners();
  }

  /// Toggle Can Imposter Start.
  void setCanImposterStart(bool enabled) {
    _state.settings = _state.settings.copyWith(canImposterStart: enabled);
    notifyListeners();
  }

  /// Toggle Imposters Know Each Other.
  void setImpostersKnowEachOther(bool enabled) {
    _state.settings = _state.settings.copyWith(impostersKnowEachOther: enabled);
    notifyListeners();
  }

  /// Helper to determine weighted random imposter count for Chaos Mode.
  int determineChaosImposterCount(int playerCount, [Random? random]) {
    final rng = random ?? Random();
    final weights = <int>[];
    for (var k = 0; k <= playerCount; k++) {
      if (k == 0) {
        weights.add(6); // rare 0 imposters
      } else if (k == 1) {
        weights.add(45); // common 1 imposter
      } else if (k == 2) {
        weights.add(35); // common 2 imposters
      } else if (k == 3) {
        weights.add(playerCount >= 5 ? 15 : 8);
      } else if (k == 4) {
        weights.add(playerCount >= 6 ? 8 : 4);
      } else if (k == playerCount) {
        weights.add(1); // all imposters: extremely rare
      } else {
        weights.add(max(1, 6 - (k - 4)));
      }
    }

    final totalWeight = weights.fold<int>(0, (sum, w) => sum + w);
    var roll = rng.nextInt(totalWeight);
    for (var i = 0; i < weights.length; i++) {
      if (roll < weights[i]) {
        return i;
      }
      roll -= weights[i];
    }
    return 1;
  }

  /// Validate player setup and transition to role reveal.
  /// Returns an error message if invalid, or null on success.
  String? startGame([GameSettings? overrideSettings]) {
    if (overrideSettings != null) {
      _state.settings = overrideSettings;
      _audioService.applySettings(overrideSettings);
    }

    if (_state.phase != GamePhase.playerSetup) {
      return 'Cannot start game from current phase';
    }
    if (_state.players.isEmpty) {
      return 'No players added. Please add players first.';
    }
    if (_state.players.length < GameConstants.minPlayers) {
      return 'Need at least ${GameConstants.minPlayers} players';
    }
    if (_state.players.length > GameConstants.maxPlayers) {
      return 'Maximum ${GameConstants.maxPlayers} players allowed';
    }

    // Validate categories & word sources
    if (_state.settings.selectedCategories.isEmpty &&
        !_state.settings.myWordsEnabled &&
        !_state.settings.associatedWordsEnabled) {
      return 'Choose at least one category.';
    }

    // Build candidate runtime word pool
    final candidatePool = <Word>[];

    if (_state.settings.selectedCategories.isNotEmpty) {
      candidatePool.addAll(
        WordDatabase.getWords(categories: _state.settings.selectedCategories),
      );
    }

    if (_state.settings.myWordsEnabled) {
      candidatePool.addAll(
        _myWordsService.words.map(
          (w) => Word(word: w.text, category: 'My Words'),
        ),
      );
    }

    if (_state.settings.associatedWordsEnabled) {
      candidatePool.addAll(
        _associatedWordsService.allWords.map(
          (w) => Word(word: w.text, category: 'Associated Words'),
        ),
      );
    }

    if (candidatePool.isEmpty) {
      return 'No words available for the selected categories/sources.';
    }

    // Determine Imposter count
    int effectiveImposters;
    final isChaos = _state.settings.imposterMode == ImposterMode.chaos;

    if (isChaos) {
      effectiveImposters = determineChaosImposterCount(_state.players.length);
    } else {
      switch (_state.settings.imposterMode) {
        case ImposterMode.recommended:
          effectiveImposters = _state.players.length < 6 ? 1 : 2;
          break;
        case ImposterMode.fixed:
          effectiveImposters = _state.settings.imposterCount;
          break;
        case ImposterMode.custom:
          effectiveImposters = _state.settings.customImposterCount;
          break;
        case ImposterMode.chaos:
          effectiveImposters =
              determineChaosImposterCount(_state.players.length);
          break;
      }

      // Normal mode validations
      if (effectiveImposters < 0) {
        return 'Must have at least 0 imposters';
      }
      if (effectiveImposters > _state.players.length) {
        return 'Imposter count cannot exceed player count';
      }
      if (effectiveImposters > 0 &&
          effectiveImposters >= _state.players.length &&
          _state.settings.imposterMode != ImposterMode.custom) {
        return 'Imposter count must be less than player count';
      }
    }

    // Update settings with effective count
    _state.settings = _state.settings.copyWith(
      imposterCount: effectiveImposters,
    );

    final allowAll =
        isChaos || _state.settings.imposterMode == ImposterMode.custom;

    // Word selection & distribution
    if (_state.settings.wordDistribution == WordDistribution.unique) {
      final uniqueWords = _wordManager.pickUniqueWords(
        _state.players.length,
        runtimePool: candidatePool,
      );
      if (uniqueWords == null) {
        return 'Not enough unique words for Chaos Words.';
      }

      // Dynamic player association for any associated words in uniqueWords
      final resolvedWords = <Word>[];
      for (var i = 0; i < uniqueWords.length; i++) {
        final w = uniqueWords[i];
        if (w.category == 'Associated Words') {
          final p = _state.players[i];
          resolvedWords.add(
            Word(word: "${p.name}'s ${w.word}", category: 'Associated Words'),
          );
        } else {
          resolvedWords.add(w);
        }
      }

      _state.assignedChaosWords = resolvedWords;
      _state.currentWord = resolvedWords.first;

      final assignment = _roleManager.assignRoles(
        players: _state.players,
        uniqueWords: resolvedWords,
        imposterCount: effectiveImposters,
        allowAllImposters: allowAll,
      );

      for (final player in _state.players) {
        if (assignment.roles.containsKey(player.id)) {
          player.role = assignment.roles[player.id]!;
          player.secretWord = assignment.secretWords[player.id];
          player.categoryHint = _state.settings.showHintToImposter
              ? assignment.categoryHints[player.id]
              : null;
        }
      }
    } else {
      final word = _wordManager.pickWord(
        runtimePool: candidatePool,
      );
      if (word == null) {
        return 'No words available for the selected categories';
      }

      Word effectiveWord = word;
      if (word.category == 'Associated Words') {
        final active = _state.activePlayers;
        final randomPlayer = active[Random().nextInt(active.length)];
        effectiveWord = Word(
          word: "${randomPlayer.name}'s ${word.word}",
          category: 'Associated Words',
        );
      }

      _state.currentWord = effectiveWord;
      _state.assignedChaosWords = [effectiveWord];

      final assignment = _roleManager.assignRoles(
        players: _state.players,
        word: effectiveWord,
        imposterCount: effectiveImposters,
        allowAllImposters: allowAll,
      );

      for (final player in _state.players) {
        if (assignment.roles.containsKey(player.id)) {
          player.role = assignment.roles[player.id]!;
          player.secretWord = assignment.secretWords[player.id];
          player.categoryHint = _state.settings.showHintToImposter
              ? assignment.categoryHints[player.id]
              : null;
        }
      }
    }

    // Select starting player randomly according to canImposterStart
    final active = _state.activePlayers;
    final civilians = active.where((p) => p.isCivilian).toList();
    final eligible = (!_state.settings.canImposterStart && civilians.isNotEmpty)
        ? civilians
        : active;
    _state.startingPlayerId = eligible[Random().nextInt(eligible.length)].id;

    _state.roundNumber = 1;
    _setPhase(GamePhase.roleReveal);
    _state.currentRevealIndex = 0;
    notifyListeners();
    return null;
  }

  // ── Phase: ROLE_REVEAL ──────────────────────────────

  /// Start or reset the role reveal phase.
  void beginRoleReveal() {
    _setPhase(GamePhase.roleReveal);
    _state.currentRevealIndex = 0;
    notifyListeners();
  }

  /// Advance to the next player's reveal or complete role reveal.
  void nextReveal() {
    if (_state.phase != GamePhase.roleReveal) return;

    _state.currentRevealIndex++;
    if (_state.currentRevealIndex >= _state.activePlayers.length) {
      // All players have seen their roles — transition directly to discussion!
      completeRoleReveal();
    } else {
      notifyListeners();
    }
  }

  /// Complete role reveal and transition to discussion.
  void completeRoleReveal() {
    _setPhase(GamePhase.discussion);
    notifyListeners();
  }

  /// Complete countdown and transition to discussion.
  void completeCountdown() {
    _setPhase(GamePhase.discussion);
    notifyListeners();
  }

  // ── Phase: DISCUSSION ───────────────────────────────

  /// Transition to the discussion screen.
  void startDiscussion() {
    _setPhase(GamePhase.discussion);
    notifyListeners();
  }

  /// End discussion and move to group voting screen.
  void startVoting() {
    if (_state.phase != GamePhase.discussion) return;
    _setPhase(GamePhase.voting);
    _state.selectedAccusedPlayerId = null;
    notifyListeners();
  }

  // ── Phase: GROUP VOTING ─────────────────────────────

  /// Select the player the group agreed upon (cannot be an eliminated player).
  bool selectAccusedPlayer(String playerId) {
    if (_state.phase != GamePhase.voting) return false;

    // Validate target is an active player.
    final isValid = _state.activePlayers.any((p) => p.id == playerId);
    if (!isValid) return false;

    _state.selectedAccusedPlayerId = playerId;
    notifyListeners();
    return true;
  }

  /// Toggle selection of an accused player (used for multi-imposter One-Shot Vote).
  bool toggleAccusedPlayer(String playerId, {int? maxSelectable}) {
    if (_state.phase != GamePhase.voting) return false;

    final isValid = _state.activePlayers.any((p) => p.id == playerId);
    if (!isValid) return false;

    final current = List<String>.from(_state.selectedAccusedPlayerIds);
    if (current.contains(playerId)) {
      current.remove(playerId);
    } else {
      if (maxSelectable != null && current.length >= maxSelectable) {
        return false; // Reached maximum selectable players
      }
      current.add(playerId);
    }

    _state.selectedAccusedPlayerIds = current;
    notifyListeners();
    return true;
  }

  /// Dedicated method to resolve a One-Shot Vote.
  /// Supports single player ID, list of IDs, or uses selectedAccusedPlayerIds.
  /// Validates players, marks vote completed, determines winner, and routes to voteResult.
  bool resolveOneShotVote([dynamic playerInput]) {
    if (_state.oneShotVoteCompleted) return false;
    if (_state.phase != GamePhase.voting) return false;

    List<String> targetIds;
    if (playerInput is String) {
      targetIds = [playerInput];
    } else if (playerInput is List<String>) {
      targetIds = List<String>.from(playerInput);
    } else {
      targetIds = List<String>.from(_state.selectedAccusedPlayerIds);
    }

    if (targetIds.isEmpty) return false;

    final targets = <Player>[];
    for (final id in targetIds) {
      final targetIndex = _state.players.indexWhere((p) => p.id == id);
      if (targetIndex == -1) return false;

      final target = _state.players[targetIndex];
      if (!target.isActive) return false;
      targets.add(target);
    }

    _state.oneShotVoteCompleted = true;
    _state.selectedAccusedPlayerIds = targetIds;

    for (final target in targets) {
      target.eliminate();
    }
    _state.eliminatedPlayer = targets.first;

    // Civilians only win if they chose ALL imposters and NO innocent civilians
    final totalImposters = _state.players.where((p) => p.isImposter).toList();
    final allChosenAreImposters = targets.every((p) => p.isImposter);
    final caughtAllImposters =
        allChosenAreImposters && targets.length == totalImposters.length;

    if (caughtAllImposters) {
      _state.caughtImposter = targets.first;
      if (!_state.settings.finalGuessEnabled) {
        _state.winner = Winner.civilians;
      }
      _setPhase(GamePhase.voteResult);
    } else {
      _state.caughtImposter = null;
      _state.winner = Winner.imposters;
      _setPhase(GamePhase.voteResult);
    }

    notifyListeners();
    return true;
  }

  /// Confirm the group's vote for 1 or more selected players and process elimination.
  bool confirmGroupVote([dynamic targetInput]) {
    if (_state.phase != GamePhase.voting) return false;
    if (targetInput is String) {
      _state.selectedAccusedPlayerIds = [targetInput];
    } else if (targetInput is List<String>) {
      _state.selectedAccusedPlayerIds = List<String>.from(targetInput);
    }

    if (_state.settings.gameMode == GameMode.oneShotVote) {
      return resolveOneShotVote();
    }

    final targetIds = List<String>.from(_state.selectedAccusedPlayerIds);
    if (targetIds.isEmpty) return false;
    if (targetIds.toSet().length != targetIds.length) return false;

    final maxSelectable = max(1, _state.activeImposters.length);
    if (targetIds.length > maxSelectable) return false;

    final targets = <Player>[];
    for (final id in targetIds) {
      final targetIndex = _state.players.indexWhere((p) => p.id == id);
      if (targetIndex == -1) return false;

      final target = _state.players[targetIndex];
      if (!target.isActive) return false;
      targets.add(target);
    }

    for (final target in targets) {
      target.eliminate();
    }
    _state.eliminatedPlayer = targets.last;

    final caughtImposters = targets.where((p) => p.isImposter).toList();
    final remainingImposters = _state.activeImposters;
    final remainingCivilians = _state.activeCivilians;

    if (remainingImposters.isNotEmpty && remainingCivilians.length <= 1) {
      _state.caughtImposter =
          caughtImposters.isNotEmpty ? caughtImposters.first : null;
      _state.winner = Winner.imposters;
    } else if (caughtImposters.isNotEmpty) {
      _state.caughtImposter = caughtImposters.first;
      if (remainingImposters.isEmpty && !_state.settings.finalGuessEnabled) {
        _state.winner = Winner.civilians;
      } else {
        _state.winner = Winner.none;
      }
    } else {
      _state.caughtImposter = null;
      _state.winner = Winner.none;
    }

    _setPhase(GamePhase.voteResult);
    notifyListeners();
    return true;
  }

  // ── Phase: VOTE_RESULT ──────────────────────────────

  /// Proceed from vote result screen:
  /// - If Imposters won (<= 1 civilian remaining): moves to Game Over.
  /// - If all Imposters caught:
  ///     - If finalGuessEnabled: moves to Final Guess screen.
  ///     - If !finalGuessEnabled: Civilians win immediately!
  /// - Otherwise: resets for new round and returns directly to Discussion!
  void proceedFromVoteResult() {
    processVoteResult();
  }

  /// Explicit alias for proceedFromVoteResult.
  void processVoteResult() {
    if (_state.phase != GamePhase.voteResult) return;

    if (_state.settings.gameMode == GameMode.oneShotVote) {
      if (_state.caughtImposter != null && _state.settings.finalGuessEnabled) {
        startFinalGuess();
      } else {
        if (_state.caughtImposter != null) {
          _state.winner = Winner.civilians;
        } else {
          _state.winner = Winner.imposters;
        }
        _setPhase(GamePhase.gameOver);
        notifyListeners();
      }
      return;
    }

    if (_state.winner == Winner.imposters) {
      _setPhase(GamePhase.gameOver);
      notifyListeners();
    } else if (_state.activeImposters.isEmpty) {
      if (_state.settings.finalGuessEnabled) {
        startFinalGuess();
      } else {
        _state.winner = Winner.civilians;
        _setPhase(GamePhase.gameOver);
        notifyListeners();
      }
    } else {
      // At least 1 imposter and >= 2 civilians remain — continue to next round.
      startNextRound();
    }
  }

  // ── Phase: FINAL_GUESS ──────────────────────────────

  /// Move to final guess screen.
  void startFinalGuess() {
    _setPhase(GamePhase.finalGuess);
    notifyListeners();
  }

  /// Submit the imposter's final guess (trimmed and case-insensitive).
  void submitFinalGuess(String guess) {
    if (_state.phase != GamePhase.finalGuess) return;
    if (_state.currentWord == null) return;

    final trimmed = guess.trim();
    _state.finalGuessText = trimmed;

    final correct = _winCondition.checkFinalGuess(
      guess: trimmed,
      secretWord: _state.currentWord!.word,
    );

    if (correct) {
      // Imposter guessed correctly — Imposter wins!
      _state.winner = Winner.imposters;
      _setPhase(GamePhase.gameOver);
    } else {
      // Wrong guess.
      final remainingImposters = _state.activeImposters;
      if (remainingImposters.isEmpty) {
        // All imposters eliminated — Civilians win!
        _state.winner = Winner.civilians;
        _setPhase(GamePhase.gameOver);
      } else {
        // Future multiple imposters branch: continue game.
        startNextRound();
        _state.caughtImposter = null;
        return;
      }
    }

    notifyListeners();
  }

  // ── Phase: NEXT ROUND & RESET ───────────────────────

  /// Reset round state and start next discussion round.
  void startNextRound() {
    _state.resetForNewRound();
    if (_state.startingPlayer == null || !_state.startingPlayer!.isActive) {
      final active = _state.activePlayers;
      if (active.isNotEmpty) {
        final civilians = active.where((p) => p.isCivilian).toList();
        final eligible =
            (!_state.settings.canImposterStart && civilians.isNotEmpty)
                ? civilians
                : active;
        _state.startingPlayerId =
            eligible[Random().nextInt(eligible.length)].id;
      }
    }
    _setPhase(GamePhase.discussion);
    notifyListeners();
  }

  /// Play again with the same players.
  void playAgain() {
    restartGame();
  }

  /// Explicit alias for playAgain: resets game while preserving player names.
  void restartGame() {
    final prevPhase = _state.phase;
    _state.resetForNewGame();
    _state.phase = GamePhase.playerSetup;
    _audioService.syncForPhase(GamePhase.playerSetup, previousPhase: prevPhase);
    notifyListeners();
  }

  /// Alias for resetting game for a new round of play.
  void resetForNewGame() => restartGame();

  /// Return to lobby screen.
  void returnToLobby() {
    final prevPhase = _state.phase;
    _state = GameState(
      phase: GamePhase.lobby,
      settings: _state.settings,
    );
    _wordManager.reset();
    _audioService.syncForPhase(GamePhase.lobby, previousPhase: prevPhase);
    notifyListeners();
  }

  /// Leave game from any phase — fully resets state and returns to lobby.
  void leaveGame() {
    returnToLobby();
  }

  // ── Helpers ─────────────────────────────────────────

  /// Get the player who was most recently eliminated.
  Player? getLastEliminatedPlayer() {
    if (_state.eliminatedPlayer != null) {
      return _state.eliminatedPlayer;
    }
    final eliminated = _state.players.where((p) => p.isEliminated).toList();
    return eliminated.isNotEmpty ? eliminated.last : null;
  }

  /// Check if a player name already exists (case-insensitive).
  bool isNameTaken(String name, {String? excludePlayerId}) {
    final trimmed = name.trim().toLowerCase();
    return _state.players.any((p) =>
        p.id != excludePlayerId && p.name.trim().toLowerCase() == trimmed);
  }
}
