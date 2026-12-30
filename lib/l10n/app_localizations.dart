import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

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
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Know what you eat.'**
  String get splashTagline;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back.'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to see your scans and your personal score.'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get fieldRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get invalidEmail;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get login;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? Register'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get haveAccount;

  /// No description provided for @wrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password'**
  String get wrongCredentials;

  /// No description provided for @emailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email is already used'**
  String get emailTaken;

  /// No description provided for @accountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created'**
  String get accountCreated;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account.'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your profile and scans are saved to your account and synced across your devices.'**
  String get registerSubtitle;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @nameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 letters'**
  String get nameTooShort;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get passwordsDontMatch;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @levelExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get levelExcellent;

  /// No description provided for @levelGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get levelGood;

  /// No description provided for @levelPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get levelPoor;

  /// No description provided for @levelBad.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get levelBad;

  /// No description provided for @dietDiabetic.
  ///
  /// In en, this message translates to:
  /// **'Diabetic'**
  String get dietDiabetic;

  /// No description provided for @dietVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get dietVegetarian;

  /// No description provided for @dietVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get dietVegan;

  /// No description provided for @dietHalal.
  ///
  /// In en, this message translates to:
  /// **'Halal'**
  String get dietHalal;

  /// No description provided for @dietGlutenFree.
  ///
  /// In en, this message translates to:
  /// **'Gluten-free'**
  String get dietGlutenFree;

  /// No description provided for @dietLactose.
  ///
  /// In en, this message translates to:
  /// **'Lactose intolerant'**
  String get dietLactose;

  /// No description provided for @dietDiabeticHint.
  ///
  /// In en, this message translates to:
  /// **'Sugary products are scored lower'**
  String get dietDiabeticHint;

  /// No description provided for @dietVegetarianHint.
  ///
  /// In en, this message translates to:
  /// **'Warns about meat, fish and gelatin'**
  String get dietVegetarianHint;

  /// No description provided for @dietVeganHint.
  ///
  /// In en, this message translates to:
  /// **'Also warns about milk, eggs and honey'**
  String get dietVeganHint;

  /// No description provided for @dietHalalHint.
  ///
  /// In en, this message translates to:
  /// **'Warns about pork, alcohol and gelatin'**
  String get dietHalalHint;

  /// No description provided for @dietGlutenFreeHint.
  ///
  /// In en, this message translates to:
  /// **'Warns when gluten is present'**
  String get dietGlutenFreeHint;

  /// No description provided for @dietLactoseHint.
  ///
  /// In en, this message translates to:
  /// **'Warns when milk is present'**
  String get dietLactoseHint;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Your profile.'**
  String get profileTitle;

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick what applies to you. We use it to compute \"Your score\" and to warn you.'**
  String get profileSubtitle;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @scan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scan;

  /// No description provided for @ingredientPhoto.
  ///
  /// In en, this message translates to:
  /// **'Ingredient photo'**
  String get ingredientPhoto;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @nearbyStores.
  ///
  /// In en, this message translates to:
  /// **'Nearby stores'**
  String get nearbyStores;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @reduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get reduceMotion;

  /// No description provided for @reduceMotionHint.
  ///
  /// In en, this message translates to:
  /// **'Turns off 3D tilts, flips and shakes'**
  String get reduceMotionHint;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @hello.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}.'**
  String hello(String name);

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a product to see its score.'**
  String get homeSubtitle;

  /// No description provided for @enterBarcode.
  ///
  /// In en, this message translates to:
  /// **'Enter barcode'**
  String get enterBarcode;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode;

  /// No description provided for @invalidBarcode.
  ///
  /// In en, this message translates to:
  /// **'8 to 13 digits'**
  String get invalidBarcode;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @cameraError.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. Check the permission or enter the barcode by hand.'**
  String get cameraError;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at a barcode'**
  String get scanHint;

  /// No description provided for @barcodeFound.
  ///
  /// In en, this message translates to:
  /// **'Barcode found'**
  String get barcodeFound;

  /// No description provided for @riskNone.
  ///
  /// In en, this message translates to:
  /// **'No risk'**
  String get riskNone;

  /// No description provided for @riskLimited.
  ///
  /// In en, this message translates to:
  /// **'Limited risk'**
  String get riskLimited;

  /// No description provided for @riskModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate risk'**
  String get riskModerate;

  /// No description provided for @riskHigh.
  ///
  /// In en, this message translates to:
  /// **'High risk'**
  String get riskHigh;

  /// No description provided for @noteGluten.
  ///
  /// In en, this message translates to:
  /// **'Contains gluten'**
  String get noteGluten;

  /// No description provided for @noteMilk.
  ///
  /// In en, this message translates to:
  /// **'Contains milk (lactose)'**
  String get noteMilk;

  /// No description provided for @notePork.
  ///
  /// In en, this message translates to:
  /// **'Contains pork'**
  String get notePork;

  /// No description provided for @noteAlcohol.
  ///
  /// In en, this message translates to:
  /// **'Contains alcohol'**
  String get noteAlcohol;

  /// No description provided for @noteGelatin.
  ///
  /// In en, this message translates to:
  /// **'Contains gelatin (origin unknown)'**
  String get noteGelatin;

  /// No description provided for @noteMeat.
  ///
  /// In en, this message translates to:
  /// **'Contains meat or fish'**
  String get noteMeat;

  /// No description provided for @noteAnimal.
  ///
  /// In en, this message translates to:
  /// **'Contains animal products'**
  String get noteAnimal;

  /// No description provided for @noteSugar.
  ///
  /// In en, this message translates to:
  /// **'Too much sugar for your profile'**
  String get noteSugar;

  /// No description provided for @noteSugarVeryHigh.
  ///
  /// In en, this message translates to:
  /// **'Very sugary (22.5 g/100 g or more): not recommended with diabetes'**
  String get noteSugarVeryHigh;

  /// No description provided for @analyzing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing…'**
  String get analyzing;

  /// No description provided for @generalScore.
  ///
  /// In en, this message translates to:
  /// **'General score'**
  String get generalScore;

  /// No description provided for @yourScore.
  ///
  /// In en, this message translates to:
  /// **'Your score'**
  String get yourScore;

  /// No description provided for @estimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get estimated;

  /// No description provided for @notForYou.
  ///
  /// In en, this message translates to:
  /// **'Not recommended for your profile'**
  String get notForYou;

  /// No description provided for @nutrition.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutrition;

  /// No description provided for @additives.
  ///
  /// In en, this message translates to:
  /// **'Additives'**
  String get additives;

  /// No description provided for @organic.
  ///
  /// In en, this message translates to:
  /// **'Organic'**
  String get organic;

  /// No description provided for @cappedByAdditive.
  ///
  /// In en, this message translates to:
  /// **'High-risk additive: capped'**
  String get cappedByAdditive;

  /// No description provided for @cappedByNutrition.
  ///
  /// In en, this message translates to:
  /// **'Low nutritional quality: capped'**
  String get cappedByNutrition;

  /// No description provided for @cappedNoData.
  ///
  /// In en, this message translates to:
  /// **'Nutrition values unknown: capped'**
  String get cappedNoData;

  /// No description provided for @noNutritionData.
  ///
  /// In en, this message translates to:
  /// **'No nutrition data for this product.'**
  String get noNutritionData;

  /// No description provided for @fiber.
  ///
  /// In en, this message translates to:
  /// **'Fiber'**
  String get fiber;

  /// No description provided for @protein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get protein;

  /// No description provided for @fruitsVeg.
  ///
  /// In en, this message translates to:
  /// **'Fruits & vegetables'**
  String get fruitsVeg;

  /// No description provided for @calories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get calories;

  /// No description provided for @sugar.
  ///
  /// In en, this message translates to:
  /// **'Sugar'**
  String get sugar;

  /// No description provided for @saturatedFat.
  ///
  /// In en, this message translates to:
  /// **'Saturated fat'**
  String get saturatedFat;

  /// No description provided for @salt.
  ///
  /// In en, this message translates to:
  /// **'Salt'**
  String get salt;

  /// No description provided for @positives.
  ///
  /// In en, this message translates to:
  /// **'Positives'**
  String get positives;

  /// No description provided for @negatives.
  ///
  /// In en, this message translates to:
  /// **'Negatives'**
  String get negatives;

  /// No description provided for @noAdditives.
  ///
  /// In en, this message translates to:
  /// **'No additives. Great!'**
  String get noAdditives;

  /// No description provided for @noDescription.
  ///
  /// In en, this message translates to:
  /// **'Not in our database yet.'**
  String get noDescription;

  /// No description provided for @addedToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get addedToFavorites;

  /// No description provided for @removedFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get removedFromFavorites;

  /// No description provided for @noConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection.'**
  String get noConnection;

  /// No description provided for @noConnectionBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach Open Food Facts and this product isn\'t saved on your phone yet.'**
  String get noConnectionBody;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @offlineCopy.
  ///
  /// In en, this message translates to:
  /// **'Offline: saved copy'**
  String get offlineCopy;

  /// No description provided for @askAboutProduct.
  ///
  /// In en, this message translates to:
  /// **'Ask about this product'**
  String get askAboutProduct;

  /// No description provided for @howWeScored.
  ///
  /// In en, this message translates to:
  /// **'How we scored it'**
  String get howWeScored;

  /// No description provided for @per100g.
  ///
  /// In en, this message translates to:
  /// **'per 100 g'**
  String get per100g;

  /// No description provided for @ingredientsToWatch.
  ///
  /// In en, this message translates to:
  /// **'Ingredients to watch'**
  String get ingredientsToWatch;

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Unknown product.'**
  String get productNotFound;

  /// No description provided for @productNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'Barcode {barcode} isn\'t in Open Food Facts yet. Take a photo of the ingredient list and we\'ll estimate the score.'**
  String productNotFoundBody(String barcode);

  /// No description provided for @photographIngredients.
  ///
  /// In en, this message translates to:
  /// **'Photograph the ingredients'**
  String get photographIngredients;

  /// No description provided for @scanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get scanAgain;

  /// No description provided for @scanProduct.
  ///
  /// In en, this message translates to:
  /// **'Scan a product'**
  String get scanProduct;

  /// No description provided for @recentScans.
  ///
  /// In en, this message translates to:
  /// **'Recent scans'**
  String get recentScans;

  /// No description provided for @noScansYet.
  ///
  /// In en, this message translates to:
  /// **'No scans yet. Try your breakfast!'**
  String get noScansYet;

  /// No description provided for @sampleYogurt.
  ///
  /// In en, this message translates to:
  /// **'Plain yogurt (example)'**
  String get sampleYogurt;

  /// No description provided for @sampleBiscuits.
  ///
  /// In en, this message translates to:
  /// **'Chocolate biscuits (example)'**
  String get sampleBiscuits;

  /// No description provided for @sampleSoda.
  ///
  /// In en, this message translates to:
  /// **'Soda (example)'**
  String get sampleSoda;

  /// No description provided for @aiAnalysis.
  ///
  /// In en, this message translates to:
  /// **'AI analysis'**
  String get aiAnalysis;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'The AI is reading the label…'**
  String get aiThinking;

  /// No description provided for @sourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sourcesTitle;

  /// No description provided for @aiBadge.
  ///
  /// In en, this message translates to:
  /// **'ScanWise AI'**
  String get aiBadge;

  /// No description provided for @aiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'AI unavailable. The score above is computed on your phone with our own formula.'**
  String get aiUnavailable;

  /// No description provided for @aiUnavailableChat.
  ///
  /// In en, this message translates to:
  /// **'AI unavailable right now (no internet, or the ScanWise AI server can\'t be reached). Scores and allergy alerts still work on your phone.'**
  String get aiUnavailableChat;

  /// No description provided for @aiUnavailableLocal.
  ///
  /// In en, this message translates to:
  /// **'AI unavailable: no explanation for now. The estimate above uses only the additives (E-numbers) found in the text.'**
  String get aiUnavailableLocal;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask anything.'**
  String get chatTitle;

  /// No description provided for @chatIntro.
  ///
  /// In en, this message translates to:
  /// **'This conversation is only about this product: its values, its scores and your health profile.'**
  String get chatIntro;

  /// No description provided for @suggestGoodForMe.
  ///
  /// In en, this message translates to:
  /// **'Is it good for me?'**
  String get suggestGoodForMe;

  /// No description provided for @suggestHowMuch.
  ///
  /// In en, this message translates to:
  /// **'How much of it can I have?'**
  String get suggestHowMuch;

  /// No description provided for @suggestDaily.
  ///
  /// In en, this message translates to:
  /// **'Can I have it every day?'**
  String get suggestDaily;

  /// No description provided for @micUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Microphone unavailable'**
  String get micUnavailable;

  /// No description provided for @speak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get speak;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get listening;

  /// No description provided for @typeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Type your question'**
  String get typeQuestion;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @noTextFound.
  ///
  /// In en, this message translates to:
  /// **'No text found. Try a sharper photo.'**
  String get noTextFound;

  /// No description provided for @ocrFailed.
  ///
  /// In en, this message translates to:
  /// **'Text recognition failed'**
  String get ocrFailed;

  /// No description provided for @photoTitle.
  ///
  /// In en, this message translates to:
  /// **'No barcode? Photograph the label.'**
  String get photoTitle;

  /// No description provided for @photoIntro.
  ///
  /// In en, this message translates to:
  /// **'We read the ingredient list on your phone, then estimate a score.'**
  String get photoIntro;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get takePhoto;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// No description provided for @readingText.
  ///
  /// In en, this message translates to:
  /// **'Reading the text…'**
  String get readingText;

  /// No description provided for @recognizedText.
  ///
  /// In en, this message translates to:
  /// **'Recognized text'**
  String get recognizedText;

  /// No description provided for @recognizedTextHint.
  ///
  /// In en, this message translates to:
  /// **'You can correct the text before analyzing'**
  String get recognizedTextHint;

  /// No description provided for @analyze.
  ///
  /// In en, this message translates to:
  /// **'Analyze'**
  String get analyze;

  /// No description provided for @estimatedScore.
  ///
  /// In en, this message translates to:
  /// **'Estimated score'**
  String get estimatedScore;

  /// No description provided for @local.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get local;

  /// No description provided for @healthierAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Healthier alternatives'**
  String get healthierAlternatives;

  /// No description provided for @searchingAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Looking for better products…'**
  String get searchingAlternatives;

  /// No description provided for @noAlternatives.
  ///
  /// In en, this message translates to:
  /// **'No better product found in this category.'**
  String get noAlternatives;

  /// No description provided for @alternativesFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the alternatives right now.'**
  String get alternativesFailed;

  /// No description provided for @productSuitsYou.
  ///
  /// In en, this message translates to:
  /// **'This product suits your profile: no need to replace it.'**
  String get productSuitsYou;

  /// No description provided for @showAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Show alternatives anyway'**
  String get showAlternatives;

  /// No description provided for @noAiIdeas.
  ///
  /// In en, this message translates to:
  /// **'The AI found no reliable idea in its documents for this product.'**
  String get noAiIdeas;

  /// No description provided for @aiIdeas.
  ///
  /// In en, this message translates to:
  /// **'Ideas from the AI'**
  String get aiIdeas;

  /// No description provided for @whereToBuy.
  ///
  /// In en, this message translates to:
  /// **'Where to buy near me'**
  String get whereToBuy;

  /// No description provided for @soldInMorocco.
  ///
  /// In en, this message translates to:
  /// **'Sold in Morocco'**
  String get soldInMorocco;

  /// No description provided for @gpsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location unavailable: showing stores around Casablanca.'**
  String get gpsUnavailable;

  /// No description provided for @storesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load stores. Check your connection.'**
  String get storesUnavailable;

  /// No description provided for @noStores.
  ///
  /// In en, this message translates to:
  /// **'No supermarket found nearby.'**
  String get noStores;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get clearHistory;

  /// No description provided for @clearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all your scans? Favorites are kept.'**
  String get clearHistoryConfirm;

  /// No description provided for @noFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet. Tap the heart on a product page.'**
  String get noFavorites;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you a link to choose a new password.'**
  String get resetPasswordBody;

  /// No description provided for @resetEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Email sent. Check your inbox.'**
  String get resetEmailSent;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your email first (check your inbox).'**
  String get errorEmailNotConfirmed;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password too weak. Use at least 6 characters.'**
  String get errorWeakPassword;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server. Check your internet.'**
  String get errorNetwork;

  /// No description provided for @errorNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Supabase is not configured (SUPABASE_URL / SUPABASE_ANON_KEY in .env).'**
  String get errorNotConfigured;

  /// No description provided for @confirmEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Account created. Confirm your email, then log in.'**
  String get confirmEmailSent;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @photoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated'**
  String get photoUpdated;

  /// No description provided for @photoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Check your connection.'**
  String get photoUploadFailed;

  /// No description provided for @profileSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on your phone. It will sync when you\'re online.'**
  String get profileSavedOffline;

  /// No description provided for @photoScanName.
  ///
  /// In en, this message translates to:
  /// **'Ingredient photo'**
  String get photoScanName;

  /// No description provided for @dietHypertension.
  ///
  /// In en, this message translates to:
  /// **'Hypertension'**
  String get dietHypertension;

  /// No description provided for @dietHypertensionHint.
  ///
  /// In en, this message translates to:
  /// **'Salty products and sodium additives are scored lower'**
  String get dietHypertensionHint;

  /// No description provided for @dietHighCholesterol.
  ///
  /// In en, this message translates to:
  /// **'High cholesterol'**
  String get dietHighCholesterol;

  /// No description provided for @dietHighCholesterolHint.
  ///
  /// In en, this message translates to:
  /// **'Saturated fat and hydrogenated oils are flagged'**
  String get dietHighCholesterolHint;

  /// No description provided for @noteSaltVeryHigh.
  ///
  /// In en, this message translates to:
  /// **'Very salty (more than 1.5 g/100 g): not recommended with hypertension'**
  String get noteSaltVeryHigh;

  /// No description provided for @noteSaltModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderately salty (more than 0.3 g/100 g)'**
  String get noteSaltModerate;

  /// No description provided for @noteSodiumAdditive.
  ///
  /// In en, this message translates to:
  /// **'Contains sodium additives (nitrite, glutamate…)'**
  String get noteSodiumAdditive;

  /// No description provided for @noteSaturatedFat.
  ///
  /// In en, this message translates to:
  /// **'High in saturated fat (more than 5 g/100 g): not recommended with high cholesterol'**
  String get noteSaturatedFat;

  /// No description provided for @noteSaturatedFatModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate in saturated fat (more than 1.5 g/100 g)'**
  String get noteSaturatedFatModerate;

  /// No description provided for @noteTransFat.
  ///
  /// In en, this message translates to:
  /// **'Contains hydrogenated oil (trans fat): avoid with high cholesterol'**
  String get noteTransFat;

  /// No description provided for @allergenGluten.
  ///
  /// In en, this message translates to:
  /// **'Gluten'**
  String get allergenGluten;

  /// No description provided for @allergenCrustaceans.
  ///
  /// In en, this message translates to:
  /// **'Crustaceans'**
  String get allergenCrustaceans;

  /// No description provided for @allergenEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get allergenEggs;

  /// No description provided for @allergenFish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get allergenFish;

  /// No description provided for @allergenPeanuts.
  ///
  /// In en, this message translates to:
  /// **'Peanuts'**
  String get allergenPeanuts;

  /// No description provided for @allergenSoy.
  ///
  /// In en, this message translates to:
  /// **'Soy'**
  String get allergenSoy;

  /// No description provided for @allergenMilk.
  ///
  /// In en, this message translates to:
  /// **'Milk'**
  String get allergenMilk;

  /// No description provided for @allergenNuts.
  ///
  /// In en, this message translates to:
  /// **'Tree nuts'**
  String get allergenNuts;

  /// No description provided for @allergenCelery.
  ///
  /// In en, this message translates to:
  /// **'Celery'**
  String get allergenCelery;

  /// No description provided for @allergenMustard.
  ///
  /// In en, this message translates to:
  /// **'Mustard'**
  String get allergenMustard;

  /// No description provided for @allergenSesame.
  ///
  /// In en, this message translates to:
  /// **'Sesame'**
  String get allergenSesame;

  /// No description provided for @allergenSulphites.
  ///
  /// In en, this message translates to:
  /// **'Sulphites'**
  String get allergenSulphites;

  /// No description provided for @allergenLupin.
  ///
  /// In en, this message translates to:
  /// **'Lupin'**
  String get allergenLupin;

  /// No description provided for @allergenMolluscs.
  ///
  /// In en, this message translates to:
  /// **'Molluscs'**
  String get allergenMolluscs;

  /// No description provided for @allergyContainsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contains your allergen'**
  String get allergyContainsTitle;

  /// No description provided for @allergyTracesTitle.
  ///
  /// In en, this message translates to:
  /// **'May contain traces of your allergen'**
  String get allergyTracesTitle;

  /// No description provided for @notMedicalAdvice.
  ///
  /// In en, this message translates to:
  /// **'Not medical advice — consult a doctor.'**
  String get notMedicalAdvice;

  /// No description provided for @healthConditions.
  ///
  /// In en, this message translates to:
  /// **'Health conditions'**
  String get healthConditions;

  /// No description provided for @diets.
  ///
  /// In en, this message translates to:
  /// **'Diets'**
  String get diets;

  /// No description provided for @allergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get allergies;

  /// No description provided for @allergiesHint.
  ///
  /// In en, this message translates to:
  /// **'A product that contains one of them gets \"Your score\" 0 and a red warning.'**
  String get allergiesHint;

  /// No description provided for @otherAllergies.
  ///
  /// In en, this message translates to:
  /// **'Other allergies'**
  String get otherAllergies;

  /// No description provided for @otherAllergiesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. kiwi, strawberry (separate with commas)'**
  String get otherAllergiesHint;

  /// No description provided for @foodSearch.
  ///
  /// In en, this message translates to:
  /// **'Food search'**
  String get foodSearch;

  /// No description provided for @foodSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s in it?'**
  String get foodSearchTitle;

  /// No description provided for @foodSearchIntro.
  ///
  /// In en, this message translates to:
  /// **'Type or say a food and a quantity: \"2 eggs\", \"150 g rice\", \"harira\".'**
  String get foodSearchIntro;

  /// No description provided for @foodSearchHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2 eggs'**
  String get foodSearchHint;

  /// No description provided for @foodNotFound.
  ///
  /// In en, this message translates to:
  /// **'Food not found. Try another name.'**
  String get foodNotFound;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @carbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get carbs;

  /// No description provided for @macrosShort.
  ///
  /// In en, this message translates to:
  /// **'P {protein} g · C {carbs} g · F {fat} g'**
  String macrosShort(int protein, int carbs, int fat);

  /// No description provided for @fat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get fat;

  /// No description provided for @addToToday.
  ///
  /// In en, this message translates to:
  /// **'Add to today'**
  String get addToToday;

  /// No description provided for @addedToToday.
  ///
  /// In en, this message translates to:
  /// **'Added to today\'s tracker'**
  String get addedToToday;

  /// No description provided for @todayKcal.
  ///
  /// In en, this message translates to:
  /// **'Today so far: {kcal} kcal'**
  String todayKcal(String kcal);

  /// No description provided for @sourceLocal.
  ///
  /// In en, this message translates to:
  /// **'ScanWise food table (per 100 g)'**
  String get sourceLocal;

  /// No description provided for @sourceOpenFoodFacts.
  ///
  /// In en, this message translates to:
  /// **'From Open Food Facts'**
  String get sourceOpenFoodFacts;

  /// No description provided for @estimatedByAi.
  ///
  /// In en, this message translates to:
  /// **'Estimated by AI'**
  String get estimatedByAi;

  /// No description provided for @gym.
  ///
  /// In en, this message translates to:
  /// **'Needs & tracking'**
  String get gym;

  /// No description provided for @foodTab.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get foodTab;

  /// No description provided for @gymTitle.
  ///
  /// In en, this message translates to:
  /// **'Train & eat right.'**
  String get gymTitle;

  /// No description provided for @gymIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us your age, height, weight and goal: we\'ll compute your daily calories and macros, and build meal plans with Moroccan foods.'**
  String get gymIntro;

  /// No description provided for @setUpGymProfile.
  ///
  /// In en, this message translates to:
  /// **'Set up my Gym profile'**
  String get setUpGymProfile;

  /// No description provided for @gymProfile.
  ///
  /// In en, this message translates to:
  /// **'Gym profile'**
  String get gymProfile;

  /// No description provided for @gymProfileIntro.
  ///
  /// In en, this message translates to:
  /// **'Used only to estimate your needs. You can change it anytime.'**
  String get gymProfileIntro;

  /// No description provided for @editGymProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Gym profile'**
  String get editGymProfile;

  /// No description provided for @male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get male;

  /// No description provided for @female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get female;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @years.
  ///
  /// In en, this message translates to:
  /// **'years'**
  String get years;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weight;

  /// No description provided for @targetWeight.
  ///
  /// In en, this message translates to:
  /// **'Target weight (optional)'**
  String get targetWeight;

  /// No description provided for @goal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goal;

  /// No description provided for @goalLose.
  ///
  /// In en, this message translates to:
  /// **'Lose'**
  String get goalLose;

  /// No description provided for @goalMaintain.
  ///
  /// In en, this message translates to:
  /// **'Maintain'**
  String get goalMaintain;

  /// No description provided for @goalGain.
  ///
  /// In en, this message translates to:
  /// **'Gain'**
  String get goalGain;

  /// No description provided for @activityLevel.
  ///
  /// In en, this message translates to:
  /// **'Activity level'**
  String get activityLevel;

  /// No description provided for @activity1.
  ///
  /// In en, this message translates to:
  /// **'Sedentary (office, no sport)'**
  String get activity1;

  /// No description provided for @activity2.
  ///
  /// In en, this message translates to:
  /// **'Light (sport 1–3 days/week)'**
  String get activity2;

  /// No description provided for @activity3.
  ///
  /// In en, this message translates to:
  /// **'Moderate (sport 3–5 days/week)'**
  String get activity3;

  /// No description provided for @activity4.
  ///
  /// In en, this message translates to:
  /// **'Active (sport 6–7 days/week)'**
  String get activity4;

  /// No description provided for @activity5.
  ///
  /// In en, this message translates to:
  /// **'Very active (physical job + sport)'**
  String get activity5;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @numberBetween.
  ///
  /// In en, this message translates to:
  /// **'Enter a number between {min} and {max}'**
  String numberBetween(String min, String max);

  /// No description provided for @dailyTarget.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get dailyTarget;

  /// No description provided for @kcalPerDay.
  ///
  /// In en, this message translates to:
  /// **'kcal / day'**
  String get kcalPerDay;

  /// No description provided for @bmi.
  ///
  /// In en, this message translates to:
  /// **'BMI'**
  String get bmi;

  /// No description provided for @bmiUnderweight.
  ///
  /// In en, this message translates to:
  /// **'Underweight'**
  String get bmiUnderweight;

  /// No description provided for @bmiNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal weight'**
  String get bmiNormal;

  /// No description provided for @bmiOverweight.
  ///
  /// In en, this message translates to:
  /// **'Overweight'**
  String get bmiOverweight;

  /// No description provided for @bmiObese.
  ///
  /// In en, this message translates to:
  /// **'Obesity'**
  String get bmiObese;

  /// No description provided for @targetWeightTimeline.
  ///
  /// In en, this message translates to:
  /// **'Towards your target'**
  String get targetWeightTimeline;

  /// No description provided for @timelineMaintain.
  ///
  /// In en, this message translates to:
  /// **'Goal: keep your weight stable. Eat around your daily target.'**
  String get timelineMaintain;

  /// No description provided for @timelineSummary.
  ///
  /// In en, this message translates to:
  /// **'About {weeks} weeks at {rate} kg per week — a safe pace.'**
  String timelineSummary(String weeks, String rate);

  /// No description provided for @weekN.
  ///
  /// In en, this message translates to:
  /// **'Week {n}'**
  String weekN(String n);

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @mealPlan.
  ///
  /// In en, this message translates to:
  /// **'Meal plan'**
  String get mealPlan;

  /// No description provided for @mealPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day on a plate.'**
  String get mealPlanTitle;

  /// No description provided for @mealPlanIntro.
  ///
  /// In en, this message translates to:
  /// **'A 1-day plan made for your targets, your allergies and your health, with Moroccan foods.'**
  String get mealPlanIntro;

  /// No description provided for @generateMealPlan.
  ///
  /// In en, this message translates to:
  /// **'Create my meal plan'**
  String get generateMealPlan;

  /// No description provided for @mealPlanLoading.
  ///
  /// In en, this message translates to:
  /// **'The AI is preparing your meals…'**
  String get mealPlanLoading;

  /// No description provided for @aiUnavailableMealPlan.
  ///
  /// In en, this message translates to:
  /// **'AI unavailable: meal plans need the ScanWise AI server. Your targets above still work.'**
  String get aiUnavailableMealPlan;

  /// No description provided for @mealPlanSaved.
  ///
  /// In en, this message translates to:
  /// **'Meal plan saved'**
  String get mealPlanSaved;

  /// No description provided for @savedMealPlans.
  ///
  /// In en, this message translates to:
  /// **'Saved plans'**
  String get savedMealPlans;

  /// No description provided for @regenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get regenerate;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @mealBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get mealLunch;

  /// No description provided for @mealSnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get mealSnack;

  /// No description provided for @mealDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get mealDinner;

  /// No description provided for @nothingEatenYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing added today. Search a food and tap \"Add to today\".'**
  String get nothingEatenYet;

  /// No description provided for @addFood.
  ///
  /// In en, this message translates to:
  /// **'Add a food'**
  String get addFood;

  /// No description provided for @logWeight.
  ///
  /// In en, this message translates to:
  /// **'Log my weight'**
  String get logWeight;

  /// No description provided for @weightChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Log your weight on at least 2 days to see the chart.'**
  String get weightChartEmpty;

  /// No description provided for @madeBy.
  ///
  /// In en, this message translates to:
  /// **'© 2026 · Made by {name}'**
  String madeBy(String name);

  /// No description provided for @askNutritionQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask a nutrition question'**
  String get askNutritionQuestion;

  /// No description provided for @chatGeneralTitle.
  ///
  /// In en, this message translates to:
  /// **'Nutrition questions'**
  String get chatGeneralTitle;

  /// No description provided for @chatIntroGeneral.
  ///
  /// In en, this message translates to:
  /// **'Answers come only from ScanWise\'s validated documents and your health profile, with their sources. You can also ask about the products you scanned.'**
  String get chatIntroGeneral;

  /// No description provided for @suggestGeneral1.
  ///
  /// In en, this message translates to:
  /// **'Which breakfast suits type 2 diabetes?'**
  String get suggestGeneral1;

  /// No description provided for @suggestGeneral2.
  ///
  /// In en, this message translates to:
  /// **'How can I eat less salt?'**
  String get suggestGeneral2;

  /// No description provided for @suggestGeneral3.
  ///
  /// In en, this message translates to:
  /// **'Which foods are rich in fiber?'**
  String get suggestGeneral3;

  /// No description provided for @alternativesHidden.
  ///
  /// In en, this message translates to:
  /// **'{count} suggestion(s) hidden: not suitable for your profile.'**
  String alternativesHidden(int count);

  /// No description provided for @feedbackQuestion.
  ///
  /// In en, this message translates to:
  /// **'Useful?'**
  String get feedbackQuestion;

  /// No description provided for @feedbackUseful.
  ///
  /// In en, this message translates to:
  /// **'Useful'**
  String get feedbackUseful;

  /// No description provided for @feedbackNotUseful.
  ///
  /// In en, this message translates to:
  /// **'Not useful'**
  String get feedbackNotUseful;

  /// No description provided for @feedbackThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your feedback.'**
  String get feedbackThanks;

  /// No description provided for @feedbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send your feedback. Check your connection.'**
  String get feedbackFailed;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @deleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete conversation'**
  String get deleteChat;

  /// No description provided for @deleteChatConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all the messages of this conversation? This can\'t be undone.'**
  String get deleteChatConfirm;

  /// No description provided for @chatDeleted.
  ///
  /// In en, this message translates to:
  /// **'Conversation deleted.'**
  String get chatDeleted;

  /// No description provided for @chatDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the conversation. Check your connection.'**
  String get chatDeleteFailed;

  /// No description provided for @seeAllHistory.
  ///
  /// In en, this message translates to:
  /// **'See all history'**
  String get seeAllHistory;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press Back again to leave ScanWise'**
  String get pressBackAgainToExit;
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
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
