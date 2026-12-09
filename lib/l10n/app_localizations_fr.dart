// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get splashTagline => 'Sachez ce que vous mangez.';

  @override
  String get loginTitle => 'Bon retour.';

  @override
  String get loginSubtitle =>
      'Connectez-vous pour retrouver vos scans et votre score personnel.';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get fieldRequired => 'Ce champ est obligatoire';

  @override
  String get invalidEmail => 'Entrez un e-mail valide';

  @override
  String get login => 'Se connecter';

  @override
  String get noAccount => 'Pas de compte ? S\'inscrire';

  @override
  String get haveAccount => 'Déjà un compte ? Se connecter';

  @override
  String get wrongCredentials => 'E-mail ou mot de passe incorrect';

  @override
  String get emailTaken => 'Cet e-mail est déjà utilisé';

  @override
  String get accountCreated => 'Compte créé';

  @override
  String get registerTitle => 'Créez votre compte.';

  @override
  String get registerSubtitle =>
      'Votre profil et vos scans sont enregistrés sur votre compte et synchronisés entre vos appareils.';

  @override
  String get fullName => 'Nom complet';

  @override
  String get nameTooShort => 'Au moins 2 lettres';

  @override
  String get passwordTooShort => 'Au moins 6 caractères';

  @override
  String get confirmPassword => 'Confirmer le mot de passe';

  @override
  String get passwordsDontMatch => 'Les mots de passe ne correspondent pas';

  @override
  String get createAccount => 'Créer le compte';

  @override
  String get levelExcellent => 'Excellent';

  @override
  String get levelGood => 'Bon';

  @override
  String get levelPoor => 'Médiocre';

  @override
  String get levelBad => 'Mauvais';

  @override
  String get dietDiabetic => 'Diabétique';

  @override
  String get dietVegetarian => 'Végétarien';

  @override
  String get dietVegan => 'Végan';

  @override
  String get dietHalal => 'Halal';

  @override
  String get dietGlutenFree => 'Sans gluten';

  @override
  String get dietLactose => 'Intolérant au lactose';

  @override
  String get dietNutAllergy => 'Allergie aux fruits à coque';

  @override
  String get dietPregnant => 'Enceinte';

  @override
  String get dietAthlete => 'Sportif';

  @override
  String get dietWeightLoss => 'Perte de poids';

  @override
  String get dietDiabeticHint => 'Les produits sucrés sont moins bien notés';

  @override
  String get dietVegetarianHint =>
      'Alerte sur la viande, le poisson et la gélatine';

  @override
  String get dietVeganHint => 'Alerte aussi sur le lait, les œufs et le miel';

  @override
  String get dietHalalHint => 'Alerte sur le porc, l\'alcool et la gélatine';

  @override
  String get dietGlutenFreeHint => 'Alerte en présence de gluten';

  @override
  String get dietLactoseHint => 'Alerte en présence de lait';

  @override
  String get dietNutAllergyHint => 'Alerte sur les noix et arachides';

  @override
  String get dietPregnantHint =>
      'Alerte sur l\'alcool, la caféine et les additifs à risque';

  @override
  String get dietAthleteHint => 'Bonus pour les produits riches en protéines';

  @override
  String get dietWeightLossHint =>
      'Les produits très caloriques sont moins bien notés';

  @override
  String get profileTitle => 'Votre profil.';

  @override
  String get profileSubtitle =>
      'Cochez ce qui vous concerne. Nous l\'utilisons pour calculer « Votre score » et vous alerter.';

  @override
  String get saveProfile => 'Enregistrer le profil';

  @override
  String get profileSaved => 'Profil enregistré';

  @override
  String get home => 'Accueil';

  @override
  String get scan => 'Scanner';

  @override
  String get ingredientPhoto => 'Photo des ingrédients';

  @override
  String get history => 'Historique';

  @override
  String get favorites => 'Favoris';

  @override
  String get nearbyStores => 'Magasins proches';

  @override
  String get settings => 'Paramètres';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get language => 'Langue';

  @override
  String get theme => 'Thème';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get reduceMotion => 'Réduire les animations';

  @override
  String get reduceMotionHint =>
      'Désactive les effets 3D, retournements et secousses';

  @override
  String get editProfile => 'Modifier le profil';

  @override
  String hello(String name) {
    return 'Bonjour, $name.';
  }

  @override
  String get homeSubtitle => 'Scannez un produit pour voir son score.';

  @override
  String get enterBarcode => 'Saisir le code-barres';

  @override
  String get barcode => 'Code-barres';

  @override
  String get invalidBarcode => '8 à 13 chiffres';

  @override
  String get cancel => 'Annuler';

  @override
  String get search => 'Rechercher';

  @override
  String get cameraError =>
      'Caméra indisponible. Vérifiez l\'autorisation ou saisissez le code à la main.';

  @override
  String get scanHint => 'Visez un code-barres';

  @override
  String get barcodeFound => 'Code-barres trouvé';

  @override
  String get riskNone => 'Sans risque';

  @override
  String get riskLimited => 'Risque limité';

  @override
  String get riskModerate => 'Risque modéré';

  @override
  String get riskHigh => 'Risque élevé';

  @override
  String get noteGluten => 'Contient du gluten';

  @override
  String get noteMilk => 'Contient du lait (lactose)';

  @override
  String get noteNuts => 'Contient des fruits à coque ou arachides';

  @override
  String get notePork => 'Contient du porc';

  @override
  String get noteAlcohol => 'Contient de l\'alcool';

  @override
  String get noteGelatin => 'Contient de la gélatine (origine inconnue)';

  @override
  String get noteMeat => 'Contient de la viande ou du poisson';

  @override
  String get noteAnimal => 'Contient des produits d\'origine animale';

  @override
  String get notePregnancy => 'Ingrédient à éviter pendant la grossesse';

  @override
  String get noteSugar => 'Trop sucré pour votre profil';

  @override
  String get noteCalories => 'Très calorique';

  @override
  String get noteCaffeine => 'Contient de la caféine';

  @override
  String get noteRiskyAdditive => 'Additif à risque élevé';

  @override
  String get noteProtein => 'Riche en protéines';

  @override
  String get noteFiber => 'Riche en fibres';

  @override
  String get analyzing => 'Analyse…';

  @override
  String get generalScore => 'Score général';

  @override
  String get yourScore => 'Votre score';

  @override
  String get estimated => 'Estimé';

  @override
  String get notForYou => 'Déconseillé pour votre profil';

  @override
  String get cosmeticFormula =>
      'Score cosmétique : le pire ingrédient fixe le niveau (aucun 100, limité 75, modéré 45, élevé 20), puis chaque autre ingrédient à risque retire 3 points.';

  @override
  String get nutrition => 'Nutrition';

  @override
  String get additives => 'Additifs';

  @override
  String get organic => 'Bio';

  @override
  String get cappedByAdditive => 'Additif à risque : plafonné';

  @override
  String get noNutritionData =>
      'Pas de données nutritionnelles pour ce produit.';

  @override
  String get fiber => 'Fibres';

  @override
  String get protein => 'Protéines';

  @override
  String get fruitsVeg => 'Fruits et légumes';

  @override
  String get calories => 'Calories';

  @override
  String get sugar => 'Sucres';

  @override
  String get saturatedFat => 'Graisses saturées';

  @override
  String get salt => 'Sel';

  @override
  String get positives => 'Qualités';

  @override
  String get negatives => 'Défauts';

  @override
  String get noAdditives => 'Aucun additif. Parfait !';

  @override
  String get noRiskyIngredients => 'Aucun ingrédient à risque trouvé.';

  @override
  String get noDescription => 'Pas encore dans notre base.';

  @override
  String get addedToFavorites => 'Ajouté aux favoris';

  @override
  String get removedFromFavorites => 'Retiré des favoris';

  @override
  String get noConnection => 'Pas de connexion.';

  @override
  String get noConnectionBody =>
      'Impossible de joindre Open Food Facts et ce produit n\'est pas encore enregistré sur votre téléphone.';

  @override
  String get retry => 'Réessayer';

  @override
  String get offlineCopy => 'Hors ligne : copie enregistrée';

  @override
  String get askAboutProduct => 'Poser une question';

  @override
  String get howWeScored => 'Comment on calcule';

  @override
  String get per100g => 'pour 100 g';

  @override
  String get ingredientsToWatch => 'Ingrédients à surveiller';

  @override
  String get productNotFound => 'Produit inconnu.';

  @override
  String productNotFoundBody(String barcode) {
    return 'Le code $barcode n\'est pas encore dans Open Food Facts. Photographiez la liste des ingrédients et nous estimerons le score.';
  }

  @override
  String get photographIngredients => 'Photographier les ingrédients';

  @override
  String get scanAgain => 'Scanner à nouveau';

  @override
  String get scanProduct => 'Scanner un produit';

  @override
  String get recentScans => 'Scans récents';

  @override
  String get noScansYet =>
      'Aucun scan pour l\'instant. Essayez votre petit-déjeuner !';

  @override
  String get sampleYogurt => 'Yaourt nature (exemple)';

  @override
  String get sampleBiscuits => 'Biscuits chocolat (exemple)';

  @override
  String get sampleSoda => 'Soda (exemple)';

  @override
  String get aiAnalysis => 'Analyse IA';

  @override
  String get aiThinking => 'L\'IA lit l\'étiquette…';

  @override
  String get aiUnavailable =>
      'IA indisponible. Le score ci-dessus est calculé sur votre téléphone avec notre formule.';

  @override
  String get aiUnavailableChat =>
      'IA indisponible pour le moment (pas d\'internet ou pas de clé API). Consultez le score et les additifs sur la fiche produit.';

  @override
  String get aiUnavailableLocal =>
      'IA indisponible : estimation basée uniquement sur les additifs (E…) trouvés dans le texte.';

  @override
  String get chatTitle => 'Posez votre question.';

  @override
  String get chatIntro =>
      'Les réponses utilisent les données du produit et votre profil.';

  @override
  String get suggestTraining => 'Puis-je en manger avant le sport ?';

  @override
  String get suggestKids => 'Est-ce adapté aux enfants ?';

  @override
  String get suggestDaily => 'Puis-je en consommer tous les jours ?';

  @override
  String get micUnavailable => 'Micro indisponible';

  @override
  String get speak => 'Parler';

  @override
  String get listening => 'J\'écoute…';

  @override
  String get typeQuestion => 'Tapez votre question';

  @override
  String get send => 'Envoyer';

  @override
  String get noTextFound => 'Aucun texte trouvé. Essayez une photo plus nette.';

  @override
  String get ocrFailed => 'La lecture du texte a échoué';

  @override
  String get photoTitle => 'Pas de code-barres ? Photographiez l\'étiquette.';

  @override
  String get photoIntro =>
      'Nous lisons la liste des ingrédients sur votre téléphone, puis estimons un score.';

  @override
  String get takePhoto => 'Appareil photo';

  @override
  String get gallery => 'Galerie';

  @override
  String get readingText => 'Lecture du texte…';

  @override
  String get recognizedText => 'Texte reconnu';

  @override
  String get recognizedTextHint =>
      'Vous pouvez corriger le texte avant l\'analyse';

  @override
  String get analyze => 'Analyser';

  @override
  String get estimatedScore => 'Score estimé';

  @override
  String get local => 'Local';

  @override
  String get healthierAlternatives => 'Alternatives plus saines';

  @override
  String get searchingAlternatives => 'Recherche de meilleurs produits…';

  @override
  String get noAlternatives =>
      'Aucun meilleur produit trouvé dans cette catégorie.';

  @override
  String get aiIdeas => 'Idées de l\'IA';

  @override
  String get whereToBuy => 'Où acheter près de moi';

  @override
  String get soldInMorocco => 'Vendu au Maroc';

  @override
  String get gpsUnavailable =>
      'Position indisponible : magasins autour de Casablanca.';

  @override
  String get storesUnavailable =>
      'Impossible de charger les magasins. Vérifiez votre connexion.';

  @override
  String get noStores => 'Aucun supermarché trouvé à proximité.';

  @override
  String get deleted => 'Supprimé';

  @override
  String get delete => 'Supprimer';

  @override
  String get clearHistory => 'Effacer l\'historique';

  @override
  String get clearHistoryConfirm =>
      'Supprimer tous vos scans ? Les favoris sont conservés.';

  @override
  String get noFavorites =>
      'Aucun favori. Touchez le cœur sur une fiche produit.';

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String get resetPasswordTitle => 'Réinitialiser le mot de passe';

  @override
  String get resetPasswordBody =>
      'Nous vous enverrons un lien par e-mail pour choisir un nouveau mot de passe.';

  @override
  String get resetEmailSent =>
      'E-mail envoyé. Vérifiez votre boîte de réception.';

  @override
  String get errorEmailNotConfirmed =>
      'Confirmez d\'abord votre e-mail (vérifiez votre boîte de réception).';

  @override
  String get errorWeakPassword =>
      'Mot de passe trop faible. Utilisez au moins 6 caractères.';

  @override
  String get errorRateLimited =>
      'Trop de tentatives. Patientez quelques minutes puis réessayez.';

  @override
  String get errorNetwork =>
      'Pas de connexion au serveur. Vérifiez votre internet.';

  @override
  String get errorNotConfigured =>
      'Supabase n\'est pas configuré (SUPABASE_URL / SUPABASE_ANON_KEY dans .env).';

  @override
  String get confirmEmailSent =>
      'Compte créé. Confirmez votre e-mail, puis connectez-vous.';

  @override
  String get errorUnknown => 'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get photoUpdated => 'Photo de profil mise à jour';

  @override
  String get photoUploadFailed =>
      'Échec de l\'envoi. Vérifiez votre connexion.';

  @override
  String get profileSavedOffline =>
      'Enregistré sur votre téléphone. Synchronisation dès que vous serez en ligne.';

  @override
  String get photoScanName => 'Photo d\'ingrédients';

  @override
  String get dietHypertension => 'Hypertension';

  @override
  String get dietHypertensionHint =>
      'Les produits salés et les additifs sodés sont moins bien notés';

  @override
  String get dietHighCholesterol => 'Cholestérol élevé';

  @override
  String get dietHighCholesterolHint =>
      'Graisses saturées et huiles hydrogénées signalées';

  @override
  String get dietThyroid => 'Thyroïde / goitre';

  @override
  String get dietThyroidHint =>
      'Notes d\'information seulement (soja, sel iodé…), sans pénalité';

  @override
  String get noteSaltVeryHigh =>
      'Très salé (plus de 2 g/100 g) : déconseillé en cas d\'hypertension';

  @override
  String get noteSaltHigh => 'Riche en sel (plus de 1,5 g/100 g)';

  @override
  String get noteSodiumAdditive =>
      'Contient des additifs sodés (nitrite, glutamate…)';

  @override
  String get noteSaturatedFat =>
      'Riche en graisses saturées (plus de 5 g/100 g)';

  @override
  String get noteTransFat =>
      'Contient de l\'huile hydrogénée (gras trans) : à éviter en cas de cholestérol';

  @override
  String get noteThyroidSoy =>
      'Contient du soja, qui peut réduire l\'absorption du traitement thyroïdien. Demandez à votre médecin.';

  @override
  String get noteThyroidGoitrogens =>
      'Contient des aliments goitrogènes (choux, manioc, millet). En général sans souci cuits et en quantité normale. Demandez à votre médecin.';

  @override
  String get noteThyroidIodizedSalt =>
      'Contient du sel iodé. Les besoins en iode diffèrent entre hypo- et hyperthyroïdie. Demandez à votre médecin.';

  @override
  String get allergenGluten => 'Gluten';

  @override
  String get allergenCrustaceans => 'Crustacés';

  @override
  String get allergenEggs => 'Œufs';

  @override
  String get allergenFish => 'Poisson';

  @override
  String get allergenPeanuts => 'Arachides';

  @override
  String get allergenSoy => 'Soja';

  @override
  String get allergenMilk => 'Lait';

  @override
  String get allergenNuts => 'Fruits à coque';

  @override
  String get allergenCelery => 'Céleri';

  @override
  String get allergenMustard => 'Moutarde';

  @override
  String get allergenSesame => 'Sésame';

  @override
  String get allergenSulphites => 'Sulfites';

  @override
  String get allergenLupin => 'Lupin';

  @override
  String get allergenMolluscs => 'Mollusques';

  @override
  String get allergyContainsTitle => 'Contient votre allergène';

  @override
  String get allergyTracesTitle =>
      'Peut contenir des traces de votre allergène';

  @override
  String get healthNotesTitle => 'Notes santé';

  @override
  String get notMedicalAdvice =>
      'Ceci n\'est pas un avis médical — consultez un médecin.';

  @override
  String get healthConditions => 'Problèmes de santé';

  @override
  String get diets => 'Régimes';

  @override
  String get allergies => 'Allergies';

  @override
  String get allergiesHint =>
      'Un produit qui en contient reçoit « Votre score » 0 et une alerte rouge.';

  @override
  String get otherAllergies => 'Autres allergies';

  @override
  String get otherAllergiesHint =>
      'ex. kiwi, fraise (séparés par des virgules)';

  @override
  String get foodSearch => 'Recherche d\'aliments';

  @override
  String get foodSearchTitle => 'Qu\'y a-t-il dedans ?';

  @override
  String get foodSearchIntro =>
      'Tapez ou dites un aliment et une quantité : « 2 œufs », « 150 g riz », « harira ».';

  @override
  String get foodSearchHint => 'ex. 2 œufs';

  @override
  String get foodNotFound => 'Aliment introuvable. Essayez un autre nom.';

  @override
  String get quantity => 'Quantité';

  @override
  String get carbs => 'Glucides';

  @override
  String get fat => 'Lipides';

  @override
  String get addToToday => 'Ajouter à aujourd\'hui';

  @override
  String get addedToToday => 'Ajouté au suivi du jour';

  @override
  String todayKcal(String kcal) {
    return 'Aujourd\'hui : $kcal kcal';
  }

  @override
  String get sourceLocal => 'Table d\'aliments ScanWise (pour 100 g)';

  @override
  String get sourceOpenFoodFacts => 'Depuis Open Food Facts';

  @override
  String get estimatedByAi => 'Estimé par l\'IA';

  @override
  String get gym => 'Gym';

  @override
  String get foodTab => 'Aliments';

  @override
  String get gymTitle => 'S\'entraîner, bien manger.';

  @override
  String get gymIntro =>
      'Indiquez votre âge, taille, poids et objectif : nous calculons vos calories et macros du jour, et préparons des menus avec des aliments marocains.';

  @override
  String get setUpGymProfile => 'Configurer mon profil Gym';

  @override
  String get gymProfile => 'Profil Gym';

  @override
  String get gymProfileIntro =>
      'Utilisé seulement pour estimer vos besoins. Modifiable à tout moment.';

  @override
  String get editGymProfile => 'Modifier le profil Gym';

  @override
  String get male => 'Homme';

  @override
  String get female => 'Femme';

  @override
  String get age => 'Âge';

  @override
  String get years => 'ans';

  @override
  String get height => 'Taille';

  @override
  String get weight => 'Poids';

  @override
  String get targetWeight => 'Poids cible (optionnel)';

  @override
  String get goal => 'Objectif';

  @override
  String get goalLose => 'Perdre';

  @override
  String get goalMaintain => 'Maintenir';

  @override
  String get goalGain => 'Prendre';

  @override
  String get activityLevel => 'Niveau d\'activité';

  @override
  String get activity1 => 'Sédentaire (bureau, pas de sport)';

  @override
  String get activity2 => 'Léger (sport 1–3 j/semaine)';

  @override
  String get activity3 => 'Modéré (sport 3–5 j/semaine)';

  @override
  String get activity4 => 'Actif (sport 6–7 j/semaine)';

  @override
  String get activity5 => 'Très actif (travail physique + sport)';

  @override
  String get save => 'Enregistrer';

  @override
  String numberBetween(String min, String max) {
    return 'Entrez un nombre entre $min et $max';
  }

  @override
  String get dailyTarget => 'Objectif du jour';

  @override
  String get kcalPerDay => 'kcal / jour';

  @override
  String get bmi => 'IMC';

  @override
  String get bmiUnderweight => 'Insuffisance pondérale';

  @override
  String get bmiNormal => 'Poids normal';

  @override
  String get bmiOverweight => 'Surpoids';

  @override
  String get bmiObese => 'Obésité';

  @override
  String get targetWeightTimeline => 'Vers votre objectif';

  @override
  String get timelineMaintain =>
      'Objectif : garder un poids stable. Mangez autour de votre objectif du jour.';

  @override
  String timelineSummary(String weeks, String rate) {
    return 'Environ $weeks semaines à $rate kg par semaine — un rythme sûr.';
  }

  @override
  String weekN(String n) {
    return 'Sem. $n';
  }

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get progress => 'Progression';

  @override
  String get mealPlan => 'Menu du jour';

  @override
  String get mealPlanTitle => 'Votre journée dans l\'assiette.';

  @override
  String get mealPlanIntro =>
      'Un menu d\'une journée adapté à vos objectifs, vos allergies et votre santé, avec des aliments marocains.';

  @override
  String get generateMealPlan => 'Créer mon menu';

  @override
  String get mealPlanLoading => 'L\'IA prépare vos repas…';

  @override
  String get aiUnavailableMealPlan =>
      'IA indisponible : les menus nécessitent internet et une clé Gemini. Vos objectifs ci-dessus restent valables.';

  @override
  String get mealPlanSaved => 'Menu enregistré';

  @override
  String get savedMealPlans => 'Menus enregistrés';

  @override
  String get regenerate => 'Régénérer';

  @override
  String get total => 'Total';

  @override
  String get mealBreakfast => 'Petit-déjeuner';

  @override
  String get mealLunch => 'Déjeuner';

  @override
  String get mealSnack => 'Goûter';

  @override
  String get mealDinner => 'Dîner';

  @override
  String get nothingEatenYet =>
      'Rien d\'ajouté aujourd\'hui. Cherchez un aliment et touchez « Ajouter à aujourd\'hui ».';

  @override
  String get addFood => 'Ajouter un aliment';

  @override
  String get logWeight => 'Noter mon poids';

  @override
  String get weightChartEmpty =>
      'Notez votre poids au moins 2 jours pour voir la courbe.';

  @override
  String madeBy(String name) {
    return '© 2026 · Réalisé par $name';
  }
}
