import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @gotItLetsDraw.
  ///
  /// In en, this message translates to:
  /// **'Let\'s draw it'**
  String get gotItLetsDraw;

  /// No description provided for @hearItAgain.
  ///
  /// In en, this message translates to:
  /// **'Hear it again'**
  String get hearItAgain;

  /// No description provided for @todaysCase.
  ///
  /// In en, this message translates to:
  /// **'Here\'s today\'s case. Listen first.'**
  String get todaysCase;

  /// No description provided for @iKnowIt.
  ///
  /// In en, this message translates to:
  /// **'I know it'**
  String get iKnowIt;

  /// No description provided for @helpMe.
  ///
  /// In en, this message translates to:
  /// **'Help me'**
  String get helpMe;

  /// No description provided for @trickyTapMe.
  ///
  /// In en, this message translates to:
  /// **'Tricky one? Tap me!'**
  String get trickyTapMe;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @pieceBar.
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get pieceBar;

  /// No description provided for @pieceGap.
  ///
  /// In en, this message translates to:
  /// **'Gap'**
  String get pieceGap;

  /// No description provided for @pieceTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get pieceTotal;

  /// No description provided for @taller.
  ///
  /// In en, this message translates to:
  /// **'Taller'**
  String get taller;

  /// No description provided for @shorter.
  ///
  /// In en, this message translates to:
  /// **'Shorter'**
  String get shorter;

  /// No description provided for @takeAway.
  ///
  /// In en, this message translates to:
  /// **'Take away'**
  String get takeAway;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @caseCracked.
  ///
  /// In en, this message translates to:
  /// **'Case cracked!'**
  String get caseCracked;

  /// No description provided for @youSolvedIt.
  ///
  /// In en, this message translates to:
  /// **'You solved the case!'**
  String get youSolvedIt;

  /// No description provided for @newBadge.
  ///
  /// In en, this message translates to:
  /// **'New badge!'**
  String get newBadge;

  /// No description provided for @addToSash.
  ///
  /// In en, this message translates to:
  /// **'Add to my sash'**
  String get addToSash;

  /// No description provided for @yourBadge.
  ///
  /// In en, this message translates to:
  /// **'Your badge'**
  String get yourBadge;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @keepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get keepGoing;

  /// No description provided for @readyForNewCase.
  ///
  /// In en, this message translates to:
  /// **'Ready for a new case?'**
  String get readyForNewCase;

  /// No description provided for @backToProblem.
  ///
  /// In en, this message translates to:
  /// **'Back to the problem'**
  String get backToProblem;

  /// No description provided for @howCanIHelp.
  ///
  /// In en, this message translates to:
  /// **'How can I help?'**
  String get howCanIHelp;

  /// No description provided for @pickOne.
  ///
  /// In en, this message translates to:
  /// **'Pick one.'**
  String get pickOne;

  /// No description provided for @aHint.
  ///
  /// In en, this message translates to:
  /// **'A hint'**
  String get aHint;

  /// No description provided for @showMeHow.
  ///
  /// In en, this message translates to:
  /// **'Show me how'**
  String get showMeHow;

  /// No description provided for @anEasierOne.
  ///
  /// In en, this message translates to:
  /// **'Something easier'**
  String get anEasierOne;

  /// No description provided for @helpMeSolve.
  ///
  /// In en, this message translates to:
  /// **'Help me solve'**
  String get helpMeSolve;

  /// No description provided for @helpMeDraw.
  ///
  /// In en, this message translates to:
  /// **'Help me draw'**
  String get helpMeDraw;

  /// No description provided for @stillThere.
  ///
  /// In en, this message translates to:
  /// **'Still there?'**
  String get stillThere;

  /// No description provided for @tooHardTitle.
  ///
  /// In en, this message translates to:
  /// **'This one\'s tricky. Want a hand?'**
  String get tooHardTitle;

  /// No description provided for @stillThinking.
  ///
  /// In en, this message translates to:
  /// **'I\'m still thinking'**
  String get stillThinking;

  /// No description provided for @askTotal.
  ///
  /// In en, this message translates to:
  /// **'Both together?'**
  String get askTotal;

  /// No description provided for @askB.
  ///
  /// In en, this message translates to:
  /// **'How tall is the {name}?'**
  String askB(String name);

  /// No description provided for @whatAsked.
  ///
  /// In en, this message translates to:
  /// **'What does the question ask?'**
  String get whatAsked;

  /// No description provided for @checkSumAgain.
  ///
  /// In en, this message translates to:
  /// **'Check your sum again.'**
  String get checkSumAgain;

  /// No description provided for @checkOnePart.
  ///
  /// In en, this message translates to:
  /// **'Let\'s check one part.'**
  String get checkOnePart;

  /// No description provided for @partRight.
  ///
  /// In en, this message translates to:
  /// **'{name} is right!'**
  String partRight(String name);

  /// No description provided for @nowCheckAdding.
  ///
  /// In en, this message translates to:
  /// **'Now check your adding.'**
  String get nowCheckAdding;

  /// No description provided for @takeABreak.
  ///
  /// In en, this message translates to:
  /// **'Take a break?'**
  String get takeABreak;

  /// No description provided for @exampleFacts.
  ///
  /// In en, this message translates to:
  /// **'Building A is {a} m. B is {d} m {relation}.'**
  String exampleFacts(int a, int d, String relation);

  /// No description provided for @exampleA.
  ///
  /// In en, this message translates to:
  /// **'Building A is {a} meters tall.'**
  String exampleA(int a);

  /// No description provided for @exampleB.
  ///
  /// In en, this message translates to:
  /// **'Building B is {d} meters {relation}.'**
  String exampleB(int d, String relation);

  /// No description provided for @exampleTake.
  ///
  /// In en, this message translates to:
  /// **'{a} take away {d} is {b}.'**
  String exampleTake(int a, int d, int b);

  /// No description provided for @exampleAdd.
  ///
  /// In en, this message translates to:
  /// **'{a} add {d} is {b}.'**
  String exampleAdd(int a, int d, int b);

  /// No description provided for @exampleTogether.
  ///
  /// In en, this message translates to:
  /// **'Together: {a} + {b} = {total} meters.'**
  String exampleTogether(int a, int b, int total);

  /// No description provided for @exampleShorter.
  ///
  /// In en, this message translates to:
  /// **'shorter'**
  String get exampleShorter;

  /// No description provided for @exampleTaller.
  ///
  /// In en, this message translates to:
  /// **'taller'**
  String get exampleTaller;

  /// No description provided for @exampleAgain.
  ///
  /// In en, this message translates to:
  /// **'Again'**
  String get exampleAgain;

  /// No description provided for @exampleNowYouTry.
  ///
  /// In en, this message translates to:
  /// **'Now you try'**
  String get exampleNowYouTry;

  /// No description provided for @lessonHundreds.
  ///
  /// In en, this message translates to:
  /// **'Hundreds'**
  String get lessonHundreds;

  /// No description provided for @lessonTens.
  ///
  /// In en, this message translates to:
  /// **'Tens'**
  String get lessonTens;

  /// No description provided for @lessonOnes.
  ///
  /// In en, this message translates to:
  /// **'Ones'**
  String get lessonOnes;

  /// No description provided for @lessonNotEnoughOnes.
  ///
  /// In en, this message translates to:
  /// **'Take {take} ones from {have}? Not enough!'**
  String lessonNotEnoughOnes(int take, int have);

  /// No description provided for @lessonNotEnoughTens.
  ///
  /// In en, this message translates to:
  /// **'Take {take} tens from {have}? Not enough!'**
  String lessonNotEnoughTens(int take, int have);

  /// No description provided for @lessonTapATen.
  ///
  /// In en, this message translates to:
  /// **'Tap a ten to break it.'**
  String get lessonTapATen;

  /// No description provided for @lessonTapAHundred.
  ///
  /// In en, this message translates to:
  /// **'Tap a hundred to break it.'**
  String get lessonTapAHundred;

  /// No description provided for @lessonTakeOnes.
  ///
  /// In en, this message translates to:
  /// **'Take away {n} ones.'**
  String lessonTakeOnes(int n);

  /// No description provided for @lessonTakeTens.
  ///
  /// In en, this message translates to:
  /// **'Take away {n} tens.'**
  String lessonTakeTens(int n);

  /// No description provided for @lessonTakeHundreds.
  ///
  /// In en, this message translates to:
  /// **'Take away {n} hundreds.'**
  String lessonTakeHundreds(int n);

  /// No description provided for @lessonAddOnes.
  ///
  /// In en, this message translates to:
  /// **'Add {n} ones.'**
  String lessonAddOnes(int n);

  /// No description provided for @lessonAddTens.
  ///
  /// In en, this message translates to:
  /// **'Add {n} tens.'**
  String lessonAddTens(int n);

  /// No description provided for @lessonAddHundreds.
  ///
  /// In en, this message translates to:
  /// **'Add {n} hundreds.'**
  String lessonAddHundreds(int n);

  /// No description provided for @lessonMakeATen.
  ///
  /// In en, this message translates to:
  /// **'{n} ones! Tap the ones to make a ten.'**
  String lessonMakeATen(int n);

  /// No description provided for @lessonMakeAHundred.
  ///
  /// In en, this message translates to:
  /// **'{n} tens! Tap the tens to make a hundred.'**
  String lessonMakeAHundred(int n);

  /// No description provided for @lessonDoIt.
  ///
  /// In en, this message translates to:
  /// **'Do it'**
  String get lessonDoIt;

  /// No description provided for @lessonSideDone.
  ///
  /// In en, this message translates to:
  /// **'{sum} = {answer}. You did it!'**
  String lessonSideDone(String sum, int answer);

  /// No description provided for @sideTypeIt.
  ///
  /// In en, this message translates to:
  /// **'So what is {sum}? Type it in.'**
  String sideTypeIt(String sum);

  /// No description provided for @sidePractice.
  ///
  /// In en, this message translates to:
  /// **'Let\'s try one like it: {sum}'**
  String sidePractice(String sum);

  /// No description provided for @sidePracticeDone.
  ///
  /// In en, this message translates to:
  /// **'Nice practice! Now back to the case.'**
  String get sidePracticeDone;

  /// No description provided for @sideKindEnd.
  ///
  /// In en, this message translates to:
  /// **'These are tricky. We\'ll practice them again soon. Back to the case!'**
  String get sideKindEnd;

  /// No description provided for @sideAnswerIs.
  ///
  /// In en, this message translates to:
  /// **'{sum} = {answer}. Now back to the case.'**
  String sideAnswerIs(String sum, int answer);

  /// No description provided for @lessonWarmUpStart.
  ///
  /// In en, this message translates to:
  /// **'Let\'s warm up with a few sums. No rush!'**
  String get lessonWarmUpStart;

  /// No description provided for @lessonWarmUpNext.
  ///
  /// In en, this message translates to:
  /// **'Here\'s another sum.'**
  String get lessonWarmUpNext;

  /// Read aloud in place of the ? in a warm-up sum: '56 - 19 = what'
  ///
  /// In en, this message translates to:
  /// **'what'**
  String get lessonWarmUpBlank;

  /// No description provided for @lessonLostInternetBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll keep going from here when it\'s back.'**
  String get lessonLostInternetBody;

  /// No description provided for @lessonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get lessonTryAgain;

  /// No description provided for @lessonNeedInternet.
  ///
  /// In en, this message translates to:
  /// **'We need the internet to start'**
  String get lessonNeedInternet;

  /// No description provided for @lessonNeedInternetBody.
  ///
  /// In en, this message translates to:
  /// **'Check the Wi-Fi, then try again.'**
  String get lessonNeedInternetBody;

  /// No description provided for @lessonNoChildTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask your family'**
  String get lessonNoChildTitle;

  /// No description provided for @lessonNoChildBody.
  ///
  /// In en, this message translates to:
  /// **'Someone in your family needs to add you before your first case.'**
  String get lessonNoChildBody;

  /// No description provided for @lessonPausedTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask your family'**
  String get lessonPausedTitle;

  /// No description provided for @lessonPausedBody.
  ///
  /// In en, this message translates to:
  /// **'Lessons are paused for now. Someone in your family can turn them back on.'**
  String get lessonPausedBody;

  /// No description provided for @drawingSaved.
  ///
  /// In en, this message translates to:
  /// **'Your drawing is saved.'**
  String get drawingSaved;

  /// No description provided for @goHome.
  ///
  /// In en, this message translates to:
  /// **'Go home'**
  String get goHome;

  /// No description provided for @leaveThisOne.
  ///
  /// In en, this message translates to:
  /// **'Try a different case'**
  String get leaveThisOne;

  /// No description provided for @leftWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'A case is waiting'**
  String get leftWaitingTitle;

  /// No description provided for @leftWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Last time you left the {item} case. Want to try it again?'**
  String leftWaitingBody(String item);

  /// No description provided for @leftTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try it again'**
  String get leftTryAgain;

  /// No description provided for @leftSomethingNew.
  ///
  /// In en, this message translates to:
  /// **'Something new'**
  String get leftSomethingNew;

  /// No description provided for @timeUpTitle.
  ///
  /// In en, this message translates to:
  /// **'That\'s today\'s time!'**
  String get timeUpTitle;

  /// No description provided for @timeUpBody.
  ///
  /// In en, this message translates to:
  /// **'Great detective work. Your case is saved for next time.'**
  String get timeUpBody;

  /// No description provided for @keptTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved for next time'**
  String get keptTitle;

  /// No description provided for @keptBody.
  ///
  /// In en, this message translates to:
  /// **'We were away a while, so this case is kept for next time.'**
  String get keptBody;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @finishThisOne.
  ///
  /// In en, this message translates to:
  /// **'Finish this one'**
  String get finishThisOne;

  /// No description provided for @lostInternet.
  ///
  /// In en, this message translates to:
  /// **'Lost the internet. Your work is saved.'**
  String get lostInternet;

  /// No description provided for @pairBrand.
  ///
  /// In en, this message translates to:
  /// **'Auramath'**
  String get pairBrand;

  /// No description provided for @pairWhosUsing.
  ///
  /// In en, this message translates to:
  /// **'Hi! Who\'s using Auramath?'**
  String get pairWhosUsing;

  /// No description provided for @pairImAKid.
  ///
  /// In en, this message translates to:
  /// **'I\'m a kid'**
  String get pairImAKid;

  /// No description provided for @pairImAGrownUp.
  ///
  /// In en, this message translates to:
  /// **'I\'m a parent or caregiver'**
  String get pairImAGrownUp;

  /// No description provided for @pairHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get pairHaveAccount;

  /// No description provided for @pairTypeCode.
  ///
  /// In en, this message translates to:
  /// **'Type your code'**
  String get pairTypeCode;

  /// DRAFT (DEV-02, prototype GetCode) for Julia: was 'Your grown-up has it on their phone.'
  ///
  /// In en, this message translates to:
  /// **'Your family has it on their phone.'**
  String get pairCodeWhere;

  /// No description provided for @pairAskForNewCode.
  ///
  /// In en, this message translates to:
  /// **'Ask your family to make a new code on their phone.'**
  String get pairAskForNewCode;

  /// No description provided for @pairChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your code'**
  String get pairChecking;

  /// No description provided for @pairOffline.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the internet. Check the Wi-Fi, then try again.'**
  String get pairOffline;

  /// No description provided for @pairFailed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work: {message}'**
  String pairFailed(String message);

  /// No description provided for @pairTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get pairTryAgain;

  /// No description provided for @pairPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Child\'s phone'**
  String get pairPhoneLabel;

  /// No description provided for @pairCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'That code didn\'t work'**
  String get pairCodeWrong;

  /// No description provided for @pairCodeWrongBody.
  ///
  /// In en, this message translates to:
  /// **'Ask your family for a new one.'**
  String get pairCodeWrongBody;

  /// DRAFT (DEV-02, prototype GetCode·CodeWrong) for Julia: under the code boxes after a wrong code; no count of tries left (the server keeps it).
  ///
  /// In en, this message translates to:
  /// **'That code didn\'t work.'**
  String get pairCodeDidntWork;

  /// DRAFT (DEV-02, prototype CodeTooMany ribbon) for Julia: was 'Too many tries'.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get a new code'**
  String get pairTooMany;

  /// DRAFT (DEV-02, prototype CodeTooMany) for Julia: the prototype's line, with the wait the server's 429 asks for.
  ///
  /// In en, this message translates to:
  /// **'That code has stopped working. Wait a few minutes, then ask your family for a new one.'**
  String get pairTooManyBody;

  /// No description provided for @pairNewCode.
  ///
  /// In en, this message translates to:
  /// **'Family: new code'**
  String get pairNewCode;

  /// No description provided for @pairWhichChild.
  ///
  /// In en, this message translates to:
  /// **'Which child is this phone for?'**
  String get pairWhichChild;

  /// No description provided for @pairNoChildren.
  ///
  /// In en, this message translates to:
  /// **'No children here yet. Ask your family to add you on their phone.'**
  String get pairNoChildren;

  /// No description provided for @pairIsThisYou.
  ///
  /// In en, this message translates to:
  /// **'Is this you?'**
  String get pairIsThisYou;

  /// No description provided for @pairYesMe.
  ///
  /// In en, this message translates to:
  /// **'Yes, that\'s me!'**
  String get pairYesMe;

  /// No description provided for @pairNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get pairNo;

  /// No description provided for @pairYoureIn.
  ///
  /// In en, this message translates to:
  /// **'You\'re in, {name}!'**
  String pairYoureIn(String name);

  /// No description provided for @pairPhoneYours.
  ///
  /// In en, this message translates to:
  /// **'This phone is yours for lessons now.'**
  String get pairPhoneYours;

  /// No description provided for @pairLetsGo.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go'**
  String get pairLetsGo;

  /// No description provided for @pairRemoved.
  ///
  /// In en, this message translates to:
  /// **'This phone was removed'**
  String get pairRemoved;

  /// DRAFT (DEV-03, DEV-06, prototype PhoneRemoved) for Julia: was 'Your progress is safe. Ask your grown-up for a new code.'
  ///
  /// In en, this message translates to:
  /// **'Your family took this phone off. Your cases are safe. Ask for a new code to join again.'**
  String get pairRemovedBody;

  /// No description provided for @pairWhosLearning.
  ///
  /// In en, this message translates to:
  /// **'Who\'s learning today?'**
  String get pairWhosLearning;

  /// No description provided for @pairGrownUps.
  ///
  /// In en, this message translates to:
  /// **'Family area'**
  String get pairGrownUps;

  /// No description provided for @pairNoKidsYet.
  ///
  /// In en, this message translates to:
  /// **'No children yet. Add one to start learning.'**
  String get pairNoKidsYet;

  /// No description provided for @pairAddChild.
  ///
  /// In en, this message translates to:
  /// **'Add a child'**
  String get pairAddChild;

  /// No description provided for @pairCarryOn.
  ///
  /// In en, this message translates to:
  /// **'Continue here?'**
  String get pairCarryOn;

  /// No description provided for @pairStartedOn.
  ///
  /// In en, this message translates to:
  /// **'You started this case on {device}. It moved with you.'**
  String pairStartedOn(String device);

  /// No description provided for @pairStartedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'You started this case on another phone. It moved with you.'**
  String get pairStartedElsewhere;

  /// No description provided for @pairCarryOnHere.
  ///
  /// In en, this message translates to:
  /// **'Continue here'**
  String get pairCarryOnHere;

  /// No description provided for @guYourChild.
  ///
  /// In en, this message translates to:
  /// **'your child'**
  String get guYourChild;

  /// No description provided for @guTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get guTryAgain;

  /// No description provided for @guLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get guLoading;

  /// No description provided for @guCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get guCancel;

  /// No description provided for @guDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get guDone;

  /// No description provided for @guOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get guOn;

  /// No description provided for @guOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get guOff;

  /// No description provided for @guPassTitle.
  ///
  /// In en, this message translates to:
  /// **'Family area'**
  String get guPassTitle;

  /// No description provided for @guPassEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter your passcode.'**
  String get guPassEnter;

  /// No description provided for @guPassForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot passcode?'**
  String get guPassForgot;

  /// No description provided for @guPassWrong.
  ///
  /// In en, this message translates to:
  /// **'That is not it. Try again.'**
  String get guPassWrong;

  /// No description provided for @guPassLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait until {time}, or sign in again.'**
  String guPassLocked(String time);

  /// No description provided for @guPassLockedSoon.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a little, or sign in again.'**
  String get guPassLockedSoon;

  /// No description provided for @guPassChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock the Family area'**
  String get guPassChooseTitle;

  /// No description provided for @guPassNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a new passcode'**
  String get guPassNewTitle;

  /// No description provided for @guPassChooseBody.
  ///
  /// In en, this message translates to:
  /// **'{n} digits only you know.'**
  String guPassChooseBody(int n);

  /// No description provided for @guPassConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock the Family area'**
  String get guPassConfirmTitle;

  /// No description provided for @guPassConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Type it once more to be sure.'**
  String get guPassConfirmBody;

  /// No description provided for @guPassMismatch.
  ///
  /// In en, this message translates to:
  /// **'Those did not match. Start again.'**
  String get guPassMismatch;

  /// No description provided for @guPassShort.
  ///
  /// In en, this message translates to:
  /// **'Type all {n} digits.'**
  String guPassShort(int n);

  /// No description provided for @guPassResetBlocked.
  ///
  /// In en, this message translates to:
  /// **'It has been more than 10 minutes since you signed in. Sign in again, then choose a new passcode.'**
  String get guPassResetBlocked;

  /// No description provided for @guFaceIdReason.
  ///
  /// In en, this message translates to:
  /// **'Open the Family area'**
  String get guFaceIdReason;

  /// No description provided for @guUseFaceId.
  ///
  /// In en, this message translates to:
  /// **'Use Face ID'**
  String get guUseFaceId;

  /// No description provided for @guFaceFail.
  ///
  /// In en, this message translates to:
  /// **'Face ID did not work. Use your passcode instead.'**
  String get guFaceFail;

  /// No description provided for @guForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot your passcode?'**
  String get guForgotTitle;

  /// No description provided for @guForgotBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in again and set a new one. We will email a link to {email}.'**
  String guForgotBody(String email);

  /// No description provided for @guForgotSend.
  ///
  /// In en, this message translates to:
  /// **'Email me a sign-in link'**
  String get guForgotSend;

  /// No description provided for @guForgotSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get guForgotSentTitle;

  /// No description provided for @guForgotSentBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a sign-in link to {email}. Open it on this phone, then come back to choose a new passcode.'**
  String guForgotSentBody(String email);

  /// No description provided for @guForgotResend.
  ///
  /// In en, this message translates to:
  /// **'Send it again'**
  String get guForgotResend;

  /// No description provided for @guForgotNoEmail.
  ///
  /// In en, this message translates to:
  /// **'This account has no email address to send a link to.'**
  String get guForgotNoEmail;

  /// No description provided for @guForgotOr.
  ///
  /// In en, this message translates to:
  /// **'Or sign in again here with Apple or Google, then choose a new passcode.'**
  String get guForgotOr;

  /// No description provided for @guHomeHi.
  ///
  /// In en, this message translates to:
  /// **'Family area'**
  String get guHomeHi;

  /// No description provided for @guHomeChildren.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get guHomeChildren;

  /// No description provided for @guHomeThisFamily.
  ///
  /// In en, this message translates to:
  /// **'This family'**
  String get guHomeThisFamily;

  /// No description provided for @guHomeAddChildDetail.
  ///
  /// In en, this message translates to:
  /// **'Their own details and consent'**
  String get guHomeAddChildDetail;

  /// No description provided for @guHomeSettingsDetail.
  ///
  /// In en, this message translates to:
  /// **'Time per day, read-aloud, emails'**
  String get guHomeSettingsDetail;

  /// No description provided for @guHomePhones.
  ///
  /// In en, this message translates to:
  /// **'Phones and family'**
  String get guHomePhones;

  /// No description provided for @guHomePhonesDetail.
  ///
  /// In en, this message translates to:
  /// **'Join, remove, invite'**
  String get guHomePhonesDetail;

  /// No description provided for @guHomeRightsDetail.
  ///
  /// In en, this message translates to:
  /// **'Download or delete everything'**
  String get guHomeRightsDetail;

  /// No description provided for @guHomeSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this phone'**
  String get guHomeSignOut;

  /// No description provided for @guHomeNotesDetail.
  ///
  /// In en, this message translates to:
  /// **'What each session\'s email said'**
  String get guHomeNotesDetail;

  /// No description provided for @guHomeAbout.
  ///
  /// In en, this message translates to:
  /// **'{age}, {year}'**
  String guHomeAbout(int age, String year);

  /// No description provided for @guHomeAge.
  ///
  /// In en, this message translates to:
  /// **'{age}'**
  String guHomeAge(int age);

  /// No description provided for @guHomeWeek.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sessions this week} =1{1 session this week} other{{count} sessions this week}}'**
  String guHomeWeek(int count);

  /// No description provided for @guTownToday.
  ///
  /// In en, this message translates to:
  /// **'In town today'**
  String get guTownToday;

  /// No description provided for @guTownYesterday.
  ///
  /// In en, this message translates to:
  /// **'In town yesterday'**
  String get guTownYesterday;

  /// DRAFT, dev build_loop slice: a child's card in the Family area. A weekday, or a date when it was over a week ago.
  ///
  /// In en, this message translates to:
  /// **'Last in town on {day}'**
  String guTownLastDay(String day);

  /// No description provided for @guTownNever.
  ///
  /// In en, this message translates to:
  /// **'Not in town yet'**
  String get guTownNever;

  /// No description provided for @guTownDays.
  ///
  /// In en, this message translates to:
  /// **'In town this week'**
  String get guTownDays;

  /// No description provided for @guTownNoDays.
  ///
  /// In en, this message translates to:
  /// **'Not this week'**
  String get guTownNoDays;

  /// No description provided for @guTownBuilt.
  ///
  /// In en, this message translates to:
  /// **'Built'**
  String get guTownBuilt;

  /// No description provided for @guTownBuilding.
  ///
  /// In en, this message translates to:
  /// **'Building now'**
  String get guTownBuilding;

  /// No description provided for @guTownEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This fills in after {name}\'s first day in town.'**
  String guTownEmptyBody(String name);

  /// No description provided for @guProgressError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load progress'**
  String get guProgressError;

  /// No description provided for @guHomeFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get guHomeFamily;

  /// No description provided for @guHomeBackTo.
  ///
  /// In en, this message translates to:
  /// **'Back to {name}'**
  String guHomeBackTo(String name);

  /// No description provided for @guHomeNoChildren.
  ///
  /// In en, this message translates to:
  /// **'No children yet'**
  String get guHomeNoChildren;

  /// No description provided for @guHomeNoChildrenBody.
  ///
  /// In en, this message translates to:
  /// **'Add a child to start their first lesson.'**
  String get guHomeNoChildrenBody;

  /// No description provided for @guHomePaused.
  ///
  /// In en, this message translates to:
  /// **'Lessons are paused'**
  String get guHomePaused;

  /// No description provided for @guHomePausedBody.
  ///
  /// In en, this message translates to:
  /// **'Lessons can\'t start until a parent or guardian agrees again to how we keep their learning. You can do that in Your data and rights.'**
  String get guHomePausedBody;

  /// No description provided for @guHomePausedLink.
  ///
  /// In en, this message translates to:
  /// **'Your data and rights'**
  String get guHomePausedLink;

  /// No description provided for @guAddChild.
  ///
  /// In en, this message translates to:
  /// **'Add a child'**
  String get guAddChild;

  /// No description provided for @guSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get guSettingsTitle;

  /// No description provided for @guSetTime.
  ///
  /// In en, this message translates to:
  /// **'Time each day'**
  String get guSetTime;

  /// DRAFT, dev build_loop slice: under Read aloud in Settings, with the town on.
  ///
  /// In en, this message translates to:
  /// **'The town reads to your child. Off, it reads only when they tap the speaker'**
  String get guSetTownReadAloudDetail;

  /// DRAFT, dev build_loop slice: Settings switch for bigger answer cards and answer box in the town.
  ///
  /// In en, this message translates to:
  /// **'Bigger answers'**
  String get guSetTownBigKeys;

  /// DRAFT, dev build_loop slice: under Bigger answers.
  ///
  /// In en, this message translates to:
  /// **'Accessibility: the answers to tap grow'**
  String get guSetTownBigKeysDetail;

  /// No description provided for @guSetTownTimeSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Night falls in the town after this much play. It opens again the next day.'**
  String get guSetTownTimeSheetBody;

  /// No description provided for @guSetMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String guSetMinutes(int n);

  /// No description provided for @guSetReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get guSetReadAloud;

  /// DRAFT (PAR-05, TTR-03) for Julia: read-aloud is off by default since 20 Nov; was 'The teacher's voice. On for every age'.
  ///
  /// In en, this message translates to:
  /// **'The teacher\'s voice. Off until you turn it on'**
  String get guSetReadAloudDetail;

  /// No description provided for @guSetTimeSheetBody.
  ///
  /// In en, this message translates to:
  /// **'The app ends the session kindly at this point.'**
  String get guSetTimeSheetBody;

  /// No description provided for @guSetMinutesLong.
  ///
  /// In en, this message translates to:
  /// **'{n} minutes'**
  String guSetMinutesLong(int n);

  /// No description provided for @guSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get guSaved;

  /// No description provided for @guSetBigPad.
  ///
  /// In en, this message translates to:
  /// **'Bigger number pad'**
  String get guSetBigPad;

  /// No description provided for @guSetBigPadDetail.
  ///
  /// In en, this message translates to:
  /// **'Accessibility: the lesson\'s keys grow'**
  String get guSetBigPadDetail;

  /// No description provided for @guSetBarPatterns.
  ///
  /// In en, this message translates to:
  /// **'Patterns on the bars'**
  String get guSetBarPatterns;

  /// No description provided for @guSetBarPatternsDetail.
  ///
  /// In en, this message translates to:
  /// **'Accessibility: stripes and dots, not only color'**
  String get guSetBarPatternsDetail;

  /// No description provided for @guSetLeftHand.
  ///
  /// In en, this message translates to:
  /// **'Left-handed'**
  String get guSetLeftHand;

  /// No description provided for @guSetLeftHandDetail.
  ///
  /// In en, this message translates to:
  /// **'The board\'s undo key moves to the left'**
  String get guSetLeftHandDetail;

  /// No description provided for @guSetChangeHint.
  ///
  /// In en, this message translates to:
  /// **'Changes the setting'**
  String get guSetChangeHint;

  /// No description provided for @guFamilyAndPhones.
  ///
  /// In en, this message translates to:
  /// **'Family and phones'**
  String get guFamilyAndPhones;

  /// No description provided for @guChildPlan.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s plan'**
  String guChildPlan(String name);

  /// No description provided for @guEmailRow.
  ///
  /// In en, this message translates to:
  /// **'Report email'**
  String get guEmailRow;

  /// No description provided for @guEmailUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get guEmailUnknown;

  /// No description provided for @guEmailUnsubscribeNote.
  ///
  /// In en, this message translates to:
  /// **'Every email also has a link to stop them.'**
  String get guEmailUnsubscribeNote;

  /// No description provided for @guEmailHowOften.
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get guEmailHowOften;

  /// No description provided for @guEmailHowOftenTitle.
  ///
  /// In en, this message translates to:
  /// **'How often should we email?'**
  String get guEmailHowOftenTitle;

  /// No description provided for @guEmailEach.
  ///
  /// In en, this message translates to:
  /// **'After each session'**
  String get guEmailEach;

  /// No description provided for @guEmailEachDetail.
  ///
  /// In en, this message translates to:
  /// **'One short note when a session ends'**
  String get guEmailEachDetail;

  /// No description provided for @guEmailWeekly.
  ///
  /// In en, this message translates to:
  /// **'Once a week'**
  String get guEmailWeekly;

  /// No description provided for @guEmailWeeklyDetail.
  ///
  /// In en, this message translates to:
  /// **'One note on Monday about the week before'**
  String get guEmailWeeklyDetail;

  /// No description provided for @guEmailOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get guEmailOff;

  /// No description provided for @guEmailOffDetail.
  ///
  /// In en, this message translates to:
  /// **'No emails about lessons'**
  String get guEmailOffDetail;

  /// No description provided for @guRightsLink.
  ///
  /// In en, this message translates to:
  /// **'Your data and rights'**
  String get guRightsLink;

  /// No description provided for @guSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get guSignOut;

  /// No description provided for @guFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Phones and family'**
  String get guFamilyTitle;

  /// No description provided for @guGrownUps.
  ///
  /// In en, this message translates to:
  /// **'Family members'**
  String get guGrownUps;

  /// No description provided for @guChildren.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get guChildren;

  /// No description provided for @guPhones.
  ///
  /// In en, this message translates to:
  /// **'Phones'**
  String get guPhones;

  /// No description provided for @guYou.
  ///
  /// In en, this message translates to:
  /// **'{email} (you)'**
  String guYou(String email);

  /// No description provided for @guOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get guOwner;

  /// No description provided for @guGrownUp.
  ///
  /// In en, this message translates to:
  /// **'Family member'**
  String get guGrownUp;

  /// No description provided for @guInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get guInvited;

  /// No description provided for @guRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get guRemove;

  /// No description provided for @guRemovePhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}'**
  String guRemovePhoneLabel(String label);

  /// No description provided for @guNoPhones.
  ///
  /// In en, this message translates to:
  /// **'No phones joined yet'**
  String get guNoPhones;

  /// No description provided for @guNoChildrenRow.
  ///
  /// In en, this message translates to:
  /// **'No children yet'**
  String get guNoChildrenRow;

  /// No description provided for @guInvitedEmail.
  ///
  /// In en, this message translates to:
  /// **'{email} (invited)'**
  String guInvitedEmail(String email);

  /// No description provided for @guCancelInviteLink.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get guCancelInviteLink;

  /// No description provided for @guCancelInviteLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel the invite to {email}'**
  String guCancelInviteLabel(String email);

  /// No description provided for @guRemoveGrownUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove {email}'**
  String guRemoveGrownUpLabel(String email);

  /// No description provided for @guSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get guSignedIn;

  /// No description provided for @guNoBrowsers.
  ///
  /// In en, this message translates to:
  /// **'Not signed in anywhere else'**
  String get guNoBrowsers;

  /// No description provided for @guThisPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get guThisPhone;

  /// No description provided for @guBrowserUnnamed.
  ///
  /// In en, this message translates to:
  /// **'A browser'**
  String get guBrowserUnnamed;

  /// No description provided for @guSignOutBrowserLink.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get guSignOutBrowserLink;

  /// No description provided for @guSignOutBrowserLabel.
  ///
  /// In en, this message translates to:
  /// **'Sign out {label}'**
  String guSignOutBrowserLabel(String label);

  /// No description provided for @guOpenChildHint.
  ///
  /// In en, this message translates to:
  /// **'Shows where they are'**
  String get guOpenChildHint;

  /// No description provided for @guInviteGrownUp.
  ///
  /// In en, this message translates to:
  /// **'Invite a family member'**
  String get guInviteGrownUp;

  /// No description provided for @guAddPhone.
  ///
  /// In en, this message translates to:
  /// **'Join a child\'s phone'**
  String get guAddPhone;

  /// No description provided for @guInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite a family member'**
  String get guInviteTitle;

  /// No description provided for @guInviteBody.
  ///
  /// In en, this message translates to:
  /// **'They can see the notes and change settings. They set their own passcode.'**
  String get guInviteBody;

  /// No description provided for @guInviteEmail.
  ///
  /// In en, this message translates to:
  /// **'Their email'**
  String get guInviteEmail;

  /// No description provided for @guInviteSend.
  ///
  /// In en, this message translates to:
  /// **'Send invite'**
  String get guInviteSend;

  /// No description provided for @guInviteBadEmail.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like an email address.'**
  String get guInviteBadEmail;

  /// No description provided for @guInviteSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite sent'**
  String get guInviteSentTitle;

  /// No description provided for @guInviteSentBody.
  ///
  /// In en, this message translates to:
  /// **'{email} has an email with a link. It works for 7 days. You will see them here once they join.'**
  String guInviteSentBody(String email);

  /// No description provided for @guInviteSentDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get guInviteSentDone;

  /// No description provided for @guCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Here is a code'**
  String get guCodeTitle;

  /// No description provided for @guCodeNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Here is a new code'**
  String get guCodeNewTitle;

  /// No description provided for @guCodeNewBody.
  ///
  /// In en, this message translates to:
  /// **'The old one stopped working.'**
  String get guCodeNewBody;

  /// No description provided for @guCodeLeft.
  ///
  /// In en, this message translates to:
  /// **'Works once, for {time}. Five tries.'**
  String guCodeLeft(String time);

  /// No description provided for @guCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Codes last 10 minutes. Show a new one when you are both ready.'**
  String get guCodeExpired;

  /// No description provided for @guCodeAgain.
  ///
  /// In en, this message translates to:
  /// **'Show a new code'**
  String get guCodeAgain;

  /// No description provided for @guCodeTypeOn.
  ///
  /// In en, this message translates to:
  /// **'Type it on {name}\'s phone'**
  String guCodeTypeOn(String name);

  /// No description provided for @guCodeTypeOnChild.
  ///
  /// In en, this message translates to:
  /// **'Type it on your child\'s phone'**
  String get guCodeTypeOnChild;

  /// No description provided for @guRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {label}?'**
  String guRemoveTitle(String label);

  /// No description provided for @guRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'It signs out right away and keeps nothing. Progress stays safe in the family account.'**
  String get guRemoveBody;

  /// No description provided for @guRemoveButton.
  ///
  /// In en, this message translates to:
  /// **'Remove phone'**
  String get guRemoveButton;

  /// No description provided for @guRemoveGone.
  ///
  /// In en, this message translates to:
  /// **'That phone isn\'t in your family anymore.'**
  String get guRemoveGone;

  /// No description provided for @guRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone removed'**
  String get guRemovedTitle;

  /// No description provided for @guRemovedBody.
  ///
  /// In en, this message translates to:
  /// **'That phone is signed out. On it, your child sees \"This phone was removed\". Join a new phone with a code any time.'**
  String get guRemovedBody;

  /// No description provided for @guRemoveGrownUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {email}?'**
  String guRemoveGrownUpTitle(String email);

  /// No description provided for @guRemoveGrownUpBody.
  ///
  /// In en, this message translates to:
  /// **'They\'re signed out right away and can\'t open the family account anymore. You can invite them again later.'**
  String get guRemoveGrownUpBody;

  /// No description provided for @guRemoveGrownUpButton.
  ///
  /// In en, this message translates to:
  /// **'Remove them'**
  String get guRemoveGrownUpButton;

  /// No description provided for @guRemoveGrownUpGone.
  ///
  /// In en, this message translates to:
  /// **'They aren\'t in your family anymore.'**
  String get guRemoveGrownUpGone;

  /// No description provided for @guCancelInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel the invite to {email}?'**
  String guCancelInviteTitle(String email);

  /// No description provided for @guCancelInviteBody.
  ///
  /// In en, this message translates to:
  /// **'The link we emailed them stops working. You can send a new invite any time.'**
  String get guCancelInviteBody;

  /// No description provided for @guCancelInviteButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel the invite'**
  String get guCancelInviteButton;

  /// No description provided for @guKeepInvite.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get guKeepInvite;

  /// No description provided for @guCancelInviteGone.
  ///
  /// In en, this message translates to:
  /// **'That invite isn\'t waiting anymore.'**
  String get guCancelInviteGone;

  /// No description provided for @guSignOutBrowserTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out {label}?'**
  String guSignOutBrowserTitle(String label);

  /// No description provided for @guSignOutBrowserBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s signed out right away. Anyone using it would need to sign in again.'**
  String get guSignOutBrowserBody;

  /// No description provided for @guSignOutBrowserButton.
  ///
  /// In en, this message translates to:
  /// **'Sign it out'**
  String get guSignOutBrowserButton;

  /// No description provided for @guBrowserGone.
  ///
  /// In en, this message translates to:
  /// **'That browser is already signed out.'**
  String get guBrowserGone;

  /// No description provided for @guAddChildTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a child'**
  String get guAddChildTitle;

  /// No description provided for @guAddChildBody.
  ///
  /// In en, this message translates to:
  /// **'You agree for them, as their parent or guardian. Only a first name and their age.'**
  String get guAddChildBody;

  /// No description provided for @guAddChildName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get guAddChildName;

  /// No description provided for @guAddChildNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Type a first name.'**
  String get guAddChildNameNeeded;

  /// No description provided for @guAddChildAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get guAddChildAge;

  /// No description provided for @guAddChildAgeNeeded.
  ///
  /// In en, this message translates to:
  /// **'Pick their age.'**
  String get guAddChildAgeNeeded;

  /// No description provided for @guAddChildYear.
  ///
  /// In en, this message translates to:
  /// **'Grade (optional)'**
  String get guAddChildYear;

  /// No description provided for @guAddChildYearHint.
  ///
  /// In en, this message translates to:
  /// **'For example, 2nd grade'**
  String get guAddChildYearHint;

  /// No description provided for @guAddChildYearUnknown.
  ///
  /// In en, this message translates to:
  /// **'Type Kindergarten, or a grade from 1st to 5th.'**
  String get guAddChildYearUnknown;

  /// No description provided for @guAddChildAgree.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get guAddChildAgree;

  /// No description provided for @guAddChildConsent.
  ///
  /// In en, this message translates to:
  /// **'I am this child\'s parent or guardian. I agree to the same terms for them.'**
  String get guAddChildConsent;

  /// No description provided for @guRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data and rights'**
  String get guRightsTitle;

  /// No description provided for @guRightsBody.
  ///
  /// In en, this message translates to:
  /// **'Everything we hold belongs to your family.'**
  String get guRightsBody;

  /// No description provided for @guStoredTitle.
  ///
  /// In en, this message translates to:
  /// **'What we keep'**
  String get guStoredTitle;

  /// No description provided for @guStored1.
  ///
  /// In en, this message translates to:
  /// **'Your email, and other family members\' emails'**
  String get guStored1;

  /// No description provided for @guStored2.
  ///
  /// In en, this message translates to:
  /// **'Each child\'s first name, and their age, grade and goal if you gave them'**
  String get guStored2;

  /// No description provided for @guStored3.
  ///
  /// In en, this message translates to:
  /// **'Every step of every lesson'**
  String get guStored3;

  /// No description provided for @guStored4.
  ///
  /// In en, this message translates to:
  /// **'The names of joined phones'**
  String get guStored4;

  /// No description provided for @guDownload.
  ///
  /// In en, this message translates to:
  /// **'Download everything'**
  String get guDownload;

  /// No description provided for @guDownloadBody.
  ///
  /// In en, this message translates to:
  /// **'A file with every child\'s data, ready within a day'**
  String get guDownloadBody;

  /// No description provided for @guExportPending.
  ///
  /// In en, this message translates to:
  /// **'Getting it ready…'**
  String get guExportPending;

  /// No description provided for @guExportReady.
  ///
  /// In en, this message translates to:
  /// **'Ready. Tap to save it on this phone.'**
  String get guExportReady;

  /// No description provided for @guExportSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone as {file}'**
  String guExportSaved(String file);

  /// No description provided for @guExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The export failed. Tap to try again.'**
  String get guExportFailed;

  /// No description provided for @guExportExpired.
  ///
  /// In en, this message translates to:
  /// **'That export has expired. Tap to start another.'**
  String get guExportExpired;

  /// No description provided for @guDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete the family account'**
  String get guDeleteAccount;

  /// No description provided for @guDeleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone, everything, right away'**
  String get guDeleteAccountBody;

  /// No description provided for @guDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the family account?'**
  String get guDeleteTitle;

  /// No description provided for @guDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get guDeleteBody;

  /// No description provided for @guDeleteChildren.
  ///
  /// In en, this message translates to:
  /// **'Every child'**
  String get guDeleteChildren;

  /// No description provided for @guDeleteChildrenBody.
  ///
  /// In en, this message translates to:
  /// **'Their details, cases and badges'**
  String get guDeleteChildrenBody;

  /// No description provided for @guDeleteSessions.
  ///
  /// In en, this message translates to:
  /// **'Every session and tap'**
  String get guDeleteSessions;

  /// No description provided for @guDeleteSessionsBody.
  ///
  /// In en, this message translates to:
  /// **'The whole learning record'**
  String get guDeleteSessionsBody;

  /// No description provided for @guDeleteNotes.
  ///
  /// In en, this message translates to:
  /// **'Every note and email'**
  String get guDeleteNotes;

  /// No description provided for @guDeleteNotesBody.
  ///
  /// In en, this message translates to:
  /// **'We keep nothing to send'**
  String get guDeleteNotesBody;

  /// No description provided for @guDeletePhones.
  ///
  /// In en, this message translates to:
  /// **'Every phone and family member'**
  String get guDeletePhones;

  /// No description provided for @guDeletePhonesBody.
  ///
  /// In en, this message translates to:
  /// **'All signed out, now'**
  String get guDeletePhonesBody;

  /// No description provided for @guDeleteNow.
  ///
  /// In en, this message translates to:
  /// **'It happens right away, not in 30 days. If you want a copy first, download everything before you delete.'**
  String get guDeleteNow;

  /// No description provided for @guDeleteDownloadFirst.
  ///
  /// In en, this message translates to:
  /// **'Download everything first'**
  String get guDeleteDownloadFirst;

  /// No description provided for @guDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get guDeleteButton;

  /// No description provided for @guDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE to confirm'**
  String get guDeleteConfirmTitle;

  /// No description provided for @guDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'One last check that it is you, and that you mean it.'**
  String get guDeleteConfirmBody;

  /// No description provided for @guDeleteConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE'**
  String get guDeleteConfirmLabel;

  /// No description provided for @guDeleteConfirmWord.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get guDeleteConfirmWord;

  /// No description provided for @guDeleteConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Delete the family account'**
  String get guDeleteConfirmButton;

  /// No description provided for @guDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get guDeleteKeep;

  /// No description provided for @guDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get guDeletedTitle;

  /// No description provided for @guDeletedBody.
  ///
  /// In en, this message translates to:
  /// **'Your family account is gone and every phone is signed out. Thank you for trying Auramath.'**
  String get guDeletedBody;

  /// No description provided for @guClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get guClose;

  /// No description provided for @guConsentLink.
  ///
  /// In en, this message translates to:
  /// **'Withdraw your consent'**
  String get guConsentLink;

  /// No description provided for @guConsentLinkBody.
  ///
  /// In en, this message translates to:
  /// **'Lessons stop until you agree again'**
  String get guConsentLinkBody;

  /// No description provided for @guConsentWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'You\'ve withdrawn your consent'**
  String get guConsentWithdrawn;

  /// No description provided for @guConsentWithdrawnBody.
  ///
  /// In en, this message translates to:
  /// **'Lessons are paused and no child can be added. What we keep stays until you delete it.'**
  String get guConsentWithdrawnBody;

  /// No description provided for @guConsentAgainLink.
  ///
  /// In en, this message translates to:
  /// **'Agree again'**
  String get guConsentAgainLink;

  /// No description provided for @guConsentAgainLinkBody.
  ///
  /// In en, this message translates to:
  /// **'Lessons can start again right away'**
  String get guConsentAgainLinkBody;

  /// No description provided for @guConsentError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your consent'**
  String get guConsentError;

  /// No description provided for @guWithdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw your consent?'**
  String get guWithdrawTitle;

  /// No description provided for @guWithdrawBody.
  ///
  /// In en, this message translates to:
  /// **'Lessons stop right away on every phone, and no child can be added. Nothing is deleted: what we keep stays until you delete it here. You can agree again any time.'**
  String get guWithdrawBody;

  /// No description provided for @guWithdrawButton.
  ///
  /// In en, this message translates to:
  /// **'Withdraw consent'**
  String get guWithdrawButton;

  /// No description provided for @guAgainTitle.
  ///
  /// In en, this message translates to:
  /// **'Agree again?'**
  String get guAgainTitle;

  /// No description provided for @guAgainBody.
  ///
  /// In en, this message translates to:
  /// **'You agree, as their parent or guardian, that we keep each child\'s first name and every step of their lessons, so lessons can continue. You can withdraw again or delete everything any time.'**
  String get guAgainBody;

  /// No description provided for @guAgainButton.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get guAgainButton;

  /// No description provided for @guNotifyTitle.
  ///
  /// In en, this message translates to:
  /// **'An email after each session'**
  String get guNotifyTitle;

  /// No description provided for @guNotifyBody.
  ///
  /// In en, this message translates to:
  /// **'A short note: what was practiced, how much help was needed, something to try tonight.'**
  String get guNotifyBody;

  /// No description provided for @guNotifyCard.
  ///
  /// In en, this message translates to:
  /// **'Sent to your email'**
  String get guNotifyCard;

  /// No description provided for @guNotifyCardBody.
  ///
  /// In en, this message translates to:
  /// **'Within a few minutes of {name} finishing.'**
  String guNotifyCardBody(String name);

  /// No description provided for @guNotifyYes.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get guNotifyYes;

  /// No description provided for @guNotifyNo.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get guNotifyNo;

  /// No description provided for @guNotifyCheck.
  ///
  /// In en, this message translates to:
  /// **'Email me after each session'**
  String get guNotifyCheck;

  /// No description provided for @guSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this phone?'**
  String get guSignOutTitle;

  /// No description provided for @guSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing about your children stays on this phone. Sign in again any time with Apple, Google or an email link.'**
  String get guSignOutBody;

  /// No description provided for @guSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get guSignedOut;

  /// No description provided for @guBookTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s book'**
  String guBookTitle(String name);

  /// No description provided for @guTabWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get guTabWeek;

  /// No description provided for @guTabSkills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get guTabSkills;

  /// No description provided for @guTabBadges.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get guTabBadges;

  /// No description provided for @guSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'{day} · {n} min'**
  String guSessionTitle(String day, int n);

  /// No description provided for @guSessionUnfinished.
  ///
  /// In en, this message translates to:
  /// **'{day} · not finished'**
  String guSessionUnfinished(String day);

  /// No description provided for @guNoNote.
  ///
  /// In en, this message translates to:
  /// **'No note for this session.'**
  String get guNoNote;

  /// No description provided for @guNotesLink.
  ///
  /// In en, this message translates to:
  /// **'Recent notes'**
  String get guNotesLink;

  /// No description provided for @guNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s notes'**
  String guNotesTitle(String name);

  /// No description provided for @guNotesBody.
  ///
  /// In en, this message translates to:
  /// **'What each session email said. Nothing is scored or graded.'**
  String get guNotesBody;

  /// No description provided for @guNotesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get guNotesEmpty;

  /// No description provided for @guNotesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The first one arrives a few minutes after {name}\'s first session.'**
  String guNotesEmptyBody(String name);

  /// No description provided for @guNotesNone.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. One comes after each of {name}\'s sessions.'**
  String guNotesNone(String name);

  /// No description provided for @guNoteError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the note.'**
  String get guNoteError;

  /// No description provided for @guNothingSaved.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet'**
  String get guNothingSaved;

  /// No description provided for @guNothingThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s sessions this week show here.'**
  String guNothingThisWeek(String name);

  /// No description provided for @guSkillsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Each skill\'s progress will show here. It isn\'t ready yet.'**
  String get guSkillsEmpty;

  /// No description provided for @guBadgesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Badges show on {name}\'s own screens.'**
  String guBadgesEmpty(String name);

  /// No description provided for @guMonthView.
  ///
  /// In en, this message translates to:
  /// **'Month view'**
  String get guMonthView;

  /// No description provided for @guMonthViewBody.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get guMonthViewBody;

  /// No description provided for @guSimpleReport.
  ///
  /// In en, this message translates to:
  /// **'See the simple report'**
  String get guSimpleReport;

  /// No description provided for @guWhatsNext.
  ///
  /// In en, this message translates to:
  /// **'What\'s next in the plan'**
  String get guWhatsNext;

  /// No description provided for @guPlanBody.
  ///
  /// In en, this message translates to:
  /// **'What comes next, from {name}\'s latest lessons.'**
  String guPlanBody(String name);

  /// No description provided for @guPlanNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get guPlanNext;

  /// No description provided for @guPlanCheck.
  ///
  /// In en, this message translates to:
  /// **'A quick check'**
  String get guPlanCheck;

  /// No description provided for @guPlanCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get guPlanCheckNow;

  /// No description provided for @guPlanCheckOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String guPlanCheckOn(String date);

  /// No description provided for @guPlanAway.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day since the last lesson} other{{days} days since the last lesson}}'**
  String guPlanAway(int days);

  /// No description provided for @guPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet'**
  String get guPlanEmpty;

  /// No description provided for @guPlanEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'The plan fills in after {name}\'s first lesson.'**
  String guPlanEmptyBody(String name);

  /// No description provided for @guLearningTitle.
  ///
  /// In en, this message translates to:
  /// **'Where {name} is'**
  String guLearningTitle(String name);

  /// No description provided for @guLearningBody.
  ///
  /// In en, this message translates to:
  /// **'What {name} is working on, and how their level has changed.'**
  String guLearningBody(String name);

  /// No description provided for @guLearningEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get guLearningEmpty;

  /// No description provided for @guLearningEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This fills in after {name}\'s first lesson.'**
  String guLearningEmptyBody(String name);

  /// No description provided for @guLearningComparison.
  ///
  /// In en, this message translates to:
  /// **'Comparing amounts'**
  String get guLearningComparison;

  /// No description provided for @guLearningOther.
  ///
  /// In en, this message translates to:
  /// **'Their lessons'**
  String get guLearningOther;

  /// No description provided for @guLearningLevel.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String guLearningLevel(String level);

  /// No description provided for @guLearningNow.
  ///
  /// In en, this message translates to:
  /// **'Working at this level now'**
  String get guLearningNow;

  /// No description provided for @guLearningHistory.
  ///
  /// In en, this message translates to:
  /// **'How it changed'**
  String get guLearningHistory;

  /// No description provided for @guLearningNoChanges.
  ///
  /// In en, this message translates to:
  /// **'Still at the level they started on.'**
  String get guLearningNoChanges;

  /// No description provided for @guLearningMovedUp.
  ///
  /// In en, this message translates to:
  /// **'Moved up to level {level}'**
  String guLearningMovedUp(String level);

  /// No description provided for @guLearningWentBack.
  ///
  /// In en, this message translates to:
  /// **'Went back a level to build confidence'**
  String get guLearningWentBack;

  /// No description provided for @guLearningChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed to level {level}'**
  String guLearningChanged(String level);

  /// No description provided for @guLearningEdit.
  ///
  /// In en, this message translates to:
  /// **'Change {name}\'s details'**
  String guLearningEdit(String name);

  /// No description provided for @guLearningEditBody.
  ///
  /// In en, this message translates to:
  /// **'Name, age and grade'**
  String get guLearningEditBody;

  /// No description provided for @guLearningEditPictureBody.
  ///
  /// In en, this message translates to:
  /// **'Picture, name, age and grade'**
  String get guLearningEditPictureBody;

  /// DRAFT, dev build_loop slice: on the child's page in the Family area, opens their town to look at.
  ///
  /// In en, this message translates to:
  /// **'See {name}\'s town'**
  String guTownLink(String name);

  /// No description provided for @guTownLinkBody.
  ///
  /// In en, this message translates to:
  /// **'What {name} has built in Sunny Meadow'**
  String guTownLinkBody(String name);

  /// No description provided for @guChildDoing.
  ///
  /// In en, this message translates to:
  /// **'How {name} is doing'**
  String guChildDoing(String name);

  /// No description provided for @guChildWorkingOn.
  ///
  /// In en, this message translates to:
  /// **'Working on'**
  String get guChildWorkingOn;

  /// No description provided for @guChildNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get guChildNow;

  /// No description provided for @guChildJourney.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s journey'**
  String guChildJourney(String name);

  /// No description provided for @guChildDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get guChildDetails;

  /// No description provided for @guChildFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get guChildFirstName;

  /// No description provided for @guChildAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get guChildAge;

  /// No description provided for @guChildYear.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get guChildYear;

  /// No description provided for @guChildNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get guChildNotSet;

  /// No description provided for @guChildPicture.
  ///
  /// In en, this message translates to:
  /// **'Change {name}\'s picture'**
  String guChildPicture(String name);

  /// No description provided for @guLearningMovedUpPlain.
  ///
  /// In en, this message translates to:
  /// **'Moved up a level'**
  String get guLearningMovedUpPlain;

  /// No description provided for @guLearningChangedPlain.
  ///
  /// In en, this message translates to:
  /// **'Moved to a new level'**
  String get guLearningChangedPlain;

  /// No description provided for @guEditTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s details'**
  String guEditTitle(String name);

  /// No description provided for @guEditBody.
  ///
  /// In en, this message translates to:
  /// **'Change what you told us. Lessons follow from the next one.'**
  String get guEditBody;

  /// No description provided for @guEditName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get guEditName;

  /// No description provided for @guEditNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Type a first name.'**
  String get guEditNameNeeded;

  /// No description provided for @guEditNameLong.
  ///
  /// In en, this message translates to:
  /// **'Keep it to 40 letters or fewer.'**
  String get guEditNameLong;

  /// No description provided for @guEditAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get guEditAge;

  /// No description provided for @guEditYear.
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get guEditYear;

  /// No description provided for @guEditAvatar.
  ///
  /// In en, this message translates to:
  /// **'Detective'**
  String get guEditAvatar;

  /// No description provided for @guEditAvatarHint.
  ///
  /// In en, this message translates to:
  /// **'Let {name} pick one.'**
  String guEditAvatarHint(String name);

  /// No description provided for @guEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get guEditSave;

  /// No description provided for @guReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Simple report'**
  String get guReportTitle;

  /// No description provided for @guReportBody.
  ///
  /// In en, this message translates to:
  /// **'The short version for a quick look.'**
  String get guReportBody;

  /// No description provided for @guReportSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions this week'**
  String get guReportSessions;

  /// No description provided for @guReportTime.
  ///
  /// In en, this message translates to:
  /// **'Time this week'**
  String get guReportTime;

  /// No description provided for @guReportNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get guReportNext;

  /// No description provided for @guReportNextNone.
  ///
  /// In en, this message translates to:
  /// **'After the first lesson'**
  String get guReportNextNone;

  /// No description provided for @guMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} in {month}'**
  String guMonthTitle(String name, String month);

  /// No description provided for @guMonthBody.
  ///
  /// In en, this message translates to:
  /// **'From {month} 1 to today.'**
  String guMonthBody(String month);

  /// No description provided for @guMonthSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions this month'**
  String get guMonthSessions;

  /// No description provided for @guMonthTime.
  ///
  /// In en, this message translates to:
  /// **'Time this month'**
  String get guMonthTime;

  /// No description provided for @guMonthChartLater.
  ///
  /// In en, this message translates to:
  /// **'A chart of {name}\'s skill steps will show here once the server reports them.'**
  String guMonthChartLater(String name);

  /// No description provided for @kidMyTrail.
  ///
  /// In en, this message translates to:
  /// **'My trail'**
  String get kidMyTrail;

  /// No description provided for @kidMyBadges.
  ///
  /// In en, this message translates to:
  /// **'My badges'**
  String get kidMyBadges;

  /// DRAFT, dev build_loop slice: the entry from Home to the build-loop town.
  ///
  /// In en, this message translates to:
  /// **'Visit the town'**
  String get kidVisitTown;

  /// No description provided for @kidForGrownUps.
  ///
  /// In en, this message translates to:
  /// **'Family area'**
  String get kidForGrownUps;

  /// No description provided for @kidHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get kidHome;

  /// No description provided for @kidWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}!'**
  String kidWelcomeBack(String name);

  /// No description provided for @kidWelcomeBackNoName.
  ///
  /// In en, this message translates to:
  /// **'Welcome back!'**
  String get kidWelcomeBackNoName;

  /// No description provided for @kidCaseWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your case is waiting.'**
  String get kidCaseWaiting;

  /// No description provided for @kidLetsSee.
  ///
  /// In en, this message translates to:
  /// **'Let\'s see'**
  String get kidLetsSee;

  /// No description provided for @kidSoundOff.
  ///
  /// In en, this message translates to:
  /// **'Your sound is off'**
  String get kidSoundOff;

  /// No description provided for @kidSoundOffBody.
  ///
  /// In en, this message translates to:
  /// **'Turn it up to hear me. Or read along.'**
  String get kidSoundOffBody;

  /// No description provided for @kidSoundOn.
  ///
  /// In en, this message translates to:
  /// **'Sound is on now'**
  String get kidSoundOn;

  /// No description provided for @kidIllRead.
  ///
  /// In en, this message translates to:
  /// **'I\'ll read'**
  String get kidIllRead;

  /// No description provided for @kidVoiceResting.
  ///
  /// In en, this message translates to:
  /// **'My voice is resting'**
  String get kidVoiceResting;

  /// No description provided for @kidVoiceRestingBody.
  ///
  /// In en, this message translates to:
  /// **'Today I\'ll show the words big instead.'**
  String get kidVoiceRestingBody;

  /// No description provided for @kidOkLetsGo.
  ///
  /// In en, this message translates to:
  /// **'OK, let\'s go'**
  String get kidOkLetsGo;

  /// No description provided for @kidNextToEarn.
  ///
  /// In en, this message translates to:
  /// **'Next to earn'**
  String get kidNextToEarn;

  /// No description provided for @kidSessionBadgeEarned.
  ///
  /// In en, this message translates to:
  /// **'Your badge for this session'**
  String get kidSessionBadgeEarned;

  /// DRAFT (REW-05, D-47) for Design and Julia: the kind streak moment. No number, no loss message, nothing sold.
  ///
  /// In en, this message translates to:
  /// **'Back on the case again! Detectives keep at it.'**
  String get kidStreakMoment;

  /// DRAFT (REW-01, D-47) for Design and Julia: session badge when a case was solved, until the server names it.
  ///
  /// In en, this message translates to:
  /// **'Case cracked'**
  String get kidSessionBadgeFinished;

  /// DRAFT (REW-01, D-47) for Design and Julia: session badge when time ran out.
  ///
  /// In en, this message translates to:
  /// **'Detective at work'**
  String get kidSessionBadgeTimeUp;

  /// DRAFT (REW-01, D-47) for Design and Julia: session badge when the case was left for another day.
  ///
  /// In en, this message translates to:
  /// **'Tried a tricky case'**
  String get kidSessionBadgeLeft;

  /// DRAFT (REW-01, D-47) for Design and Julia: session badge when the session paused (phone locked, app away).
  ///
  /// In en, this message translates to:
  /// **'Good start on a case'**
  String get kidSessionBadgePaused;

  /// No description provided for @kidNoBadgesYet.
  ///
  /// In en, this message translates to:
  /// **'Crack a case to earn your first badge!'**
  String get kidNoBadgesYet;

  /// No description provided for @kidBackToBadges.
  ///
  /// In en, this message translates to:
  /// **'Back to my badges'**
  String get kidBackToBadges;

  /// No description provided for @kidDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get kidDone;

  /// No description provided for @kidYouAreHere.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get kidYouAreHere;

  /// No description provided for @kidNextStop.
  ///
  /// In en, this message translates to:
  /// **'Next stop'**
  String get kidNextStop;

  /// No description provided for @kidStopAddBig.
  ///
  /// In en, this message translates to:
  /// **'Adding to 1000'**
  String get kidStopAddBig;

  /// No description provided for @kidStopTakeAwayBig.
  ///
  /// In en, this message translates to:
  /// **'Taking away to 1000'**
  String get kidStopTakeAwayBig;

  /// No description provided for @kidStopTrees.
  ///
  /// In en, this message translates to:
  /// **'Tree cases'**
  String get kidStopTrees;

  /// No description provided for @kidStopTrickyWords.
  ///
  /// In en, this message translates to:
  /// **'Tricky word cases'**
  String get kidStopTrickyWords;

  /// No description provided for @kidStopTotalAndDifference.
  ///
  /// In en, this message translates to:
  /// **'Burger cases'**
  String get kidStopTotalAndDifference;

  /// DRAFT (Figma section 15 LevelUp, 17 Nov): the heading of the peak moment for the last level. Nothing after it is promised.
  ///
  /// In en, this message translates to:
  /// **'You reached the top!'**
  String get kidReachedTop;

  /// No description provided for @kidNewTrailSoon.
  ///
  /// In en, this message translates to:
  /// **'A new trail opens soon. Keep your detective skills sharp!'**
  String get kidNewTrailSoon;

  /// No description provided for @kidQuickCheck.
  ///
  /// In en, this message translates to:
  /// **'A quick check!'**
  String get kidQuickCheck;

  /// No description provided for @kidQuickCheckBody.
  ///
  /// In en, this message translates to:
  /// **'A warm-up game with sums you know. No score.'**
  String get kidQuickCheckBody;

  /// No description provided for @kidLetsPlay.
  ///
  /// In en, this message translates to:
  /// **'Let\'s play'**
  String get kidLetsPlay;

  /// No description provided for @kidTrickierOne.
  ///
  /// In en, this message translates to:
  /// **'Ready for a trickier one?'**
  String get kidTrickierOne;

  /// No description provided for @kidTreeWordProblem.
  ///
  /// In en, this message translates to:
  /// **'Tree Word Problem'**
  String get kidTreeWordProblem;

  /// No description provided for @kidWordProblem.
  ///
  /// In en, this message translates to:
  /// **'Word Problem'**
  String get kidWordProblem;

  /// No description provided for @kidSameTreesWatchWords.
  ///
  /// In en, this message translates to:
  /// **'Same trees. Watch the words!'**
  String get kidSameTreesWatchWords;

  /// No description provided for @kidLetsGo.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go'**
  String get kidLetsGo;

  /// No description provided for @kidDoneForToday.
  ///
  /// In en, this message translates to:
  /// **'Done for today'**
  String get kidDoneForToday;

  /// SES-01, PAR-05: after a few cases in a sitting. Says stopping is fine; no count, no reward.
  ///
  /// In en, this message translates to:
  /// **'Good place to stop, detective.'**
  String get kidGoodPlaceToStop;

  /// No description provided for @kidOneMoreCase.
  ///
  /// In en, this message translates to:
  /// **'One more case'**
  String get kidOneMoreCase;

  /// No description provided for @kidOnARoll.
  ///
  /// In en, this message translates to:
  /// **'On a roll!'**
  String get kidOnARoll;

  /// No description provided for @kidCaseAfterCase.
  ///
  /// In en, this message translates to:
  /// **'Case after case. Detective work!'**
  String get kidCaseAfterCase;

  /// No description provided for @kidTryNewSkill.
  ///
  /// In en, this message translates to:
  /// **'Try a new skill'**
  String get kidTryNewSkill;

  /// No description provided for @kidNewStopOpened.
  ///
  /// In en, this message translates to:
  /// **'A new stop opened on your trail: {stop}.'**
  String kidNewStopOpened(String stop);

  /// No description provided for @kidSeeMyTrail.
  ///
  /// In en, this message translates to:
  /// **'See my trail'**
  String get kidSeeMyTrail;

  /// No description provided for @kidMySash.
  ///
  /// In en, this message translates to:
  /// **'My sash'**
  String get kidMySash;

  /// No description provided for @kidInYourSash.
  ///
  /// In en, this message translates to:
  /// **'It\'s in your sash. Your family sees it too.'**
  String get kidInYourSash;

  /// No description provided for @kidNextCase.
  ///
  /// In en, this message translates to:
  /// **'Next case'**
  String get kidNextCase;

  /// No description provided for @kidTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get kidTryAgain;

  /// No description provided for @setupYourChild.
  ///
  /// In en, this message translates to:
  /// **'your child'**
  String get setupYourChild;

  /// No description provided for @setupContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get setupContinue;

  /// No description provided for @setupTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get setupTryAgain;

  /// No description provided for @setupWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Personalized math.\nTargeted growth.'**
  String get setupWelcomeTitle;

  /// No description provided for @setupWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Bar-model word problems for ages 6 to 10, read aloud and drawn by your child. Made with Julia Fong\'s method.'**
  String get setupWelcomeBody;

  /// No description provided for @setupGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get setupGetStarted;

  /// No description provided for @setupHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get setupHaveAccount;

  /// No description provided for @setupNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Your child\'s first name'**
  String get setupNameTitle;

  /// No description provided for @setupNameSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only the first name. No last name.'**
  String get setupNameSubtitle;

  /// No description provided for @setupNameNote.
  ///
  /// In en, this message translates to:
  /// **'A nickname is fine. We use it to say hello, and it never goes to the AI.'**
  String get setupNameNote;

  /// No description provided for @setupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get setupNameLabel;

  /// No description provided for @setupAgeRange.
  ///
  /// In en, this message translates to:
  /// **'Auramath is for ages 6 to 10 for now.'**
  String get setupAgeRange;

  /// No description provided for @setupAgeTitle.
  ///
  /// In en, this message translates to:
  /// **'How old is {name}?'**
  String setupAgeTitle(String name);

  /// No description provided for @setupYearTitle.
  ///
  /// In en, this message translates to:
  /// **'What grade is {name} in?'**
  String setupYearTitle(String name);

  /// No description provided for @setupYearUsual.
  ///
  /// In en, this message translates to:
  /// **'Usual for age {age}'**
  String setupYearUsual(int age);

  /// No description provided for @setupKindergarten.
  ///
  /// In en, this message translates to:
  /// **'Kindergarten'**
  String get setupKindergarten;

  /// No description provided for @setupGrade1.
  ///
  /// In en, this message translates to:
  /// **'1st grade'**
  String get setupGrade1;

  /// No description provided for @setupGrade2.
  ///
  /// In en, this message translates to:
  /// **'2nd grade'**
  String get setupGrade2;

  /// No description provided for @setupGrade3.
  ///
  /// In en, this message translates to:
  /// **'3rd grade'**
  String get setupGrade3;

  /// No description provided for @setupGrade4.
  ///
  /// In en, this message translates to:
  /// **'4th grade'**
  String get setupGrade4;

  /// No description provided for @setupGrade5.
  ///
  /// In en, this message translates to:
  /// **'5th grade'**
  String get setupGrade5;

  /// No description provided for @setupStartTitle.
  ///
  /// In en, this message translates to:
  /// **'What is {name} confident in?'**
  String setupStartTitle(String name);

  /// No description provided for @setupStartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select all likely areas your child is confident in. In school order.'**
  String get setupStartSubtitle;

  /// No description provided for @setupCanCount100.
  ///
  /// In en, this message translates to:
  /// **'Counting to 100'**
  String get setupCanCount100;

  /// No description provided for @setupCanAdd100.
  ///
  /// In en, this message translates to:
  /// **'Adding to 100'**
  String get setupCanAdd100;

  /// No description provided for @setupCanSub100.
  ///
  /// In en, this message translates to:
  /// **'Taking away to 100'**
  String get setupCanSub100;

  /// No description provided for @setupCanAdd1000.
  ///
  /// In en, this message translates to:
  /// **'Adding to 1000'**
  String get setupCanAdd1000;

  /// No description provided for @setupCanSub1000.
  ///
  /// In en, this message translates to:
  /// **'Taking away to 1000'**
  String get setupCanSub1000;

  /// No description provided for @setupCanWordProblems.
  ///
  /// In en, this message translates to:
  /// **'Word problems with bars'**
  String get setupCanWordProblems;

  /// No description provided for @setupNotSure.
  ///
  /// In en, this message translates to:
  /// **'I\'m not sure'**
  String get setupNotSure;

  /// No description provided for @setupNotSureDetail.
  ///
  /// In en, this message translates to:
  /// **'Help me figure it out'**
  String get setupNotSureDetail;

  /// No description provided for @setupNotSureFromAge.
  ///
  /// In en, this message translates to:
  /// **'We\'ll start from {name}\'s age and find out'**
  String setupNotSureFromAge(String name);

  /// No description provided for @setupNotSureTitle.
  ///
  /// In en, this message translates to:
  /// **'No problem'**
  String get setupNotSureTitle;

  /// No description provided for @setupNotSureBody.
  ///
  /// In en, this message translates to:
  /// **'{name} starts where most {age}-year-olds do. A few quick sums find the real starting point. We email you what we found after the first session.'**
  String setupNotSureBody(String name, int age);

  /// No description provided for @setupNotSureBodyNoYear.
  ///
  /// In en, this message translates to:
  /// **'{name} starts where most children their age do. A few quick sums find the real starting point. We email you what we found after the first session.'**
  String setupNotSureBodyNoYear(String name);

  /// DRAFT, dev build_loop slice: the town has no first sums, so none are promised.
  ///
  /// In en, this message translates to:
  /// **'{name} starts where most {age}-year-olds do.'**
  String setupNotSureTownBody(String name, int age);

  /// No description provided for @setupNotSureTownBodyNoYear.
  ///
  /// In en, this message translates to:
  /// **'{name} starts where most children their age do.'**
  String setupNotSureTownBodyNoYear(String name);

  /// No description provided for @setupNotSureTown.
  ///
  /// In en, this message translates to:
  /// **'It changes as they go'**
  String get setupNotSureTown;

  /// No description provided for @setupNotSureTownDetail.
  ///
  /// In en, this message translates to:
  /// **'Questions get easier or harder from how {name} answers.'**
  String setupNotSureTownDetail(String name);

  /// No description provided for @setupQuickSums.
  ///
  /// In en, this message translates to:
  /// **'Four quick sums first'**
  String get setupQuickSums;

  /// No description provided for @setupQuickSumsDetail.
  ///
  /// In en, this message translates to:
  /// **'Before any word problem.'**
  String get setupQuickSumsDetail;

  /// No description provided for @setupEmailAfter.
  ///
  /// In en, this message translates to:
  /// **'An email after the first session'**
  String get setupEmailAfter;

  /// No description provided for @setupEmailAfterDetail.
  ///
  /// In en, this message translates to:
  /// **'Telling you where {name} is, in plain words.'**
  String setupEmailAfterDetail(String name);

  /// No description provided for @setupGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'What would help most?'**
  String get setupGoalTitle;

  /// No description provided for @setupGoalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the one that fits best.'**
  String get setupGoalSubtitle;

  /// No description provided for @setupGoalConfidence.
  ///
  /// In en, this message translates to:
  /// **'Build confidence'**
  String get setupGoalConfidence;

  /// No description provided for @setupGoalConfidenceDetail.
  ///
  /// In en, this message translates to:
  /// **'Calm, positive practice'**
  String get setupGoalConfidenceDetail;

  /// No description provided for @setupGoalCatchUp.
  ///
  /// In en, this message translates to:
  /// **'Catch up'**
  String get setupGoalCatchUp;

  /// No description provided for @setupGoalCatchUpDetail.
  ///
  /// In en, this message translates to:
  /// **'Fill gaps from school'**
  String get setupGoalCatchUpDetail;

  /// No description provided for @setupGoalAhead.
  ///
  /// In en, this message translates to:
  /// **'Get ahead'**
  String get setupGoalAhead;

  /// No description provided for @setupGoalAheadDetail.
  ///
  /// In en, this message translates to:
  /// **'Stretch with harder cases'**
  String get setupGoalAheadDetail;

  /// No description provided for @setupGoalWordProblems.
  ///
  /// In en, this message translates to:
  /// **'Word problems'**
  String get setupGoalWordProblems;

  /// No description provided for @setupGoalWordProblemsDetail.
  ///
  /// In en, this message translates to:
  /// **'Reading and drawing them'**
  String get setupGoalWordProblemsDetail;

  /// No description provided for @setupGoalSchool.
  ///
  /// In en, this message translates to:
  /// **'Do well in the school curriculum'**
  String get setupGoalSchool;

  /// No description provided for @setupGoalSchoolDetail.
  ///
  /// In en, this message translates to:
  /// **'Keep up with math at school'**
  String get setupGoalSchoolDetail;

  /// No description provided for @setupGoalNotSure.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet'**
  String get setupGoalNotSure;

  /// No description provided for @setupGoalNotSureDetail.
  ///
  /// In en, this message translates to:
  /// **'That is fine too'**
  String get setupGoalNotSureDetail;

  /// No description provided for @setupDataTitle.
  ///
  /// In en, this message translates to:
  /// **'What we hold about {name}'**
  String setupDataTitle(String name);

  /// No description provided for @setupDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'And who sees it.'**
  String get setupDataSubtitle;

  /// No description provided for @setupDataStored.
  ///
  /// In en, this message translates to:
  /// **'Stored on Google Cloud'**
  String get setupDataStored;

  /// No description provided for @setupDataStoredDetail.
  ///
  /// In en, this message translates to:
  /// **'On Google Cloud servers.'**
  String get setupDataStoredDetail;

  /// No description provided for @setupDataTaps.
  ///
  /// In en, this message translates to:
  /// **'Every tap in a lesson'**
  String get setupDataTaps;

  /// No description provided for @setupDataTapsDetail.
  ///
  /// In en, this message translates to:
  /// **'So the tutor can see how the sum went. Never typed words.'**
  String get setupDataTapsDetail;

  /// No description provided for @setupDataNoAi.
  ///
  /// In en, this message translates to:
  /// **'Nothing personal goes to the AI'**
  String get setupDataNoAi;

  /// No description provided for @setupDataNoAiDetail.
  ///
  /// In en, this message translates to:
  /// **'The tutor never sees a name or a birthday.'**
  String get setupDataNoAiDetail;

  /// No description provided for @setupDataFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name, age, grade'**
  String get setupDataFirstName;

  /// No description provided for @setupDataFirstNameDetail.
  ///
  /// In en, this message translates to:
  /// **'And what was practiced. No gender, no birthday.'**
  String get setupDataFirstNameDetail;

  /// DRAFT (ACC-10) for Legal and Julia: the processors, under D-15/D-50. Not final wording.
  ///
  /// In en, this message translates to:
  /// **'Who helps us'**
  String get setupDataHelpers;

  /// DRAFT (ACC-10) for Legal and Julia. Names the model provider, the voice service and email, as ACC-10 asks. The email service is not chosen yet (BE-02).
  ///
  /// In en, this message translates to:
  /// **'Google Cloud runs Auramath, its AI model (Gemini) and its voice. An email service sends your sign-in emails and notes. They work only for us, and none of them gets a name.'**
  String get setupDataHelpersDetail;

  /// DRAFT (ACC-10) for Legal and Julia: her weekly summary during the home week.
  ///
  /// In en, this message translates to:
  /// **'Julia sees how families are doing'**
  String get setupDataJulia;

  /// DRAFT (ACC-10) for Legal and Julia. Confirm what the summary holds and whether it names the child.
  ///
  /// In en, this message translates to:
  /// **'During the home week, Julia, our teacher, gets a weekly summary of her families\' lessons.'**
  String get setupDataJuliaDetail;

  /// No description provided for @setupDataDelete.
  ///
  /// In en, this message translates to:
  /// **'Download or delete it any time'**
  String get setupDataDelete;

  /// No description provided for @setupDataDeleteDetail.
  ///
  /// In en, this message translates to:
  /// **'From the Family area, in one step, for the whole family.'**
  String get setupDataDeleteDetail;

  /// No description provided for @setupDataWho.
  ///
  /// In en, this message translates to:
  /// **'Who else sees anything'**
  String get setupDataWho;

  /// No description provided for @setupDataAi.
  ///
  /// In en, this message translates to:
  /// **'The AI that runs the lesson'**
  String get setupDataAi;

  /// No description provided for @setupDataAiDetail.
  ///
  /// In en, this message translates to:
  /// **'Gemini, on Google Cloud. It sees the problem and the taps, never a name, age or anything about your family.'**
  String get setupDataAiDetail;

  /// No description provided for @setupDataVoice.
  ///
  /// In en, this message translates to:
  /// **'The voice that reads aloud'**
  String get setupDataVoice;

  /// No description provided for @setupDataVoiceDetail.
  ///
  /// In en, this message translates to:
  /// **'Google Cloud\'s voice. It gets the words on screen, nothing about your child.'**
  String get setupDataVoiceDetail;

  /// No description provided for @setupDataEmail.
  ///
  /// In en, this message translates to:
  /// **'The email service'**
  String get setupDataEmail;

  /// No description provided for @setupDataEmailDetail.
  ///
  /// In en, this message translates to:
  /// **'Sends your sign-in emails and notes to your address only.'**
  String get setupDataEmailDetail;

  /// No description provided for @setupDataJuliaName.
  ///
  /// In en, this message translates to:
  /// **'Julia Fong'**
  String get setupDataJuliaName;

  /// No description provided for @setupDataJuliaWeekly.
  ///
  /// In en, this message translates to:
  /// **'Gets a weekly summary of her families\' progress, by first name only.'**
  String get setupDataJuliaWeekly;

  /// No description provided for @setupDataConsent.
  ///
  /// In en, this message translates to:
  /// **'I am {name}\'s parent or guardian. I agree to this for {name}.'**
  String setupDataConsent(String name);

  /// No description provided for @setupAgree.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get setupAgree;

  /// No description provided for @setupSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save {name}\'s place'**
  String setupSaveTitle(String name);

  /// No description provided for @setupSaveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One family account, so progress follows your child to any phone.'**
  String get setupSaveSubtitle;

  /// No description provided for @setupSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving {name}\'s place…'**
  String setupSaving(String name);

  /// No description provided for @setupContinueApple.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple'**
  String get setupContinueApple;

  /// No description provided for @setupContinueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get setupContinueGoogle;

  /// No description provided for @setupUseEmail.
  ///
  /// In en, this message translates to:
  /// **'Use my email'**
  String get setupUseEmail;

  /// No description provided for @setupEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get setupEmailLabel;

  /// No description provided for @setupEmailMeLink.
  ///
  /// In en, this message translates to:
  /// **'Email me a sign-in link'**
  String get setupEmailMeLink;

  /// No description provided for @setupOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get setupOr;

  /// No description provided for @setupTerms.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the terms and privacy notice.'**
  String get setupTerms;

  /// No description provided for @setupEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Type the email address to send the link to.'**
  String get setupEmailInvalid;

  /// No description provided for @setupAppleOff.
  ///
  /// In en, this message translates to:
  /// **'Apple sign-in isn\'t switched on for this server yet.'**
  String get setupAppleOff;

  /// No description provided for @setupEmailOff.
  ///
  /// In en, this message translates to:
  /// **'This server can\'t send email yet.'**
  String get setupEmailOff;

  /// No description provided for @setupSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create your family account'**
  String get setupSignInTitle;

  /// No description provided for @setupSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One family account. Your child never signs in.'**
  String get setupSignInSubtitle;

  /// No description provided for @setupCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get setupCheckTitle;

  /// No description provided for @setupCheckBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the link we sent to your email. It works once, for 15 minutes.'**
  String get setupCheckBody;

  /// No description provided for @setupCheckBodyTo.
  ///
  /// In en, this message translates to:
  /// **'Tap the link we sent to {email}. It works once, for 15 minutes.'**
  String setupCheckBodyTo(String email);

  /// No description provided for @setupSendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send it again'**
  String get setupSendAgain;

  /// No description provided for @setupSentAgain.
  ///
  /// In en, this message translates to:
  /// **'Sent again. Check your spam folder too.'**
  String get setupSentAgain;

  /// No description provided for @setupWrongEmail.
  ///
  /// In en, this message translates to:
  /// **'Not your email?'**
  String get setupWrongEmail;

  /// No description provided for @setupTappedLink.
  ///
  /// In en, this message translates to:
  /// **'I tapped the link'**
  String get setupTappedLink;

  /// No description provided for @setupLinkNotYet.
  ///
  /// In en, this message translates to:
  /// **'The link hasn\'t opened on this phone yet. Open the email on this phone and tap the link.'**
  String get setupLinkNotYet;

  /// No description provided for @setupDevLink.
  ///
  /// In en, this message translates to:
  /// **'Open the link (dev only)'**
  String get setupDevLink;

  /// No description provided for @setupCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Or type the 6-digit code from the email'**
  String get setupCodeLabel;

  /// No description provided for @setupCodeUse.
  ///
  /// In en, this message translates to:
  /// **'Sign in with the code'**
  String get setupCodeUse;

  /// No description provided for @setupCodeSix.
  ///
  /// In en, this message translates to:
  /// **'The code is 6 numbers.'**
  String get setupCodeSix;

  /// No description provided for @setupVerifying.
  ///
  /// In en, this message translates to:
  /// **'Signing you in…'**
  String get setupVerifying;

  /// No description provided for @setupSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get setupSignedIn;

  /// No description provided for @setupLinkMissing.
  ///
  /// In en, this message translates to:
  /// **'This link has no sign-in code in it. Ask for a new one.'**
  String get setupLinkMissing;

  /// No description provided for @setupBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get setupBackToSignIn;

  /// No description provided for @setupReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s work is ready.'**
  String setupReadyTitle(String name);

  /// No description provided for @setupReadyBody.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s turn: let them try today\'s tutor-set work. We will send you an update of their progress from today.'**
  String setupReadyBody(String name);

  /// No description provided for @setupReadyNoHelp.
  ///
  /// In en, this message translates to:
  /// **'Please don\'t help with the sums'**
  String get setupReadyNoHelp;

  /// No description provided for @setupReadyNoHelpDetail.
  ///
  /// In en, this message translates to:
  /// **'The tutor needs to see what {name} can do alone. Sit nearby if you like.'**
  String setupReadyNoHelpDetail(String name);

  /// No description provided for @setupReadyMeet.
  ///
  /// In en, this message translates to:
  /// **'Meet the tutor together'**
  String get setupReadyMeet;

  /// No description provided for @setupReadyMeetDetail.
  ///
  /// In en, this message translates to:
  /// **'It will tell {name} it is a computer helper, an AI, with you there.'**
  String setupReadyMeetDetail(String name);

  /// No description provided for @setupHandOver.
  ///
  /// In en, this message translates to:
  /// **'Hand over to {name}'**
  String setupHandOver(String name);

  /// No description provided for @setupOwnPhone.
  ///
  /// In en, this message translates to:
  /// **'{name} has their own phone'**
  String setupOwnPhone(String name);

  /// No description provided for @setupLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock the Family area'**
  String get setupLockTitle;

  /// No description provided for @setupLockBody.
  ///
  /// In en, this message translates to:
  /// **'So only you can change settings or see the book.'**
  String get setupLockBody;

  /// No description provided for @setupUseFaceId.
  ///
  /// In en, this message translates to:
  /// **'Use Face ID'**
  String get setupUseFaceId;

  /// No description provided for @setupUsePasscode.
  ///
  /// In en, this message translates to:
  /// **'Use a passcode'**
  String get setupUsePasscode;

  /// D-2026-12-24-13: on a phone the family shares, Face ID is offered only after the grown-up confirms it is their own face.
  ///
  /// In en, this message translates to:
  /// **'Is the face saved in this phone\'s Face ID yours, not your child\'s?'**
  String get setupFaceIdConfirm;

  /// No description provided for @setupFaceIdYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, it\'s mine'**
  String get setupFaceIdYes;

  /// No description provided for @setupFaceIdNo.
  ///
  /// In en, this message translates to:
  /// **'No, use a passcode'**
  String get setupFaceIdNo;

  /// No description provided for @setupFaceIdFailed.
  ///
  /// In en, this message translates to:
  /// **'Face ID didn\'t work. You can use a passcode instead.'**
  String get setupFaceIdFailed;

  /// No description provided for @setupFaceIdMissing.
  ///
  /// In en, this message translates to:
  /// **'Face ID isn\'t set up on this phone. Use a passcode instead.'**
  String get setupFaceIdMissing;

  /// No description provided for @setupPassTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock the Family area'**
  String get setupPassTitle;

  /// No description provided for @setupPassBody.
  ///
  /// In en, this message translates to:
  /// **'{digits} only you know. {name} never sees this part.'**
  String setupPassBody(String digits, String name);

  /// No description provided for @setupPassDigits.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{One digit} other{{n} digits}}'**
  String setupPassDigits(int n);

  /// No description provided for @setupPassFour.
  ///
  /// In en, this message translates to:
  /// **'Four digits'**
  String get setupPassFour;

  /// No description provided for @setupPassAgainTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock the Family area'**
  String get setupPassAgainTitle;

  /// No description provided for @setupPassAgainBody.
  ///
  /// In en, this message translates to:
  /// **'Type it once more to be sure.'**
  String get setupPassAgainBody;

  /// No description provided for @setupPassMismatch.
  ///
  /// In en, this message translates to:
  /// **'Those did not match. Start again.'**
  String get setupPassMismatch;

  /// No description provided for @setupPassSet.
  ///
  /// In en, this message translates to:
  /// **'Passcode set'**
  String get setupPassSet;

  /// No description provided for @setupPassShort.
  ///
  /// In en, this message translates to:
  /// **'The passcode is {n} digits.'**
  String setupPassShort(int n);

  /// No description provided for @setupPassAlreadySet.
  ///
  /// In en, this message translates to:
  /// **'Your family has a passcode'**
  String get setupPassAlreadySet;

  /// No description provided for @setupPassAlreadySetBody.
  ///
  /// In en, this message translates to:
  /// **'It was set on another phone. Use it to open the Family area here too.'**
  String get setupPassAlreadySetBody;

  /// No description provided for @setupJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join {name}\'s phone'**
  String setupJoinTitle(String name);

  /// No description provided for @setupJoinBody.
  ///
  /// In en, this message translates to:
  /// **'On {name}\'s phone, open Auramath, tap I\'m a kid and type this code.'**
  String setupJoinBody(String name);

  /// No description provided for @setupWorksOnce.
  ///
  /// In en, this message translates to:
  /// **'Works once, for {time}. Five tries.'**
  String setupWorksOnce(String time);

  /// No description provided for @setupCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Codes last 10 minutes. Show a new one when you are both ready.'**
  String get setupCodeExpired;

  /// No description provided for @setupProgressFollows.
  ///
  /// In en, this message translates to:
  /// **'Progress follows {name}'**
  String setupProgressFollows(String name);

  /// No description provided for @setupProgressFollowsDetail.
  ///
  /// In en, this message translates to:
  /// **'Lessons continue from any phone in the family.'**
  String get setupProgressFollowsDetail;

  /// No description provided for @setupJoinDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get setupJoinDone;

  /// No description provided for @setupNewCode.
  ///
  /// In en, this message translates to:
  /// **'Show a new code'**
  String get setupNewCode;

  /// DRAFT, for Julia and design (no Figma frame): the case partner's small thinking cue when the tutor's decision takes over a second (NFR-05). Never a spinner; the child can carry on.
  ///
  /// In en, this message translates to:
  /// **'Hmm, let me think.'**
  String get lessonThinking;

  /// DRAFT, for Julia and design (no Figma frame), AI-09: the tutor offers to read the question again after quick wrong answers. The question is read aloud as it opens.
  ///
  /// In en, this message translates to:
  /// **'Let\'s read it again'**
  String get lessonReadAgainTitle;

  /// DRAFT, for Julia (AI-09): closes the read-again prompt.
  ///
  /// In en, this message translates to:
  /// **'Back to my drawing'**
  String get lessonReadAgainBack;

  /// DRAFT, for Julia and design (no Figma frame), AI-10: the first help on a case that looks new links to one the child solved.
  ///
  /// In en, this message translates to:
  /// **'You\'ve solved one like this'**
  String get lessonSeenBeforeTitle;

  /// DRAFT, for Julia (AI-10): above a peek at the earlier case.
  ///
  /// In en, this message translates to:
  /// **'Remember this case? You cracked it. This one works the same way.'**
  String get lessonSeenBeforeLinked;

  /// DRAFT, for Julia (AI-10): when the decision names no earlier case, or this phone doesn't have it.
  ///
  /// In en, this message translates to:
  /// **'You\'ve cracked a case like this before. How did you draw it?'**
  String get lessonSeenBeforeNoCase;

  /// DRAFT, for Julia (AI-10): closes the seen-before prompt.
  ///
  /// In en, this message translates to:
  /// **'Back to my case'**
  String get lessonSeenBeforeBack;

  /// DRAFT, for Julia and design (no Figma frame), AI-08: above three faces after a solved case, ages 7 and up. Optional; Next works without a face.
  ///
  /// In en, this message translates to:
  /// **'How was that one?'**
  String get lessonRateAsk;

  /// DRAFT (prototype Rate, 16 Nov, AI-08): under the three faces.
  ///
  /// In en, this message translates to:
  /// **'Any answer is fine.'**
  String get lessonRateAnyAnswer;

  /// DRAFT (prototype Rate): the link under the faces; no face given.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get lessonRateSkip;

  /// KEY-DRAFT for Julia (QST-06, E7, BT25): above the method names, at most once a session after a right answer. Optional; a tap never changes credit.
  ///
  /// In en, this message translates to:
  /// **'How did you work it out?'**
  String get howWorkedOutAsk;

  /// KEY-DRAFT for Julia (QST-06 method name).
  ///
  /// In en, this message translates to:
  /// **'I counted on'**
  String get workedOutCountedOn;

  /// KEY-DRAFT for Julia (QST-06 method name).
  ///
  /// In en, this message translates to:
  /// **'I counted back'**
  String get workedOutCountedBack;

  /// KEY-DRAFT for Julia (QST-06 method name).
  ///
  /// In en, this message translates to:
  /// **'I used a bond'**
  String get workedOutUsedBond;

  /// KEY-DRAFT for Julia (QST-06 method name).
  ///
  /// In en, this message translates to:
  /// **'I made ten'**
  String get workedOutMadeTen;

  /// KEY-DRAFT for Julia (QST-06 method name).
  ///
  /// In en, this message translates to:
  /// **'I used tens and ones'**
  String get workedOutTensAndOnes;

  /// Policy line.quiet.draw-story (ASK-J42, not yet approved): W1's title when the library has no line.
  ///
  /// In en, this message translates to:
  /// **'Can you draw the story out?'**
  String get lessonDrawStoryOut;

  /// DRAFT (prototype W1, 16 Nov): under 'Can you draw the story out?'.
  ///
  /// In en, this message translates to:
  /// **'Let\'s do it together.'**
  String get lessonDrawTogether;

  /// DRAFT (prototype W1): the button that opens the board.
  ///
  /// In en, this message translates to:
  /// **'Let\'s draw'**
  String get lessonLetsDraw;

  /// DRAFT (prototype Y2, 16 Nov, AI-07 reminder at a natural break): under the praise on case cracked.
  ///
  /// In en, this message translates to:
  /// **'Your family will see this too.'**
  String get lessonFamilySees;

  /// DRAFT (AI-08): the happy face.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get lessonRateEasy;

  /// DRAFT (AI-08): the middle face.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get lessonRateOk;

  /// DRAFT (AI-08): the thinking face.
  ///
  /// In en, this message translates to:
  /// **'Tricky'**
  String get lessonRateTricky;

  /// DRAFT, for Julia (AI-08): the kind line about checking work after 'Easy'. Shown back only as a teaching moment.
  ///
  /// In en, this message translates to:
  /// **'Easy ones are worth a check too. A quick look at your sum keeps them easy.'**
  String get lessonRateSaidEasy;

  /// DRAFT, for Julia (AI-08): after 'OK'.
  ///
  /// In en, this message translates to:
  /// **'Thanks for telling me. Checking each step helps every time.'**
  String get lessonRateSaidOk;

  /// DRAFT, for Julia (AI-08): after 'Tricky'.
  ///
  /// In en, this message translates to:
  /// **'Tricky cases take care. Checking each bar helped you crack it.'**
  String get lessonRateSaidTricky;

  /// DRAFT, for Julia and design (no Figma frame), AI-07: the first-meeting scene, once per child before their first lesson, with the grown-up there.
  ///
  /// In en, this message translates to:
  /// **'Meet your tutor'**
  String get kidMeetTitle;

  /// DRAFT, for Julia (AI-07): a note for the grown-up at the top of the first-meeting scene.
  ///
  /// In en, this message translates to:
  /// **'Parent or caregiver: please stay for this part.'**
  String get kidMeetGrownUp;

  /// DRAFT, for Julia (AI-07): line 1 of the case partner's disclosure. A line the content bundle serves (policy line.intro.*) replaces these.
  ///
  /// In en, this message translates to:
  /// **'Hi! I\'m your tutor. I help you crack math cases.'**
  String get kidMeetLine1;

  /// DRAFT, for Julia (AI-07): line 2, the disclosure itself.
  ///
  /// In en, this message translates to:
  /// **'I\'m a computer helper, an AI. I\'m not a person.'**
  String get kidMeetLine2;

  /// DRAFT, for Julia (AI-07): line 3.
  ///
  /// In en, this message translates to:
  /// **'Julia\'s team wrote my rules. I can make mistakes, so if something looks odd, tell your family.'**
  String get kidMeetLine3;

  /// DRAFT, for Julia (AI-07): line 4.
  ///
  /// In en, this message translates to:
  /// **'Your family can see your work.'**
  String get kidMeetLine4;

  /// DRAFT (AI-07): ends the first-meeting scene and opens the first lesson.
  ///
  /// In en, this message translates to:
  /// **'Let\'s start'**
  String get kidMeetStart;

  /// DRAFT, for Julia and design (Figma 37.2 not built yet), TUT-09: a Help me choice on the sum steps; the number sentence shows each number's name under it, beside the bars.
  ///
  /// In en, this message translates to:
  /// **'Show the sum in words'**
  String get lessonEasierSum;

  /// DRAFT (TUT-09): the word under the difference in the easier number sentence.
  ///
  /// In en, this message translates to:
  /// **'gap'**
  String get lessonSentenceGap;

  /// DRAFT (TUT-09): the word under the ? in the easier sentence for the total.
  ///
  /// In en, this message translates to:
  /// **'both'**
  String get lessonSentenceBoth;

  /// DRAFT, for Julia (TUT-05): the last button of Show me how. It opens a new problem of the same kind, so it can't say 'Back to the trees' (design review finding 23; Apoorv to confirm the label).
  ///
  /// In en, this message translates to:
  /// **'Now try a new one'**
  String get exampleNewOne;

  /// DRAFT, for Julia (TUT-10): the too-hard sheet's second way out (E1), after Something easier. The case is kept to offer back another day (problem_left).
  ///
  /// In en, this message translates to:
  /// **'Leave it for now'**
  String get lessonLeaveForNow;

  /// DRAFT, for Julia (TUT-16): a button on 'Which tree does it mean?' (H1-4a, H1-4b), naming one of the two things in the story.
  ///
  /// In en, this message translates to:
  /// **'The {name}'**
  String lessonItIs(String name);

  /// DRAFT, for Julia (TUT-16): what a screen reader says for the H1-4b highlight, since color is not the only signal.
  ///
  /// In en, this message translates to:
  /// **'\'It\' and the {name} are in the same color.'**
  String lessonItHighlighted(String name);

  /// DRAFT, for Julia and Design (TUT-18): the detour pause, a strip at the top of a side lesson saying the case is paused with its board kept. No Figma frame yet.
  ///
  /// In en, this message translates to:
  /// **'Your case is waiting. Your drawing is kept.'**
  String get lessonDetourPaused;

  /// DRAFT, for Julia (NFR-06): the speaker button's label on every child screen, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Read it to me'**
  String get kidReadToMe;

  /// DRAFT, for Julia (TUT-06): what a screen reader says for the H1-6 picture.
  ///
  /// In en, this message translates to:
  /// **'A parent and a child, side by side.'**
  String get lessonEverydayPicture;

  /// DRAFT, for Julia (TUT-06): the label under the grown-up in the H1-6 picture.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get lessonGrownUp;

  /// DRAFT, for Julia (TUT-06): the label under the child in the H1-6 picture.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get lessonYou;

  /// DRAFT, for Julia (TUT-17): bar-sense side lesson 1, from her slide 8 ('a longer bar represents a greater number'). Behind bar_sense_side_lessons.
  ///
  /// In en, this message translates to:
  /// **'A longer bar shows a bigger number.'**
  String get lessonBarSenseLine;

  /// DRAFT, for Julia (TUT-17): bar-sense lesson 1, the child taps the bar for the bigger number.
  ///
  /// In en, this message translates to:
  /// **'Which bar shows {n}?'**
  String lessonBarSenseAsk(int n);

  /// DRAFT, for Julia (TUT-17): bar-sense lesson 2, her words 'Let's compare 3 stars and 5 stars', for a child still unsure after lesson 1.
  ///
  /// In en, this message translates to:
  /// **'Let\'s compare {a} stars and {b} stars. Which row has more?'**
  String lessonStarsAsk(int a, int b);

  /// DRAFT, for Julia (TUT-17): bar-sense lesson 2, after the right row; the bars question comes again.
  ///
  /// In en, this message translates to:
  /// **'Yes! More stars make a longer row. Back to the bars.'**
  String get lessonStarsRight;

  /// DRAFT, for Julia (TUT-17): bar-sense lesson 1, after the right bar; then back to the case.
  ///
  /// In en, this message translates to:
  /// **'Yes! The longer bar shows the bigger number.'**
  String get lessonBarSenseRight;

  /// DRAFT (TUT-17): what a screen reader says for each bar in the bar-sense lesson, by its place (1 or 2), so it doesn't say the number.
  ///
  /// In en, this message translates to:
  /// **'Bar {n}'**
  String lessonBarLabel(int n);

  /// DRAFT (TUT-17): what a screen reader says for each row in the stars lesson, by its place (1 or 2).
  ///
  /// In en, this message translates to:
  /// **'Row {n}'**
  String lessonStarRow(int n);

  /// DRAFT, for Julia (LES-07, LES-15): what a screen reader says on a piece dropped in the wrong place; a tap puts it back in the tray, free.
  ///
  /// In en, this message translates to:
  /// **'Take it back'**
  String get lessonTakeBack;

  /// DRAFT (prototype 16 Nov): the word on the question strip's eye button (LES-02).
  ///
  /// In en, this message translates to:
  /// **'See'**
  String get lessonSee;

  /// What a screen reader says on the eye button that opens the whole question (LES-02). Figma: Prototype parts › Question strip.
  ///
  /// In en, this message translates to:
  /// **'See the question'**
  String get lessonSeeQuestion;

  /// DRAFT, for Julia and design (no Figma frame), LES-02: closes the whole question and returns to the same place.
  ///
  /// In en, this message translates to:
  /// **'Back to my work'**
  String get lessonQuestionBack;

  /// DRAFT, for Julia (LES-15): what a screen reader says on the board's undo key. An undo before a step is checked costs nothing.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get lessonUndo;

  /// DRAFT, for Julia (LES-16, no Figma frame): the line over each Quick sum.
  ///
  /// In en, this message translates to:
  /// **'Quick sums! Type the answer.'**
  String get kidQuickLine;

  /// DRAFT, for Julia (LES-16): after a first wrong Quick sum; it gets one more try. Avoids the forbidden 'try again'.
  ///
  /// In en, this message translates to:
  /// **'Check it and try one more time.'**
  String get kidQuickOneMore;

  /// DRAFT, for Julia (LES-16): a first wrong Quick sum that was a regrouping slip (a dropped carry, or the smaller digit taken from the larger).
  ///
  /// In en, this message translates to:
  /// **'Look at the ones first. Do you need to regroup?'**
  String get kidQuickRegroup;

  /// DRAFT, for Julia (LES-16, no Figma frame): the regrouping side lesson after a Quick sums slip, once the blocks are worked. The answer isn't given: the child types it on the one more try.
  ///
  /// In en, this message translates to:
  /// **'That\'s regrouping! Now try one more time.'**
  String get kidQuickSideDone;

  /// DRAFT, for Julia (LES-16): the button that ends Quick sums' regrouping side lesson.
  ///
  /// In en, this message translates to:
  /// **'Back to my sums'**
  String get kidQuickSideBack;

  /// DRAFT, for Julia (ACC-12, no Figma frame): the child's avatar picker's ribbon, and the name of the small avatar on Home that opens it.
  ///
  /// In en, this message translates to:
  /// **'Pick your detective'**
  String get kidPickAvatar;

  /// DRAFT, for Julia (ACC-12): saves the avatar the child picked.
  ///
  /// In en, this message translates to:
  /// **'That\'s me!'**
  String get kidPickAvatarSave;

  /// DRAFT, for Julia (ACC-12): the avatar couldn't be saved (offline, or the server said no).
  ///
  /// In en, this message translates to:
  /// **'That didn\'t save. Check the internet and tap again.'**
  String get kidPickAvatarFailed;

  /// DRAFT, for Julia (PAR-09): what a screen reader says for the lesson's drawing when the server sends no caption.
  ///
  /// In en, this message translates to:
  /// **'The child\'s drawing from this lesson'**
  String get guDrawingLabel;

  /// DRAFT, for Julia (ACC-12): this phone may not set the child's avatar (a sibling who has never had a lesson on this shared phone); a grown-up sets it in Edit child.
  ///
  /// In en, this message translates to:
  /// **'Ask your family to set your detective for you.'**
  String get kidPickAvatarAskGrownUp;

  /// DRAFT, for Julia (LES-16): after the run of five. No score or count.
  ///
  /// In en, this message translates to:
  /// **'Warmed up!'**
  String get kidQuickDone;

  /// DRAFT (prototype QS3, 16 Nov): under 'Warmed up!' after the run.
  ///
  /// In en, this message translates to:
  /// **'On to today.'**
  String get kidQuickOnToday;

  /// DRAFT (prototype QSgo): the end of the 3, 2, 1 count before the first sum.
  ///
  /// In en, this message translates to:
  /// **'Go!'**
  String get kidQuickGo;

  /// DRAFT (prototype QS2 tiers): the meter reaches its first mark. No count or score.
  ///
  /// In en, this message translates to:
  /// **'Charged up!'**
  String get kidQuickTier1;

  /// DRAFT (prototype QS2 tiers): the meter's second mark.
  ///
  /// In en, this message translates to:
  /// **'On fire!'**
  String get kidQuickTier2;

  /// DRAFT (prototype QS2 tiers): the meter's third mark.
  ///
  /// In en, this message translates to:
  /// **'Super charged!'**
  String get kidQuickTier3;

  /// DRAFT, for Julia (LES-16): after Quick sums, on to today's story problem.
  ///
  /// In en, this message translates to:
  /// **'On to a case'**
  String get kidQuickStory;

  /// DRAFT, for Julia (LES-16): after Quick sums, back to Home.
  ///
  /// In en, this message translates to:
  /// **'Back home'**
  String get kidQuickHome;

  /// DRAFT, for Julia (LES-14, prototype A3, 16 Nov; Figma A3 / 4.2 had 'What shall we do today?'): Choose today's title.
  ///
  /// In en, this message translates to:
  /// **'Which one first?'**
  String get kidTodayTitle;

  /// DRAFT, for Julia (LES-14): today's case, at the child's level.
  ///
  /// In en, this message translates to:
  /// **'A story problem'**
  String get kidTodayStory;

  /// DRAFT, for Julia (LES-14, LES-16): five quick sums at the child's level. Figma 4.2's Taking away is part of these.
  ///
  /// In en, this message translates to:
  /// **'Quick sums'**
  String get kidTodayQuick;

  /// DRAFT, for Julia (SES-07, Figma 25.3): WelcomeBack's second choice, after carrying on the last case; opens Choose today (LES-14).
  ///
  /// In en, this message translates to:
  /// **'Choose today\'s work'**
  String get kidWelcomeChooseToday;

  /// DRAFT, for Julia (LES-10): what a screen reader says on a word button under the question.
  ///
  /// In en, this message translates to:
  /// **'What does {word} mean?'**
  String kidWordWhat(String word);

  /// DRAFT, for Julia (LES-10, Figma J09): under the drawing for 'taller'. Julia (journey 36): 'better with a teaching of the drawing'.
  ///
  /// In en, this message translates to:
  /// **'Taller means it reaches higher. The taller one gets the longer bar.'**
  String get kidWordTaller;

  /// DRAFT, for Julia (LES-10, Figma J09): under the drawing for 'shorter'.
  ///
  /// In en, this message translates to:
  /// **'Shorter means it does not reach as high. The shorter one gets the shorter bar.'**
  String get kidWordShorter;

  /// DRAFT, for Julia (LES-10, CON-11): under the drawing for 'more' in a weight story.
  ///
  /// In en, this message translates to:
  /// **'More means it weighs more. The heavier one gets the longer bar.'**
  String get kidWordMore;

  /// DRAFT, for Julia (LES-10, CON-11): under the drawing for 'less' in a weight story.
  ///
  /// In en, this message translates to:
  /// **'Less means it weighs less. The lighter one gets the shorter bar.'**
  String get kidWordLess;

  /// DRAFT, for Julia (LES-10): closes a word's meaning.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get kidWordGotIt;

  /// DRAFT, for Julia and Apoorv (LES-12, name_quantities, M3; screen TBD): asks which number is the first thing's height, before drawing. The options come from the template.
  ///
  /// In en, this message translates to:
  /// **'How tall is the {a}?'**
  String lessonNameHowTall(String a);

  /// DRAFT, for Julia and Apoorv (LES-12, CON-11): the weight story's name_quantities question.
  ///
  /// In en, this message translates to:
  /// **'How heavy is the {a}?'**
  String lessonNameHowHeavy(String a);

  /// DRAFT, for Julia (LES-06, J36): what a screen reader says on an empty box of the number sentence.
  ///
  /// In en, this message translates to:
  /// **'Empty box'**
  String get lessonSentenceBox;

  /// DRAFT, for Julia (LES-06): the number sentence's sign, now +.
  ///
  /// In en, this message translates to:
  /// **'Add. Tap to take away.'**
  String get lessonSentenceAdd;

  /// DRAFT, for Julia (LES-06): the number sentence's sign, now −.
  ///
  /// In en, this message translates to:
  /// **'Take away. Tap to add.'**
  String get lessonSentenceTake;

  /// DRAFT, for Julia (LES-06, J36): sends the number sentence. Any equivalent form counts.
  ///
  /// In en, this message translates to:
  /// **'Check my sentence'**
  String get lessonSentenceCheck;

  /// DRAFT, for Julia (LES-06, J36): above the number sentence builder.
  ///
  /// In en, this message translates to:
  /// **'Make a number sentence for the {b}.'**
  String lessonSentenceTitle(String b);

  /// DRAFT, for Julia (CON-11): the sizing chip on a weight story's board, in place of Taller (policy choice_mass: heavier).
  ///
  /// In en, this message translates to:
  /// **'Heavier'**
  String get lessonHeavier;

  /// DRAFT, for Julia (CON-11): the sizing chip on a weight story's board, in place of Shorter.
  ///
  /// In en, this message translates to:
  /// **'Lighter'**
  String get lessonLighter;

  /// DRAFT, for Julia (CON-11): the question strip's word for the difference in a weight story ('128 more').
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get lessonMore;

  /// DRAFT, for Julia (CON-11): the question strip's word for the difference in a weight story ('128 less').
  ///
  /// In en, this message translates to:
  /// **'less'**
  String get lessonLess;

  /// DRAFT, for Key (ACC-12, TTR-01): picks a look or a tutor at random; the child sees it and can pick again.
  ///
  /// In en, this message translates to:
  /// **'Surprise me'**
  String get kidSurpriseMe;

  /// DRAFT, for Key (ACC-12): a look's name for screen readers until Key names the looks. Never a gender.
  ///
  /// In en, this message translates to:
  /// **'Look {n}'**
  String kidLookName(int n);

  /// DRAFT (TTR-01, contract 6): a tutor's name until Key names the tutors. Never the child's name (NFR-08).
  ///
  /// In en, this message translates to:
  /// **'Your tutor'**
  String get kidTutorPlaceholderName;

  /// DRAFT (TTR-01): a tutor tile's label until Key names the tutors.
  ///
  /// In en, this message translates to:
  /// **'Tutor {n}'**
  String kidTutorName(int n);

  /// DRAFT (TTR-06): a voice's label on My tutor until Key names the voices.
  ///
  /// In en, this message translates to:
  /// **'Voice {n}'**
  String kidVoiceName(int n);

  /// DRAFT (TTR-01, TTR-06): plays the tutor's or voice's hello sample.
  ///
  /// In en, this message translates to:
  /// **'Hear hello'**
  String get kidHearHello;

  /// DRAFT (ACC-12, TTR-01): saves the look, tutor, voice or world picked.
  ///
  /// In en, this message translates to:
  /// **'Choose this one'**
  String get kidChooseThis;

  /// DRAFT, for Key (ACC-12; prototype LookPick, 16 Nov): saves the look picked.
  ///
  /// In en, this message translates to:
  /// **'This is me!'**
  String get kidThisIsMe;

  /// DRAFT, for Key (TTR-01; prototype TutorPick, 16 Nov): saves the tutor picked.
  ///
  /// In en, this message translates to:
  /// **'This is my teacher!'**
  String get kidThisIsMyTutor;

  /// DRAFT, for Key (JRN-02; prototype Me, 16 Nov): under My look.
  ///
  /// In en, this message translates to:
  /// **'Change how you look'**
  String get kidMyLookNote;

  /// DRAFT, for Key (JRN-02; prototype Me, 16 Nov): under My tutor.
  ///
  /// In en, this message translates to:
  /// **'Pick who teaches you'**
  String get kidMyTutorNote;

  /// DRAFT, for Key (TTR-06; prototype Me, 16 Nov): under My tutor's voice.
  ///
  /// In en, this message translates to:
  /// **'How your teacher sounds'**
  String get kidMyVoiceNote;

  /// DRAFT, for Key (REW-22; prototype Me, 16 Nov): under My world.
  ///
  /// In en, this message translates to:
  /// **'Where your cases happen'**
  String get kidMyWorldNote;

  /// DRAFT, for Key (DEV-01; prototype A1, 16 Nov): under Who's learning today?
  ///
  /// In en, this message translates to:
  /// **'Tap your picture.'**
  String get kidTapYourPicture;

  /// DRAFT, for Julia (NFR-03; prototype ErrChild, 16 Nov): something failed on the child's side. Nothing red, no error code.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work'**
  String get kidErrTitle;

  /// DRAFT, for Julia (NFR-03; prototype ErrChild, 16 Nov): under That didn't work.
  ///
  /// In en, this message translates to:
  /// **'Let\'s give it another try.'**
  String get kidErrLine;

  /// DRAFT, for Julia (NFR-03; prototype ErrChild, 16 Nov): tries the read again.
  ///
  /// In en, this message translates to:
  /// **'Give it another try'**
  String get kidErrRetry;

  /// DRAFT, for Key (SES-07; prototype WelcomeBack, 16 Nov): back on a later day with no case waiting.
  ///
  /// In en, this message translates to:
  /// **'Ready for a case?'**
  String get kidReadyForACase;

  /// DRAFT, for Key (prototype ErrChild, 16 Nov): back to the child's Home.
  ///
  /// In en, this message translates to:
  /// **'Go home'**
  String get kidGoHome;

  /// DRAFT, for Key (ACC-01; prototype Open, 16 Nov): the ribbon on a fresh phone.
  ///
  /// In en, this message translates to:
  /// **'Hi! Ready to play?'**
  String get pairReadyToPlay;

  /// DRAFT, for Key (DEV-02; prototype Open, 16 Nov): a child pairs this phone.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get pairPlay;

  /// DRAFT, for Key (ACC-01; prototype Open, 16 Nov): a grown-up sets up.
  ///
  /// In en, this message translates to:
  /// **'Parents and caregivers'**
  String get pairParentsAndCarers;

  /// DRAFT, for Key (ACC-01; prototype Open, 16 Nov): a grown-up signs in.
  ///
  /// In en, this message translates to:
  /// **'Already set up? Sign in'**
  String get pairSetUpSignIn;

  /// DRAFT, for Key (DEV-01; prototype A1, 16 Nov): the grown-ups' way in, behind the passcode.
  ///
  /// In en, this message translates to:
  /// **'Family area'**
  String get pairFamilyArea;

  /// DRAFT (REW-22): a greyed world tile; no name, placeholder art.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get kidComingSoon;

  /// DRAFT (JRN-02): the Me screen's title; the child's own choices, no passcode.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get kidMe;

  /// DRAFT (JRN-02, AVT-01).
  ///
  /// In en, this message translates to:
  /// **'My look'**
  String get kidMyLook;

  /// DRAFT (JRN-02, TTR-06).
  ///
  /// In en, this message translates to:
  /// **'My tutor'**
  String get kidMyTutor;

  /// DRAFT (TTR-06): switch the tutor's voice.
  ///
  /// In en, this message translates to:
  /// **'My tutor\'s voice'**
  String get kidMyVoice;

  /// DRAFT (JRN-02, JRN-05): only with flags.worlds on and two or more worlds enabled.
  ///
  /// In en, this message translates to:
  /// **'My world'**
  String get kidMyWorld;

  /// DRAFT (REW-17): a world change applies from the next session.
  ///
  /// In en, this message translates to:
  /// **'Your new world starts next time.'**
  String get kidWorldNextTime;

  /// DRAFT (ACC-12, TTR-01): a look, tutor or world couldn't be saved.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t save. Check the internet and tap again.'**
  String get kidSaveFailed;

  /// DRAFT (REW-12): the cabinet's title. Earned badges only; never a count.
  ///
  /// In en, this message translates to:
  /// **'My badges'**
  String get kidBadgeCabinet;

  /// DRAFT (REW-12, REW-13): the cabinet with nothing earned yet says how badges come. No outline, no count, no badge named before it is earned.
  ///
  /// In en, this message translates to:
  /// **'Solve cases on your trail to earn badges.'**
  String get kidCabinetEmpty;

  /// DRAFT (prototype 16 Nov) for Julia: the heading over the session badge (Y3).
  ///
  /// In en, this message translates to:
  /// **'Today\'s badge'**
  String get kidTodaysBadge;

  /// DRAFT (prototype 16 Nov) for Julia: the ribbon over a stop medal (LevelUp, REW-08).
  ///
  /// In en, this message translates to:
  /// **'A new medal!'**
  String get kidNewMedal;

  /// DRAFT (prototype 16 Nov) for Julia: the line under a stop medal (LevelUp).
  ///
  /// In en, this message translates to:
  /// **'Your trail goes on. Time to try a new skill!'**
  String get kidTrailGoesOn;

  /// DRAFT (prototype 16 Nov) for Julia: the ribbon over a habit badge (Habit, REW-10).
  ///
  /// In en, this message translates to:
  /// **'A new badge!'**
  String get kidNewBadge;

  /// DRAFT (prototype 16 Nov) for Julia: Bar builder's line (Habit, B2).
  ///
  /// In en, this message translates to:
  /// **'You draw the bars yourself.'**
  String get kidHabitBarBuilder;

  /// DRAFT (prototype 16 Nov) for Julia: Careful reader's line (Habit, B2).
  ///
  /// In en, this message translates to:
  /// **'You read the question with care.'**
  String get kidHabitCarefulReader;

  /// DRAFT (prototype 16 Nov) for Julia: Learn it, do it's line (Habit, B2).
  ///
  /// In en, this message translates to:
  /// **'You learn a step, then do it on your own.'**
  String get kidHabitLearnItDoIt;

  /// DRAFT (prototype 16 Nov) for Julia: Double checker's line (Habit, B2).
  ///
  /// In en, this message translates to:
  /// **'You check your work and fix it.'**
  String get kidHabitDoubleChecker;

  /// DRAFT (prototype 16 Nov) for Julia: the ribbon over a land trophy (LandTrophy, REW-09).
  ///
  /// In en, this message translates to:
  /// **'A land trophy!'**
  String get kidLandTrophy;

  /// DRAFT (prototype 16 Nov) for Julia: the line under a land trophy (LandTrophy).
  ///
  /// In en, this message translates to:
  /// **'Every stop, all yours.'**
  String get kidEveryStop;

  /// DRAFT (prototype 16 Nov) for Julia: First Case flying into the cabinet (first_badge moment).
  ///
  /// In en, this message translates to:
  /// **'Into your badges!'**
  String get kidIntoYourBadges;

  /// DRAFT (prototype 16 Nov) for Julia: the streak moment's ribbon (Streak, REW-05); no number.
  ///
  /// In en, this message translates to:
  /// **'You came back!'**
  String get kidCameBack;

  /// DRAFT (prototype 16 Nov) for Julia: the streak moment's line (Streak, REW-05); never the child's name, no number.
  ///
  /// In en, this message translates to:
  /// **'Detectives who keep coming back get really good.'**
  String get kidKeepComingBack;

  /// DRAFT (prototype 16 Nov) for Julia: a stop medal's line in the cabinet (B2).
  ///
  /// In en, this message translates to:
  /// **'Your medal for {stop}.'**
  String kidMedalFor(String stop);

  /// DRAFT (prototype 16 Nov) for Julia: First Case's line in the cabinet (B2).
  ///
  /// In en, this message translates to:
  /// **'Your first case, cracked.'**
  String get kidFirstCaseLine;

  /// DRAFT (prototype 16 Nov) for Julia: a land trophy's line in the cabinet (B2).
  ///
  /// In en, this message translates to:
  /// **'You walked all of {land}.'**
  String kidWalkedAll(String land);

  /// DRAFT (prototype 16 Nov) for Julia: OtherPhone's way home instead of carrying on (DEV-05).
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get kidNotNow;

  /// DRAFT (prototype 16 Nov) for Julia: the cabinet's button home (B1).
  ///
  /// In en, this message translates to:
  /// **'Back home'**
  String get kidBackHome;

  /// catalogue.yaml ui_words explored (Key's word).
  ///
  /// In en, this message translates to:
  /// **'Explored'**
  String get kidTrailExplored;

  /// DRAFT (JRN-03): an earned stop's tag, beside its medal.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get kidTrailEarned;

  /// DRAFT (JRN-03): a later stop or the next land's teaser, for screen readers; nothing is named in the mist.
  ///
  /// In en, this message translates to:
  /// **'Still in the mist'**
  String get kidTrailMist;

  /// catalogue.yaml ui_words polish_me (Key's word, REW-08).
  ///
  /// In en, this message translates to:
  /// **'Polish me'**
  String get kidPolishMe;

  /// DRAFT (JRN-04): the lesson header's side path during a detour: the case paused, a short path to the skill, and back to the same step.
  ///
  /// In en, this message translates to:
  /// **'Side path'**
  String get kidSidePath;

  /// DRAFT (JRN-04): the way back on the side path.
  ///
  /// In en, this message translates to:
  /// **'Back to your case'**
  String get kidSidePathBack;

  /// DRAFT (JRN-03, prototype K2): the sign at the bottom of the Orchard path that shows the older stops again.
  ///
  /// In en, this message translates to:
  /// **'Look back'**
  String get kidTrailLookBack;

  /// DRAFT (JRN-03, prototype K2): under the land's name at the top of the Orchard path. Read on screen, never spoken by the tutor.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s trail'**
  String kidTrailOf(String name);

  /// DRAFT (SES-01, prototype TU): stop for today at the sitting's cap; nothing is lost.
  ///
  /// In en, this message translates to:
  /// **'Call it a day'**
  String get timeUpCallItADay;

  /// DRAFT (SES-01, prototype TU): the time-up line when a case is open on screen. No clock, no count (SES-02).
  ///
  /// In en, this message translates to:
  /// **'Good detective work. Finish this one, or call it a day?'**
  String get timeUpBodyFinish;

  /// DRAFT (SES-04, prototype LostNet): the ribbon while the lesson waits for the internet.
  ///
  /// In en, this message translates to:
  /// **'Lost the internet'**
  String get lostInternetTitle;

  /// DRAFT (SES-04, prototype LostNet).
  ///
  /// In en, this message translates to:
  /// **'Your drawing is safe. We\'ll keep going when it\'s back.'**
  String get lostInternetBody;

  /// DRAFT (PLAT-09, prototype NeedNet and LostNet): look for the internet again.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get kidCheckAgain;

  /// DRAFT (PLAT-09, prototype NeedNet).
  ///
  /// In en, this message translates to:
  /// **'Ask your family to check the Wi-Fi. Then tap Check again.'**
  String get lessonNeedInternetAsk;

  /// DRAFT (PAR-05): Time each day with no daily limit; the session cap still ends each lesson.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get guSetNoLimit;

  /// DRAFT (PAR-05): the label over the settings kept on this phone only (the bigger pad).
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get guSetThisPhone;

  /// DRAFT (PAR-05): a child's setting couldn't reach the server; it goes back to what it was.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Check the internet, then change it again.'**
  String get guSetOffline;

  /// DRAFT (PAR-05): the server refused a child's setting; it goes back to what it was.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t save. Please change it again.'**
  String get guSetNotSaved;

  /// DRAFT (PAR-05): read-aloud was turned on, but the server has it off for everyone for now; the switch goes back to off.
  ///
  /// In en, this message translates to:
  /// **'Read aloud isn\'t on in AuraMath yet, so it stays off for now.'**
  String get guSetReadAloudOff;

  /// DRAFT (PAR-05): a child's settings couldn't be read and none are kept on this phone.
  ///
  /// In en, this message translates to:
  /// **'These settings can\'t be read right now. Check the internet and come back.'**
  String get guSetCantRead;

  /// DRAFT (PAR-13, Figma 1046:7536 Settings): the row that opens Report a problem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblemRow;

  /// DRAFT (PAR-13, Figma 1046:7536 Settings): under Report a problem.
  ///
  /// In en, this message translates to:
  /// **'A lesson, a note or the app'**
  String get reportProblemRowDetail;

  /// DRAFT (PAR-13, Figma 1046:7734 Report): the screen's title.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportTitle;

  /// DRAFT (PAR-13, Figma 1046:7734 Report): under the title.
  ///
  /// In en, this message translates to:
  /// **'A person on the Auramath team reads every report.'**
  String get reportIntro;

  /// DRAFT (PAR-13, Figma 1046:7734 Report): the label over the cases to pick from.
  ///
  /// In en, this message translates to:
  /// **'What is it about?'**
  String get reportAbout;

  /// DRAFT (PAR-13): a case in Report a problem, named by the two things in its story ("Tree and Lamp").
  ///
  /// In en, this message translates to:
  /// **'{a} and {b}'**
  String reportCaseStory(String a, String b);

  /// DRAFT (PAR-13): a case from the last sessions when this phone doesn't know its story. Never an id.
  ///
  /// In en, this message translates to:
  /// **'A story problem'**
  String get reportCaseLabel;

  /// DRAFT (PAR-13): under a case: the child's first name and when it was shown ("Aarav, Wed, 18 Nov 4:05 pm"). On the parent's screen only.
  ///
  /// In en, this message translates to:
  /// **'{child}, {when}'**
  String reportCaseWhen(String child, String when);

  /// DRAFT (PAR-13): no session problems to report yet.
  ///
  /// In en, this message translates to:
  /// **'No lessons to pick from yet. Something else is always there.'**
  String get reportNoCases;

  /// DRAFT (PAR-13, Figma 1046:7734 Report): a report not about one problem.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportSomethingElse;

  /// DRAFT (PAR-13): under Something else.
  ///
  /// In en, this message translates to:
  /// **'The app, a note or an email'**
  String get reportSomethingElseDetail;

  /// DRAFT (PAR-13, Figma 1046:7734 Report): the label over the note.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get reportWhatHappened;

  /// DRAFT (PAR-13): the note's field label; the note is optional.
  ///
  /// In en, this message translates to:
  /// **'Your note (you can leave it out)'**
  String get reportNoteLabel;

  /// DRAFT (PAR-13, Figma 1046:7734 Report): the note's placeholder.
  ///
  /// In en, this message translates to:
  /// **'A sentence or two is plenty.'**
  String get reportNoteHint;

  /// DRAFT (PAR-13, D-15): the note screen asks people not to include names.
  ///
  /// In en, this message translates to:
  /// **'Please don\'t include names.'**
  String get reportNoNames;

  /// DRAFT (PAR-13, Figma 1046:7734 Report): sends the report.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get reportSend;

  /// DRAFT (PAR-13): the report couldn't reach the server.
  ///
  /// In en, this message translates to:
  /// **'Not sent. Check the internet, then send it again. Your note is still here.'**
  String get reportOffline;

  /// DRAFT (PAR-13): the server's 429, too many reports this hour.
  ///
  /// In en, this message translates to:
  /// **'That\'s a lot of reports in one hour. Please send this one a little later. Your note is still here.'**
  String get reportTooMany;

  /// DRAFT (PAR-13): the server's 404 for the session picked.
  ///
  /// In en, this message translates to:
  /// **'That lesson can\'t be found anymore. Pick another, or Something else.'**
  String get reportGone;

  /// DRAFT (PAR-13): the server refused the report (400).
  ///
  /// In en, this message translates to:
  /// **'That couldn\'t be sent. Please check the note, then send it again.'**
  String get reportNotSent;

  /// DRAFT (PAR-13, Figma 1046:7814 ReportSent): the title once sent.
  ///
  /// In en, this message translates to:
  /// **'Thank you'**
  String get reportThanksTitle;

  /// DRAFT (PAR-13, Figma 1046:7814): says Key will look at it. Figma's 'will write back' is left out: the backend doesn't promise a reply.
  ///
  /// In en, this message translates to:
  /// **'We have your report. A person at Key will look at it.'**
  String get reportThanksBody;

  /// DRAFT (PAR-13, Figma 1046:7814 ReportSent): the card's title.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get reportSentTitle;

  /// DRAFT (PAR-13, OPS-02): the card's line.
  ///
  /// In en, this message translates to:
  /// **'It goes into the team\'s weekly review of what the tutor wrote and said.'**
  String get reportSentBody;

  /// DRAFT (PAR-13, Figma 1046:7814 ReportSent): the button once sent.
  ///
  /// In en, this message translates to:
  /// **'Back to the Family area'**
  String get reportBackToFamily;

  /// DRAFT (REW-15, Figma CB1 1043:11224): the Home tile beside My trail and My badges, and the casebook's title. Never a count.
  ///
  /// In en, this message translates to:
  /// **'My casebook'**
  String get kidMyCasebook;

  /// DRAFT (REW-15, Figma CB1): the heading over today's solved cases (the family's home time zone).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get kidCasebookToday;

  /// DRAFT (REW-15, Figma CB1): the heading over the newest day before today. Older days show their date.
  ///
  /// In en, this message translates to:
  /// **'Last time'**
  String get kidCasebookLastTime;

  /// DRAFT (REW-15, Figma CB1): a day's heading with that day's session badge, e.g. 'Last time · badge: Checked it'. Never a count.
  ///
  /// In en, this message translates to:
  /// **'{day} · badge: {badge}'**
  String kidCasebookDayBadge(String day, String badge);

  /// DRAFT (REW-15): the casebook with no solved case yet, under the tutor. No count, no outline.
  ///
  /// In en, this message translates to:
  /// **'Your solved cases will live here.'**
  String get kidCasebookEmpty;

  /// DRAFT (REW-15, Figma CB2 1043:11315): the label over the case's final drawing (shown in capitals).
  ///
  /// In en, this message translates to:
  /// **'Your drawing'**
  String get kidCaseDrawing;

  /// DRAFT (REW-15): in place of the drawing for a case solved with nothing placed on the board.
  ///
  /// In en, this message translates to:
  /// **'You solved this one in your head.'**
  String get kidCaseInYourHead;

  /// DRAFT (REW-15): what a screen reader says for a case's story sticker, e.g. 'lemon tree sticker'.
  ///
  /// In en, this message translates to:
  /// **'{object} sticker'**
  String kidCaseSticker(String object);

  /// DRAFT (REW-15, Figma CB2): back from one case to where it was opened (the casebook or My badges).
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get kidBack;

  /// DRAFT (PAR-14): a Family area screen couldn't reach the server (no internet, or the server didn't answer). Plain words for a parent or caregiver; never the technical detail.
  ///
  /// In en, this message translates to:
  /// **'Can\'t connect right now. Please check the internet.'**
  String get guOffline;

  /// DRAFT (PAR-14): a Family area screen got an answer it couldn't use (a server error, or something unexpected). Plain words; never the technical detail.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work just now. Please give it a moment, then try again.'**
  String get guSomethingWrong;

  /// DRAFT (Figma section 15, 17 Nov): the sign at a land's last stop, its peak with the summit flag (or its medal once the level is passed). Never a number.
  ///
  /// In en, this message translates to:
  /// **'The peak'**
  String get kidThePeak;

  /// DRAFT (Figma section 15, 17 Nov): the sign where the child stands once every land is climbed (the last level's peak). Nothing is promised after it.
  ///
  /// In en, this message translates to:
  /// **'The top'**
  String get kidTheTop;

  /// DRAFT (Figma section 15 LevelUp, 17 Nov): the heading of the peak moment when the child passes a level. Replaces 'A new medal!'. No level number (REW-03).
  ///
  /// In en, this message translates to:
  /// **'You reached the peak!'**
  String get kidReachedPeak;

  /// DRAFT (Figma section 15 LevelUp, 17 Nov): the line under the peak moment, naming the next level's land. The Figma line with the level number switch off ('Level 3 opens: ...' is not used: no level on the child's side, REW-03).
  ///
  /// In en, this message translates to:
  /// **'A new land opens: {name}.'**
  String kidNewLandOpens(String name);

  /// DRAFT (Figma section 15 LevelUp, 17 Nov): the line under the last peak, e.g. 'You climbed every land in the Orchard!'. path is the trail's name.
  ///
  /// In en, this message translates to:
  /// **'You climbed every land in {path}!'**
  String kidClimbedEveryLand(String path);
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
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
