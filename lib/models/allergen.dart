/// The 14 major allergens that must be declared on food labels in the EU
/// (Regulation EU 1169/2011, Annex II). Morocco uses the same list.
enum Allergen {
  gluten,
  crustaceans,
  eggs,
  fish,
  peanuts,
  soy,
  milk,
  nuts,
  celery,
  mustard,
  sesame,
  sulphites,
  lupin,
  molluscs;

  /// The tag Open Food Facts uses in allergens_tags / traces_tags.
  String get offTag {
    switch (this) {
      case Allergen.soy:
        return 'en:soybeans';
      case Allergen.sesame:
        return 'en:sesame-seeds';
      case Allergen.sulphites:
        return 'en:sulphur-dioxide-and-sulphites';
      default:
        return 'en:$name'; // en:gluten, en:eggs, en:milk…
    }
  }

  /// Words that reveal the allergen in an ingredient list (FR / EN / AR).
  /// Matched as whole words, so plurals are listed too.
  List<String> get keywords => _keywords[this]!;

  static Allergen? fromName(String name) {
    for (final a in Allergen.values) {
      if (a.name == name) return a;
    }
    return null;
  }

  // dart format off
  static const _keywords = {
    Allergen.gluten: [
      'gluten', 'blé', 'froment', 'seigle', 'orge', 'épeautre', 'kamut',
      'wheat', 'rye', 'barley', 'spelt', 'قمح', 'شعير', 'غلوتين',
    ],
    Allergen.crustaceans: [
      'crustacés', 'crevette', 'crevettes', 'crabe', 'homard', 'langoustine',
      'langoustines', 'shrimp', 'shrimps', 'prawn', 'prawns', 'crab',
      'lobster', 'crustaceans', 'جمبري', 'قريدس', 'سلطعون',
    ],
    Allergen.eggs: [
      'oeuf', 'oeufs', 'œuf', 'œufs', 'egg', 'eggs', 'albumine', 'بيض',
    ],
    Allergen.fish: [
      'poisson', 'poissons', 'thon', 'saumon', 'sardine', 'sardines',
      'anchois', 'cabillaud', 'morue', 'fish', 'tuna', 'salmon', 'anchovy',
      'anchovies', 'cod', 'سمك', 'تونة', 'سردين',
    ],
    Allergen.peanuts: [
      'arachide', 'arachides', 'cacahuète', 'cacahuètes', 'peanut',
      'peanuts', 'فول سوداني', 'كاوكاو',
    ],
    Allergen.soy: ['soja', 'soy', 'soya', 'صويا'],
    Allergen.milk: [
      'lait', 'beurre', 'crème', 'fromage', 'lactose', 'lactosérum',
      'caséine', 'yaourt', 'milk', 'butter', 'cream', 'cheese', 'whey',
      'casein', 'yogurt', 'yoghurt', 'حليب', 'زبدة', 'جبن', 'لبن',
    ],
    Allergen.nuts: [
      'amande', 'amandes', 'noisette', 'noisettes', 'pistache', 'pistaches',
      'cajou', 'pécan', 'macadamia', 'almond', 'almonds', 'hazelnut',
      'hazelnuts', 'walnut', 'walnuts', 'cashew', 'cashews', 'pistachio',
      'pistachios', 'pecan', 'لوز', 'بندق', 'جوز', 'فستق', 'كاجو',
    ],
    Allergen.celery: ['céleri', 'celery', 'كرفس'],
    Allergen.mustard: ['moutarde', 'mustard', 'خردل'],
    Allergen.sesame: [
      'sésame', 'sesame', 'tahini', 'tahina', 'سمسم', 'طحينة', 'جلجلان',
    ],
    Allergen.sulphites: [
      'sulfite', 'sulfites', 'sulphite', 'sulphites', 'disulfite',
      'métabisulfite', 'anhydride sulfureux', 'sulphur dioxide', 'كبريتيت',
    ],
    Allergen.lupin: ['lupin', 'lupine', 'ترمس'],
    Allergen.molluscs: [
      'mollusques', 'moule', 'moules', 'huître', 'huîtres', 'calmar',
      'calamar', 'poulpe', 'seiche', 'escargot', 'mussel', 'mussels',
      'oyster', 'oysters', 'squid', 'octopus', 'clam', 'clams', 'molluscs',
      'محار', 'حبار', 'أخطبوط',
    ],
  };
  // dart format on
}
