// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Setu';

  @override
  String get appTagline => 'Offline care companion';

  @override
  String get home => 'Home';

  @override
  String get history => 'History';

  @override
  String get menu => 'Menu';

  @override
  String get notifications => 'Notifications';

  @override
  String get offlineReady => 'Offline ready';

  @override
  String get offline => 'Offline';

  @override
  String get noNotifications => 'No new local notifications';

  @override
  String get offlineMode => 'Offline mode';

  @override
  String get offlineModeDescription =>
      'Assessment, voice recording, triage, and saved cases work on this device without internet.';

  @override
  String get futureSync =>
      'Future sync will happen only when connectivity returns.';

  @override
  String get greeting => 'Hello, ASHA साथी';

  @override
  String get worksOffline => 'Works offline';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get quickActionsSubtitle => 'Your most important work in one tap';

  @override
  String get assessmentTools => 'Assessment tools';

  @override
  String get assessmentToolsSubtitle =>
      'Clear guidance and human confirmation at every step';

  @override
  String get guidedDangerSigns => 'Guided danger signs';

  @override
  String get guidedDangerSignsSubtitle =>
      'One Yes / No / Unknown question at a time';

  @override
  String get vitals => 'Vitals';

  @override
  String get vitalsSubtitle => 'Temperature, respiratory rate, and MUAC';

  @override
  String get humanGate => 'Human Gate';

  @override
  String get humanGateSubtitle => 'Review every field before the result';

  @override
  String get recentCases => 'Recent cases';

  @override
  String get recentCasesSubtitle => 'Safely saved on your device';

  @override
  String get viewAll => 'View all';

  @override
  String get savedCaseEmpty =>
      'Saved case summaries will appear here after your first check-up.';

  @override
  String get newCheckup => 'New check-up';

  @override
  String get voiceNote => 'Voice note';

  @override
  String get savedCases => 'Saved cases';

  @override
  String get couldNotOpenSavedCases => 'Could not open saved cases';

  @override
  String get allPages => 'All pages';

  @override
  String get newPatient => 'New patient';

  @override
  String get newPatientSubtitle => 'Select a child or create a new patient';

  @override
  String get ageBasicInfo => 'Age & basic info';

  @override
  String get dangerSigns => 'Danger signs';

  @override
  String get voiceRecording => 'Voice recording';

  @override
  String get triageResult => 'Triage result';

  @override
  String get whoChecking => 'Who are you checking?';

  @override
  String get whoCheckingSubtitle => 'Who is today\'s check-up for?';

  @override
  String get addNewPatient => 'Add new patient';

  @override
  String get savedPatients => 'Saved patients';

  @override
  String get noSavedPatients => 'No saved patients yet.';

  @override
  String get selectPatient => 'Select patient';

  @override
  String get tellAboutChild => 'Tell us about the child';

  @override
  String get childName => 'Child name';

  @override
  String get ageInMonths => 'Age in months';

  @override
  String get starterScope => 'Starter scope: 2 to 59 months';

  @override
  String get sex => 'Sex';

  @override
  String get enterName => 'Enter a name';

  @override
  String get enterAge => 'Enter age in months';

  @override
  String get ageRange => 'Age must be between 2 and 59 months';

  @override
  String get nextQuestions => 'Next: questions';

  @override
  String get askCaregiver =>
      'Ask the caregiver, observe the child, then choose one answer.';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get unknown => 'Unknown';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get measureVitals => 'Measure and enter vitals';

  @override
  String get measureVitalsSubtitle => 'Enter measurements carefully';

  @override
  String get temperature => 'Temperature';

  @override
  String get leaveBlank => 'Leave blank if not measured';

  @override
  String get respiratoryRate => 'Respiratory rate';

  @override
  String get countBreaths => 'Count breaths for 60 seconds.';

  @override
  String get notRecorded => 'Not recorded yet';

  @override
  String get breathsMinute => 'breaths / minute';

  @override
  String get muac => 'MUAC';

  @override
  String get optionalNutrition => 'Optional nutrition screening measure';

  @override
  String get nextVoice => 'Next: voice note';

  @override
  String get speakSymptoms => 'Speak the symptoms';

  @override
  String get speakSymptomsSubtitle => 'Speak symptoms in Hindi or Marathi';

  @override
  String get mockTranscription =>
      'This starter uses mock transcription. The saved WAV file is ready for an offline ONNX model.';

  @override
  String get voiceLanguage => 'Voice language';

  @override
  String get hindi => 'Hindi';

  @override
  String get marathi => 'Marathi';

  @override
  String get microphonePermissionNeeded => 'Microphone permission needed';

  @override
  String get microphonePermissionDescription =>
      'Please allow microphone access in Settings to record a voice note.';

  @override
  String get cancel => 'Cancel';

  @override
  String get openSettings => 'Open settings';

  @override
  String get microphoneDenied => 'Microphone permission was not granted.';

  @override
  String get tapToStop => 'Tap to stop';

  @override
  String get tapToRecord => 'Tap to record';

  @override
  String get cancelRecording => 'Cancel recording';

  @override
  String get processingVoice => 'Processing voice…';

  @override
  String get continueReview => 'Continue to review';

  @override
  String get skipVoice => 'Skip voice note';

  @override
  String get confirmDetails => 'Confirm details';

  @override
  String get moreInformationNeeded => 'More information needed';

  @override
  String get blockingQuestions =>
      'Please answer these fields before a safe band can be shown:';

  @override
  String get editDetails => 'Edit details';

  @override
  String get humanGateDescription =>
      'Voice and manual inputs are drafts until you confirm them.';

  @override
  String get guidedAnswers => 'Guided answers';

  @override
  String get voiceTranscript => 'Voice transcript';

  @override
  String get noVoiceNote => 'No voice note added.';

  @override
  String get processingOffline => 'Processing offline…';

  @override
  String get freeTextSymptoms => 'Free text symptoms';

  @override
  String get respiratoryRatePerMinute => 'Respiratory rate / min';

  @override
  String get confirmAndContinue => 'Confirm and continue';

  @override
  String get whyFlag => 'Why this flag?';

  @override
  String get referralNote => 'Referral note';

  @override
  String get savedOffline => 'Saved offline';

  @override
  String get caseStored =>
      'This case is stored on this device. It is ready for a future sync outbox.';

  @override
  String get savingLocally => 'Saving locally…';

  @override
  String get ruleset => 'Ruleset';

  @override
  String get done => 'Done';

  @override
  String get caseSummaries => 'Case summaries';

  @override
  String get caseSummariesSubtitle =>
      'Tap a case to open the complete triage result and referral note.';

  @override
  String get savedWork => 'Your saved work';

  @override
  String get savedWorkDescription =>
      'All summaries remain available offline on this device.';

  @override
  String get savedCount => 'Saved';

  @override
  String get reviewCount => 'Review';

  @override
  String get routineCount => 'Routine';

  @override
  String get openFullSummary => 'Open full summary →';

  @override
  String get noSavedCases => 'No saved cases yet';

  @override
  String get noSavedCasesSubtitle =>
      'Completed check-ups stay on this device and their summaries will appear here.';

  @override
  String get allScreens => 'All screens';

  @override
  String get allScreensSubtitle =>
      'Open any page directly. For a real assessment, use New check-up and follow the guided order.';

  @override
  String get screenNewPatientSubtitle =>
      'Select an existing child or create a new patient';

  @override
  String get screenBasicInfoSubtitle => 'Enter name, age, and sex';

  @override
  String get screenDangerSubtitle =>
      'One guided Yes / No / Unknown question at a time';

  @override
  String get screenVitalsSubtitle => 'Temperature, respiratory rate, and MUAC';

  @override
  String get screenVoiceSubtitle => 'Record a Hindi or Marathi voice note';

  @override
  String get screenHumanGateSubtitle =>
      'Review and confirm all collected information';

  @override
  String get screenResultSubtitle => 'Example saved result screen';

  @override
  String get screenHistorySubtitle => 'View locally saved cases';

  @override
  String get demoChild => 'Demo child';

  @override
  String get demoResultForReview => 'Demo result for screen review.';

  @override
  String get demoNoDangerSign =>
      'No danger sign was selected in this screen preview.';

  @override
  String get demoRoutineObservation =>
      'Routine: continue observation and return if the child worsens.';

  @override
  String get dangerDrinkQuestion => 'Can the child drink or breastfeed?';

  @override
  String get dangerVomitsQuestion => 'Does the child vomit everything?';

  @override
  String get dangerConvulsionsQuestion => 'Has the child had convulsions?';

  @override
  String get dangerConvulsingNowQuestion => 'Is the child convulsing now?';

  @override
  String get dangerLethargicQuestion =>
      'Is the child very sleepy or difficult to wake?';

  @override
  String get dangerChestQuestion => 'Does the chest pull in while breathing?';

  @override
  String get dangerStridorQuestion =>
      'Is there a harsh sound when the child is calm?';

  @override
  String get dangerDiarrhoeaQuestion => 'Does the child have diarrhoea?';

  @override
  String get careWithConfidence => 'CARE WITH CONFIDENCE';

  @override
  String get checkChildStepByStep => 'Check a child\nstep by step';

  @override
  String get voiceInYourLanguage => 'VOICE IN YOUR LANGUAGE';

  @override
  String get readyWithoutInternet => 'READY WITHOUT INTERNET';

  @override
  String get saveCaseLocally => 'Save the case\nlocally';

  @override
  String get language => 'Language';

  @override
  String get searchLanguages => 'Search languages';

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get noLanguagesFound => 'No languages found';

  @override
  String get englishName => 'English';

  @override
  String get nativeName => 'Native name';

  @override
  String get sexFemale => 'Girl';

  @override
  String get sexMale => 'Boy';

  @override
  String get sexUnknown => 'Unknown';

  @override
  String get answerYes => 'Yes';

  @override
  String get answerNo => 'No';

  @override
  String get answerUnknown => 'Unknown';

  @override
  String get flagRed => 'RED / Urgent referral';

  @override
  String get flagYellow => 'YELLOW / Prompt PHC';

  @override
  String get flagGreen => 'GREEN / Routine care';

  @override
  String get flagNeedsMoreInfo => 'CHECK / More information';

  @override
  String get flagOutOfScope => 'CHECK / Contact PHC';

  @override
  String stepOf(Object current, Object total) {
    return 'Step $current of $total';
  }

  @override
  String ageMonthsValue(Object age) {
    return '$age months';
  }

  @override
  String confidenceValue(Object percent) {
    return 'confidence $percent%';
  }

  @override
  String yearsMonthsValue(Object months, Object years) {
    return '$years y $months m';
  }

  @override
  String yearsValue(Object years) {
    return '$years years';
  }

  @override
  String dateValue(Object date) {
    return '$date';
  }

  @override
  String appVersionOffline(Object version) {
    return 'Setu $version · Works offline';
  }

  @override
  String get dangerQuestionHint => 'IMCI danger-sign question';

  @override
  String get saveEdits => 'Save edits';

  @override
  String get demoTraceScore => 'Demo trace score';

  @override
  String get demoTraceDescription =>
      'Presentation-only demo metrics. These values never change triage.';

  @override
  String get traceability => 'Traceability';

  @override
  String get dataCompleteness => 'Data completeness';

  @override
  String get ruleEvidenceLinked => 'Rule evidence linked';

  @override
  String get offlinePathReady => 'Offline path ready';

  @override
  String get disclaimer =>
      'Clinical decision-support and triage aid. Not a diagnosis. Does not replace a doctor or emergency care.';

  @override
  String get qCough => 'Does the child have a cough or difficulty breathing?';

  @override
  String get qFever => 'Does the child have fever, or has the body felt hot?';

  @override
  String get qGrunting =>
      'When the child breathes OUT, do you hear a short grunting sound?';

  @override
  String get qNasalFlaring =>
      'When the child breathes IN, do the sides of the nose widen?';

  @override
  String get qSevereDistress =>
      'Is the child struggling so hard to breathe that they cannot feed or speak?';

  @override
  String get qObservedLethargic =>
      'Is the child unusually sleepy, or hard to wake even when you call?';

  @override
  String get qSunkenEyes =>
      'Do the child’s eyes look sunken compared with usual?';

  @override
  String get qStiffNeck =>
      'When you gently bend the neck forward, is it stiff or does the child resist?';

  @override
  String get qOedema =>
      'Press the top of BOTH feet for 3 seconds. Does a dent stay in the skin?';

  @override
  String get qWasting =>
      'Are the ribs and shoulder bones clearly visible, with very little muscle?';

  @override
  String get qSkinPinch =>
      'Pinch the skin of the abdomen and release. How fast does it go back?';

  @override
  String get skinPinchNormal => 'Goes back immediately';

  @override
  String get skinPinchSlow => 'Goes back slowly (under 2 seconds)';

  @override
  String get skinPinchVerySlow => 'Goes back very slowly (over 2 seconds)';

  @override
  String get qDrinking => 'Offer the child water. How does the child drink?';

  @override
  String get drinkingNormal => 'Drinks normally';

  @override
  String get drinkingEager => 'Drinks eagerly, seems very thirsty';

  @override
  String get drinkingPoor => 'Drinks poorly or is unable to drink';

  @override
  String get qTemperature => 'Measure the temperature (°C, axillary)';

  @override
  String get qRespiratoryRate => 'Count the breaths for a full 60 seconds';

  @override
  String get qMuac => 'Measure mid-upper arm circumference (mm)';

  @override
  String get cannotCheck => 'Cannot check';

  @override
  String get cannotCheckHint =>
      'Marking this raises the risk level to at least YELLOW and tells the doctor it was not measured.';

  @override
  String questionProgress(int current, int total) {
    return 'Question $current of $total';
  }

  @override
  String get outOfScopeBody =>
      'This tool covers children from 2 months up to 5 years. For this child, contact the PHC for advice.';

  @override
  String get whyThisBand => 'Why this result';

  @override
  String get whatToDoNext => 'What to do next';

  @override
  String get notCheckedLabel => 'Not checked';

  @override
  String get escalateTitle => 'I am worried about this child';

  @override
  String get escalateHint =>
      'This raises the result to RED. It can never be lowered.';

  @override
  String get escalateAction => 'Raise to RED';

  @override
  String get escalateNoteLabel => 'What worries you? (optional)';

  @override
  String pendingToSync(int count) {
    return '$count pending';
  }

  @override
  String get answerRecorded => 'Answer recorded';

  @override
  String get enterValue => 'Enter the value';

  @override
  String get valueOutOfRange => 'That value looks out of range — please check';

  @override
  String get finishAndSave => 'Finish and save';

  @override
  String get assessmentSavedOffline =>
      'Saved on this phone. It will sync when there is a network.';

  @override
  String get tryAgain => 'Count again';

  @override
  String get syncAllSynced => 'All synced';

  @override
  String syncRunning(int done, int total) {
    return 'Syncing $done of $total…';
  }

  @override
  String syncNeedsAttention(int count) {
    return '$count need attention';
  }

  @override
  String get syncRetryNow => 'Retry now';

  @override
  String get syncStatusTitle => 'Sync status';

  @override
  String get syncQueueEmpty => 'Nothing waiting to sync.';

  @override
  String get syncItemPending => 'Waiting for network';

  @override
  String get syncItemInFlight => 'Sending…';

  @override
  String get syncItemSent => 'Sent';

  @override
  String get syncItemFailed => 'Could not send — needs attention';

  @override
  String syncAttempts(int count) {
    return '$count attempts';
  }

  @override
  String get village => 'Village';

  @override
  String get signInTitle => 'Connect to PHC';

  @override
  String get signInSubtitle =>
      'Only needed to send saved cases to the doctor. Assessments work without it.';

  @override
  String get serverUrl => 'PHC server address';

  @override
  String get workerCode => 'Worker code';

  @override
  String get password => 'Password';

  @override
  String get signInAction => 'Sign in';

  @override
  String get signOutAction => 'Sign out';

  @override
  String signedInAs(String name) {
    return 'Signed in as $name';
  }

  @override
  String get signInInvalid => 'Worker code or password is incorrect.';

  @override
  String get signInRateLimited => 'Too many attempts. Try again in 15 minutes.';

  @override
  String get signInRevoked =>
      'This device has been blocked. Contact your supervisor.';

  @override
  String get signInUnreachable =>
      'Could not reach the server. Cases stay saved on this phone.';

  @override
  String get signInServerError => 'The server had a problem. Try again later.';

  @override
  String get notConnected => 'Not connected to a server';

  @override
  String get enterServerUrl => 'Enter the server address';

  @override
  String get enterWorkerCode => 'Enter your worker code';

  @override
  String get enterPassword => 'Enter your password';

  @override
  String get ticketTitle => 'Referral ticket';

  @override
  String get ticketSubtitle =>
      'Show this at the PHC. It works without internet.';

  @override
  String get ticketCode => 'Ticket code';

  @override
  String get ticketScanHint =>
      'The PHC can scan this code, or type the ticket code above.';

  @override
  String ticketIssuedAt(String when) {
    return 'Issued $when';
  }

  @override
  String get ticketShare => 'Share ticket';

  @override
  String get ticketDone => 'Done';

  @override
  String get ticketNoIdentity => 'The code carries no name or phone number.';

  @override
  String get abhaOptional => 'ABHA number or address (optional)';

  @override
  String get abhaConsent => 'The caregiver agrees to record this ABHA id';

  @override
  String get abhaConsentRequired =>
      'Record consent before saving an ABHA id, or clear the field.';

  @override
  String get abhaLooksLikeAadhaar =>
      'That looks like an Aadhaar number. Setu never stores Aadhaar.';

  @override
  String get abhaInvalid =>
      'Enter a 14-digit ABHA number or an address like name@abdm.';

  @override
  String get confirmChildTitle => 'Is this the right child?';

  @override
  String get confirmChildSubtitle =>
      'Check with the caregiver before starting.';

  @override
  String get confirmYes => 'Yes, start check-up';

  @override
  String get confirmNo => 'No, choose another';

  @override
  String get searchPatients => 'Search by name, code or village';

  @override
  String get noMatches => 'No patients match that search.';

  @override
  String get photoPlaceholder => 'No photo';

  @override
  String get scanTicketTitle => 'Find a ticket';

  @override
  String get scanTicketSubtitle =>
      'Scan the QR, or type the code from the paper.';

  @override
  String get scanEnterCode => 'Ticket code';

  @override
  String get scanFind => 'Find';

  @override
  String get scanInvalidCode => 'That code is not valid. Check the characters.';

  @override
  String get scanNotFound => 'No ticket with that code on this phone.';

  @override
  String get scanNotSetuCode => 'That is not a Setu ticket.';

  @override
  String get scanCameraUnavailable =>
      'Camera unavailable — type the code instead.';
}
