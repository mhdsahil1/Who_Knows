/// Curated, deadpan sarcastic commentary delivered by the all-seeing Observer.
///
/// Crafted specifically to avoid internet clichés and memes, focusing on
/// dry psychological observations about lying, paranoia, and bluffing.
class SarcasticRemarks {
  SarcasticRemarks._();

  // ── Role Reveal Tips ────────────────────────────────

  static const List<String> _imposterTips = [
    "Try looking innocent. You're already failing.",
    "Nod along like you totally know what they're talking about.",
    "They trust you. Big mistake on their part.",
    "Act natural. Whatever that means for you.",
    "Repeat what someone else says, just slightly louder.",
    "Look intensely thoughtful. Nobody questions a thinker.",
    "Your poker face is currently being tested in real time.",
  ];

  static const List<String> _civilianTips = [
    "You know the word. Try not to make it weird.",
    "Someone is about to lie to your face with pure confidence.",
    "Give a clever clue. Get falsely accused anyway.",
    "Don't overthink it and look suspicious for no reason.",
    "Trust no one. Especially whoever smiled first.",
    "You're safe. Your friendships, however, are on thin ice.",
  ];

  static String getImposterTip([dynamic seed]) {
    final idx = (seed?.hashCode ?? 0).abs() % _imposterTips.length;
    return _imposterTips[idx];
  }

  static String getCivilianTip([dynamic seed]) {
    final idx = (seed?.hashCode ?? 0).abs() % _civilianTips.length;
    return _civilianTips[idx];
  }

  // ── Discussion Field Notes ──────────────────────────

  static const List<String> _discussionNotes = [
    "Notice who hasn't made eye contact in 30 seconds.",
    "Statistically, the loudest person is either guilty or deeply confused.",
    "Confidence is often just ignorance with great posture.",
    "Someone at this table is sweating profusely on the inside.",
    "A suspiciously vague clue isn't clever; it's a confession.",
    "Listen for the awkward pause right before someone gives a clue.",
    "Friendly reminder: your closest friend would eliminate you without hesitation.",
    "That last clue sounded like a desperate guess in disguise.",
    "The imposter's heart rate just spiked. Good luck spotting who.",
    "Over-explaining is the classic hallmark of guilt.",
  ];

  static String getDiscussionNote(int round, int playerCount) {
    final idx = (round * 31 + playerCount * 7) % _discussionNotes.length;
    return _discussionNotes[idx.abs()];
  }

  // ── Voting & Accusation Remarks ─────────────────────

  static const List<String> _votingAccusations = [
    "Zero hesitation. True friendship at work.",
    "Point fingers now. Deal with the emotional fallout later.",
    "Democracy in action: purely emotional guessing.",
    "Are you sure? If they're innocent, you'll never hear the end of this.",
    "Hope you're confident. Sincere apologies won't fix this.",
  ];

  static String getVotingAccusation([dynamic seed]) {
    final idx = (seed?.hashCode ?? 0).abs() % _votingAccusations.length;
    return _votingAccusations[idx];
  }

  // ── Elimination Results ─────────────────────────────

  static const List<String> _civilianEliminatedRemarks = [
    "Outstanding detective work. You eliminated an innocent civilian.",
    "The actual imposter is trying very hard not to smile right now.",
    "Brilliant strategy. The imposter didn't even have to do anything.",
    "An innocent sacrifice for the greater confusion.",
    "Wrong suspect. The real imposter thanks you for your service.",
  ];

  static const List<String> _imposterCaughtRemarks = [
    "Busted. That poker face needs serious calibration.",
    "Did you really think that vague clue was going to work?",
    "Caught red-handed. The audacity was admirable, though.",
    "Exposed. Your friends saw right through that bluff.",
  ];

  static String getCivilianEliminatedRemark([dynamic seed]) {
    final idx = (seed?.hashCode ?? 0).abs() % _civilianEliminatedRemarks.length;
    return _civilianEliminatedRemarks[idx];
  }

  static String getImposterCaughtRemark([dynamic seed]) {
    final idx = (seed?.hashCode ?? 0).abs() % _imposterCaughtRemarks.length;
    return _imposterCaughtRemarks[idx];
  }

  // ── Game Over Summaries ─────────────────────────────

  static const List<String> _civilianWinRemarks = [
    "Civilians win. Trust issues remain for the next 3 to 5 business days.",
    "Justice served. You may now apologize to everyone you falsely accused.",
    "The truth prevails. Barely.",
  ];

  static const List<String> _imposterWinRemarks = [
    "Imposter wins. Deception: 1, Friendship: 0.",
    "You all got completely played. Take a moment to reflect on that.",
    "They lied to your face for 5 minutes and you thanked them for it.",
    "Masterclass in lying. Consider a career in politics.",
  ];

  static const List<String> _finalGuessStolenRemarks = [
    "Stolen at the finish line. That is genuinely heartbreaking.",
    "Caught them, celebrated early, and lost anyway. Pure poetry.",
    "Highway robbery. The civilians will remember this.",
  ];

  static const List<String> _finalGuessFailedRemarks = [
    "Nice try on the final guess. Not even close, but points for confidence.",
    "Swing and a miss. Better luck next game.",
    "A valiant attempt. Complete failure, but valiant.",
  ];

  static String getGameOverSubtitle({
    required bool isCivilianWin,
    bool finalGuessAttempted = false,
    bool finalGuessSucceeded = false,
    dynamic seed,
  }) {
    final s = (seed?.hashCode ?? 0).abs();
    if (isCivilianWin) {
      if (finalGuessAttempted && !finalGuessSucceeded) {
        return _finalGuessFailedRemarks[s % _finalGuessFailedRemarks.length];
      }
      return _civilianWinRemarks[s % _civilianWinRemarks.length];
    } else {
      if (finalGuessSucceeded) {
        return _finalGuessStolenRemarks[s % _finalGuessStolenRemarks.length];
      }
      return _imposterWinRemarks[s % _imposterWinRemarks.length];
    }
  }
}
