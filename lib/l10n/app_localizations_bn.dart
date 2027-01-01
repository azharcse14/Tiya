// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get setupTitle => 'টিয়াকে তৈরি করুন';

  @override
  String get setupBody =>
      'টিয়া ইন্টারনেট ছাড়াই আপনার ফোনে চলে। মডেল একবার ডাউনলোড করলেই হবে।';

  @override
  String deviceRam(String gb) {
    return 'মেমোরি: $gb জিবি';
  }

  @override
  String deviceFree(String gb) {
    return 'খালি জায়গা: $gb জিবি';
  }

  @override
  String get recommended => 'আপনার ফোনের জন্য উপযুক্ত';

  @override
  String get otherModels => 'অন্যান্য মডেল';

  @override
  String get notNow => 'এখন নয়';

  @override
  String get continueLabel => 'এগিয়ে যান';

  @override
  String get download => 'ডাউনলোড';

  @override
  String get cancel => 'বাতিল';

  @override
  String get delete => 'মুছুন';

  @override
  String downloadTitle(String name) {
    return '$name ডাউনলোড করবেন?';
  }

  @override
  String modelSize(String size) {
    return 'আকার: $size';
  }

  @override
  String modelLicense(String license) {
    return 'লাইসেন্স: $license';
  }

  @override
  String needsRam(String gb) {
    return '$gb জিবি মেমোরি লাগবে';
  }

  @override
  String get wifiOnly => 'শুধু ওয়াই-ফাই';

  @override
  String downloading(String percent) {
    return 'ডাউনলোড হচ্ছে $percent';
  }

  @override
  String get verifying => 'ফাইল যাচাই হচ্ছে';

  @override
  String get installed => 'প্রস্তুত';

  @override
  String get scenesTitle => 'একটি দৃশ্য বেছে নিন';

  @override
  String level(String level) {
    return 'লেভেল $level';
  }

  @override
  String get progress => 'অগ্রগতি';

  @override
  String get settings => 'সেটিংস';

  @override
  String get loadFailed => 'লোড করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get retry => 'আবার চেষ্টা করুন';

  @override
  String get stateIdle => 'মাইকে চাপ দিয়ে কথা বলুন';

  @override
  String get stateListening => 'শুনছি। শেষ হলে চাপ দিন';

  @override
  String get stateThinking => 'টিয়া ভাবছে';

  @override
  String get stateSpeaking => 'টিয়া বলছে। উত্তর দিতে চাপ দিন';

  @override
  String get stateError => 'সমস্যা হয়েছে। আবার চেষ্টা করতে চাপ দিন';

  @override
  String get heardNothing => 'কিছু শুনতে পাইনি। আবার চাপ দিয়ে বলুন';

  @override
  String get sceneFinished => 'দৃশ্য শেষ। দারুণ করেছেন!';

  @override
  String get micStart => 'কথা বলা শুরু করুন';

  @override
  String get micStop => 'কথা বলা শেষ করুন';

  @override
  String get captionsShow => 'ক্যাপশন দেখান';

  @override
  String get captionsHide => 'ক্যাপশন লুকান';

  @override
  String get hints => 'কাজের বাক্য';

  @override
  String get typeInstead => 'লিখে উত্তর দিন';

  @override
  String get typeHint => 'ইংরেজিতে লিখুন';

  @override
  String get send => 'পাঠান';

  @override
  String get end => 'শেষ করুন';

  @override
  String get you => 'আপনি';

  @override
  String get feedbackTitle => 'ফিডব্যাক';

  @override
  String get seeFeedback => 'ফিডব্যাক দেখুন';

  @override
  String get wpm => 'প্রতি মিনিটে শব্দ';

  @override
  String get longPauses => 'লম্বা বিরতি';

  @override
  String get fillers => 'ফিলার শব্দ (আনুমানিক)';

  @override
  String get distinctWords => 'আলাদা শব্দ';

  @override
  String get aiAdvice => 'AI-এর পরামর্শ, ভুল হতে পারে';

  @override
  String get youSaid => 'আপনি বলেছেন';

  @override
  String get better => 'আরও ভালো';

  @override
  String get savePhrase => 'ফ্রেজবুকে রাখুন';

  @override
  String get removePhrase => 'ফ্রেজবুক থেকে সরান';

  @override
  String get practiseAgain => 'আবার অনুশীলন করুন';

  @override
  String get otherScene => 'অন্য দৃশ্য বেছে নিন';

  @override
  String get streak => 'টানা দিন';

  @override
  String get wpmChart => 'প্রতি মিনিটে শব্দ, সাম্প্রতিক সেশন';

  @override
  String get phrasebook => 'ফ্রেজবুক';

  @override
  String get phrasebookEmpty => 'আপনার রাখা বাক্যগুলো এখানে দেখা যাবে।';

  @override
  String get models => 'মডেল';

  @override
  String get voice => 'কণ্ঠ';

  @override
  String get voiceSpeed => 'বলার গতি';

  @override
  String get importModel => 'মডেল ফাইল ইমপোর্ট';

  @override
  String get language => 'অ্যাপের ভাষা';

  @override
  String get deleteData => 'আমার তথ্য মুছুন';

  @override
  String get deleteDataBody =>
      'আপনার কথোপকথন, অগ্রগতি, রাখা বাক্য ও সেটিংস মুছে যাবে। মডেল থাকবে। এটি ফেরানো যাবে না।';

  @override
  String get dataDeleted => 'আপনার তথ্য মুছে ফেলা হয়েছে';

  @override
  String get failNoSpace => 'খালি জায়গা কম আছে';

  @override
  String get failNetwork => 'ডাউনলোড হয়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন';

  @override
  String get failHash => 'ফাইলটি নষ্ট বা সঠিক ফাইল নয়';

  @override
  String get failStorage => 'ফাইলটি রাখা যায়নি';

  @override
  String get importUnknown => 'এই ফাইলটি টিয়ার কোনো মডেলের সাথে মেলে না';

  @override
  String get importBody => 'আপনার কাছে থাকা মডেল ফাইল বেছে নিন';

  @override
  String get micDenied =>
      'মাইক ব্যবহারের অনুমতি নেই। ফোনের সেটিংস থেকে অনুমতি দিন, অথবা লিখে উত্তর দিন';

  @override
  String get micDeniedShort =>
      'মাইক ব্যবহারের অনুমতি নেই। ফোনের সেটিংস থেকে অনুমতি দিন';

  @override
  String get getModels => 'মডেল নামান';

  @override
  String get voiceMissing =>
      'কথা বলার চর্চা করতে আগে English voice মডেলটি নামান।';

  @override
  String get shadowingOffer =>
      'কথোপকথনের মডেল এখনো নেই। ততক্ষণ বাক্য পড়ে বলার চর্চা করুন।';

  @override
  String get shadowing => 'পড়ে বলুন';

  @override
  String get shadowingIdle => 'মাইকে চাপ দিয়ে বাক্যটি পড়ুন';

  @override
  String shadowingScore(String matched, String total) {
    return '$totalটির মধ্যে $matchedটি শব্দ মিলেছে';
  }

  @override
  String get shadowingPerfect => 'দারুণ! সব শব্দ মিলেছে';

  @override
  String shadowingMissed(String words) {
    return 'আবার বলুন: $words';
  }

  @override
  String shadowingHeard(String text) {
    return 'শোনা গেছে: $text';
  }

  @override
  String get next => 'পরেরটি';

  @override
  String get finish => 'শেষ';

  @override
  String get noVoice =>
      'এই ফোনে ইংরেজি কণ্ঠ নেই, তাই শুধু লেখা দেখাবে। ফোনের সেটিংস থেকে ইংরেজি কণ্ঠ যোগ করতে পারেন।';

  @override
  String get replyUnavailable =>
      'মডেলটি চালু করা যায়নি। সেটিংস থেকে ছোট একটি মডেল নিয়ে দেখুন';

  @override
  String get phrasesUsed => 'কাজের বাক্য ব্যবহার';

  @override
  String get reviewing => 'টিয়া আপনার বাক্যগুলো দেখছে';

  @override
  String get reviewFailed => 'বাক্যগুলো দেখা যায়নি';

  @override
  String get noCorrections => 'এবার কোনো পরামর্শ নেই';

  @override
  String get wpmEmpty =>
      'কোনো দৃশ্যে মুখে কথা বললে আপনার বলার গতি এখানে দেখা যাবে।';
}
