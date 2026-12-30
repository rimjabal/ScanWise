import '../models/additive.dart';
import '../models/allergen.dart';
import '../models/score_level.dart';
import '../models/score_result.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import 'app_localizations.dart';

/// Translations for our enums (Dart enums can't be put in ARB files directly).

String levelLabel(AppLocalizations t, ScoreLevel level) {
  switch (level) {
    case ScoreLevel.excellent:
      return t.levelExcellent;
    case ScoreLevel.good:
      return t.levelGood;
    case ScoreLevel.poor:
      return t.levelPoor;
    case ScoreLevel.bad:
      return t.levelBad;
  }
}

String dietLabel(AppLocalizations t, DietTag tag) {
  switch (tag) {
    case DietTag.diabetic:
      return t.dietDiabetic;
    case DietTag.vegetarian:
      return t.dietVegetarian;
    case DietTag.vegan:
      return t.dietVegan;
    case DietTag.halal:
      return t.dietHalal;
    case DietTag.glutenFree:
      return t.dietGlutenFree;
    case DietTag.lactoseIntolerant:
      return t.dietLactose;
    case DietTag.hypertension:
      return t.dietHypertension;
    case DietTag.highCholesterol:
      return t.dietHighCholesterol;
  }
}

String dietHint(AppLocalizations t, DietTag tag) {
  switch (tag) {
    case DietTag.diabetic:
      return t.dietDiabeticHint;
    case DietTag.vegetarian:
      return t.dietVegetarianHint;
    case DietTag.vegan:
      return t.dietVeganHint;
    case DietTag.halal:
      return t.dietHalalHint;
    case DietTag.glutenFree:
      return t.dietGlutenFreeHint;
    case DietTag.lactoseIntolerant:
      return t.dietLactoseHint;
    case DietTag.hypertension:
      return t.dietHypertensionHint;
    case DietTag.highCholesterol:
      return t.dietHighCholesterolHint;
  }
}

String riskLabel(AppLocalizations t, Risk risk) {
  switch (risk) {
    case Risk.none:
      return t.riskNone;
    case Risk.limited:
      return t.riskLimited;
    case Risk.moderate:
      return t.riskModerate;
    case Risk.high:
      return t.riskHigh;
  }
}

/// Why the general score has a maximum ("Low nutritional quality: capped").
String capLabel(AppLocalizations t, ScoreCap cap) {
  switch (cap) {
    case ScoreCap.nutrition:
      return t.cappedByNutrition;
    case ScoreCap.additive:
      return t.cappedByAdditive;
    case ScoreCap.missingData:
      return t.cappedNoData;
  }
}

/// Sentence explaining a personal rule ("Contains gluten", "High in sugar"…).
String noteLabel(AppLocalizations t, NoteType type) {
  switch (type) {
    case NoteType.gluten:
      return t.noteGluten;
    case NoteType.milk:
      return t.noteMilk;
    case NoteType.pork:
      return t.notePork;
    case NoteType.alcohol:
      return t.noteAlcohol;
    case NoteType.gelatin:
      return t.noteGelatin;
    case NoteType.meat:
      return t.noteMeat;
    case NoteType.animal:
      return t.noteAnimal;
    case NoteType.sugar:
      return t.noteSugar;
    case NoteType.sugarVeryHigh:
      return t.noteSugarVeryHigh;
    case NoteType.saltVeryHigh:
      return t.noteSaltVeryHigh;
    case NoteType.saltModerate:
      return t.noteSaltModerate;
    case NoteType.sodiumAdditive:
      return t.noteSodiumAdditive;
    case NoteType.saturatedFat:
      return t.noteSaturatedFat;
    case NoteType.saturatedFatModerate:
      return t.noteSaturatedFatModerate;
    case NoteType.transFat:
      return t.noteTransFat;
  }
}

/// Name of an allergen. Custom allergies typed by the user ("kiwi") are
/// not in the list: they are shown as typed.
String allergenLabel(AppLocalizations t, String key) {
  switch (Allergen.fromName(key)) {
    case Allergen.gluten:
      return t.allergenGluten;
    case Allergen.crustaceans:
      return t.allergenCrustaceans;
    case Allergen.eggs:
      return t.allergenEggs;
    case Allergen.fish:
      return t.allergenFish;
    case Allergen.peanuts:
      return t.allergenPeanuts;
    case Allergen.soy:
      return t.allergenSoy;
    case Allergen.milk:
      return t.allergenMilk;
    case Allergen.nuts:
      return t.allergenNuts;
    case Allergen.celery:
      return t.allergenCelery;
    case Allergen.mustard:
      return t.allergenMustard;
    case Allergen.sesame:
      return t.allergenSesame;
    case Allergen.sulphites:
      return t.allergenSulphites;
    case Allergen.lupin:
      return t.allergenLupin;
    case Allergen.molluscs:
      return t.allergenMolluscs;
    case null:
      return key;
  }
}

/// Supabase auth problems, in the user's language.
String authErrorLabel(AppLocalizations t, AuthError error) {
  switch (error) {
    case AuthError.invalidCredentials:
      return t.wrongCredentials;
    case AuthError.emailTaken:
      return t.emailTaken;
    case AuthError.emailNotConfirmed:
      return t.errorEmailNotConfirmed;
    case AuthError.weakPassword:
      return t.errorWeakPassword;
    case AuthError.rateLimited:
      return t.errorRateLimited;
    case AuthError.network:
      return t.errorNetwork;
    case AuthError.notConfigured:
      return t.errorNotConfigured;
    case AuthError.confirmEmailSent:
      return t.confirmEmailSent;
    case AuthError.unknown:
      return t.errorUnknown;
  }
}
