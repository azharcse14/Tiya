import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Get Tiya ready'**
  String get setupTitle;

  /// No description provided for @setupBody.
  ///
  /// In en, this message translates to:
  /// **'Tiya works on your phone without internet. Download the models once.'**
  String get setupBody;

  /// No description provided for @deviceRam.
  ///
  /// In en, this message translates to:
  /// **'Memory: {gb} GB'**
  String deviceRam(String gb);

  /// No description provided for @deviceFree.
  ///
  /// In en, this message translates to:
  /// **'Free space: {gb} GB'**
  String deviceFree(String gb);

  /// No description provided for @recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended for your phone'**
  String get recommended;

  /// No description provided for @otherModels.
  ///
  /// In en, this message translates to:
  /// **'Other models'**
  String get otherModels;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @downloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download {name}?'**
  String downloadTitle(String name);

  /// No description provided for @modelSize.
  ///
  /// In en, this message translates to:
  /// **'Size: {size}'**
  String modelSize(String size);

  /// No description provided for @modelLicense.
  ///
  /// In en, this message translates to:
  /// **'License: {license}'**
  String modelLicense(String license);

  /// No description provided for @needsRam.
  ///
  /// In en, this message translates to:
  /// **'Needs {gb} GB memory'**
  String needsRam(String gb);

  /// No description provided for @wifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi only'**
  String get wifiOnly;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}'**
  String downloading(String percent);

  /// No description provided for @verifying.
  ///
  /// In en, this message translates to:
  /// **'Checking the file'**
  String get verifying;

  /// No description provided for @installed.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get installed;

  /// No description provided for @scenesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a scene'**
  String get scenesTitle;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String level(String level);

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this. Please try again.'**
  String get loadFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @stateIdle.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and speak'**
  String get stateIdle;

  /// No description provided for @stateListening.
  ///
  /// In en, this message translates to:
  /// **'Listening. Tap when you finish'**
  String get stateListening;

  /// No description provided for @stateThinking.
  ///
  /// In en, this message translates to:
  /// **'Tiya is thinking'**
  String get stateThinking;

  /// No description provided for @stateSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Tiya is speaking. Tap to reply'**
  String get stateSpeaking;

  /// No description provided for @stateError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Tap to try again'**
  String get stateError;

  /// No description provided for @heardNothing.
  ///
  /// In en, this message translates to:
  /// **'I did not hear anything. Tap and try again'**
  String get heardNothing;

  /// No description provided for @sceneFinished.
  ///
  /// In en, this message translates to:
  /// **'Scene finished. Well done!'**
  String get sceneFinished;

  /// No description provided for @micStart.
  ///
  /// In en, this message translates to:
  /// **'Start speaking'**
  String get micStart;

  /// No description provided for @micStop.
  ///
  /// In en, this message translates to:
  /// **'Finish speaking'**
  String get micStop;

  /// No description provided for @captionsShow.
  ///
  /// In en, this message translates to:
  /// **'Show captions'**
  String get captionsShow;

  /// No description provided for @captionsHide.
  ///
  /// In en, this message translates to:
  /// **'Hide captions'**
  String get captionsHide;

  /// No description provided for @hints.
  ///
  /// In en, this message translates to:
  /// **'Useful phrases'**
  String get hints;

  /// No description provided for @typeInstead.
  ///
  /// In en, this message translates to:
  /// **'Type instead'**
  String get typeInstead;

  /// No description provided for @typeHint.
  ///
  /// In en, this message translates to:
  /// **'Write in English'**
  String get typeHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @end.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get end;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedbackTitle;

  /// No description provided for @seeFeedback.
  ///
  /// In en, this message translates to:
  /// **'See feedback'**
  String get seeFeedback;

  /// No description provided for @wpm.
  ///
  /// In en, this message translates to:
  /// **'Words per minute'**
  String get wpm;

  /// No description provided for @longPauses.
  ///
  /// In en, this message translates to:
  /// **'Long pauses'**
  String get longPauses;

  /// No description provided for @fillers.
  ///
  /// In en, this message translates to:
  /// **'Filler words (about)'**
  String get fillers;

  /// No description provided for @distinctWords.
  ///
  /// In en, this message translates to:
  /// **'Different words'**
  String get distinctWords;

  /// No description provided for @aiAdvice.
  ///
  /// In en, this message translates to:
  /// **'AI suggestions, may be wrong'**
  String get aiAdvice;

  /// No description provided for @youSaid.
  ///
  /// In en, this message translates to:
  /// **'You said'**
  String get youSaid;

  /// No description provided for @better.
  ///
  /// In en, this message translates to:
  /// **'Better'**
  String get better;

  /// No description provided for @savePhrase.
  ///
  /// In en, this message translates to:
  /// **'Save to phrasebook'**
  String get savePhrase;

  /// No description provided for @removePhrase.
  ///
  /// In en, this message translates to:
  /// **'Remove from phrasebook'**
  String get removePhrase;

  /// No description provided for @practiseAgain.
  ///
  /// In en, this message translates to:
  /// **'Practise again'**
  String get practiseAgain;

  /// No description provided for @otherScene.
  ///
  /// In en, this message translates to:
  /// **'Choose another scene'**
  String get otherScene;

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get streak;

  /// No description provided for @wpmChart.
  ///
  /// In en, this message translates to:
  /// **'Words per minute, recent sessions'**
  String get wpmChart;

  /// No description provided for @phrasebook.
  ///
  /// In en, this message translates to:
  /// **'Phrasebook'**
  String get phrasebook;

  /// No description provided for @phrasebookEmpty.
  ///
  /// In en, this message translates to:
  /// **'Sentences you save will appear here.'**
  String get phrasebookEmpty;

  /// No description provided for @models.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get models;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voice;

  /// No description provided for @voiceSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speaking speed'**
  String get voiceSpeed;

  /// No description provided for @importModel.
  ///
  /// In en, this message translates to:
  /// **'Import a model file'**
  String get importModel;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get language;

  /// No description provided for @deleteData.
  ///
  /// In en, this message translates to:
  /// **'Delete my data'**
  String get deleteData;

  /// No description provided for @deleteDataBody.
  ///
  /// In en, this message translates to:
  /// **'This removes your conversations, progress, saved sentences and settings. Models stay. It cannot be undone.'**
  String get deleteDataBody;

  /// No description provided for @dataDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your data was deleted'**
  String get dataDeleted;

  /// No description provided for @failNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space'**
  String get failNoSpace;

  /// No description provided for @failNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not download. Check the internet and try again'**
  String get failNetwork;

  /// No description provided for @failHash.
  ///
  /// In en, this message translates to:
  /// **'The file is damaged or is not the right one'**
  String get failHash;

  /// No description provided for @failStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not save the file'**
  String get failStorage;

  /// No description provided for @importUnknown.
  ///
  /// In en, this message translates to:
  /// **'This file does not match any Tiya model'**
  String get importUnknown;

  /// No description provided for @importBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a model file you already have'**
  String get importBody;

  /// No description provided for @micDenied.
  ///
  /// In en, this message translates to:
  /// **'The microphone is not allowed. Allow it in your phone settings, or type your answer'**
  String get micDenied;

  /// No description provided for @micDeniedShort.
  ///
  /// In en, this message translates to:
  /// **'The microphone is not allowed. Allow it in your phone settings'**
  String get micDeniedShort;

  /// No description provided for @getModels.
  ///
  /// In en, this message translates to:
  /// **'Get models'**
  String get getModels;

  /// No description provided for @voiceMissing.
  ///
  /// In en, this message translates to:
  /// **'To practise speaking, download the English voice model first.'**
  String get voiceMissing;

  /// No description provided for @shadowingOffer.
  ///
  /// In en, this message translates to:
  /// **'The conversation model is not here yet. Until then, practise by reading sentences aloud.'**
  String get shadowingOffer;

  /// No description provided for @shadowing.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get shadowing;

  /// No description provided for @shadowingIdle.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and read the sentence'**
  String get shadowingIdle;

  /// No description provided for @shadowingScore.
  ///
  /// In en, this message translates to:
  /// **'{matched} of {total} words matched'**
  String shadowingScore(String matched, String total);

  /// No description provided for @shadowingPerfect.
  ///
  /// In en, this message translates to:
  /// **'Great! Every word matched'**
  String get shadowingPerfect;

  /// No description provided for @shadowingMissed.
  ///
  /// In en, this message translates to:
  /// **'Try again: {words}'**
  String shadowingMissed(String words);

  /// No description provided for @shadowingHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard: {text}'**
  String shadowingHeard(String text);

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @noVoice.
  ///
  /// In en, this message translates to:
  /// **'This phone has no English voice, so only text is shown. You can add an English voice in the phone settings.'**
  String get noVoice;

  /// No description provided for @replyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The model could not start. Try a smaller model from Settings'**
  String get replyUnavailable;

  /// No description provided for @phrasesUsed.
  ///
  /// In en, this message translates to:
  /// **'Useful phrases used'**
  String get phrasesUsed;

  /// No description provided for @reviewing.
  ///
  /// In en, this message translates to:
  /// **'Tiya is checking your sentences'**
  String get reviewing;

  /// No description provided for @reviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check your sentences'**
  String get reviewFailed;

  /// No description provided for @noCorrections.
  ///
  /// In en, this message translates to:
  /// **'No suggestions this time'**
  String get noCorrections;

  /// No description provided for @wpmEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your speaking speed will appear here after you talk in a scene.'**
  String get wpmEmpty;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
