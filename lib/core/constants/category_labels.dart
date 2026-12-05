/// Maps store and API category strings onto one translation key.
///
/// The catalog is moving to a single key set. Spanish labels, plurals, and
/// older aliases all resolve to that key. Unknown text stays as a fallback
/// label instead of a blank chip.
class CategoryLabels {
  CategoryLabels._();

  static const Map<String, String> _toCanonical = {
    'phones': 'phones',
    'phone': 'phones',
    'movil': 'phones',
    'moviles': 'phones',
    'móvil': 'phones',
    'móviles': 'phones',
    'smartphone': 'phones',
    'smartphones': 'phones',
    'electronics': 'electronics',
    'electronic': 'electronics',
    'electronica': 'electronics',
    'electrónica': 'electronics',
    'tecnologia': 'electronics',
    'tecnología': 'electronics',
    'computers': 'computers',
    'computer': 'computers',
    'ordenador': 'computers',
    'ordenadores': 'computers',
    'pc': 'computers',
    'home': 'home',
    'casa': 'home',
    'hogar': 'home',
    'casa y jardin': 'home',
    'casa y jardín': 'home',
    'jardin': 'home',
    'jardín': 'home',
    'garden': 'home',
    'general': 'general',
    'otros': 'general',
    'other': 'general',
    'coches': 'cars',
    'coche': 'cars',
    'cars': 'cars',
    'car': 'cars',
    'auto': 'cars',
    'autos': 'cars',
    'automotive': 'cars',
    'vehiculos': 'cars',
    'vehículos': 'cars',
    'jewelry': 'jewelry',
    'jewellery': 'jewelry',
    'joyeria': 'jewelry',
    'joyería': 'jewelry',
    'joyas': 'jewelry',
    'sports': 'sports',
    'sport': 'sports',
    'deporte': 'sports',
    'deportes': 'sports',
    'regalos': 'gifts',
    'regalo': 'gifts',
    'gifts': 'gifts',
    'gift': 'gifts',
    'fashion': 'fashion',
    'moda': 'fashion',
    'ropa': 'fashion',
    'beauty': 'beauty',
    'belleza': 'beauty',
    'kids': 'kids',
    'niños': 'kids',
    'ninos': 'kids',
    'gaming': 'gaming',
    'juegos': 'gaming',
    'food': 'food',
    'comida': 'food',
    'supermarket': 'supermarket',
    'supermercado': 'supermarket',
    'pharmacy': 'pharmacy',
    'farmacia': 'pharmacy',
    'travel': 'travel',
    'viajes': 'travel',
    'tools': 'tools',
    'herramientas': 'tools',
    'pets': 'pets',
    'mascotas': 'pets',
  };

  static const Map<String, String> _translationKeys = {
    'phones': 'categories.phones',
    'electronics': 'categories.electronics',
    'computers': 'categories.computers',
    'home': 'categories.home',
    'general': 'categories.general',
    'cars': 'categories.cars',
    'jewelry': 'categories.jewelry',
    'sports': 'categories.sports',
    'gifts': 'categories.gifts',
    'fashion': 'categories.fashion',
    'beauty': 'categories.beauty',
    'kids': 'categories.kids',
    'gaming': 'categories.gaming',
    'food': 'categories.food',
    'supermarket': 'categories.supermarket',
    'pharmacy': 'categories.pharmacy',
    'travel': 'categories.travel',
    'tools': 'categories.tools',
    'pets': 'categories.pets',
  };

  static String canonicalKey(String raw) {
    final key = raw.trim().toLowerCase();
    if (key.isEmpty) return 'general';
    return _toCanonical[key] ?? key;
  }

  static String? translationKey(String raw) {
    return _translationKeys[canonicalKey(raw)];
  }
}
