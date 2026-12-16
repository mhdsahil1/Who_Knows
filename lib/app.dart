import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'game/game_engine.dart';
import 'models/enums.dart';
import 'screens/countdown_screen.dart';
import 'screens/discussion_screen.dart';
import 'screens/final_guess_screen.dart';
import 'screens/game_over_screen.dart';
import 'screens/home_screen.dart';
import 'screens/how_to_play_screen.dart';
import 'screens/player_setup_screen.dart';
import 'screens/role_reveal_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/vote_result_screen.dart';
import 'screens/voting_screen.dart';
import 'theme/app_theme.dart';
import 'theme/wk_physics.dart';

/// Root app widget. Provides GameEngine via Provider and routes by game phase.
class WhoKnowsApp extends StatefulWidget {
  final bool skipSplash;

  const WhoKnowsApp({
    super.key,
    this.skipSplash = false,
  });

  @override
  State<WhoKnowsApp> createState() => _WhoKnowsAppState();
}

class _WhoKnowsAppState extends State<WhoKnowsApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<GameEngine>().audioService.handleAppLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Who Knows!',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      scrollBehavior: const WKScrollBehavior(),
      home: widget.skipSplash ? const GameRouter() : const SplashScreen(),
    );
  }
}

/// Routes to the correct screen based on the current game phase.
class GameRouter extends StatelessWidget {
  const GameRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final engine = context.watch<GameEngine>();
    final phase = engine.state.phase;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        ));
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: _screenForPhase(context, engine, phase),
    );
  }

  Widget _screenForPhase(
    BuildContext context,
    GameEngine engine,
    GamePhase phase,
  ) {
    switch (phase) {
      case GamePhase.lobby:
        return HomeScreen(
          key: const ValueKey('home'),
          onPlay: () => engine.startNewGame(),
          onHowToPlay: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const HowToPlayScreen()),
          ),
          onSettings: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ChangeNotifierProvider.value(
                value: engine,
                child: const SettingsScreen(),
              ),
            ),
          ),
        );
      case GamePhase.playerSetup:
        return const PlayerSetupScreen(key: ValueKey('setup'));
      case GamePhase.roleReveal:
        return const RoleRevealScreen(key: ValueKey('reveal'));
      case GamePhase.countdown:
        return const CountdownScreen(key: ValueKey('countdown'));
      case GamePhase.discussion:
        return const DiscussionScreen(key: ValueKey('discussion'));
      case GamePhase.voting:
        return const VotingScreen(key: ValueKey('voting'));
      case GamePhase.voteResult:
        return const VoteResultScreen(key: ValueKey('voteResult'));
      case GamePhase.finalGuess:
        return const FinalGuessScreen(key: ValueKey('finalGuess'));
      case GamePhase.gameOver:
        return const GameOverScreen(key: ValueKey('gameOver'));
    }
  }
}
