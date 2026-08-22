import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';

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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Setu'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Offline care companion'**
  String get appTagline;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @offlineReady.
  ///
  /// In en, this message translates to:
  /// **'Offline ready'**
  String get offlineReady;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No new local notifications'**
  String get noNotifications;

  /// No description provided for @offlineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline mode'**
  String get offlineMode;

  /// No description provided for @offlineModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Assessment, voice recording, triage, and saved cases work on this device without internet.'**
  String get offlineModeDescription;

  /// No description provided for @futureSync.
  ///
  /// In en, this message translates to:
  /// **'Future sync will happen only when connectivity returns.'**
  String get futureSync;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, ASHA साथी'**
  String get greeting;

  /// No description provided for @worksOffline.
  ///
  /// In en, this message translates to:
  /// **'Works offline'**
  String get worksOffline;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get quickActions;

  /// No description provided for @quickActionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your most important work in one tap'**
  String get quickActionsSubtitle;

  /// No description provided for @assessmentTools.
  ///
  /// In en, this message translates to:
  /// **'Assessment tools'**
  String get assessmentTools;

  /// No description provided for @assessmentToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clear guidance and human confirmation at every step'**
  String get assessmentToolsSubtitle;

  /// No description provided for @guidedDangerSigns.
  ///
  /// In en, this message translates to:
  /// **'Guided danger signs'**
  String get guidedDangerSigns;

  /// No description provided for @guidedDangerSignsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One Yes / No / Unknown question at a time'**
  String get guidedDangerSignsSubtitle;

  /// No description provided for @vitals.
  ///
  /// In en, this message translates to:
  /// **'Vitals'**
  String get vitals;

  /// No description provided for @vitalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Temperature, respiratory rate, and MUAC'**
  String get vitalsSubtitle;

  /// No description provided for @humanGate.
  ///
  /// In en, this message translates to:
  /// **'Human Gate'**
  String get humanGate;

  /// No description provided for @humanGateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review every field before the result'**
  String get humanGateSubtitle;

  /// No description provided for @recentCases.
  ///
  /// In en, this message translates to:
  /// **'Recent cases'**
  String get recentCases;

  /// No description provided for @recentCasesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Safely saved on your device'**
  String get recentCasesSubtitle;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @savedCaseEmpty.
  ///
  /// In en, this message translates to:
  /// **'Saved case summaries will appear here after your first check-up.'**
  String get savedCaseEmpty;

  /// No description provided for @newCheckup.
  ///
  /// In en, this message translates to:
  /// **'New check-up'**
  String get newCheckup;

  /// No description provided for @voiceNote.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get voiceNote;

  /// No description provided for @savedCases.
  ///
  /// In en, this message translates to:
  /// **'Saved cases'**
  String get savedCases;

  /// No description provided for @couldNotOpenSavedCases.
  ///
  /// In en, this message translates to:
  /// **'Could not open saved cases'**
  String get couldNotOpenSavedCases;

  /// No description provided for @allPages.
  ///
  /// In en, this message translates to:
  /// **'All pages'**
  String get allPages;

  /// No description provided for @newPatient.
  ///
  /// In en, this message translates to:
  /// **'New patient'**
  String get newPatient;

  /// No description provided for @newPatientSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select a child or create a new patient'**
  String get newPatientSubtitle;

  /// No description provided for @ageBasicInfo.
  ///
  /// In en, this message translates to:
  /// **'Age & basic info'**
  String get ageBasicInfo;

  /// No description provided for @dangerSigns.
  ///
  /// In en, this message translates to:
  /// **'Danger signs'**
  String get dangerSigns;

  /// No description provided for @voiceRecording.
  ///
  /// In en, this message translates to:
  /// **'Voice recording'**
  String get voiceRecording;

  /// No description provided for @triageResult.
  ///
  /// In en, this message translates to:
  /// **'Triage result'**
  String get triageResult;

  /// No description provided for @whoChecking.
  ///
  /// In en, this message translates to:
  /// **'Who are you checking?'**
  String get whoChecking;

  /// No description provided for @whoCheckingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Who is today\'s check-up for?'**
  String get whoCheckingSubtitle;

  /// No description provided for @addNewPatient.
  ///
  /// In en, this message translates to:
  /// **'Add new patient'**
  String get addNewPatient;

  /// No description provided for @savedPatients.
  ///
  /// In en, this message translates to:
  /// **'Saved patients'**
  String get savedPatients;

  /// No description provided for @noSavedPatients.
  ///
  /// In en, this message translates to:
  /// **'No saved patients yet.'**
  String get noSavedPatients;

  /// No description provided for @selectPatient.
  ///
  /// In en, this message translates to:
  /// **'Select patient'**
  String get selectPatient;

  /// No description provided for @tellAboutChild.
  ///
  /// In en, this message translates to:
  /// **'Tell us about the child'**
  String get tellAboutChild;

  /// No description provided for @childName.
  ///
  /// In en, this message translates to:
  /// **'Child name'**
  String get childName;

  /// No description provided for @ageInMonths.
  ///
  /// In en, this message translates to:
  /// **'Age in months'**
  String get ageInMonths;

  /// No description provided for @starterScope.
  ///
  /// In en, this message translates to:
  /// **'Starter scope: 2 to 59 months'**
  String get starterScope;

  /// No description provided for @sex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get sex;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get enterName;

  /// No description provided for @enterAge.
  ///
  /// In en, this message translates to:
  /// **'Enter age in months'**
  String get enterAge;

  /// No description provided for @ageRange.
  ///
  /// In en, this message translates to:
  /// **'Age must be between 2 and 59 months'**
  String get ageRange;

  /// No description provided for @nextQuestions.
  ///
  /// In en, this message translates to:
  /// **'Next: questions'**
  String get nextQuestions;

  /// No description provided for @askCaregiver.
  ///
  /// In en, this message translates to:
  /// **'Ask the caregiver, observe the child, then choose one answer.'**
  String get askCaregiver;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @measureVitals.
  ///
  /// In en, this message translates to:
  /// **'Measure and enter vitals'**
  String get measureVitals;

  /// No description provided for @measureVitalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter measurements carefully'**
  String get measureVitalsSubtitle;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperature;

  /// No description provided for @leaveBlank.
  ///
  /// In en, this message translates to:
  /// **'Leave blank if not measured'**
  String get leaveBlank;

  /// No description provided for @respiratoryRate.
  ///
  /// In en, this message translates to:
  /// **'Respiratory rate'**
  String get respiratoryRate;

  /// No description provided for @countBreaths.
  ///
  /// In en, this message translates to:
  /// **'Count breaths for 60 seconds.'**
  String get countBreaths;

  /// No description provided for @notRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded yet'**
  String get notRecorded;

  /// No description provided for @breathsMinute.
  ///
  /// In en, this message translates to:
  /// **'breaths / minute'**
  String get breathsMinute;

  /// No description provided for @muac.
  ///
  /// In en, this message translates to:
  /// **'MUAC'**
  String get muac;

  /// No description provided for @optionalNutrition.
  ///
  /// In en, this message translates to:
  /// **'Optional nutrition screening measure'**
  String get optionalNutrition;

  /// No description provided for @nextVoice.
  ///
  /// In en, this message translates to:
  /// **'Next: voice note'**
  String get nextVoice;

  /// No description provided for @speakSymptoms.
  ///
  /// In en, this message translates to:
  /// **'Speak the symptoms'**
  String get speakSymptoms;

  /// No description provided for @speakSymptomsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Speak symptoms in Hindi or Marathi'**
  String get speakSymptomsSubtitle;

  /// No description provided for @mockTranscription.
  ///
  /// In en, this message translates to:
  /// **'This starter uses mock transcription. The saved WAV file is ready for an offline ONNX model.'**
  String get mockTranscription;

  /// No description provided for @voiceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Voice language'**
  String get voiceLanguage;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get hindi;

  /// No description provided for @marathi.
  ///
  /// In en, this message translates to:
  /// **'Marathi'**
  String get marathi;

  /// No description provided for @microphonePermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission needed'**
  String get microphonePermissionNeeded;

  /// No description provided for @microphonePermissionDescription.
  ///
  /// In en, this message translates to:
  /// **'Please allow microphone access in Settings to record a voice note.'**
  String get microphonePermissionDescription;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @microphoneDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission was not granted.'**
  String get microphoneDenied;

  /// No description provided for @tapToStop.
  ///
  /// In en, this message translates to:
  /// **'Tap to stop'**
  String get tapToStop;

  /// No description provided for @tapToRecord.
  ///
  /// In en, this message translates to:
  /// **'Tap to record'**
  String get tapToRecord;

  /// No description provided for @cancelRecording.
  ///
  /// In en, this message translates to:
  /// **'Cancel recording'**
  String get cancelRecording;

  /// No description provided for @processingVoice.
  ///
  /// In en, this message translates to:
  /// **'Processing voice…'**
  String get processingVoice;

  /// No description provided for @continueReview.
  ///
  /// In en, this message translates to:
  /// **'Continue to review'**
  String get continueReview;

  /// No description provided for @skipVoice.
  ///
  /// In en, this message translates to:
  /// **'Skip voice note'**
  String get skipVoice;

  /// No description provided for @confirmDetails.
  ///
  /// In en, this message translates to:
  /// **'Confirm details'**
  String get confirmDetails;

  /// No description provided for @moreInformationNeeded.
  ///
  /// In en, this message translates to:
  /// **'More information needed'**
  String get moreInformationNeeded;

  /// No description provided for @blockingQuestions.
  ///
  /// In en, this message translates to:
  /// **'Please answer these fields before a safe band can be shown:'**
  String get blockingQuestions;

  /// No description provided for @editDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get editDetails;

  /// No description provided for @humanGateDescription.
  ///
  /// In en, this message translates to:
  /// **'Voice and manual inputs are drafts until you confirm them.'**
  String get humanGateDescription;

  /// No description provided for @guidedAnswers.
  ///
  /// In en, this message translates to:
  /// **'Guided answers'**
  String get guidedAnswers;

  /// No description provided for @voiceTranscript.
  ///
  /// In en, this message translates to:
  /// **'Voice transcript'**
  String get voiceTranscript;

  /// No description provided for @noVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'No voice note added.'**
  String get noVoiceNote;

  /// No description provided for @processingOffline.
  ///
  /// In en, this message translates to:
  /// **'Processing offline…'**
  String get processingOffline;

  /// No description provided for @freeTextSymptoms.
  ///
  /// In en, this message translates to:
  /// **'Free text symptoms'**
  String get freeTextSymptoms;

  /// No description provided for @respiratoryRatePerMinute.
  ///
  /// In en, this message translates to:
  /// **'Respiratory rate / min'**
  String get respiratoryRatePerMinute;

  /// No description provided for @confirmAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Confirm and continue'**
  String get confirmAndContinue;

  /// No description provided for @whyFlag.
  ///
  /// In en, this message translates to:
  /// **'Why this flag?'**
  String get whyFlag;

  /// No description provided for @referralNote.
  ///
  /// In en, this message translates to:
  /// **'Referral note'**
  String get referralNote;

  /// No description provided for @savedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved offline'**
  String get savedOffline;

  /// No description provided for @caseStored.
  ///
  /// In en, this message translates to:
  /// **'This case is stored on this device. It is ready for a future sync outbox.'**
  String get caseStored;

  /// No description provided for @savingLocally.
  ///
  /// In en, this message translates to:
  /// **'Saving locally…'**
  String get savingLocally;

  /// No description provided for @ruleset.
  ///
  /// In en, this message translates to:
  /// **'Ruleset'**
  String get ruleset;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @caseSummaries.
  ///
  /// In en, this message translates to:
  /// **'Case summaries'**
  String get caseSummaries;

  /// No description provided for @caseSummariesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a case to open the complete triage result and referral note.'**
  String get caseSummariesSubtitle;

  /// No description provided for @savedWork.
  ///
  /// In en, this message translates to:
  /// **'Your saved work'**
  String get savedWork;

  /// No description provided for @savedWorkDescription.
  ///
  /// In en, this message translates to:
  /// **'All summaries remain available offline on this device.'**
  String get savedWorkDescription;

  /// No description provided for @savedCount.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedCount;

  /// No description provided for @reviewCount.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewCount;

  /// No description provided for @routineCount.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get routineCount;

  /// No description provided for @openFullSummary.
  ///
  /// In en, this message translates to:
  /// **'Open full summary →'**
  String get openFullSummary;

  /// No description provided for @noSavedCases.
  ///
  /// In en, this message translates to:
  /// **'No saved cases yet'**
  String get noSavedCases;

  /// No description provided for @noSavedCasesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Completed check-ups stay on this device and their summaries will appear here.'**
  String get noSavedCasesSubtitle;

  /// No description provided for @allScreens.
  ///
  /// In en, this message translates to:
  /// **'All screens'**
  String get allScreens;

  /// No description provided for @allScreensSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open any page directly. For a real assessment, use New check-up and follow the guided order.'**
  String get allScreensSubtitle;

  /// No description provided for @screenNewPatientSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select an existing child or create a new patient'**
  String get screenNewPatientSubtitle;

  /// No description provided for @screenBasicInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter name, age, and sex'**
  String get screenBasicInfoSubtitle;

  /// No description provided for @screenDangerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One guided Yes / No / Unknown question at a time'**
  String get screenDangerSubtitle;

  /// No description provided for @screenVitalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Temperature, respiratory rate, and MUAC'**
  String get screenVitalsSubtitle;

  /// No description provided for @screenVoiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record a Hindi or Marathi voice note'**
  String get screenVoiceSubtitle;

  /// No description provided for @screenHumanGateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review and confirm all collected information'**
  String get screenHumanGateSubtitle;

  /// No description provided for @screenResultSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Example saved result screen'**
  String get screenResultSubtitle;

  /// No description provided for @screenHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'View locally saved cases'**
  String get screenHistorySubtitle;

  /// No description provided for @demoChild.
  ///
  /// In en, this message translates to:
  /// **'Demo child'**
  String get demoChild;

  /// No description provided for @demoResultForReview.
  ///
  /// In en, this message translates to:
  /// **'Demo result for screen review.'**
  String get demoResultForReview;

  /// No description provided for @demoNoDangerSign.
  ///
  /// In en, this message translates to:
  /// **'No danger sign was selected in this screen preview.'**
  String get demoNoDangerSign;

  /// No description provided for @demoRoutineObservation.
  ///
  /// In en, this message translates to:
  /// **'Routine: continue observation and return if the child worsens.'**
  String get demoRoutineObservation;

  /// No description provided for @dangerDrinkQuestion.
  ///
  /// In en, this message translates to:
  /// **'Can the child drink or breastfeed?'**
  String get dangerDrinkQuestion;

  /// No description provided for @dangerVomitsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Does the child vomit everything?'**
  String get dangerVomitsQuestion;

  /// No description provided for @dangerConvulsionsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Has the child had convulsions?'**
  String get dangerConvulsionsQuestion;

  /// No description provided for @dangerConvulsingNowQuestion.
  ///
  /// In en, this message translates to:
  /// **'Is the child convulsing now?'**
  String get dangerConvulsingNowQuestion;

  /// No description provided for @dangerLethargicQuestion.
  ///
  /// In en, this message translates to:
  /// **'Is the child very sleepy or difficult to wake?'**
  String get dangerLethargicQuestion;

  /// No description provided for @dangerChestQuestion.
  ///
  /// In en, this message translates to:
  /// **'Does the chest pull in while breathing?'**
  String get dangerChestQuestion;

  /// No description provided for @dangerStridorQuestion.
  ///
  /// In en, this message translates to:
  /// **'Is there a harsh sound when the child is calm?'**
  String get dangerStridorQuestion;

  /// No description provided for @dangerDiarrhoeaQuestion.
  ///
  /// In en, this message translates to:
  /// **'Does the child have diarrhoea?'**
  String get dangerDiarrhoeaQuestion;

  /// No description provided for @careWithConfidence.
  ///
  /// In en, this message translates to:
  /// **'CARE WITH CONFIDENCE'**
  String get careWithConfidence;

  /// No description provided for @checkChildStepByStep.
  ///
  /// In en, this message translates to:
  /// **'Check a child\nstep by step'**
  String get checkChildStepByStep;

  /// No description provided for @voiceInYourLanguage.
  ///
  /// In en, this message translates to:
  /// **'VOICE IN YOUR LANGUAGE'**
  String get voiceInYourLanguage;

  /// No description provided for @readyWithoutInternet.
  ///
  /// In en, this message translates to:
  /// **'READY WITHOUT INTERNET'**
  String get readyWithoutInternet;

  /// No description provided for @saveCaseLocally.
  ///
  /// In en, this message translates to:
  /// **'Save the case\nlocally'**
  String get saveCaseLocally;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @searchLanguages.
  ///
  /// In en, this message translates to:
  /// **'Search languages'**
  String get searchLanguages;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @noLanguagesFound.
  ///
  /// In en, this message translates to:
  /// **'No languages found'**
  String get noLanguagesFound;

  /// No description provided for @englishName.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishName;

  /// No description provided for @nativeName.
  ///
  /// In en, this message translates to:
  /// **'Native name'**
  String get nativeName;

  /// No description provided for @sexFemale.
  ///
  /// In en, this message translates to:
  /// **'Girl'**
  String get sexFemale;

  /// No description provided for @sexMale.
  ///
  /// In en, this message translates to:
  /// **'Boy'**
  String get sexMale;

  /// No description provided for @sexUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get sexUnknown;

  /// No description provided for @answerYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get answerYes;

  /// No description provided for @answerNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get answerNo;

  /// No description provided for @answerUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get answerUnknown;

  /// No description provided for @flagRed.
  ///
  /// In en, this message translates to:
  /// **'RED / Urgent referral'**
  String get flagRed;

  /// No description provided for @flagYellow.
  ///
  /// In en, this message translates to:
  /// **'YELLOW / Prompt PHC'**
  String get flagYellow;

  /// No description provided for @flagGreen.
  ///
  /// In en, this message translates to:
  /// **'GREEN / Routine care'**
  String get flagGreen;

  /// No description provided for @flagNeedsMoreInfo.
  ///
  /// In en, this message translates to:
  /// **'CHECK / More information'**
  String get flagNeedsMoreInfo;

  /// No description provided for @flagOutOfScope.
  ///
  /// In en, this message translates to:
  /// **'CHECK / Contact PHC'**
  String get flagOutOfScope;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String stepOf(Object current, Object total);

  /// No description provided for @ageMonthsValue.
  ///
  /// In en, this message translates to:
  /// **'{age} months'**
  String ageMonthsValue(Object age);

  /// No description provided for @confidenceValue.
  ///
  /// In en, this message translates to:
  /// **'confidence {percent}%'**
  String confidenceValue(Object percent);

  /// No description provided for @yearsMonthsValue.
  ///
  /// In en, this message translates to:
  /// **'{years} y {months} m'**
  String yearsMonthsValue(Object months, Object years);

  /// No description provided for @yearsValue.
  ///
  /// In en, this message translates to:
  /// **'{years} years'**
  String yearsValue(Object years);

  /// No description provided for @dateValue.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String dateValue(Object date);

  /// No description provided for @appVersionOffline.
  ///
  /// In en, this message translates to:
  /// **'Setu {version} · Works offline'**
  String appVersionOffline(Object version);

  /// No description provided for @dangerQuestionHint.
  ///
  /// In en, this message translates to:
  /// **'IMCI danger-sign question'**
  String get dangerQuestionHint;

  /// No description provided for @saveEdits.
  ///
  /// In en, this message translates to:
  /// **'Save edits'**
  String get saveEdits;

  /// No description provided for @demoTraceScore.
  ///
  /// In en, this message translates to:
  /// **'Demo trace score'**
  String get demoTraceScore;

  /// No description provided for @demoTraceDescription.
  ///
  /// In en, this message translates to:
  /// **'Presentation-only demo metrics. These values never change triage.'**
  String get demoTraceDescription;

  /// No description provided for @traceability.
  ///
  /// In en, this message translates to:
  /// **'Traceability'**
  String get traceability;

  /// No description provided for @dataCompleteness.
  ///
  /// In en, this message translates to:
  /// **'Data completeness'**
  String get dataCompleteness;

  /// No description provided for @ruleEvidenceLinked.
  ///
  /// In en, this message translates to:
  /// **'Rule evidence linked'**
  String get ruleEvidenceLinked;

  /// No description provided for @offlinePathReady.
  ///
  /// In en, this message translates to:
  /// **'Offline path ready'**
  String get offlinePathReady;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Clinical decision-support and triage aid. Not a diagnosis. Does not replace a doctor or emergency care.'**
  String get disclaimer;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Does the child have a cough or difficulty breathing?'**
  String get qCough;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Does the child have fever, or has the body felt hot?'**
  String get qFever;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'When the child breathes OUT, do you hear a short grunting sound?'**
  String get qGrunting;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'When the child breathes IN, do the sides of the nose widen?'**
  String get qNasalFlaring;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Is the child struggling so hard to breathe that they cannot feed or speak?'**
  String get qSevereDistress;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Is the child unusually sleepy, or hard to wake even when you call?'**
  String get qObservedLethargic;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Do the child’s eyes look sunken compared with usual?'**
  String get qSunkenEyes;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'When you gently bend the neck forward, is it stiff or does the child resist?'**
  String get qStiffNeck;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Press the top of BOTH feet for 3 seconds. Does a dent stay in the skin?'**
  String get qOedema;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Are the ribs and shoulder bones clearly visible, with very little muscle?'**
  String get qWasting;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Pinch the skin of the abdomen and release. How fast does it go back?'**
  String get qSkinPinch;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Goes back immediately'**
  String get skinPinchNormal;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Goes back slowly (under 2 seconds)'**
  String get skinPinchSlow;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Goes back very slowly (over 2 seconds)'**
  String get skinPinchVerySlow;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Offer the child water. How does the child drink?'**
  String get qDrinking;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Drinks normally'**
  String get drinkingNormal;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Drinks eagerly, seems very thirsty'**
  String get drinkingEager;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Drinks poorly or is unable to drink'**
  String get drinkingPoor;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Measure the temperature (°C, axillary)'**
  String get qTemperature;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Count the breaths for a full 60 seconds'**
  String get qRespiratoryRate;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Measure mid-upper arm circumference (mm)'**
  String get qMuac;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Cannot check'**
  String get cannotCheck;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Marking this raises the risk level to at least YELLOW and tells the doctor it was not measured.'**
  String get cannotCheckHint;

  /// Assessment question or option (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Question {current} of {total}'**
  String questionProgress(int current, int total);

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'This tool covers children from 2 months up to 5 years. For this child, contact the PHC for advice.'**
  String get outOfScopeBody;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Why this result'**
  String get whyThisBand;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'What to do next'**
  String get whatToDoNext;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get notCheckedLabel;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'I am worried about this child'**
  String get escalateTitle;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'This raises the result to RED. It can never be lowered.'**
  String get escalateHint;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Raise to RED'**
  String get escalateAction;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'What worries you? (optional)'**
  String get escalateNoteLabel;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String pendingToSync(int count);

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Answer recorded'**
  String get answerRecorded;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Enter the value'**
  String get enterValue;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'That value looks out of range — please check'**
  String get valueOutOfRange;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Finish and save'**
  String get finishAndSave;

  /// Result/flow string (TODO: native-speaker review, phases.md 8.1)
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. It will sync when there is a network.'**
  String get assessmentSavedOffline;

  /// RR counter action
  ///
  /// In en, this message translates to:
  /// **'Count again'**
  String get tryAgain;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'All synced'**
  String get syncAllSynced;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Syncing {done} of {total}…'**
  String syncRunning(int done, int total);

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'{count} need attention'**
  String syncNeedsAttention(int count);

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Retry now'**
  String get syncRetryNow;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get syncStatusTitle;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting to sync.'**
  String get syncQueueEmpty;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Waiting for network'**
  String get syncItemPending;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get syncItemInFlight;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get syncItemSent;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Could not send — needs attention'**
  String get syncItemFailed;

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'{count} attempts'**
  String syncAttempts(int count);

  /// Sync status string (§12.6)
  ///
  /// In en, this message translates to:
  /// **'Village'**
  String get village;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Connect to PHC'**
  String get signInTitle;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Only needed to send saved cases to the doctor. Assessments work without it.'**
  String get signInSubtitle;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'PHC server address'**
  String get serverUrl;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Worker code'**
  String get workerCode;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOutAction;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Signed in as {name}'**
  String signedInAs(String name);

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Worker code or password is incorrect.'**
  String get signInInvalid;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in 15 minutes.'**
  String get signInRateLimited;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'This device has been blocked. Contact your supervisor.'**
  String get signInRevoked;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Cases stay saved on this phone.'**
  String get signInUnreachable;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'The server had a problem. Try again later.'**
  String get signInServerError;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Not connected to a server'**
  String get notConnected;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Enter the server address'**
  String get enterServerUrl;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Enter your worker code'**
  String get enterWorkerCode;

  /// Auth/connection string (§13.2)
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterPassword;

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'Referral ticket'**
  String get ticketTitle;

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'Show this at the PHC. It works without internet.'**
  String get ticketSubtitle;

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'Ticket code'**
  String get ticketCode;

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'The PHC can scan this code, or type the ticket code above.'**
  String get ticketScanHint;

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'Issued {when}'**
  String ticketIssuedAt(String when);

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'Share ticket'**
  String get ticketShare;

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get ticketDone;

  /// Referral ticket string (Priority 2)
  ///
  /// In en, this message translates to:
  /// **'The code carries no name or phone number.'**
  String get ticketNoIdentity;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'ABHA number or address (optional)'**
  String get abhaOptional;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'The caregiver agrees to record this ABHA id'**
  String get abhaConsent;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'Record consent before saving an ABHA id, or clear the field.'**
  String get abhaConsentRequired;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'That looks like an Aadhaar number. Setu never stores Aadhaar.'**
  String get abhaLooksLikeAadhaar;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'Enter a 14-digit ABHA number or an address like name@abdm.'**
  String get abhaInvalid;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'Is this the right child?'**
  String get confirmChildTitle;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'Check with the caregiver before starting.'**
  String get confirmChildSubtitle;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'Yes, start check-up'**
  String get confirmYes;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'No, choose another'**
  String get confirmNo;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'Search by name, code or village'**
  String get searchPatients;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'No patients match that search.'**
  String get noMatches;

  /// Identity / patient confirm string (Priority 3)
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get photoPlaceholder;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'Find a ticket'**
  String get scanTicketTitle;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'Scan the QR, or type the code from the paper.'**
  String get scanTicketSubtitle;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'Ticket code'**
  String get scanEnterCode;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get scanFind;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'That code is not valid. Check the characters.'**
  String get scanInvalidCode;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'No ticket with that code on this phone.'**
  String get scanNotFound;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'That is not a Setu ticket.'**
  String get scanNotSetuCode;

  /// Ticket lookup string (Priority 3 #19)
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable — type the code instead.'**
  String get scanCameraUnavailable;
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
      <String>['en', 'hi', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
