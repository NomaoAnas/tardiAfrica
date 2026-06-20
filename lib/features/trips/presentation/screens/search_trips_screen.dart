import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../providers/trip_providers.dart';
import '../widgets/trip_card.dart';

class SearchTripsScreen extends ConsumerStatefulWidget {
  const SearchTripsScreen({super.key});

  @override
  ConsumerState<SearchTripsScreen> createState() => _SearchTripsScreenState();
}

class _SearchTripsScreenState extends ConsumerState<SearchTripsScreen> {
  final _departureCountryController = TextEditingController();
  final _departureCityController = TextEditingController();
  final _arrivalCountryController = TextEditingController();
  final _arrivalCityController = TextEditingController();
  DateTime? _selectedDate;

  @override
  void dispose() {
    _departureCountryController.dispose();
    _departureCityController.dispose();
    _arrivalCountryController.dispose();
    _arrivalCityController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _handleSearch() {
    final notifier = ref.read(searchTripsNotifierProvider.notifier);
    notifier.updateFilters(SearchFilters(
      departureCountry: _departureCountryController.text.trim().isEmpty ? null : _departureCountryController.text.trim(),
      departureCity: _departureCityController.text.trim().isEmpty ? null : _departureCityController.text.trim(),
      arrivalCountry: _arrivalCountryController.text.trim().isEmpty ? null : _arrivalCountryController.text.trim(),
      arrivalCity: _arrivalCityController.text.trim().isEmpty ? null : _arrivalCityController.text.trim(),
      date: _selectedDate,
    ));
    notifier.search();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchTripsNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Rechercher un voyage')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(label: 'Pays de départ', controller: _departureCountryController),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(label: 'Ville de départ', controller: _departureCityController),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(label: "Pays d'arrivée", controller: _arrivalCountryController),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(label: "Ville d'arrivée", controller: _arrivalCityController),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_selectedDate == null
                      ? 'Date (optionnel)'
                      : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'),
                  trailing: _selectedDate != null
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _selectedDate = null),
                        )
                      : const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDate,
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: 'Rechercher',
                  isLoading: state.isLoading,
                  onPressed: _handleSearch,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: !state.hasSearched
                ? Center(
                    child: Text(
                      'Renseignez vos critères pour lancer la recherche',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                : state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.results.isEmpty
                        ? Center(
                            child: Text(
                              'Aucun voyage ne correspond à votre recherche',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: state.results.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final trip = state.results[index];
                              return TripCard(
                                trip: trip,
                                onTap: () => context.push('/trip/${trip.id}'),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}