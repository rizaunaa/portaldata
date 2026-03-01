import 'package:flutter/material.dart';
import 'package:portaldata/display/home/home_controller.dart';

class HomeControlPanel extends StatelessWidget {
  const HomeControlPanel({
    super.key,
    required this.sectionTitle,
    required this.searchHint,
    required this.filteredCount,
    required this.totalCount,
    required this.colorScheme,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.statusFilter,
    required this.onSelectStatus,
    required this.statusLabelBuilder,
    required this.sortFilter,
    required this.onSelectSort,
    required this.sortLabelBuilder,
  });

  final String sectionTitle;
  final String searchHint;
  final int filteredCount;
  final int totalCount;
  final ColorScheme colorScheme;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final StatusFilter statusFilter;
  final ValueChanged<StatusFilter> onSelectStatus;
  final String Function(StatusFilter value) statusLabelBuilder;
  final SortFilter sortFilter;
  final ValueChanged<SortFilter> onSelectSort;
  final String Function(SortFilter value) sortLabelBuilder;

  // Membangun panel kontrol daftar: judul section, search, filter status, dan sort.
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
          child: Row(
            children: [
              Text(
                sectionTitle,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$filteredCount/$totalCount',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: TextField(
            controller: searchController,
            // Memperbarui daftar saat query berubah agar hasil langsung terlihat.
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: onClearSearch,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final value in StatusFilter.values)
                ChoiceChip(
                  label: Text(statusLabelBuilder(value)),
                  selected: statusFilter == value,
                  onSelected: (_) => onSelectStatus(value),
                ),
              PopupMenuButton<SortFilter>(
                onSelected: onSelectSort,
                itemBuilder: (context) {
                  return SortFilter.values
                      .map(
                        (value) => PopupMenuItem<SortFilter>(
                          value: value,
                          child: Text(sortLabelBuilder(value)),
                        ),
                      )
                      .toList();
                },
                child: Chip(
                  avatar: const Icon(Icons.sort_rounded, size: 18),
                  label: Text(sortLabelBuilder(sortFilter)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          height: 1,
          color: const Color(0xFFE6EAF0),
        ),
      ],
    );
  }
}
