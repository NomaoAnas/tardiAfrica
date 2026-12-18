// Mêmes devises que l'application mobile (lib/core/constants/app_currencies.dart).
// La valeur enregistrée est le nom en minuscules, comme côté Flutter.
export const CURRENCIES: { value: string; symbol: string }[] = [
  { value: 'fcfa', symbol: 'FCFA' },
  { value: 'xof', symbol: 'XOF' },
  { value: 'xaf', symbol: 'XAF' },
  { value: 'eur', symbol: '€' },
  { value: 'usd', symbol: '$' },
  { value: 'gbp', symbol: '£' },
  { value: 'cad', symbol: 'CA$' },
  { value: 'chf', symbol: 'CHF' },
  { value: 'mad', symbol: 'MAD' },
  { value: 'tnd', symbol: 'TND' },
  { value: 'dzd', symbol: 'DZD' },
  { value: 'egp', symbol: 'EGP' },
  { value: 'ngn', symbol: '₦' },
  { value: 'ghs', symbol: 'GH₵' },
  { value: 'kes', symbol: 'KES' },
  { value: 'tzs', symbol: 'TZS' },
  { value: 'ugx', symbol: 'UGX' },
  { value: 'zar', symbol: 'R' },
  { value: 'etb', symbol: 'ETB' },
  { value: 'rwf', symbol: 'RWF' },
  { value: 'mzn', symbol: 'MZN' },
  { value: 'bif', symbol: 'BIF' },
  { value: 'zmw', symbol: 'ZMW' },
];

const BY_VALUE = new Map(CURRENCIES.map((c) => [c.value, c.symbol]));

export const currencySymbol = (value: string) => BY_VALUE.get((value || '').toLowerCase()) ?? value.toUpperCase();

/** Les symboles courts se placent après le nombre, à la française. */
export function money(amount: number, currency: string) {
  const n = new Intl.NumberFormat('fr-FR', { maximumFractionDigits: amount % 1 ? 2 : 0 }).format(amount);
  return `${n}\u202f${currencySymbol(currency)}`;
}
