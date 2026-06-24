import 'package:flutter/material.dart';

const _countries = [
  // Afrique de l'Ouest
  'Bénin', 'Burkina Faso', "Cabo Verde", "Côte d'Ivoire", 'Gambie', 'Ghana',
  'Guinée', 'Guinée-Bissau', 'Guinée équatoriale', 'Liberia', 'Mali',
  'Mauritanie', 'Niger', 'Nigeria', 'Sénégal', 'Sierra Leone', 'Togo',
  // Afrique Centrale
  'Cameroun', 'Congo', 'Gabon', 'République Centrafricaine',
  'République Démocratique du Congo', 'Sao Tomé-et-Principe', 'Tchad',
  // Afrique de l'Est
  'Burundi', 'Comores', 'Djibouti', 'Érythrée', 'Éthiopie', 'Kenya',
  'Madagascar', 'Malawi', 'Maurice', 'Mozambique', 'Ouganda', 'Rwanda',
  'Seychelles', 'Somalie', 'Soudan du Sud', 'Tanzanie', 'Zambie', 'Zimbabwe',
  // Afrique du Nord
  'Algérie', 'Égypte', 'Libye', 'Maroc', 'Soudan', 'Tunisie',
  // Afrique Australe
  'Afrique du Sud', 'Angola', 'Botswana', 'Eswatini', 'Lesotho', 'Namibie',
  // Îles et territoires
  'Mayotte', 'Réunion',
  // Europe (diaspora fréquente)
  'Allemagne', 'Belgique', 'Espagne', 'France', 'Italie', 'Pays-Bas',
  'Portugal', 'Royaume-Uni', 'Suisse',
  // Amérique du Nord
  'Canada', 'États-Unis',
  // Autres
  'Arabie Saoudite', 'Chine', 'Émirats Arabes Unis', 'Turquie',
];

final _citiesByCountry = <String, List<String>>{
  'Sénégal': ['Dakar', 'Thiès', 'Kaolack', 'Saint-Louis', 'Ziguinchor', 'Tambacounda', 'Kolda', 'Diourbel', 'Fatick', 'Louga', 'Matam', 'Sédhiou', 'Kédougou', 'Mbour', 'Touba'],
  "Côte d'Ivoire": ['Abidjan', 'Yamoussoukro', 'Bouaké', 'Daloa', 'Korhogo', 'San Pedro', 'Man', 'Divo', 'Gagnoa', 'Abengourou', 'Soubré'],
  'Nigeria': ['Lagos', 'Abuja', 'Kano', 'Ibadan', 'Port Harcourt', 'Benin City', 'Maiduguri', 'Zaria', 'Aba', 'Jos', 'Kaduna', 'Enugu'],
  'Ghana': ['Accra', 'Kumasi', 'Tamale', 'Takoradi', 'Cape Coast', 'Koforidua', 'Ho', 'Sunyani', 'Wa', 'Bolgatanga'],
  'Cameroun': ['Yaoundé', 'Douala', 'Garoua', 'Bamenda', 'Maroua', 'Bafoussam', 'Ngaoundéré', 'Bertoua', 'Ebolowa', 'Kumba'],
  'Maroc': ['Casablanca', 'Rabat', 'Fès', 'Marrakech', 'Agadir', 'Tanger', 'Meknès', 'Oujda', 'Kénitra', 'Tétouan', 'Safi', 'El Jadida', 'Laayoune'],
  'Tunisie': ['Tunis', 'Sfax', 'Sousse', 'Kairouan', 'Bizerte', 'Gabès', 'Ariana', 'Gafsa', 'Monastir', 'Béja'],
  'Algérie': ['Alger', 'Oran', 'Constantine', 'Annaba', 'Blida', 'Tlemcen', 'Batna', 'Sétif', 'Sidi Bel Abbès', 'Biskra'],
  'Égypte': ['Le Caire', 'Alexandrie', 'Gizeh', 'Shubra El Kheima', 'Port Saïd', 'Suez', 'Louxor', 'Assouan', 'Mansoura'],
  'Mali': ['Bamako', 'Sikasso', 'Mopti', 'Ségou', 'Koutiala', 'Kayes', 'Gao', 'Kati', 'Tombouctou'],
  'Burkina Faso': ['Ouagadougou', 'Bobo-Dioulasso', 'Koudougou', 'Ouahigouya', 'Banfora', 'Kaya', 'Tenkodogo', 'Houndé'],
  'Niger': ['Niamey', 'Zinder', 'Maradi', 'Tahoua', 'Agadez', 'Dosso', 'Diffa', 'Tillabéri'],
  'Guinée': ['Conakry', 'Kankan', 'Labé', 'Kindia', 'N\'Zérékoré', 'Mamou', 'Boké', 'Faranah'],
  'Bénin': ['Cotonou', 'Porto-Novo', 'Parakou', 'Abomey-Calavi', 'Djougou', 'Bohicon', 'Kandi', 'Lokossa'],
  'Togo': ['Lomé', 'Sokodé', 'Kara', 'Kpalimé', 'Atakpamé', 'Dapaong', 'Tsévié', 'Aného'],
  'Kenya': ['Nairobi', 'Mombasa', 'Kisumu', 'Nakuru', 'Eldoret', 'Nyeri', 'Malindi', 'Kitale'],
  'Éthiopie': ['Addis-Abeba', 'Dire Dawa', 'Mekelle', 'Gondar', 'Hawassa', 'Bahir Dar', 'Jimma'],
  'Tanzanie': ['Dar es Salaam', 'Dodoma', 'Mwanza', 'Arusha', 'Mbeya', 'Morogoro', 'Tanga', 'Zanzibar'],
  'Rwanda': ['Kigali', 'Butare', 'Gisenyi', 'Musanze', 'Gitarama', 'Byumba', 'Cyangugu'],
  'Afrique du Sud': ['Johannesburg', 'Cape Town', 'Durban', 'Pretoria', 'Port Elizabeth', 'Bloemfontein', 'Soweto', 'East London'],
  'Congo': ['Brazzaville', 'Pointe-Noire', 'Lubumbashi', 'Dolisie', 'Impfondo'],
  'République Démocratique du Congo': ['Kinshasa', 'Lubumbashi', 'Goma', 'Bukavu', 'Mbuji-Mayi', 'Kisangani', 'Kananga'],
  'Gabon': ['Libreville', 'Port-Gentil', 'Franceville', 'Lambaréné', 'Mouanda'],
  'Angola': ['Luanda', 'Huambo', 'Lobito', 'Benguela', 'Namibe', 'Malanje', 'Lubango'],
  'Mozambique': ['Maputo', 'Matola', 'Beira', 'Nampula', 'Chimoio', 'Nacala', 'Quelimane'],
  'Madagascar': ['Antananarivo', 'Toamasina', 'Antsirabe', 'Fianarantsoa', 'Mahajanga', 'Toliara'],
  'Uganda': ['Kampala', 'Gulu', 'Lira', 'Mbarara', 'Jinja', 'Mbale', 'Soroti'],
  'Ouganda': ['Kampala', 'Gulu', 'Lira', 'Mbarara', 'Jinja', 'Mbale', 'Soroti'],
  'Zambie': ['Lusaka', 'Kitwe', 'Ndola', 'Livingstone', 'Kabwe', 'Chipata'],
  'Zimbabwe': ['Harare', 'Bulawayo', 'Chitungwiza', 'Mutare', 'Gweru', 'Kwekwe'],
  'Tchad': ['N\'Djamena', 'Moundou', 'Sarh', 'Abéché', 'Kélo', 'Bongor'],
  'Sierra Leone': ['Freetown', 'Bo', 'Kenema', 'Makeni', 'Koidu'],
  'Liberia': ['Monrovia', 'Gbarnga', 'Kakata', 'Buchanan', 'Voinjama'],
  'Mauritanie': ['Nouakchott', 'Nouadhibou', 'Kaédi', 'Rosso', 'Zouerate'],
  'Burundi': ['Bujumbura', 'Gitega', 'Ngozi', 'Muyinga', 'Ruyigi'],
  'Malawi': ['Lilongwe', 'Blantyre', 'Mzuzu', 'Zomba', 'Kasungu'],
  'Namibie': ['Windhoek', 'Walvis Bay', 'Swakopmund', 'Oshakati', 'Rundu'],
  'Botswana': ['Gaborone', 'Francistown', 'Molepolole', 'Maun', 'Serowe'],
  'France': ['Paris', 'Lyon', 'Marseille', 'Toulouse', 'Bordeaux', 'Nantes', 'Strasbourg', 'Montpellier', 'Lille', 'Grenoble', 'Nice', 'Rennes', 'Reims', 'Saint-Étienne'],
  'Belgique': ['Bruxelles', 'Anvers', 'Gand', 'Liège', 'Bruges', 'Charleroi', 'Namur', 'Mons'],
  'Royaume-Uni': ['Londres', 'Birmingham', 'Manchester', 'Liverpool', 'Leeds', 'Glasgow', 'Sheffield', 'Bristol', 'Edimbourg'],
  'Espagne': ['Madrid', 'Barcelone', 'Valence', 'Séville', 'Bilbao', 'Malaga', 'Saragosse', 'Las Palmas'],
  'Italie': ['Rome', 'Milan', 'Naples', 'Turin', 'Palerme', 'Gênes', 'Bologne', 'Florence'],
  'Allemagne': ['Berlin', 'Hamburg', 'Munich', 'Cologne', 'Francfort', 'Stuttgart', 'Düsseldorf', 'Dortmund', 'Essen', 'Leipzig'],
  'Portugal': ['Lisbonne', 'Porto', 'Braga', 'Amadora', 'Coimbra', 'Funchal', 'Setubal'],
  'Suisse': ['Genève', 'Zurich', 'Berne', 'Bâle', 'Lausanne', 'Winterthur', 'Lucerne'],
  'Pays-Bas': ['Amsterdam', 'Rotterdam', 'La Haye', 'Utrecht', 'Eindhoven', 'Tilburg', 'Groningue'],
  'Canada': ['Toronto', 'Montréal', 'Vancouver', 'Calgary', 'Edmonton', 'Ottawa', 'Winnipeg', 'Québec'],
  'États-Unis': ['New York', 'Los Angeles', 'Chicago', 'Houston', 'Phoenix', 'Philadelphia', 'San Antonio', 'Dallas', 'Washington', 'Atlanta'],
  'Émirats Arabes Unis': ['Dubaï', 'Abu Dhabi', 'Sharjah', 'Al Ain', 'Ajman'],
  'Arabie Saoudite': ['Riyad', 'Djeddah', 'La Mecque', 'Médine', 'Dammam'],
  'Turquie': ['Istanbul', 'Ankara', 'Izmir', 'Bursa', 'Adana', 'Gaziantep'],
  'Chine': ['Pékin', 'Shanghai', 'Guangzhou', 'Shenzhen', 'Chengdu', 'Hangzhou', 'Wuhan', 'Yiwu'],
};

class CountrySelector extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final String labelText;

  const CountrySelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.labelText = 'Pays',
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: labelText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      items: _countries
          .map((country) => DropdownMenuItem(value: country, child: Text(country)))
          .toList(),
      validator: (value) => value == null || value.isEmpty ? 'Sélectionnez un pays' : null,
    );
  }
}

class CitySelector extends StatelessWidget {
  final String? selectedCountry;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String labelText;

  const CitySelector({
    super.key,
    required this.selectedCountry,
    required this.value,
    required this.onChanged,
    this.labelText = 'Ville',
  });

  List<String> _cities(String? country) {
    if (country == null) return [];
    final cities = _citiesByCountry[country] ?? [];
    return [...cities]..sort();
  }

  @override
  Widget build(BuildContext context) {
    final cities = _cities(selectedCountry);
    final safeValue = (value != null && cities.contains(value)) ? value : null;

    return DropdownButtonFormField<String>(
      value: safeValue,
      isExpanded: true,
      onChanged: selectedCountry == null ? null : onChanged,
      decoration: InputDecoration(
        labelText: labelText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabled: selectedCountry != null,
      ),
      hint: Text(selectedCountry == null ? "D'abord choisir un pays" : 'Sélectionnez une ville'),
      items: cities
          .map((city) => DropdownMenuItem(value: city, child: Text(city)))
          .toList(),
      validator: (v) => v == null || v.isEmpty ? 'Sélectionnez une ville' : null,
    );
  }
}