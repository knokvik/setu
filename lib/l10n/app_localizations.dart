import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Generated-compatible localization API for Setu.
///
/// `flutter gen-l10n` can regenerate this file from the ARB files using the
/// checked-in `l10n.yaml`. Keeping the API in source also lets the app remain
/// analyzable when the local Flutter cache is unavailable.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  String _text(String en, String hi, String mr) =>
      switch (locale.languageCode) {
        'hi' => hi,
        'mr' => mr,
        _ => en,
      };

  String _format(String value, Map<String, Object> values) {
    var result = value;
    for (final entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', '${entry.value}');
    }
    return result;
  }

  String get appTitle => _text('Setu', 'सेतु', 'सेतू');
  String get appTagline => _text(
    'Offline care companion',
    'ऑफलाइन स्वास्थ्य साथी',
    'ऑफलाइन आरोग्य साथी',
  );
  String get home => _text('Home', 'मुख्य', 'मुख्य');
  String get history => _text('History', 'इतिहास', 'नोंदी');
  String get menu => _text('Menu', 'मेन्यू', 'मेन्यू');
  String get notifications => _text('Notifications', 'सूचनाएँ', 'सूचना');
  String get offlineReady =>
      _text('Offline ready', 'ऑफलाइन तैयार', 'ऑफलाइन तयार');
  String get offline => _text('Offline', 'ऑफलाइन', 'ऑफलाइन');
  String get noNotifications => _text(
    'No new local notifications',
    'कोई नई स्थानीय सूचना नहीं',
    'नवीन स्थानिक सूचना नाहीत',
  );
  String get offlineMode => _text('Offline mode', 'ऑफलाइन मोड', 'ऑफलाइन मोड');
  String get offlineModeDescription => _text(
    'Assessment, voice recording, triage, and saved cases work on this device without internet.',
    'जाँच, आवाज़ रिकॉर्डिंग, ट्रायेज और सुरक्षित मामले बिना इंटरनेट इस डिवाइस पर काम करते हैं।',
    'तपासणी, आवाज रेकॉर्डिंग, ट्रायेज आणि जतन केलेल्या नोंदी इंटरनेटशिवाय या उपकरणावर चालतात।',
  );
  String get futureSync => _text(
    'Future sync will happen only when connectivity returns.',
    'कनेक्शन आने पर सिंक होगा।',
    'कनेक्शन परत आल्यावर सिंक होईल।',
  );
  String get greeting =>
      _text('Hello, ASHA साथी', 'नमस्कार, ASHA साथी', 'नमस्कार, ASHA साथी');
  String get worksOffline =>
      _text('Works offline', 'ऑफलाइन काम करता है', 'ऑफलाइन चालते');
  String get quickActions => _text('Quick actions', 'त्वरित काम', 'झटपट कामे');
  String get quickActionsSubtitle => _text(
    'Your most important work in one tap',
    'सबसे ज़रूरी काम एक टैप में',
    'सर्वात महत्त्वाचे काम एका टॅपमध्ये',
  );
  String get assessmentTools =>
      _text('Assessment tools', 'जाँच के साधन', 'तपासणी साधने');
  String get assessmentToolsSubtitle => _text(
    'Clear guidance and human confirmation at every step',
    'हर कदम पर स्पष्ट मार्गदर्शन और मानवीय पुष्टि',
    'प्रत्येक टप्प्यावर स्पष्ट मार्गदर्शन आणि मानवी पुष्टी',
  );
  String get guidedDangerSigns =>
      _text('Guided danger signs', 'खतरे के संकेत', 'धोक्याची चिन्हे');
  String get guidedDangerSignsSubtitle => _text(
    'One Yes / No / Unknown question at a time',
    'एक बार में एक हाँ / नहीं / पता नहीं प्रश्न',
    'एका वेळी एक होय / नाही / माहीत नाही प्रश्न',
  );
  String get dangerDrinkQuestion => _text(
    'Can the child drink or breastfeed?',
    'क्या बच्चा पानी या दूध पी सकता है?',
    'मुलाला पाणी किंवा दूध पिता येते का?',
  );
  String get dangerVomitsQuestion => _text(
    'Does the child vomit everything?',
    'क्या बच्चे को सब कुछ उल्टी हो जाता है?',
    'मुलाला सगळे उलटी होते का?',
  );
  String get dangerConvulsionsQuestion => _text(
    'Has the child had convulsions?',
    'क्या बच्चे को दौरे पड़े हैं?',
    'मुलाला आकडी आली आहे का?',
  );
  String get dangerConvulsingNowQuestion => _text(
    'Is the child convulsing now?',
    'क्या बच्चे को अभी दौरा पड़ रहा है?',
    'मुलाला आत्ता आकडी येत आहे का?',
  );
  String get dangerLethargicQuestion => _text(
    'Is the child very sleepy or difficult to wake?',
    'क्या बच्चा बहुत सुस्त है या जगाना मुश्किल है?',
    'मूल खूप झोपाळू आहे का किंवा जागे करणे कठीण आहे?',
  );
  String get dangerChestQuestion => _text(
    'Does the chest pull in while breathing?',
    'क्या साँस लेते समय छाती अंदर खिंचती है?',
    'श्वास घेताना छाती आत ओढली जाते का?',
  );
  String get dangerStridorQuestion => _text(
    'Is there a harsh sound when the child is calm?',
    'बच्चा शांत होने पर साँस में तेज़ आवाज़ आती है?',
    'मूल शांत असताना श्वासाला कर्कश आवाज आहे का?',
  );
  String get dangerDiarrhoeaQuestion => _text(
    'Does the child have diarrhoea?',
    'क्या बच्चे को दस्त हैं?',
    'मुलाला जुलाब आहेत का?',
  );
  String get dangerQuestionHint => _text(
    'IMCI danger-sign question',
    'IMCI खतरे के संकेत का प्रश्न',
    'IMCI धोक्याच्या चिन्हाचा प्रश्न',
  );
  String get flagRed =>
      _text('RED / Urgent referral', 'लाल / तुरंत रेफर', 'लाल / तातडीने रेफर');
  String get flagYellow =>
      _text('YELLOW / Prompt PHC', 'पीला / जल्द PHC', 'पिवळा / लवकर PHC');
  String get flagGreen => _text(
    'GREEN / Routine care',
    'हरा / नियमित देखभाल',
    'हिरवा / नियमित काळजी',
  );
  String get flagNeedsMoreInfo => _text(
    'CHECK / More information',
    'जाँच / अधिक जानकारी',
    'तपासा / अधिक माहिती',
  );
  String get flagOutOfScope => _text(
    'CHECK / Contact PHC',
    'जाँच / PHC से संपर्क',
    'तपासा / PHC शी संपर्क',
  );
  String get vitals => _text('Vitals', 'जीवन संकेत', 'जीवनचिन्हे');
  String get vitalsSubtitle => _text(
    'Temperature, respiratory rate, and MUAC',
    'तापमान, साँसों की दर और MUAC',
    'तापमान, श्वासांची गती आणि MUAC',
  );
  String get humanGate => _text('Human Gate', 'मानवीय पुष्टि', 'मानवी पुष्टी');
  String get humanGateSubtitle => _text(
    'Review and confirm information before the result',
    'नतीजे से पहले जानकारी जाँचें और पुष्टि करें',
    'निकालापूर्वी माहिती तपासा आणि निश्चित करा',
  );
  String get recentCases =>
      _text('Recent cases', 'हाल के मामले', 'अलीकडील नोंदी');
  String get recentCasesSubtitle => _text(
    'Safely saved on your device',
    'आपके डिवाइस पर सुरक्षित',
    'तुमच्या उपकरणावर सुरक्षित जतन',
  );
  String get viewAll => _text('View all', 'सभी देखें', 'सर्व पाहा');
  String get savedCaseEmpty => _text(
    'Saved case summaries will appear here after your first check-up.',
    'पहली जाँच के बाद मामले का सारांश यहाँ दिखेगा।',
    'पहिल्या तपासणीनंतर केसचा सारांश येथे दिसेल।',
  );
  String get newCheckup => _text('New check-up', 'नई जाँच', 'नवीन तपासणी');
  String get voiceNote => _text('Voice note', 'आवाज़ नोट', 'आवाज नोंद');
  String get savedCases => _text('Saved cases', 'सुरक्षित मामले', 'जतन नोंदी');
  String get couldNotOpenSavedCases => _text(
    'Could not open saved cases',
    'सुरक्षित मामले नहीं खोले जा सके',
    'जतन केलेल्या नोंदी उघडता आल्या नाहीत',
  );
  String get allPages => _text('All pages', 'सभी पेज', 'सर्व पाने');
  String get newPatient => _text('New patient', 'नया मरीज', 'नवीन रुग्ण');
  String get newPatientSubtitle => _text(
    'Select a child or create a new patient',
    'बच्चा चुनें या नया मरीज बनाएँ',
    'मुल निवडा किंवा नवीन रुग्ण तयार करा',
  );
  String get ageBasicInfo =>
      _text('Age & basic info', 'उम्र और जानकारी', 'वय आणि माहिती');
  String get dangerSigns =>
      _text('Danger signs', 'खतरे के संकेत', 'धोक्याची चिन्हे');
  String get voiceRecording =>
      _text('Voice recording', 'आवाज़ रिकॉर्डिंग', 'आवाज रेकॉर्डिंग');
  String get triageResult =>
      _text('Triage result', 'ट्रायेज नतीजा', 'ट्रायेज निकाल');
  String get whoChecking => _text(
    'Who are you checking?',
    'आप किसकी जाँच कर रहे हैं?',
    'तुम्ही कोणाची तपासणी करत आहात?',
  );
  String get whoCheckingSubtitle => _text(
    "Who is today's check-up for?",
    'आज की जाँच किसके लिए है?',
    'आजची तपासणी कोणासाठी आहे?',
  );
  String get addNewPatient =>
      _text('Add new patient', 'नया मरीज जोड़ें', 'नवीन रुग्ण जोडा');
  String get savedPatients =>
      _text('Saved patients', 'सुरक्षित मरीज', 'जतन रुग्ण');
  String get noSavedPatients => _text(
    'No saved patients yet.',
    'अभी कोई सुरक्षित मरीज नहीं।',
    'अजून जतन रुग्ण नाहीत।',
  );
  String get selectPatient =>
      _text('Select patient', 'मरीज चुनें', 'रुग्ण निवडा');
  String get tellAboutChild => _text(
    'Tell us about the child',
    'बच्चे के बारे में बताएँ',
    'मुलाबद्दल माहिती द्या',
  );
  String get childName => _text('Child name', 'बच्चे का नाम', 'मुलाचे नाव');
  String get ageInMonths =>
      _text('Age in months', 'उम्र महीनों में', 'वय (महिने)');
  String get starterScope => _text(
    'Starter scope: 2 to 59 months',
    'प्रारंभिक दायरा: 2 से 59 महीने',
    'प्रारंभिक व्याप्ती: 2 ते 59 महिने',
  );
  String get sex => _text('Sex', 'लिंग', 'लिंग');
  String get enterName => _text('Enter a name', 'नाम दर्ज करें', 'नाव भरा');
  String get enterAge => _text(
    'Enter age in months',
    'उम्र महीनों में दर्ज करें',
    'वय महिन्यांत भरा',
  );
  String get ageRange => _text(
    'Age must be between 2 and 59 months',
    'उम्र 2 से 59 महीने के बीच होनी चाहिए',
    'वय 2 ते 59 महिन्यांच्या दरम्यान असावे',
  );
  String get nextQuestions =>
      _text('Next: questions', 'अगला: प्रश्न', 'पुढे: प्रश्न');
  String get askCaregiver => _text(
    'Ask the caregiver, observe the child, then choose one answer.',
    'देखभाल करने वाले से पूछें, बच्चे को देखें, फिर एक उत्तर चुनें।',
    'पालकांना विचारा, मुलाचे निरीक्षण करा आणि एक उत्तर निवडा।',
  );
  String get yes => _text('Yes', 'हाँ', 'होय');
  String get no => _text('No', 'नहीं', 'नाही');
  String get unknown => _text('Unknown', 'पता नहीं', 'माहीत नाही');
  String get previous => _text('Previous', 'पिछला', 'मागील');
  String get next => _text('Next', 'अगला', 'पुढे');
  String get measureVitals => _text(
    'Measure and enter vitals',
    'जीवन संकेत मापें और दर्ज करें',
    'जीवनचिन्हे मोजा आणि भरा',
  );
  String get measureVitalsSubtitle => _text(
    'Enter measurements carefully',
    'माप सावधानी से दर्ज करें',
    'मोजमाप काळजीपूर्वक भरा',
  );
  String get temperature => _text('Temperature', 'तापमान', 'तापमान');
  String get leaveBlank => _text(
    'Leave blank if not measured',
    'माप न हो तो खाली छोड़ें',
    'मोजमाप नसेल तर रिकामे सोडा',
  );
  String get respiratoryRate =>
      _text('Respiratory rate', 'साँसों की दर', 'श्वासांची गती');
  String get countBreaths => _text(
    'Count breaths for 60 seconds.',
    '60 सेकंड तक साँसें गिनें।',
    '60 सेकंद श्वास मोजा।',
  );
  String get notRecorded =>
      _text('Not recorded yet', 'अभी दर्ज नहीं किया', 'अजून नोंदलेले नाही');
  String get breathsMinute =>
      _text('breaths / minute', 'साँस / मिनट', 'श्वास / मिनिट');
  String get muac =>
      _text('MUAC', 'MUAC / मध्य ऊपरी बाँह घेरा', 'MUAC / हाताचा घेर');
  String get optionalNutrition => _text(
    'Optional nutrition screening measure',
    'वैकल्पिक पोषण जाँच',
    'पर्यायी पोषण तपासणी',
  );
  String get nextVoice =>
      _text('Next: voice note', 'अगला: आवाज़ नोट', 'पुढे: आवाज नोंद');
  String get speakSymptoms =>
      _text('Speak the symptoms', 'लक्षण बोलें', 'लक्षणे बोला');
  String get speakSymptomsSubtitle => _text(
    'Speak symptoms in Hindi or Marathi',
    'हिंदी या मराठी में लक्षण बोलें',
    'हिंदी किंवा मराठीत लक्षणे बोला',
  );
  String get mockTranscription => _text(
    'This starter uses mock transcription. The saved WAV file is ready for an offline ONNX model.',
    'इस स्टार्टर में नकली ट्रांसक्रिप्शन है। सेव की गई WAV फ़ाइल ऑफलाइन ONNX मॉडल के लिए तैयार है।',
    'या स्टार्टरमध्ये मॉक ट्रान्सक्रिप्शन आहे. जतन केलेली WAV फाइल ऑफलाइन ONNX मॉडेलसाठी तयार आहे।',
  );
  String get voiceLanguage =>
      _text('Voice language', 'आवाज़ की भाषा', 'आवाजाची भाषा');
  String get hindi => _text('Hindi', 'हिंदी', 'हिंदी');
  String get marathi => _text('Marathi', 'मराठी', 'मराठी');
  String get microphonePermissionNeeded => _text(
    'Microphone permission needed',
    'माइक्रोफोन अनुमति चाहिए',
    'मायक्रोफोन परवानगी आवश्यक',
  );
  String get microphonePermissionDescription => _text(
    'Please allow microphone access in Settings to record a voice note.',
    'आवाज़ नोट रिकॉर्ड करने के लिए Settings में माइक्रोफोन की अनुमति दें।',
    'आवाज नोंदवण्यासाठी Settings मध्ये मायक्रोफोनला परवानगी द्या।',
  );
  String get cancel => _text('Cancel', 'रद्द करें', 'रद्द करा');
  String get openSettings =>
      _text('Open settings', 'Settings खोलें', 'Settings उघडा');
  String get microphoneDenied => _text(
    'Microphone permission was not granted.',
    'माइक्रोफोन की अनुमति नहीं मिली।',
    'मायक्रोफोन परवानगी मिळाली नाही।',
  );
  String get tapToStop =>
      _text('Tap to stop', 'रोकने के लिए टैप करें', 'थांबवण्यासाठी टॅप करा');
  String get tapToRecord => _text(
    'Tap to record',
    'रिकॉर्ड करने के लिए टैप करें',
    'रेकॉर्ड करण्यासाठी टॅप करा',
  );
  String get cancelRecording =>
      _text('Cancel recording', 'रिकॉर्डिंग रद्द करें', 'रेकॉर्डिंग रद्द करा');
  String get processingVoice => _text(
    'Processing voice…',
    'आवाज़ पर काम हो रहा है…',
    'आवाज प्रक्रिया सुरू आहे…',
  );
  String get continueReview =>
      _text('Continue to review', 'जाँच जारी रखें', 'तपासणीसाठी पुढे');
  String get skipVoice =>
      _text('Skip voice note', 'आवाज़ नोट छोड़ें', 'आवाज नोंद वगळा');
  String get confirmDetails =>
      _text('Confirm details', 'जानकारी की पुष्टि करें', 'माहिती निश्चित करा');
  String get moreInformationNeeded => _text(
    'More information needed',
    'और जानकारी चाहिए',
    'अधिक माहिती आवश्यक',
  );
  String get blockingQuestions => _text(
    'Please answer these fields before a safe band can be shown:',
    'सुरक्षित नतीजा दिखाने से पहले इन सवालों का जवाब दें:',
    'सुरक्षित निकाल दाखवण्यापूर्वी या प्रश्नांची उत्तरे द्या:',
  );
  String get editDetails =>
      _text('Edit details', 'जानकारी बदलें', 'माहिती बदला');
  String get humanGateDescription => _text(
    'Voice and manual inputs are drafts until you confirm them.',
    'पुष्टि होने तक आवाज़ और हाथ से दर्ज जानकारी ड्राफ्ट रहती है।',
    'तुम्ही निश्चित करेपर्यंत आवाज आणि हाताने भरलेली माहिती ड्राफ्ट असते।',
  );
  String get guidedAnswers =>
      _text('Guided answers', 'मार्गदर्शित उत्तर', 'मार्गदर्शित उत्तरे');
  String get voiceTranscript =>
      _text('Voice transcript', 'आवाज़ का पाठ', 'आवाजाचा मजकूर');
  String get noVoiceNote => _text(
    'No voice note added.',
    'कोई आवाज़ नोट नहीं जोड़ा।',
    'आवाज नोंद जोडलेली नाही।',
  );
  String get processingOffline => _text(
    'Processing offline…',
    'ऑफलाइन प्रक्रिया चल रही है…',
    'ऑफलाइन प्रक्रिया सुरू आहे…',
  );
  String get freeTextSymptoms =>
      _text('Free text symptoms', 'अन्य लक्षण', 'इतर लक्षणे');
  String get respiratoryRatePerMinute => _text(
    'Respiratory rate / min',
    'साँसों की दर / मिनट',
    'श्वासांची गती / मिनिट',
  );
  String get confirmAndContinue => _text(
    'Confirm and continue',
    'पुष्टि करके आगे बढ़ें',
    'निश्चित करून पुढे',
  );
  String get whyFlag =>
      _text('Why this flag?', 'यह संकेत क्यों?', 'हा संकेत का?');
  String get referralNote => _text('Referral note', 'रेफरल नोट', 'रेफरल सूचना');
  String get savedOffline =>
      _text('Saved offline', 'ऑफलाइन सुरक्षित', 'ऑफलाइन जतन');
  String get caseStored => _text(
    'This case is stored on this device. It is ready for a future sync outbox.',
    'यह मामला इस डिवाइस पर सुरक्षित है। कनेक्शन आने पर सिंक के लिए तैयार है।',
    'ही केस या उपकरणावर सुरक्षित आहे. कनेक्शन आल्यावर सिंकसाठी तयार आहे।',
  );
  String get savingLocally => _text(
    'Saving locally…',
    'स्थानीय रूप से सेव हो रहा है…',
    'स्थानिकरित्या जतन होत आहे…',
  );
  String get ruleset => _text('Ruleset', 'नियम सेट', 'नियम संच');
  String get done => _text('Done', 'पूर्ण', 'पूर्ण');
  String get saveEdits => _text('Save edits', 'बदल सेव करें', 'बदल जतन करा');
  String get demoTraceScore =>
      _text('Demo trace score', 'डेमो ट्रेस स्कोर', 'डेमो ट्रेस स्कोअर');
  String get demoTraceDescription => _text(
    'Presentation-only demo metrics. These values never change triage.',
    'केवल प्रस्तुति के डेमो मेट्रिक्स। ये मान ट्रायेज नहीं बदलते।',
    'फक्त सादरीकरणासाठी डेमो मेट्रिक्स. या मूल्यांमुळे ट्रायेज बदलत नाही.',
  );
  String get traceability =>
      _text('Traceability', 'ट्रेसबिलिटी', 'ट्रेसबिलिटी');
  String get dataCompleteness =>
      _text('Data completeness', 'डेटा पूर्णता', 'डेटा पूर्णता');
  String get ruleEvidenceLinked => _text(
    'Rule evidence linked',
    'जुड़े हुए नियम सबूत',
    'जोडलेला नियम पुरावा',
  );
  String get offlinePathReady =>
      _text('Offline path ready', 'ऑफलाइन पथ तैयार', 'ऑफलाइन मार्ग तयार');
  String get careWithConfidence => _text(
    'CARE WITH CONFIDENCE',
    'विश्वास के साथ देखभाल',
    'विश्वासाने काळजी',
  );
  String get checkChildStepByStep => _text(
    'Check a child\nstep by step',
    'बच्चे की जाँच\nएक-एक कदम',
    'मुलाची तपासणी\nटप्प्याटप्प्याने',
  );
  String get voiceInYourLanguage => _text(
    'VOICE IN YOUR LANGUAGE',
    'अपनी भाषा में आवाज़',
    'तुमच्या भाषेत आवाज',
  );
  String get readyWithoutInternet => _text(
    'READY WITHOUT INTERNET',
    'इंटरनेट के बिना तैयार',
    'इंटरनेटशिवाय तयार',
  );
  String get saveCaseLocally => _text(
    'Save the case\nlocally',
    'मामला\nस्थानीय रूप से सेव करें',
    'केस\nस्थानिकरित्या जतन करा',
  );
  String get caseSummaries =>
      _text('Case summaries', 'मामलों का सारांश', 'केस सारांश');
  String get caseSummariesSubtitle => _text(
    'Tap a case to open the complete triage result and referral note.',
    'पूरा ट्रायेज नतीजा और रेफरल नोट खोलने के लिए मामला चुनें।',
    'पूर्ण ट्रायेज निकाल आणि रेफरल सूचना उघडण्यासाठी केस निवडा।',
  );
  String get savedWork =>
      _text('Your saved work', 'आपका सुरक्षित काम', 'तुमच्या जतन नोंदी');
  String get savedWorkDescription => _text(
    'All summaries remain available offline on this device.',
    'सभी सारांश इस डिवाइस पर ऑफलाइन उपलब्ध हैं।',
    'सर्व सारांश या उपकरणावर ऑफलाइन उपलब्ध आहेत।',
  );
  String get savedCount => _text('Saved', 'सुरक्षित', 'जतन');
  String get reviewCount => _text('Review', 'जाँच', 'पाहणे');
  String get routineCount => _text('Routine', 'नियमित', 'नियमित');
  String get openFullSummary => _text(
    'Open full summary →',
    'पूरा सारांश खोलें →',
    'पूर्ण सारांश उघडा →',
  );
  String get noSavedCases => _text(
    'No saved cases yet',
    'अभी कोई मामला सुरक्षित नहीं',
    'अजून केस जतन केलेल्या नाहीत',
  );
  String get noSavedCasesSubtitle => _text(
    'Completed check-ups stay on this device and their summaries will appear here.',
    'पूरी हुई जाँच इस डिवाइस पर रहेगी और उसका सारांश यहाँ दिखेगा।',
    'पूर्ण झालेल्या तपासण्या या उपकरणावर राहतील आणि त्यांचा सारांश येथे दिसेल।',
  );
  String get allScreens => _text('All screens', 'सभी स्क्रीन', 'सर्व स्क्रीन');
  String get allScreensSubtitle => _text(
    'Open any page directly. For a real assessment, use New check-up and follow the guided order.',
    'किसी भी पेज को सीधे खोलें। वास्तविक जाँच के लिए नई जाँच शुरू करें।',
    'कोणतेही पान थेट उघडा. प्रत्यक्ष तपासणीसाठी नवीन तपासणी सुरू करा।',
  );
  String get screenNewPatientSubtitle => _text(
    'Select an existing child or create a new patient',
    'मौजूदा बच्चे को चुनें या नया मरीज बनाएँ',
    'आधीचे मूल निवडा किंवा नवीन रुग्ण तयार करा',
  );
  String get screenBasicInfoSubtitle => _text(
    'Enter name, age, and sex',
    'नाम, उम्र और लिंग दर्ज करें',
    'नाव, वय आणि लिंग भरा',
  );
  String get screenDangerSubtitle => _text(
    'One guided Yes / No / Unknown question at a time',
    'एक बार में एक हाँ / नहीं / पता नहीं प्रश्न',
    'एका वेळी एक होय / नाही / माहीत नाही प्रश्न',
  );
  String get screenVitalsSubtitle => _text(
    'Temperature, respiratory rate, and MUAC',
    'तापमान, साँसों की दर और MUAC',
    'तापमान, श्वासांची गती आणि MUAC',
  );
  String get screenVoiceSubtitle => _text(
    'Record a Hindi or Marathi voice note',
    'हिंदी या मराठी आवाज़ नोट रिकॉर्ड करें',
    'हिंदी किंवा मराठी आवाज नोंदवा',
  );
  String get screenHumanGateSubtitle => _text(
    'Review and confirm all collected information',
    'सारी जानकारी जाँचें और पुष्टि करें',
    'सर्व माहिती तपासा आणि निश्चित करा',
  );
  String get screenResultSubtitle => _text(
    'Example saved result screen',
    'सैंपल सेव नतीजा स्क्रीन',
    'नमुना जतन निकाल स्क्रीन',
  );
  String get screenHistorySubtitle => _text(
    'View locally saved cases',
    'स्थानीय रूप से सुरक्षित मामले देखें',
    'स्थानिकरित्या जतन केस पाहा',
  );
  String get demoChild => _text('Demo child', 'डेमो बच्चा', 'डेमो मूल');
  String get demoResultForReview => _text(
    'Demo result for screen review.',
    'स्क्रीन की समीक्षा के लिए डेमो परिणाम।',
    'स्क्रीन तपासणीसाठी डेमो निकाल.',
  );
  String get demoNoDangerSign => _text(
    'No danger sign was selected in this screen preview.',
    'इस स्क्रीन पूर्वावलोकन में कोई खतरे का संकेत नहीं चुना गया।',
    'या स्क्रीन पूर्वावलोकनात धोक्याचे कोणतेही चिन्ह निवडलेले नाही.',
  );
  String get demoRoutineObservation => _text(
    'Routine: continue observation and return if the child worsens.',
    'सामान्य: निगरानी जारी रखें और बच्चा बिगड़े तो वापस आएँ।',
    'नियमित: निरीक्षण सुरू ठेवा आणि मूल बिघडल्यास परत या.',
  );
  String get language => _text('Language', 'भाषा', 'भाषा');
  String get searchLanguages =>
      _text('Search languages', 'भाषाएँ खोजें', 'भाषा शोधा');
  String get chooseLanguage =>
      _text('Choose language', 'भाषा चुनें', 'भाषा निवडा');
  String get noLanguagesFound =>
      _text('No languages found', 'कोई भाषा नहीं मिली', 'भाषा सापडली नाही');
  String get englishName => _text('English', 'अंग्रेज़ी', 'इंग्रजी');
  String get nativeName => _text('Native name', 'स्थानीय नाम', 'स्थानिक नाव');
  String get sexFemale => _text('Girl', 'लड़की', 'मुलगी');
  String get sexMale => _text('Boy', 'लड़का', 'मुलगा');
  String get sexUnknown => _text('Unknown', 'पता नहीं', 'माहीत नाही');
  String get answerYes => _text('Yes', 'हाँ', 'होय');
  String get answerNo => _text('No', 'नहीं', 'नाही');
  String get answerUnknown => _text('Unknown', 'पता नहीं', 'माहीत नाही');
  String stepOf({required int current, required int total}) => _format(
    _text(
      'Step {current} of {total}',
      'चरण {current} / {total}',
      'टप्पा {current} / {total}',
    ),
    {'current': current, 'total': total},
  );
  String ageMonthsValue(int age) => _format(
    _text('{age} months', '{age} महीने', '{age} महिने'),
    {'age': age},
  );
  String confidenceValue(int percent) => _format(
    _text('confidence {percent}%', 'विश्वास {percent}%', 'विश्वास {percent}%'),
    {'percent': percent},
  );
  String yearsMonthsValue(int years, int months) => _format(
    _text(
      '{years} y {months} m',
      '{years} वर्ष {months} माह',
      '{years} वर्षे {months} महिने',
    ),
    {'years': years, 'months': months},
  );
  String yearsValue(int years) => _format(
    _text('{years} years', '{years} वर्ष', '{years} वर्षे'),
    {'years': years},
  );
  String dateValue(String date) =>
      _format(_text('{date}', '{date}', '{date}'), {'date': date});
  String appVersionOffline(String version) => _format(
    _text(
      'Setu {version} · Works offline',
      'सेतु {version} · ऑफलाइन काम करता है',
      'सेतू {version} · ऑफलाइन चालते',
    ),
    {'version': version},
  );
  String get disclaimer => _text(
    'Clinical decision-support and triage aid. Not a diagnosis. Does not replace a doctor or emergency care.',
    'क्लिनिकल निर्णय-सहायता और ट्रायेज साधन। यह निदान नहीं है। डॉक्टर या आपातकालीन देखभाल का विकल्प नहीं है।',
    'क्लिनिकल निर्णय-सहाय्य आणि ट्रायेज साधन. हे निदान नाही. डॉक्टर किंवा आपत्कालीन सेवांचा पर्याय नाही.',
  );
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales.any(
    (item) => item.languageCode == locale.languageCode,
  );

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
