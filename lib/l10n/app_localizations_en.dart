// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get splashTagline => 'Know what you eat.';

  @override
  String get loginTitle => 'Welcome back.';

  @override
  String get loginSubtitle =>
      'Log in to see your scans and your personal score.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get fieldRequired => 'This field is required';

  @override
  String get invalidEmail => 'Enter a valid email';

  @override
  String get login => 'Log in';

  @override
  String get noAccount => 'Don\'t have an account? Register';

  @override
  String get haveAccount => 'Already have an account? Log in';

  @override
  String get wrongCredentials => 'Wrong email or password';

  @override
  String get emailTaken => 'This email is already used';

  @override
  String get accountCreated => 'Account created';

  @override
  String get registerTitle => 'Create your account.';

  @override
  String get registerSubtitle =>
      'Your profile and scans are saved to your account and synced across your devices.';

  @override
  String get fullName => 'Full name';

  @override
  String get nameTooShort => 'Enter at least 2 letters';

  @override
  String get passwordTooShort => 'At least 6 characters';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordsDontMatch => 'Passwords don\'t match';

  @override
  String get createAccount => 'Create account';

  @override
  String get levelExcellent => 'Excellent';

  @override
  String get levelGood => 'Good';

  @override
  String get levelPoor => 'Poor';

  @override
  String get levelBad => 'Bad';

  @override
  String get dietDiabetic => 'Diabetic';

  @override
  String get dietVegetarian => 'Vegetarian';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietHalal => 'Halal';

  @override
  String get dietGlutenFree => 'Gluten-free';

  @override
  String get dietLactose => 'Lactose intolerant';

  @override
  String get dietDiabeticHint => 'Sugary products are scored lower';

  @override
  String get dietVegetarianHint => 'Warns about meat, fish and gelatin';

  @override
  String get dietVeganHint => 'Also warns about milk, eggs and honey';

  @override
  String get dietHalalHint => 'Warns about pork, alcohol and gelatin';

  @override
  String get dietGlutenFreeHint => 'Warns when gluten is present';

  @override
  String get dietLactoseHint => 'Warns when milk is present';

  @override
  String get profileTitle => 'Your profile.';

  @override
  String get profileSubtitle =>
      'Pick what applies to you. We use it to compute \"Your score\" and to warn you.';

  @override
  String get saveProfile => 'Save profile';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get home => 'Home';

  @override
  String get scan => 'Scan';

  @override
  String get ingredientPhoto => 'Ingredient photo';

  @override
  String get history => 'History';

  @override
  String get favorites => 'Favorites';

  @override
  String get nearbyStores => 'Nearby stores';

  @override
  String get settings => 'Settings';

  @override
  String get logout => 'Log out';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get reduceMotion => 'Reduce motion';

  @override
  String get reduceMotionHint => 'Turns off 3D tilts, flips and shakes';

  @override
  String get editProfile => 'Edit profile';

  @override
  String hello(String name) {
    return 'Hello, $name.';
  }

  @override
  String get homeSubtitle => 'Scan a product to see its score.';

  @override
  String get enterBarcode => 'Enter barcode';

  @override
  String get barcode => 'Barcode';

  @override
  String get invalidBarcode => '8 to 13 digits';

  @override
  String get cancel => 'Cancel';

  @override
  String get search => 'Search';

  @override
  String get cameraError =>
      'Camera unavailable. Check the permission or enter the barcode by hand.';

  @override
  String get scanHint => 'Point the camera at a barcode';

  @override
  String get barcodeFound => 'Barcode found';

  @override
  String get riskNone => 'No risk';

  @override
  String get riskLimited => 'Limited risk';

  @override
  String get riskModerate => 'Moderate risk';

  @override
  String get riskHigh => 'High risk';

  @override
  String get noteGluten => 'Contains gluten';

  @override
  String get noteMilk => 'Contains milk (lactose)';

  @override
  String get notePork => 'Contains pork';

  @override
  String get noteAlcohol => 'Contains alcohol';

  @override
  String get noteGelatin => 'Contains gelatin (origin unknown)';

  @override
  String get noteMeat => 'Contains meat or fish';

  @override
  String get noteAnimal => 'Contains animal products';

  @override
  String get noteSugar => 'Too much sugar for your profile';

  @override
  String get noteSugarVeryHigh =>
      'Very sugary (22.5 g/100 g or more): not recommended with diabetes';

  @override
  String get analyzing => 'Analyzing…';

  @override
  String get generalScore => 'General score';

  @override
  String get yourScore => 'Your score';

  @override
  String get estimated => 'Estimated';

  @override
  String get notForYou => 'Not recommended for your profile';

  @override
  String get nutrition => 'Nutrition';

  @override
  String get additives => 'Additives';

  @override
  String get organic => 'Organic';

  @override
  String get cappedByAdditive => 'High-risk additive: capped';

  @override
  String get cappedByNutrition => 'Low nutritional quality: capped';

  @override
  String get cappedNoData => 'Nutrition values unknown: capped';

  @override
  String get noNutritionData => 'No nutrition data for this product.';

  @override
  String get fiber => 'Fiber';

  @override
  String get protein => 'Protein';

  @override
  String get fruitsVeg => 'Fruits & vegetables';

  @override
  String get calories => 'Calories';

  @override
  String get sugar => 'Sugar';

  @override
  String get saturatedFat => 'Saturated fat';

  @override
  String get salt => 'Salt';

  @override
  String get positives => 'Positives';

  @override
  String get negatives => 'Negatives';

  @override
  String get noAdditives => 'No additives. Great!';

  @override
  String get noDescription => 'Not in our database yet.';

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get noConnection => 'No connection.';

  @override
  String get noConnectionBody =>
      'We couldn\'t reach Open Food Facts and this product isn\'t saved on your phone yet.';

  @override
  String get retry => 'Retry';

  @override
  String get offlineCopy => 'Offline: saved copy';

  @override
  String get askAboutProduct => 'Ask about this product';

  @override
  String get howWeScored => 'How we scored it';

  @override
  String get per100g => 'per 100 g';

  @override
  String get ingredientsToWatch => 'Ingredients to watch';

  @override
  String get productNotFound => 'Unknown product.';

  @override
  String productNotFoundBody(String barcode) {
    return 'Barcode $barcode isn\'t in Open Food Facts yet. Take a photo of the ingredient list and we\'ll estimate the score.';
  }

  @override
  String get photographIngredients => 'Photograph the ingredients';

  @override
  String get scanAgain => 'Scan again';

  @override
  String get scanProduct => 'Scan a product';

  @override
  String get recentScans => 'Recent scans';

  @override
  String get noScansYet => 'No scans yet. Try your breakfast!';

  @override
  String get sampleYogurt => 'Plain yogurt (example)';

  @override
  String get sampleBiscuits => 'Chocolate biscuits (example)';

  @override
  String get sampleSoda => 'Soda (example)';

  @override
  String get aiAnalysis => 'AI analysis';

  @override
  String get aiThinking => 'The AI is reading the label…';

  @override
  String get sourcesTitle => 'Sources';

  @override
  String get aiBadge => 'ScanWise AI';

  @override
  String get aiUnavailable =>
      'AI unavailable. The score above is computed on your phone with our own formula.';

  @override
  String get aiUnavailableChat =>
      'AI unavailable right now (no internet, or the ScanWise AI server can\'t be reached). Scores and allergy alerts still work on your phone.';

  @override
  String get aiUnavailableLocal =>
      'AI unavailable: no explanation for now. The estimate above uses only the additives (E-numbers) found in the text.';

  @override
  String get chatTitle => 'Ask anything.';

  @override
  String get chatIntro =>
      'This conversation is only about this product: its values, its scores and your health profile.';

  @override
  String get suggestGoodForMe => 'Is it good for me?';

  @override
  String get suggestHowMuch => 'How much of it can I have?';

  @override
  String get suggestDaily => 'Can I have it every day?';

  @override
  String get micUnavailable => 'Microphone unavailable';

  @override
  String get speak => 'Speak';

  @override
  String get listening => 'Listening…';

  @override
  String get typeQuestion => 'Type your question';

  @override
  String get send => 'Send';

  @override
  String get noTextFound => 'No text found. Try a sharper photo.';

  @override
  String get ocrFailed => 'Text recognition failed';

  @override
  String get photoTitle => 'No barcode? Photograph the label.';

  @override
  String get photoIntro =>
      'We read the ingredient list on your phone, then estimate a score.';

  @override
  String get takePhoto => 'Camera';

  @override
  String get gallery => 'Gallery';

  @override
  String get readingText => 'Reading the text…';

  @override
  String get recognizedText => 'Recognized text';

  @override
  String get recognizedTextHint => 'You can correct the text before analyzing';

  @override
  String get analyze => 'Analyze';

  @override
  String get estimatedScore => 'Estimated score';

  @override
  String get local => 'Local';

  @override
  String get healthierAlternatives => 'Healthier alternatives';

  @override
  String get searchingAlternatives => 'Looking for better products…';

  @override
  String get noAlternatives => 'No better product found in this category.';

  @override
  String get alternativesFailed => 'Couldn\'t load the alternatives right now.';

  @override
  String get productSuitsYou =>
      'This product suits your profile: no need to replace it.';

  @override
  String get showAlternatives => 'Show alternatives anyway';

  @override
  String get noAiIdeas =>
      'The AI found no reliable idea in its documents for this product.';

  @override
  String get aiIdeas => 'Ideas from the AI';

  @override
  String get whereToBuy => 'Where to buy near me';

  @override
  String get soldInMorocco => 'Sold in Morocco';

  @override
  String get gpsUnavailable =>
      'Location unavailable: showing stores around Casablanca.';

  @override
  String get storesUnavailable =>
      'Couldn\'t load stores. Check your connection.';

  @override
  String get noStores => 'No supermarket found nearby.';

  @override
  String get deleted => 'Deleted';

  @override
  String get delete => 'Delete';

  @override
  String get clearHistory => 'Clear history';

  @override
  String get clearHistoryConfirm =>
      'Delete all your scans? Favorites are kept.';

  @override
  String get noFavorites =>
      'No favorites yet. Tap the heart on a product page.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetPasswordTitle => 'Reset password';

  @override
  String get resetPasswordBody =>
      'We\'ll email you a link to choose a new password.';

  @override
  String get resetEmailSent => 'Email sent. Check your inbox.';

  @override
  String get errorEmailNotConfirmed =>
      'Please confirm your email first (check your inbox).';

  @override
  String get errorWeakPassword =>
      'Password too weak. Use at least 6 characters.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String get errorNetwork =>
      'No connection to the server. Check your internet.';

  @override
  String get errorNotConfigured =>
      'Supabase is not configured (SUPABASE_URL / SUPABASE_ANON_KEY in .env).';

  @override
  String get confirmEmailSent =>
      'Account created. Confirm your email, then log in.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get photoUpdated => 'Profile photo updated';

  @override
  String get photoUploadFailed => 'Upload failed. Check your connection.';

  @override
  String get profileSavedOffline =>
      'Saved on your phone. It will sync when you\'re online.';

  @override
  String get photoScanName => 'Ingredient photo';

  @override
  String get dietHypertension => 'Hypertension';

  @override
  String get dietHypertensionHint =>
      'Salty products and sodium additives are scored lower';

  @override
  String get dietHighCholesterol => 'High cholesterol';

  @override
  String get dietHighCholesterolHint =>
      'Saturated fat and hydrogenated oils are flagged';

  @override
  String get noteSaltVeryHigh =>
      'Very salty (more than 1.5 g/100 g): not recommended with hypertension';

  @override
  String get noteSaltModerate => 'Moderately salty (more than 0.3 g/100 g)';

  @override
  String get noteSodiumAdditive =>
      'Contains sodium additives (nitrite, glutamate…)';

  @override
  String get noteSaturatedFat =>
      'High in saturated fat (more than 5 g/100 g): not recommended with high cholesterol';

  @override
  String get noteSaturatedFatModerate =>
      'Moderate in saturated fat (more than 1.5 g/100 g)';

  @override
  String get noteTransFat =>
      'Contains hydrogenated oil (trans fat): avoid with high cholesterol';

  @override
  String get allergenGluten => 'Gluten';

  @override
  String get allergenCrustaceans => 'Crustaceans';

  @override
  String get allergenEggs => 'Eggs';

  @override
  String get allergenFish => 'Fish';

  @override
  String get allergenPeanuts => 'Peanuts';

  @override
  String get allergenSoy => 'Soy';

  @override
  String get allergenMilk => 'Milk';

  @override
  String get allergenNuts => 'Tree nuts';

  @override
  String get allergenCelery => 'Celery';

  @override
  String get allergenMustard => 'Mustard';

  @override
  String get allergenSesame => 'Sesame';

  @override
  String get allergenSulphites => 'Sulphites';

  @override
  String get allergenLupin => 'Lupin';

  @override
  String get allergenMolluscs => 'Molluscs';

  @override
  String get allergyContainsTitle => 'Contains your allergen';

  @override
  String get allergyTracesTitle => 'May contain traces of your allergen';

  @override
  String get notMedicalAdvice => 'Not medical advice — consult a doctor.';

  @override
  String get healthConditions => 'Health conditions';

  @override
  String get diets => 'Diets';

  @override
  String get allergies => 'Allergies';

  @override
  String get allergiesHint =>
      'A product that contains one of them gets \"Your score\" 0 and a red warning.';

  @override
  String get otherAllergies => 'Other allergies';

  @override
  String get otherAllergiesHint =>
      'e.g. kiwi, strawberry (separate with commas)';

  @override
  String get foodSearch => 'Food search';

  @override
  String get foodSearchTitle => 'What\'s in it?';

  @override
  String get foodSearchIntro =>
      'Type or say a food and a quantity: \"2 eggs\", \"150 g rice\", \"harira\".';

  @override
  String get foodSearchHint => 'e.g. 2 eggs';

  @override
  String get foodNotFound => 'Food not found. Try another name.';

  @override
  String get quantity => 'Quantity';

  @override
  String get carbs => 'Carbs';

  @override
  String macrosShort(int protein, int carbs, int fat) {
    return 'P $protein g · C $carbs g · F $fat g';
  }

  @override
  String get fat => 'Fat';

  @override
  String get addToToday => 'Add to today';

  @override
  String get addedToToday => 'Added to today\'s tracker';

  @override
  String todayKcal(String kcal) {
    return 'Today so far: $kcal kcal';
  }

  @override
  String get sourceLocal => 'ScanWise food table (per 100 g)';

  @override
  String get sourceOpenFoodFacts => 'From Open Food Facts';

  @override
  String get estimatedByAi => 'Estimated by AI';

  @override
  String get gym => 'Needs & tracking';

  @override
  String get foodTab => 'Food';

  @override
  String get gymTitle => 'Train & eat right.';

  @override
  String get gymIntro =>
      'Tell us your age, height, weight and goal: we\'ll compute your daily calories and macros, and build meal plans with Moroccan foods.';

  @override
  String get setUpGymProfile => 'Set up my Gym profile';

  @override
  String get gymProfile => 'Gym profile';

  @override
  String get gymProfileIntro =>
      'Used only to estimate your needs. You can change it anytime.';

  @override
  String get editGymProfile => 'Edit Gym profile';

  @override
  String get male => 'Male';

  @override
  String get female => 'Female';

  @override
  String get age => 'Age';

  @override
  String get years => 'years';

  @override
  String get height => 'Height';

  @override
  String get weight => 'Weight';

  @override
  String get targetWeight => 'Target weight (optional)';

  @override
  String get goal => 'Goal';

  @override
  String get goalLose => 'Lose';

  @override
  String get goalMaintain => 'Maintain';

  @override
  String get goalGain => 'Gain';

  @override
  String get activityLevel => 'Activity level';

  @override
  String get activity1 => 'Sedentary (office, no sport)';

  @override
  String get activity2 => 'Light (sport 1–3 days/week)';

  @override
  String get activity3 => 'Moderate (sport 3–5 days/week)';

  @override
  String get activity4 => 'Active (sport 6–7 days/week)';

  @override
  String get activity5 => 'Very active (physical job + sport)';

  @override
  String get save => 'Save';

  @override
  String numberBetween(String min, String max) {
    return 'Enter a number between $min and $max';
  }

  @override
  String get dailyTarget => 'Daily target';

  @override
  String get kcalPerDay => 'kcal / day';

  @override
  String get bmi => 'BMI';

  @override
  String get bmiUnderweight => 'Underweight';

  @override
  String get bmiNormal => 'Normal weight';

  @override
  String get bmiOverweight => 'Overweight';

  @override
  String get bmiObese => 'Obesity';

  @override
  String get targetWeightTimeline => 'Towards your target';

  @override
  String get timelineMaintain =>
      'Goal: keep your weight stable. Eat around your daily target.';

  @override
  String timelineSummary(String weeks, String rate) {
    return 'About $weeks weeks at $rate kg per week — a safe pace.';
  }

  @override
  String weekN(String n) {
    return 'Week $n';
  }

  @override
  String get today => 'Today';

  @override
  String get progress => 'Progress';

  @override
  String get mealPlan => 'Meal plan';

  @override
  String get mealPlanTitle => 'Your day on a plate.';

  @override
  String get mealPlanIntro =>
      'A 1-day plan made for your targets, your allergies and your health, with Moroccan foods.';

  @override
  String get generateMealPlan => 'Create my meal plan';

  @override
  String get mealPlanLoading => 'The AI is preparing your meals…';

  @override
  String get aiUnavailableMealPlan =>
      'AI unavailable: meal plans need the ScanWise AI server. Your targets above still work.';

  @override
  String get mealPlanSaved => 'Meal plan saved';

  @override
  String get savedMealPlans => 'Saved plans';

  @override
  String get regenerate => 'Regenerate';

  @override
  String get total => 'Total';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealSnack => 'Snack';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get nothingEatenYet =>
      'Nothing added today. Search a food and tap \"Add to today\".';

  @override
  String get addFood => 'Add a food';

  @override
  String get logWeight => 'Log my weight';

  @override
  String get weightChartEmpty =>
      'Log your weight on at least 2 days to see the chart.';

  @override
  String madeBy(String name) {
    return '© 2026 · Made by $name';
  }

  @override
  String get askNutritionQuestion => 'Ask a nutrition question';

  @override
  String get chatGeneralTitle => 'Nutrition questions';

  @override
  String get chatIntroGeneral =>
      'Answers come only from ScanWise\'s validated documents and your health profile, with their sources. You can also ask about the products you scanned.';

  @override
  String get suggestGeneral1 => 'Which breakfast suits type 2 diabetes?';

  @override
  String get suggestGeneral2 => 'How can I eat less salt?';

  @override
  String get suggestGeneral3 => 'Which foods are rich in fiber?';

  @override
  String alternativesHidden(int count) {
    return '$count suggestion(s) hidden: not suitable for your profile.';
  }

  @override
  String get feedbackQuestion => 'Useful?';

  @override
  String get feedbackUseful => 'Useful';

  @override
  String get feedbackNotUseful => 'Not useful';

  @override
  String get feedbackThanks => 'Thanks for your feedback.';

  @override
  String get feedbackFailed =>
      'Couldn\'t send your feedback. Check your connection.';

  @override
  String get undo => 'Undo';

  @override
  String get copied => 'Copied';

  @override
  String get deleteChat => 'Delete conversation';

  @override
  String get deleteChatConfirm =>
      'Delete all the messages of this conversation? This can\'t be undone.';

  @override
  String get chatDeleted => 'Conversation deleted.';

  @override
  String get chatDeleteFailed =>
      'Couldn\'t delete the conversation. Check your connection.';

  @override
  String get seeAllHistory => 'See all history';

  @override
  String get pressBackAgainToExit => 'Press Back again to leave ScanWise';
}
