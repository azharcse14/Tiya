// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get setupTitle => 'Get Tiya ready';

  @override
  String get setupBody =>
      'Tiya works on your phone without internet. Download the models once.';

  @override
  String deviceRam(String gb) {
    return 'Memory: $gb GB';
  }

  @override
  String deviceFree(String gb) {
    return 'Free space: $gb GB';
  }

  @override
  String get recommended => 'Recommended for your phone';

  @override
  String get otherModels => 'Other models';

  @override
  String get notNow => 'Not now';

  @override
  String get continueLabel => 'Continue';

  @override
  String get download => 'Download';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String downloadTitle(String name) {
    return 'Download $name?';
  }

  @override
  String modelSize(String size) {
    return 'Size: $size';
  }

  @override
  String modelLicense(String license) {
    return 'License: $license';
  }

  @override
  String needsRam(String gb) {
    return 'Needs $gb GB memory';
  }

  @override
  String get wifiOnly => 'Wi-Fi only';

  @override
  String downloading(String percent) {
    return 'Downloading $percent';
  }

  @override
  String get verifying => 'Checking the file';

  @override
  String get installed => 'Ready';

  @override
  String get scenesTitle => 'Choose a scene';

  @override
  String level(String level) {
    return 'Level $level';
  }

  @override
  String get progress => 'Progress';

  @override
  String get settings => 'Settings';

  @override
  String get loadFailed => 'Could not load this. Please try again.';

  @override
  String get retry => 'Try again';

  @override
  String get stateIdle => 'Tap the mic and speak';

  @override
  String get stateListening => 'Listening. Tap when you finish';

  @override
  String get stateThinking => 'Tiya is thinking';

  @override
  String get stateSpeaking => 'Tiya is speaking. Tap to reply';

  @override
  String get stateError => 'Something went wrong. Tap to try again';

  @override
  String get heardNothing => 'I did not hear anything. Tap and try again';

  @override
  String get sceneFinished => 'Scene finished. Well done!';

  @override
  String get micStart => 'Start speaking';

  @override
  String get micStop => 'Finish speaking';

  @override
  String get captionsShow => 'Show captions';

  @override
  String get captionsHide => 'Hide captions';

  @override
  String get hints => 'Useful phrases';

  @override
  String get typeInstead => 'Type instead';

  @override
  String get typeHint => 'Write in English';

  @override
  String get send => 'Send';

  @override
  String get end => 'End';

  @override
  String get you => 'You';

  @override
  String get feedbackTitle => 'Feedback';

  @override
  String get seeFeedback => 'See feedback';

  @override
  String get wpm => 'Words per minute';

  @override
  String get longPauses => 'Long pauses';

  @override
  String get fillers => 'Filler words (about)';

  @override
  String get distinctWords => 'Different words';

  @override
  String get aiAdvice => 'AI suggestions, may be wrong';

  @override
  String get youSaid => 'You said';

  @override
  String get better => 'Better';

  @override
  String get savePhrase => 'Save to phrasebook';

  @override
  String get removePhrase => 'Remove from phrasebook';

  @override
  String get practiseAgain => 'Practise again';

  @override
  String get otherScene => 'Choose another scene';

  @override
  String get streak => 'Day streak';

  @override
  String get wpmChart => 'Words per minute, recent sessions';

  @override
  String get phrasebook => 'Phrasebook';

  @override
  String get phrasebookEmpty => 'Sentences you save will appear here.';

  @override
  String get models => 'Models';

  @override
  String get voice => 'Voice';

  @override
  String get voiceSpeed => 'Speaking speed';

  @override
  String get importModel => 'Import a model file';

  @override
  String get language => 'App language';

  @override
  String get deleteData => 'Delete my data';

  @override
  String get deleteDataBody =>
      'This removes your conversations, progress, saved sentences and settings. Models stay. It cannot be undone.';

  @override
  String get dataDeleted => 'Your data was deleted';

  @override
  String get failNoSpace => 'Not enough free space';

  @override
  String get failNetwork =>
      'Could not download. Check the internet and try again';

  @override
  String get failHash => 'The file is damaged or is not the right one';

  @override
  String get failStorage => 'Could not save the file';

  @override
  String get importUnknown => 'This file does not match any Tiya model';

  @override
  String get importBody => 'Choose a model file you already have';

  @override
  String get micDenied =>
      'The microphone is not allowed. Allow it in your phone settings, or type your answer';

  @override
  String get micDeniedShort =>
      'The microphone is not allowed. Allow it in your phone settings';

  @override
  String get getModels => 'Get models';

  @override
  String get voiceMissing =>
      'To practise speaking, download the English voice model first.';

  @override
  String get shadowingOffer =>
      'The conversation model is not here yet. Until then, practise by reading sentences aloud.';

  @override
  String get shadowing => 'Read aloud';

  @override
  String get shadowingIdle => 'Tap the mic and read the sentence';

  @override
  String shadowingScore(String matched, String total) {
    return '$matched of $total words matched';
  }

  @override
  String get shadowingPerfect => 'Great! Every word matched';

  @override
  String shadowingMissed(String words) {
    return 'Try again: $words';
  }

  @override
  String shadowingHeard(String text) {
    return 'Heard: $text';
  }

  @override
  String get next => 'Next';

  @override
  String get finish => 'Finish';

  @override
  String get noVoice =>
      'This phone has no English voice, so only text is shown. You can add an English voice in the phone settings.';

  @override
  String get replyUnavailable =>
      'The model could not start. Try a smaller model from Settings';

  @override
  String get phrasesUsed => 'Useful phrases used';

  @override
  String get reviewing => 'Tiya is checking your sentences';

  @override
  String get reviewFailed => 'Could not check your sentences';

  @override
  String get noCorrections => 'No suggestions this time';

  @override
  String get wpmEmpty =>
      'Your speaking speed will appear here after you talk in a scene.';
}
