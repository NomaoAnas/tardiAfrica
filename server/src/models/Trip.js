import mongoose from 'mongoose';

/// Forme canonique d'un lieu pour la recherche : minuscules, sans accents,
/// espaces reduits. « Saint-Louis », « saint louis » et « SAINT-LOUIS »
/// deviennent la meme cle, que l'on peut alors chercher par egalite stricte
/// — donc via un index — au lieu d'une regex insensible a la casse qui force
/// MongoDB a parcourir toute la collection.
export function placeKey(value) {
  return (value ?? '')
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();
}

const tripSchema = new mongoose.Schema(
  {
    ownerId: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },

    departureCountry: { type: String, required: true, trim: true },
    departureCity: { type: String, required: true, trim: true },
    arrivalCountry: { type: String, required: true, trim: true },
    arrivalCity: { type: String, required: true, trim: true },

    /// Cles de recherche derivees (voir `placeKey`), tenues a jour par le
    /// hook `pre('validate')`.
    search: {
      depCountry: { type: String, default: '' },
      depCity: { type: String, default: '' },
      arrCountry: { type: String, default: '' },
      arrCity: { type: String, default: '' },
    },

    departureDate: { type: Date, required: true },
    departureTime: { type: String, required: true },

    availableWeight: { type: Number, required: true, min: 0 },
    pricePerKg: { type: Number, required: true, min: 0 },
    currency: { type: String, default: 'FCFA' },

    description: { type: String, default: null },
    requestDeadline: { type: Date, default: null },
    dropZone: { type: String, default: null },
    acceptedPackageTypes: { type: [String], default: [] },

    status: {
      type: String,
      enum: ['active', 'full', 'completed', 'cancelled', 'expired'],
      default: 'active',
    },
  },
  { timestamps: true },
);

// Chaque index correspond a une requete reelle de l'API ; les index a champ
// unique d'origine (un par lieu) ralentissaient les ecritures sans jamais
// servir la recherche combinee.
tripSchema.index({ status: 1, departureDate: 1 });
tripSchema.index({ status: 1, 'search.depCountry': 1, 'search.depCity': 1, departureDate: 1 });
tripSchema.index({ status: 1, 'search.arrCountry': 1, 'search.arrCity': 1, departureDate: 1 });
tripSchema.index({ ownerId: 1, createdAt: -1 });

tripSchema.pre('validate', function syncSearchKeys(next) {
  this.search = {
    depCountry: placeKey(this.departureCountry),
    depCity: placeKey(this.departureCity),
    arrCountry: placeKey(this.arrivalCountry),
    arrCity: placeKey(this.arrivalCity),
  };
  next();
});

/// Serialise un voyage (document ou objet `lean`).
export function tripJSON(trip) {
  return {
    id: trip._id.toString(),
    ownerId: trip.ownerId.toString(),
    departureCountry: trip.departureCountry,
    departureCity: trip.departureCity,
    arrivalCountry: trip.arrivalCountry,
    arrivalCity: trip.arrivalCity,
    departureDate: trip.departureDate.toISOString(),
    departureTime: trip.departureTime,
    availableWeight: trip.availableWeight,
    pricePerKg: trip.pricePerKg,
    currency: trip.currency ?? 'FCFA',
    description: trip.description ?? null,
    requestDeadline: trip.requestDeadline ? trip.requestDeadline.toISOString() : null,
    dropZone: trip.dropZone ?? null,
    acceptedPackageTypes: trip.acceptedPackageTypes ?? [],
    status: trip.status,
    createdAt: trip.createdAt.toISOString(),
  };
}

tripSchema.methods.toPublicJSON = function toPublicJSON() {
  return tripJSON(this);
};

export const Trip = mongoose.model('Trip', tripSchema);
