import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/location_selector.dart';
import '../providers/trip_providers.dart';
import '../widgets/trip_card.dart';

class SearchTripsScreen extends ConsumerStatefulWidget {
  const SearchTripsScreen({super.key});

  @override
  ConsumerState<SearchTripsScreen> createState() => _SearchTripsScreenState();
}

class _SearchTripsScreenState extends ConsumerState<SearchTripsScreen> {
  String? _departureCountry;
  String? _departureCity;
  String? _arrivalCountry;
  String? _arrivalCity;
  DateTime? _selectedDate;

  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _handleSearch() {
    // Fermer le clavier avant la recherche
    FocusScope.of(context).unfocus();
    
    final notifier = ref.read(searchTripsNotifierProvider.notifier);
    notifier.updateFilters(SearchFilters(
      departureCountry: _departureCountry,
      departureCity: _departureCity,
      arrivalCountry: _arrivalCountry,
      arrivalCity: _arrivalCity,
      date: _selectedDate,
    ));
    notifier.search();
  }

  void _clearFilters() {
    setState(() {
      _departureCountry = null;
      _departureCity = null;
      _arrivalCountry = null;
      _arrivalCity = null;
      _selectedDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchTripsNotifierProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: Text(
          'Rechercher un voyage',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_departureCountry != null ||
              _arrivalCountry != null ||
              _selectedDate != null)
            TextButton(
              onPressed: _clearFilters,
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.primary,
              ),
              child: Text(
                'Effacer',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Zone de recherche - avec scroll intégré
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Filtres
                  CountrySelector(
                    value: _departureCountry,
                    labelText: 'Pays de départ',
                    onChanged: (value) => setState(() {
                      _departureCountry = value;
                      _departureCity = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  CitySelector(
                    selectedCountry: _departureCountry,
                    value: _departureCity,
                    labelText: 'Ville de départ',
                    onChanged: (value) => setState(() => _departureCity = value),
                  ),
                  const SizedBox(height: 10),
                  CountrySelector(
                    value: _arrivalCountry,
                    labelText: "Pays d'arrivée",
                    onChanged: (value) => setState(() {
                      _arrivalCountry = value;
                      _arrivalCity = null;
                    }),
                  ),
                  const SizedBox(height: 10),
                  CitySelector(
                    selectedCountry: _arrivalCountry,
                    value: _arrivalCity,
                    labelText: "Ville d'arrivée",
                    onChanged: (value) => setState(() => _arrivalCity = value),
                  ),
                  const SizedBox(height: 10),
                  // Sélecteur de date
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colorScheme.outlineVariant,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 20,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedDate == null
                                  ? 'Date (optionnel)'
                                  : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                              style: TextStyle(
                                color: _selectedDate != null
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                                fontWeight: _selectedDate != null
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          if (_selectedDate != null)
                            IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () => setState(() => _selectedDate = null),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Rechercher',
                          isLoading: state.isLoading,
                          onPressed: _handleSearch,
                        ),
                      ),
                      if (_departureCountry != null ||
                          _arrivalCountry != null ||
                          _selectedDate != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Container(
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: colorScheme.outlineVariant,
                                width: 1,
                              ),
                            ),
                            child: IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              onPressed: _clearFilters,
                              tooltip: 'Effacer les filtres',
                            ),
                          ),
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Résultats - intégrés dans le même scroll
                  if (state.hasSearched) ...[
                    Divider(
                      color: colorScheme.outlineVariant,
                      thickness: 1,
                    ),
                    const SizedBox(height: 16),
                    
                    if (state.isLoading)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      )
                    else if (state.results.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.travel_explore_rounded,
                                size: 64,
                                color: colorScheme.onSurfaceVariant.withOpacity(0.5),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Aucun voyage trouvé',
                                style: textTheme.titleMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Essayez de modifier vos critères',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: _clearFilters,
                                icon: Icon(
                                  Icons.refresh_rounded,
                                  color: colorScheme.primary,
                                ),
                                label: Text(
                                  'Réinitialiser les filtres',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w500,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: colorScheme.primary,
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              '${state.results.length} voyage${state.results.length > 1 ? 's' : ''} trouvé${state.results.length > 1 ? 's' : ''}',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          ...state.results.map((trip) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: TripCard(
                              trip: trip,
                              onTap: () => context.push('/trip/${trip.id}'),
                            ),
                          )),
                        ],
                      ),
                  ] else
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 60),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 64,
                              color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Renseignez vos critères',
                              style: textTheme.titleMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'pour lancer la recherche',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}