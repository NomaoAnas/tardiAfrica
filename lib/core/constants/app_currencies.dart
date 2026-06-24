// lib/core/constants/app_currencies.dart

enum Currency {
  fcfa,
  xof,       // Franc CFA UEMOA (même valeur que FCFA mais distinction possible)
  xaf,       // Franc CFA CEMAC
  usd,
  eur,
  gbp,
  mad,       // Dirham marocain
  tnd,       // Dinar tunisien
  dzd,       // Dinar algérien
  egp,       // Livre égyptienne
  ngn,       // Naira nigérian
  ghs,       // Cedi ghanéen
  kes,       // Shilling kényan
  tzs,       // Shilling tanzanien
  ugx,       // Shilling ougandais
  zar,       // Rand sud-africain
  etb,       // Birr éthiopien
  rwf,       // Franc rwandais
  mzn,       // Metical mozambicain
  bif,       // Franc burundais
  zmw,       // Kwacha zambien
  cad,
  chf,
}

extension CurrencyX on Currency {
  String get symbol {
    switch (this) {
      case Currency.fcfa:   return 'FCFA';
      case Currency.xof:    return 'XOF';
      case Currency.xaf:    return 'XAF';
      case Currency.usd:    return 'USD \$';
      case Currency.eur:    return 'EUR €';
      case Currency.gbp:    return 'GBP £';
      case Currency.mad:    return 'MAD';
      case Currency.tnd:    return 'TND';
      case Currency.dzd:    return 'DZD';
      case Currency.egp:    return 'EGP';
      case Currency.ngn:    return 'NGN ₦';
      case Currency.ghs:    return 'GHS ₵';
      case Currency.kes:    return 'KES';
      case Currency.tzs:    return 'TZS';
      case Currency.ugx:    return 'UGX';
      case Currency.zar:    return 'ZAR R';
      case Currency.etb:    return 'ETB';
      case Currency.rwf:    return 'RWF';
      case Currency.mzn:    return 'MZN';
      case Currency.bif:    return 'BIF';
      case Currency.zmw:    return 'ZMW';
      case Currency.cad:    return 'CAD \$';
      case Currency.chf:    return 'CHF';
    }
  }

  String get value => name;

  static Currency fromString(String value) {
    return Currency.values.firstWhere(
      (e) => e.name == value,
      orElse: () => Currency.fcfa,
    );
  }
}