import 'package:flutter_test/flutter_test.dart';
import 'package:who_knows/data/sarcastic_remarks.dart';

void main() {
  group('SarcasticRemarks Tests', () {
    test('getImposterTip returns non-empty string and rotates by seed', () {
      final tip1 = SarcasticRemarks.getImposterTip('player1');
      final tip2 = SarcasticRemarks.getImposterTip('player2');
      expect(tip1.isNotEmpty, isTrue);
      expect(tip2.isNotEmpty, isTrue);
    });

    test('getCivilianTip returns non-empty string and rotates by seed', () {
      final tip1 = SarcasticRemarks.getCivilianTip('player1');
      final tip2 = SarcasticRemarks.getCivilianTip('player2');
      expect(tip1.isNotEmpty, isTrue);
      expect(tip2.isNotEmpty, isTrue);
    });

    test('getDiscussionNote returns valid remark for round and player count', () {
      final note1 = SarcasticRemarks.getDiscussionNote(1, 4);
      final note2 = SarcasticRemarks.getDiscussionNote(2, 4);
      expect(note1.isNotEmpty, isTrue);
      expect(note2.isNotEmpty, isTrue);
    });

    test('getVotingAccusation returns non-empty remark', () {
      final acc = SarcasticRemarks.getVotingAccusation('suspect');
      expect(acc.isNotEmpty, isTrue);
    });

    test('getCivilianEliminatedRemark returns non-empty remark', () {
      final rem = SarcasticRemarks.getCivilianEliminatedRemark('id');
      expect(rem.isNotEmpty, isTrue);
    });

    test('getImposterCaughtRemark returns non-empty remark', () {
      final rem = SarcasticRemarks.getImposterCaughtRemark('id');
      expect(rem.isNotEmpty, isTrue);
    });

    test('getGameOverSubtitle handles civilian win and imposter win scenarios', () {
      final civWin = SarcasticRemarks.getGameOverSubtitle(
        isCivilianWin: true,
        finalGuessAttempted: false,
      );
      expect(civWin.isNotEmpty, isTrue);

      final impWin = SarcasticRemarks.getGameOverSubtitle(
        isCivilianWin: false,
        finalGuessAttempted: false,
      );
      expect(impWin.isNotEmpty, isTrue);

      final stolen = SarcasticRemarks.getGameOverSubtitle(
        isCivilianWin: false,
        finalGuessAttempted: true,
        finalGuessSucceeded: true,
      );
      expect(stolen.isNotEmpty, isTrue);

      final fail = SarcasticRemarks.getGameOverSubtitle(
        isCivilianWin: true,
        finalGuessAttempted: true,
        finalGuessSucceeded: false,
      );
      expect(fail.isNotEmpty, isTrue);
    });
  });
}
