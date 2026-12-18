// lib/features/trips/presentation/screens/search_trips_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/location_selector.dart';
import '../../../../core/widgets/state_views.dart';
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
  DateTime? _date;

  bool _filtersOpen = true;

  @override
  void initState() {
    super.initState();
    // On repart des filtres déjà appliqués : revenir sur l'onglet Recherche
    // ne doit pas effacer ce que l'utilisateur avait saisi.
    final filters = ref.read(searchTripsNotifierProvider).filters;
    _departureCountry = filters.departureCountry;
    _departureCity = filters.departureCity;
    _arrivalCountry = filters.arrivalCountry;
    _arrivalCity = filters.arrivalCity;
    _date = filters.date;
  }

  bool get _hasAnyFilter =>
      _departureCountry != null ||
      _departureCity != null ||
      _arrivalCountry != null ||
      _arrivalCity != null ||
      _date != null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Date de départ',
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _resetFilters() {
    setState(() {
      _departureCountry = null;
      _departureCity = null;
      _arrivalCountry = null;
      _arrivalCity = null;
      _date = null;
    });
    ref.read(searchTripsNotifierProvider.notifier).updateFilters(const SearchFilters());
  }

  /// Échange départ et arrivée — le cas le plus fréquent après une première
  /// recherche (aller puis retour).
  void _swapRoute() {
    setState(() {
      final country = _departureCountry;
      final city = _departureCity;
      _departureCountry = _arrivalCountry;
      _departureCity = _arrivalCity;
      _arrivalCountry = country;
      _arrivalCity = city;
    });
  }

  void _runSearch() {
    FocusScope.of(context).unfocus();
    ref.read(searchTripsNotifierProvider.notifier).updateFilters(
          SearchFilters(
            departureCountry: _departureCountry,
            departureCity: _departureCity,
            arrivalCountry: _arrivalCountry,
            arrivalCity: _arrivalCity,
            date: _date,
          ),
        );
    ref.read(searchTripsNotifierProvider.notifier).search();
    setState(() => _filtersOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchTripsNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rechercher un voyage'),
        actions: [
          if (_hasAnyFilter) TextButton(onPressed: _resetFilters, child: const Text('Effacer')),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      // Un CustomScrollView plutôt qu'une Column : déplié, le panneau de
      // filtres est plus haut que l'écran sur un petit téléphone. Filtres et
      // résultats défilent donc ensemble.
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _FilterPanel(
              isOpen: _filtersOpen,
              onToggle: () => setState(() => _filtersOpen = !_filtersOpen),
              summary: _summary(),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: CountrySelector(
                          labelText: 'Pays de départ',
                          value: _departureCountry,
                          onChanged: (value) => setState(() {
                            _departureCountry = value;
                            _departureCity = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: CitySelector(
                          labelText: 'Ville de départ',
                          selectedCountry: _departureCountry,
                          value: _departureCity,
                          onChanged: (value) => setState(() => _departureCity = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _swapRoute,
                      icon: const Icon(Icons.swap_vert_rounded, size: 18),
                      label: const Text('Inverser'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: CountrySelector(
                          labelText: "Pays d'arrivée",
                          value: _arrivalCountry,
                          onChanged: (value) => setState(() {
                            _arrivalCountry = value;
                            _arrivalCity = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: CitySelector(
                          labelText: "Ville d'arrivée",
                          selectedCountry: _arrivalCountry,
                          value: _arrivalCity,
                          onChanged: (value) => setState(() => _arrivalCity = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _DateField(
                    date: _date,
                    onPick: _pickDate,
                    onClear: _date == null ? null : () => setState(() => _date = null),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Rechercher',
                    icon: Icons.search_rounded,
                    isLoading: state.isLoading,
                    onPressed: _runSearch,
                  ),
                ],
              ),
            ),
          ),
          ..._resultSlivers(state),
        ],
      ),
    );
  }

  /// Résultats sous forme de slivers, pour partager le défilement avec le
  /// panneau de filtres.
  List<Widget> _resultSlivers(SearchTripsState state) {
    if (state.isLoading) {
      return const [TripListSkeletonSliver(count: 3)];
    }

    if (state.errorMessage != null) {
      return [
        _fill(ErrorStateView(message: state.errorMessage!, onRetry: _runSearch)),
      ];
    }

    if (!state.hasSearched) {
      return const [
        _FillRemaining(
          child: EmptyStateView(
            icon: Icons.explore_outlined,
            title: 'Où part votre colis ?',
            message: 'Renseignez un départ, une destination ou une date, '
                'puis lancez la recherche.',
          ),
        ),
      ];
    }

    if (state.results.isEmpty) {
      return [
        _fill(
          EmptyStateView(
            icon: Icons.search_off_rounded,
            title: 'Aucun voyage ne correspond',
            message: 'Essayez une autre date, ou élargissez à tout le pays '
                'plutôt qu\'à une ville précise.',
            actionLabel: 'Effacer les filtres',
            onAction: _resetFilters,
          ),
        ),
      ];
    }

    final count = state.results.length;
    final plural = count > 1 ? 's' : '';

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
        sliver: SliverToBoxAdapter(
          child: Text('$count voyage$plural trouvé$plural', style: context.texts.labelMedium),
        ),
      ),
      SliverPadding(
        padding: AppSpacing.list,
        sliver: SliverList.separated(
          itemCount: count,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final trip = state.results[index];
            return TripCard(trip: trip, onTap: () => context.push('/trip/${trip.id}'));
          },
        ),
      ),
    ];
  }

  Widget _fill(Widget child) => _FillRemaining(child: child);

  String _summary() {
    final from = _departureCity ?? _departureCountry;
    final to = _arrivalCity ?? _arrivalCountry;

    final parts = <String>[
      if (from != null || to != null) '${from ?? 'Partout'} → ${to ?? 'Partout'}',
      if (_date != null) DateFormat('d MMM', 'fr_FR').format(_date!),
    ];

    return parts.isEmpty ? 'Tous les voyages' : parts.join(' · ');
  }
}

/// Panneau de filtres repliable.
///
/// Une fois la recherche lancée, il se replie automatiquement pour laisser la
/// place aux résultats, tout en gardant un résumé de ce qui est filtré.
class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.isOpen,
    required this.onToggle,
    required this.summary,
    required this.child,
  });

  final bool isOpen;
  final VoidCallback onToggle;
  final String summary;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, size: 18, color: context.colors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                  ),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: AppDuration.fast,
                    child: Icon(Icons.expand_more_rounded, color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AppDuration.medium,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: isOpen
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: child,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onPick, this.onClear});

  final DateTime? date;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: AppSpacing.xs),
          child: Text(
            'Date de départ',
            style: context.texts.labelMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
        Material(
          color: tokens.surfaceMuted,
          borderRadius: AppRadius.mdAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPick,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: tokens.border),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_rounded, size: 20, color: tokens.textSecondary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        date == null
                            ? "N'importe quelle date"
                            : DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(date!),
                        style: date == null
                            ? context.texts.bodyMedium?.copyWith(color: tokens.textTertiary)
                            : context.texts.bodyLarge,
                      ),
                    ),
                    if (onClear != null)
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: onClear,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Retirer la date',
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Occupe l'espace restant sous les filtres, sans jamais tronquer son contenu :
/// `hasScrollBody: false` laisse l'enfant grandir au-delà si nécessaire.
class _FillRemaining extends StatelessWidget {
  const _FillRemaining({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(hasScrollBody: false, child: child);
  }
}
