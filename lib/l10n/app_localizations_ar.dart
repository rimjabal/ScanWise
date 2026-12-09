// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get splashTagline => 'اعرف ما تأكله.';

  @override
  String get loginTitle => 'مرحباً بعودتك.';

  @override
  String get loginSubtitle => 'سجّل الدخول لرؤية عمليات المسح ونقاطك الشخصية.';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور';

  @override
  String get fieldRequired => 'هذا الحقل مطلوب';

  @override
  String get invalidEmail => 'أدخل بريداً إلكترونياً صحيحاً';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get noAccount => 'ليس لديك حساب؟ سجّل الآن';

  @override
  String get haveAccount => 'لديك حساب؟ سجّل الدخول';

  @override
  String get wrongCredentials => 'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get emailTaken => 'هذا البريد مستعمل من قبل';

  @override
  String get accountCreated => 'تم إنشاء الحساب';

  @override
  String get registerTitle => 'أنشئ حسابك.';

  @override
  String get registerSubtitle =>
      'يتم حفظ ملفك وعمليات المسح في حسابك ومزامنتها بين أجهزتك.';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get nameTooShort => 'أدخل حرفين على الأقل';

  @override
  String get passwordTooShort => '6 أحرف على الأقل';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get passwordsDontMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get createAccount => 'إنشاء الحساب';

  @override
  String get levelExcellent => 'ممتاز';

  @override
  String get levelGood => 'جيد';

  @override
  String get levelPoor => 'ضعيف';

  @override
  String get levelBad => 'سيئ';

  @override
  String get dietDiabetic => 'مريض سكري';

  @override
  String get dietVegetarian => 'نباتي';

  @override
  String get dietVegan => 'نباتي صرف';

  @override
  String get dietHalal => 'حلال';

  @override
  String get dietGlutenFree => 'خالٍ من الغلوتين';

  @override
  String get dietLactose => 'عدم تحمل اللاكتوز';

  @override
  String get dietNutAllergy => 'حساسية المكسرات';

  @override
  String get dietPregnant => 'حامل';

  @override
  String get dietAthlete => 'رياضي';

  @override
  String get dietWeightLoss => 'إنقاص الوزن';

  @override
  String get dietDiabeticHint => 'المنتجات السكرية تحصل على نقاط أقل';

  @override
  String get dietVegetarianHint => 'تنبيه عند وجود اللحم أو السمك أو الجيلاتين';

  @override
  String get dietVeganHint => 'تنبيه أيضاً عند وجود الحليب أو البيض أو العسل';

  @override
  String get dietHalalHint => 'تنبيه عند وجود الخنزير أو الكحول أو الجيلاتين';

  @override
  String get dietGlutenFreeHint => 'تنبيه عند وجود الغلوتين';

  @override
  String get dietLactoseHint => 'تنبيه عند وجود الحليب';

  @override
  String get dietNutAllergyHint => 'تنبيه عند وجود المكسرات أو الفول السوداني';

  @override
  String get dietPregnantHint =>
      'تنبيه عند وجود الكحول أو الكافيين أو مضافات خطرة';

  @override
  String get dietAthleteHint => 'مكافأة للمنتجات الغنية بالبروتين';

  @override
  String get dietWeightLossHint => 'المنتجات الغنية بالسعرات تحصل على نقاط أقل';

  @override
  String get profileTitle => 'ملفك الشخصي.';

  @override
  String get profileSubtitle =>
      'اختر ما ينطبق عليك. نستعمله لحساب \"نقاطك\" ولتنبيهك.';

  @override
  String get saveProfile => 'حفظ الملف';

  @override
  String get profileSaved => 'تم حفظ الملف';

  @override
  String get home => 'الرئيسية';

  @override
  String get scan => 'مسح';

  @override
  String get ingredientPhoto => 'صورة المكونات';

  @override
  String get history => 'السجل';

  @override
  String get favorites => 'المفضلة';

  @override
  String get nearbyStores => 'المتاجر القريبة';

  @override
  String get settings => 'الإعدادات';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get language => 'اللغة';

  @override
  String get theme => 'المظهر';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get reduceMotion => 'تقليل الحركة';

  @override
  String get reduceMotionHint => 'يوقف تأثيرات الإمالة والقلب والاهتزاز';

  @override
  String get editProfile => 'تعديل الملف الشخصي';

  @override
  String hello(String name) {
    return 'مرحباً، $name.';
  }

  @override
  String get homeSubtitle => 'امسح منتجاً لرؤية نقاطه.';

  @override
  String get enterBarcode => 'إدخال الرمز الشريطي';

  @override
  String get barcode => 'الرمز الشريطي';

  @override
  String get invalidBarcode => 'من 8 إلى 13 رقماً';

  @override
  String get cancel => 'إلغاء';

  @override
  String get search => 'بحث';

  @override
  String get cameraError =>
      'الكاميرا غير متاحة. تحقق من الإذن أو أدخل الرمز يدوياً.';

  @override
  String get scanHint => 'وجّه الكاميرا نحو رمز شريطي';

  @override
  String get barcodeFound => 'تم العثور على الرمز';

  @override
  String get riskNone => 'بدون خطر';

  @override
  String get riskLimited => 'خطر محدود';

  @override
  String get riskModerate => 'خطر متوسط';

  @override
  String get riskHigh => 'خطر مرتفع';

  @override
  String get noteGluten => 'يحتوي على الغلوتين';

  @override
  String get noteMilk => 'يحتوي على الحليب (اللاكتوز)';

  @override
  String get noteNuts => 'يحتوي على المكسرات أو الفول السوداني';

  @override
  String get notePork => 'يحتوي على لحم الخنزير';

  @override
  String get noteAlcohol => 'يحتوي على الكحول';

  @override
  String get noteGelatin => 'يحتوي على الجيلاتين (مصدر غير معروف)';

  @override
  String get noteMeat => 'يحتوي على اللحم أو السمك';

  @override
  String get noteAnimal => 'يحتوي على منتجات حيوانية';

  @override
  String get notePregnancy => 'مكون يجب تجنبه أثناء الحمل';

  @override
  String get noteSugar => 'سكر زائد بالنسبة لملفك';

  @override
  String get noteCalories => 'غني بالسعرات الحرارية';

  @override
  String get noteCaffeine => 'يحتوي على الكافيين';

  @override
  String get noteRiskyAdditive => 'مضاف عالي الخطورة';

  @override
  String get noteProtein => 'غني بالبروتين';

  @override
  String get noteFiber => 'غني بالألياف';

  @override
  String get analyzing => 'جارٍ التحليل…';

  @override
  String get generalScore => 'التقييم العام';

  @override
  String get yourScore => 'تقييمك';

  @override
  String get estimated => 'تقديري';

  @override
  String get notForYou => 'غير موصى به لملفك';

  @override
  String get cosmeticFormula =>
      'تقييم التجميل: أسوأ مكون يحدد المستوى (بدون خطر 100، محدود 75، متوسط 45، مرتفع 20)، ثم كل مكون خطر آخر ينقص 3 نقاط.';

  @override
  String get nutrition => 'التغذية';

  @override
  String get additives => 'المضافات';

  @override
  String get organic => 'عضوي';

  @override
  String get cappedByAdditive => 'مضاف خطر: سقف محدد';

  @override
  String get noNutritionData => 'لا توجد بيانات غذائية لهذا المنتج.';

  @override
  String get fiber => 'الألياف';

  @override
  String get protein => 'البروتين';

  @override
  String get fruitsVeg => 'الفواكه والخضر';

  @override
  String get calories => 'السعرات الحرارية';

  @override
  String get sugar => 'السكر';

  @override
  String get saturatedFat => 'الدهون المشبعة';

  @override
  String get salt => 'الملح';

  @override
  String get positives => 'الإيجابيات';

  @override
  String get negatives => 'السلبيات';

  @override
  String get noAdditives => 'بدون مضافات. ممتاز!';

  @override
  String get noRiskyIngredients => 'لم يتم العثور على أي مكون خطر.';

  @override
  String get noDescription => 'غير موجود في قاعدتنا بعد.';

  @override
  String get addedToFavorites => 'أضيف إلى المفضلة';

  @override
  String get removedFromFavorites => 'أزيل من المفضلة';

  @override
  String get noConnection => 'لا يوجد اتصال.';

  @override
  String get noConnectionBody =>
      'تعذر الوصول إلى Open Food Facts وهذا المنتج غير محفوظ على هاتفك بعد.';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get offlineCopy => 'بدون اتصال: نسخة محفوظة';

  @override
  String get askAboutProduct => 'اسأل عن هذا المنتج';

  @override
  String get howWeScored => 'كيف حسبنا التقييم';

  @override
  String get per100g => 'لكل 100 غ';

  @override
  String get ingredientsToWatch => 'مكونات يجب الانتباه لها';

  @override
  String get productNotFound => 'منتج غير معروف.';

  @override
  String productNotFoundBody(String barcode) {
    return 'الرمز $barcode غير موجود في Open Food Facts بعد. التقط صورة لقائمة المكونات وسنقدّر التقييم.';
  }

  @override
  String get photographIngredients => 'تصوير المكونات';

  @override
  String get scanAgain => 'إعادة المسح';

  @override
  String get scanProduct => 'امسح منتجاً';

  @override
  String get recentScans => 'عمليات المسح الأخيرة';

  @override
  String get noScansYet => 'لا توجد عمليات مسح بعد. جرّب فطورك!';

  @override
  String get sampleYogurt => 'زبادي طبيعي (مثال)';

  @override
  String get sampleBiscuits => 'بسكويت بالشوكولاتة (مثال)';

  @override
  String get sampleSoda => 'مشروب غازي (مثال)';

  @override
  String get aiAnalysis => 'تحليل الذكاء الاصطناعي';

  @override
  String get aiThinking => 'الذكاء الاصطناعي يقرأ الملصق…';

  @override
  String get aiUnavailable =>
      'الذكاء الاصطناعي غير متاح. التقييم أعلاه محسوب على هاتفك بصيغتنا الخاصة.';

  @override
  String get aiUnavailableChat =>
      'الذكاء الاصطناعي غير متاح حالياً (لا إنترنت أو لا مفتاح API). اطلع على التقييم والمضافات في صفحة المنتج.';

  @override
  String get aiUnavailableLocal =>
      'الذكاء الاصطناعي غير متاح: تقدير مبني فقط على المضافات (E…) الموجودة في النص.';

  @override
  String get chatTitle => 'اسأل ما تشاء.';

  @override
  String get chatIntro => 'الإجابات تعتمد على بيانات المنتج وملفك الشخصي.';

  @override
  String get suggestTraining => 'هل يمكنني تناوله قبل التمرين؟';

  @override
  String get suggestKids => 'هل هو مناسب للأطفال؟';

  @override
  String get suggestDaily => 'هل يمكنني تناوله كل يوم؟';

  @override
  String get micUnavailable => 'الميكروفون غير متاح';

  @override
  String get speak => 'تحدث';

  @override
  String get listening => 'أستمع…';

  @override
  String get typeQuestion => 'اكتب سؤالك';

  @override
  String get send => 'إرسال';

  @override
  String get noTextFound => 'لم يتم العثور على نص. جرّب صورة أوضح.';

  @override
  String get ocrFailed => 'فشل التعرف على النص';

  @override
  String get photoTitle => 'لا يوجد رمز؟ صوّر الملصق.';

  @override
  String get photoIntro => 'نقرأ قائمة المكونات على هاتفك، ثم نقدّر التقييم.';

  @override
  String get takePhoto => 'الكاميرا';

  @override
  String get gallery => 'المعرض';

  @override
  String get readingText => 'جارٍ قراءة النص…';

  @override
  String get recognizedText => 'النص المقروء';

  @override
  String get recognizedTextHint => 'يمكنك تصحيح النص قبل التحليل';

  @override
  String get analyze => 'تحليل';

  @override
  String get estimatedScore => 'التقييم التقديري';

  @override
  String get local => 'محلي';

  @override
  String get healthierAlternatives => 'بدائل صحية أكثر';

  @override
  String get searchingAlternatives => 'جارٍ البحث عن منتجات أفضل…';

  @override
  String get noAlternatives => 'لم يتم العثور على منتج أفضل في هذه الفئة.';

  @override
  String get aiIdeas => 'اقتراحات الذكاء الاصطناعي';

  @override
  String get whereToBuy => 'أين أشتري بالقرب مني';

  @override
  String get soldInMorocco => 'يباع في المغرب';

  @override
  String get gpsUnavailable =>
      'الموقع غير متاح: عرض المتاجر حول الدار البيضاء.';

  @override
  String get storesUnavailable => 'تعذر تحميل المتاجر. تحقق من اتصالك.';

  @override
  String get noStores => 'لم يتم العثور على أي متجر قريب.';

  @override
  String get deleted => 'تم الحذف';

  @override
  String get delete => 'حذف';

  @override
  String get clearHistory => 'مسح السجل';

  @override
  String get clearHistoryConfirm => 'حذف جميع عمليات المسح؟ ستبقى المفضلة.';

  @override
  String get noFavorites => 'لا توجد مفضلة بعد. اضغط على القلب في صفحة المنتج.';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get resetPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordBody =>
      'سنرسل لك رابطاً عبر البريد الإلكتروني لاختيار كلمة مرور جديدة.';

  @override
  String get resetEmailSent => 'تم إرسال البريد. تحقق من صندوق الوارد.';

  @override
  String get errorEmailNotConfirmed =>
      'يرجى تأكيد بريدك الإلكتروني أولاً (تحقق من صندوق الوارد).';

  @override
  String get errorWeakPassword =>
      'كلمة المرور ضعيفة جداً. استعمل 6 أحرف على الأقل.';

  @override
  String get errorRateLimited =>
      'محاولات كثيرة جداً. انتظر بضع دقائق ثم أعد المحاولة.';

  @override
  String get errorNetwork => 'لا يوجد اتصال بالخادم. تحقق من الإنترنت.';

  @override
  String get errorNotConfigured =>
      'لم يتم إعداد Supabase (SUPABASE_URL / SUPABASE_ANON_KEY في ملف .env).';

  @override
  String get confirmEmailSent =>
      'تم إنشاء الحساب. أكّد بريدك الإلكتروني ثم سجّل الدخول.';

  @override
  String get errorUnknown => 'حدث خطأ ما. يرجى المحاولة مرة أخرى.';

  @override
  String get photoUpdated => 'تم تحديث صورة الملف الشخصي';

  @override
  String get photoUploadFailed => 'فشل الرفع. تحقق من اتصالك.';

  @override
  String get profileSavedOffline =>
      'تم الحفظ على هاتفك. ستتم المزامنة عند الاتصال.';

  @override
  String get photoScanName => 'صورة مكونات';

  @override
  String get dietHypertension => 'ارتفاع ضغط الدم';

  @override
  String get dietHypertensionHint =>
      'المنتجات المالحة والمضافات الغنية بالصوديوم تحصل على نقاط أقل';

  @override
  String get dietHighCholesterol => 'ارتفاع الكوليسترول';

  @override
  String get dietHighCholesterolHint => 'تنبيه للدهون المشبعة والزيوت المهدرجة';

  @override
  String get dietThyroid => 'الغدة الدرقية / تضخمها';

  @override
  String get dietThyroidHint =>
      'ملاحظات إعلامية فقط (الصويا، الملح المعالج باليود…) بدون خصم';

  @override
  String get noteSaltVeryHigh =>
      'مالح جداً (أكثر من 2 غ/100 غ): غير موصى به مع ارتفاع الضغط';

  @override
  String get noteSaltHigh => 'غني بالملح (أكثر من 1.5 غ/100 غ)';

  @override
  String get noteSodiumAdditive =>
      'يحتوي على مضافات غنية بالصوديوم (نتريت، غلوتامات…)';

  @override
  String get noteSaturatedFat => 'غني بالدهون المشبعة (أكثر من 5 غ/100 غ)';

  @override
  String get noteTransFat =>
      'يحتوي على زيت مهدرج (دهون متحولة): يُتجنب مع ارتفاع الكوليسترول';

  @override
  String get noteThyroidSoy =>
      'يحتوي على الصويا التي قد تقلل امتصاص علاج الغدة الدرقية. استشر طبيبك.';

  @override
  String get noteThyroidGoitrogens =>
      'يحتوي على أطعمة قد تؤثر على الغدة الدرقية (الملفوف، المنيهوت، الدخن). غالباً لا بأس بها مطبوخة وبكميات عادية. استشر طبيبك.';

  @override
  String get noteThyroidIodizedSalt =>
      'يحتوي على ملح معالج باليود. تختلف الحاجة لليود بين قصور وفرط نشاط الغدة الدرقية. استشر طبيبك.';

  @override
  String get allergenGluten => 'الغلوتين';

  @override
  String get allergenCrustaceans => 'القشريات';

  @override
  String get allergenEggs => 'البيض';

  @override
  String get allergenFish => 'السمك';

  @override
  String get allergenPeanuts => 'الفول السوداني';

  @override
  String get allergenSoy => 'الصويا';

  @override
  String get allergenMilk => 'الحليب';

  @override
  String get allergenNuts => 'المكسرات';

  @override
  String get allergenCelery => 'الكرفس';

  @override
  String get allergenMustard => 'الخردل';

  @override
  String get allergenSesame => 'السمسم';

  @override
  String get allergenSulphites => 'الكبريتيت';

  @override
  String get allergenLupin => 'الترمس';

  @override
  String get allergenMolluscs => 'الرخويات';

  @override
  String get allergyContainsTitle => 'يحتوي على مادة تسبب لك الحساسية';

  @override
  String get allergyTracesTitle => 'قد يحتوي على آثار من مادة تسبب لك الحساسية';

  @override
  String get healthNotesTitle => 'ملاحظات صحية';

  @override
  String get notMedicalAdvice => 'هذه ليست نصيحة طبية — استشر طبيباً.';

  @override
  String get healthConditions => 'الحالات الصحية';

  @override
  String get diets => 'الأنظمة الغذائية';

  @override
  String get allergies => 'الحساسية';

  @override
  String get allergiesHint =>
      'المنتج الذي يحتوي على إحداها يحصل على \"تقييمك\" 0 وتنبيه أحمر.';

  @override
  String get otherAllergies => 'حساسيات أخرى';

  @override
  String get otherAllergiesHint => 'مثال: كيوي، فراولة (افصل بفواصل)';

  @override
  String get foodSearch => 'البحث عن الأطعمة';

  @override
  String get foodSearchTitle => 'ماذا يحتوي؟';

  @override
  String get foodSearchIntro =>
      'اكتب أو قل طعاماً وكمية: \"2 بيض\"، \"150 غ أرز\"، \"حريرة\".';

  @override
  String get foodSearchHint => 'مثال: 2 بيض';

  @override
  String get foodNotFound => 'لم يتم العثور على الطعام. جرّب اسماً آخر.';

  @override
  String get quantity => 'الكمية';

  @override
  String get carbs => 'الكربوهيدرات';

  @override
  String get fat => 'الدهون';

  @override
  String get addToToday => 'أضف إلى اليوم';

  @override
  String get addedToToday => 'أضيف إلى متابعة اليوم';

  @override
  String todayKcal(String kcal) {
    return 'اليوم حتى الآن: $kcal سعرة';
  }

  @override
  String get sourceLocal => 'جدول أطعمة ScanWise (لكل 100 غ)';

  @override
  String get sourceOpenFoodFacts => 'من Open Food Facts';

  @override
  String get estimatedByAi => 'تقدير الذكاء الاصطناعي';

  @override
  String get gym => 'الرياضة';

  @override
  String get foodTab => 'الأطعمة';

  @override
  String get gymTitle => 'تمرّن وكُل بشكل صحيح.';

  @override
  String get gymIntro =>
      'أدخل عمرك وطولك ووزنك وهدفك: سنحسب سعراتك اليومية والمغذيات، ونقترح وجبات بأطعمة مغربية.';

  @override
  String get setUpGymProfile => 'إعداد ملف الرياضة';

  @override
  String get gymProfile => 'ملف الرياضة';

  @override
  String get gymProfileIntro =>
      'يُستعمل فقط لتقدير احتياجاتك. يمكنك تغييره في أي وقت.';

  @override
  String get editGymProfile => 'تعديل ملف الرياضة';

  @override
  String get male => 'ذكر';

  @override
  String get female => 'أنثى';

  @override
  String get age => 'العمر';

  @override
  String get years => 'سنة';

  @override
  String get height => 'الطول';

  @override
  String get weight => 'الوزن';

  @override
  String get targetWeight => 'الوزن المستهدف (اختياري)';

  @override
  String get goal => 'الهدف';

  @override
  String get goalLose => 'إنقاص';

  @override
  String get goalMaintain => 'الحفاظ';

  @override
  String get goalGain => 'زيادة';

  @override
  String get activityLevel => 'مستوى النشاط';

  @override
  String get activity1 => 'قليل الحركة (مكتب، بدون رياضة)';

  @override
  String get activity2 => 'خفيف (رياضة 1–3 أيام/أسبوع)';

  @override
  String get activity3 => 'متوسط (رياضة 3–5 أيام/أسبوع)';

  @override
  String get activity4 => 'نشيط (رياضة 6–7 أيام/أسبوع)';

  @override
  String get activity5 => 'نشيط جداً (عمل بدني + رياضة)';

  @override
  String get save => 'حفظ';

  @override
  String numberBetween(String min, String max) {
    return 'أدخل رقماً بين $min و $max';
  }

  @override
  String get dailyTarget => 'الهدف اليومي';

  @override
  String get kcalPerDay => 'سعرة / يوم';

  @override
  String get bmi => 'مؤشر كتلة الجسم';

  @override
  String get bmiUnderweight => 'نقص الوزن';

  @override
  String get bmiNormal => 'وزن طبيعي';

  @override
  String get bmiOverweight => 'زيادة الوزن';

  @override
  String get bmiObese => 'سمنة';

  @override
  String get targetWeightTimeline => 'نحو هدفك';

  @override
  String get timelineMaintain =>
      'الهدف: الحفاظ على وزن ثابت. تناول ما يقارب هدفك اليومي.';

  @override
  String timelineSummary(String weeks, String rate) {
    return 'حوالي $weeks أسابيع بمعدل $rate كغ في الأسبوع — وتيرة آمنة.';
  }

  @override
  String weekN(String n) {
    return 'أسبوع $n';
  }

  @override
  String get today => 'اليوم';

  @override
  String get progress => 'التقدم';

  @override
  String get mealPlan => 'خطة الوجبات';

  @override
  String get mealPlanTitle => 'يومك في طبق.';

  @override
  String get mealPlanIntro =>
      'خطة ليوم واحد حسب أهدافك وحساسيتك وصحتك، بأطعمة مغربية.';

  @override
  String get generateMealPlan => 'أنشئ خطة وجباتي';

  @override
  String get mealPlanLoading => 'الذكاء الاصطناعي يحضّر وجباتك…';

  @override
  String get aiUnavailableMealPlan =>
      'الذكاء الاصطناعي غير متاح: الخطط تحتاج إلى الإنترنت ومفتاح Gemini. أهدافك أعلاه تبقى صالحة.';

  @override
  String get mealPlanSaved => 'تم حفظ الخطة';

  @override
  String get savedMealPlans => 'الخطط المحفوظة';

  @override
  String get regenerate => 'إعادة الإنشاء';

  @override
  String get total => 'المجموع';

  @override
  String get mealBreakfast => 'الفطور';

  @override
  String get mealLunch => 'الغداء';

  @override
  String get mealSnack => 'اللمجة';

  @override
  String get mealDinner => 'العشاء';

  @override
  String get nothingEatenYet =>
      'لم تتم إضافة شيء اليوم. ابحث عن طعام واضغط \"أضف إلى اليوم\".';

  @override
  String get addFood => 'أضف طعاماً';

  @override
  String get logWeight => 'سجّل وزني';

  @override
  String get weightChartEmpty => 'سجّل وزنك في يومين على الأقل لرؤية المنحنى.';

  @override
  String madeBy(String name) {
    return '© 2026 · من إنجاز $name';
  }
}
