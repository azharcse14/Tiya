import 'package:flutter_riverpod/flutter_riverpod.dart';

class Correction {
  const Correction(this.original, this.corrected, this.reason);
  final String original;
  final String corrected;
  final String reason;
}

typedef SessionFeedback = ({
  int wpm,
  int pauses,
  int fillers,
  int distinctWords,
  List<Correction> corrections,
});

/// Sample data. M5 replaces it with real metrics and model feedback.
final feedbackProvider = Provider<SessionFeedback>(
  (_) => (
    wpm: 96,
    pauses: 2,
    fillers: 3,
    distinctWords: 41,
    corrections: const [
      Correction(
        'We finish the project before the deadline',
        'We finished the project before the deadline.',
        'Use the past tense for finished work.',
      ),
      Correction(
        'I am working here since two years',
        'I have been working here for two years.',
        'Use "for" with a length of time.',
      ),
    ],
  ),
);

/// Sample data until M5: WPM of recent sessions, oldest first.
final progressProvider = Provider<({int streak, List<int> wpm})>(
  (_) => (streak: 4, wpm: const [72, 80, 78, 88, 91, 96]),
);

/// Saved corrections. In memory until M5.
class Phrasebook extends Notifier<List<Correction>> {
  @override
  List<Correction> build() => const [];

  void toggle(Correction c) =>
      state = state.contains(c) ? ([...state]..remove(c)) : [...state, c];
  void clear() => state = const [];
}

final phrasebookProvider = NotifierProvider<Phrasebook, List<Correction>>(
  Phrasebook.new,
);
