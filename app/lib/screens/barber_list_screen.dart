import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/barber_model.dart';
import 'package:app/services/barber_service.dart';
import 'package:app/services/auth_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_loading.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/gradient_background.dart';
import 'barber_detail_screen.dart';
import 'barber_form_screen.dart';

class BarberListScreen extends StatefulWidget {
  const BarberListScreen({super.key});

  @override
  State<BarberListScreen> createState() => _BarberListScreenState();
}

class _BarberListScreenState extends State<BarberListScreen> {
  final _barberService = BarberService();
  final _authService = AuthService();

  List<Barber>? _barbers;
  List<Barber>? _filteredBarbers;
  List<String> _specialties = [];
  bool _isLoading = true;
  bool _isAdmin = false;
  String? _error;
  String? _selectedSpecialty;
  String _sortBy = 'name'; // 'name', 'rating', 'totalRatings'
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _applyFilters();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = await _authService.getCurrentUser();
      final barbers = await _barberService.getBarbers();
      final specialties = await _barberService.getAllSpecialties();

      if (mounted) {
        setState(() {
          _isAdmin = user?.isAdmin ?? false;
          _barbers = barbers;
          _filteredBarbers = barbers;
          _specialties = specialties;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    if (_barbers == null) return;

    var filtered = List<Barber>.from(_barbers!);

    // Apply search filter
    final query = _searchController.text.toLowerCase();
    if (query.isNotEmpty) {
      filtered = filtered.where((barber) {
        return barber.name.toLowerCase().contains(query) ||
            barber.specialties.any((s) => s.toLowerCase().contains(query));
      }).toList();
    }

    // Apply specialty filter
    if (_selectedSpecialty != null && _selectedSpecialty!.isNotEmpty) {
      filtered = filtered.where((barber) {
        return barber.specialties.contains(_selectedSpecialty);
      }).toList();
    }

    // Apply sorting
    switch (_sortBy) {
      case 'rating':
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'totalRatings':
        filtered.sort((a, b) => b.totalRatings.compareTo(a.totalRatings));
        break;
      case 'name':
      default:
        filtered.sort((a, b) => a.name.compareTo(b.name));
        break;
    }

    setState(() {
      _filteredBarbers = filtered;
    });
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _FilterBottomSheet(
        specialties: _specialties,
        selectedSpecialty: _selectedSpecialty,
        sortBy: _sortBy,
        onApply: (specialty, sort) {
          setState(() {
            _selectedSpecialty = specialty;
            _sortBy = sort;
          });
          _applyFilters();
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _deleteBarber(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        title: const Text("Confirmar"),
        content: const Text("Deseja excluir este barbeiro?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              "Excluir",
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _barberService.deleteBarber(id);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Barbeiro excluido com sucesso'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erro ao excluir: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GradientBackground(
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: AppSpacing.screenPadding,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Barbeiros",
                        style: textTheme.headlineMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          // Filter button
                          Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightSurface,
                              borderRadius: AppSpacing.borderRadiusSm,
                              border: Border.all(
                                color: _selectedSpecialty != null
                                    ? AppColors.primary
                                    : (isDark
                                        ? AppColors.borderDark
                                        : AppColors.borderLight),
                              ),
                            ),
                            child: IconButton(
                              icon: Icon(
                                Iconsax.filter,
                                color: _selectedSpecialty != null
                                    ? AppColors.primary
                                    : (isDark
                                        ? AppColors.iconDark
                                        : AppColors.iconLight),
                              ),
                              onPressed: _showFilterBottomSheet,
                            ),
                          ),
                          if (_isAdmin) ...[
                            AppSpacing.horizontalGapSm,
                            Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.secondary
                                  ],
                                ),
                                borderRadius: AppSpacing.borderRadiusSm,
                              ),
                              child: IconButton(
                                icon: const Icon(Iconsax.add, color: Colors.white),
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const BarberFormScreen(),
                                    ),
                                  );
                                  _loadData();
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  AppSpacing.verticalGapMd,
                  // Search bar
                  _buildSearchBar(isDark),
                ],
              ),
            ).animate().fadeIn(duration: 600.ms),

            AppSpacing.verticalGapSm,

            // Content
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadData,
                color: AppColors.primary,
                child: _buildContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: TextField(
        controller: _searchController,
        style: TextStyle(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        decoration: InputDecoration(
          hintText: 'Buscar barbeiro...',
          hintStyle: TextStyle(
            color: isDark
                ? AppColors.textTertiaryDark
                : AppColors.textTertiaryLight,
          ),
          prefixIcon: Icon(
            Iconsax.search_normal,
            color: isDark ? AppColors.iconDark : AppColors.iconLight,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Iconsax.close_circle,
                    color: isDark ? AppColors.iconDark : AppColors.iconLight,
                  ),
                  onPressed: () {
                    _searchController.clear();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: ShimmerList(itemCount: 5, itemHeight: 120),
      );
    }

    if (_error != null) {
      return ErrorState(message: _error, onRetry: _loadData);
    }

    if (_filteredBarbers == null || _filteredBarbers!.isEmpty) {
      return EmptyState(
        icon: Iconsax.user_octagon,
        title: _searchController.text.isNotEmpty || _selectedSpecialty != null
            ? 'Nenhum barbeiro encontrado'
            : 'Nenhum barbeiro cadastrado',
        description: _searchController.text.isNotEmpty || _selectedSpecialty != null
            ? 'Tente ajustar os filtros de busca.'
            : 'Cadastre o primeiro barbeiro\npara comecar.',
        buttonText: _isAdmin && _searchController.text.isEmpty && _selectedSpecialty == null
            ? 'Novo Barbeiro'
            : null,
        onButtonPressed: _isAdmin && _searchController.text.isEmpty && _selectedSpecialty == null
            ? () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BarberFormScreen()),
                );
                _loadData();
              }
            : null,
      );
    }

    return ListView.builder(
      padding: AppSpacing.screenPadding,
      itemCount: _filteredBarbers!.length,
      itemBuilder: (ctx, i) {
        final barber = _filteredBarbers![i];
        return _BarberCard(
          barber: barber,
          isAdmin: _isAdmin,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BarberDetailScreen(barberId: barber.id),
              ),
            );
            _loadData();
          },
          onEdit: _isAdmin
              ? () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BarberFormScreen(barber: barber),
                    ),
                  );
                  _loadData();
                }
              : null,
          onDelete: _isAdmin ? () => _deleteBarber(barber.id) : null,
        ).animate().fadeIn(
              duration: 400.ms,
              delay: Duration(milliseconds: 50 * i),
            );
      },
    );
  }
}

// Barber Card Widget
class _BarberCard extends StatelessWidget {
  final Barber barber;
  final bool isAdmin;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _BarberCard({
    required this.barber,
    this.isAdmin = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      variant: AppCardVariant.premium,
      onTap: onTap,
      padding: AppSpacing.paddingMd,
      child: Row(
        children: [
          // Profile Image or Initials
          _buildAvatar(isDark),
          AppSpacing.horizontalGapMd,

          // Barber Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        barber.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!barber.isActive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: AppSpacing.borderRadiusFull,
                        ),
                        child: Text(
                          'Inativo',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                  ],
                ),
                AppSpacing.verticalGapXs,

                // Rating
                _buildRating(isDark, textTheme),
                AppSpacing.verticalGapSm,

                // Specialties
                _buildSpecialties(isDark, textTheme),
              ],
            ),
          ),

          // Actions
          if (isAdmin && (onEdit != null || onDelete != null))
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert,
                color: isDark ? AppColors.iconDark : AppColors.iconLight,
              ),
              onSelected: (value) {
                if (value == 'edit' && onEdit != null) {
                  onEdit!();
                } else if (value == 'delete' && onDelete != null) {
                  onDelete!();
                }
              },
              itemBuilder: (context) => [
                if (onEdit != null)
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 20),
                        SizedBox(width: 8),
                        Text('Editar'),
                      ],
                    ),
                  ),
                if (onDelete != null)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 20, color: AppColors.error),
                        SizedBox(width: 8),
                        Text('Excluir', style: TextStyle(color: AppColors.error)),
                      ],
                    ),
                  ),
              ],
            )
          else
            Icon(
              Iconsax.arrow_right_3,
              color: isDark ? AppColors.iconDark : AppColors.iconLight,
            ),
        ],
      ),
    );
  }

  Widget _buildAvatar(bool isDark) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: barber.hasProfileImage
            ? null
            : const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
              ),
        borderRadius: AppSpacing.borderRadiusMd,
        image: barber.hasProfileImage
            ? DecorationImage(
                image: NetworkImage(barber.profileImage!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: barber.hasProfileImage
          ? null
          : Center(
              child: Text(
                barber.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
    );
  }

  Widget _buildRating(bool isDark, TextTheme textTheme) {
    return Row(
      children: [
        ...List.generate(5, (index) {
          final filled = index < barber.rating.floor();
          final halfFilled = index == barber.rating.floor() &&
              (barber.rating - barber.rating.floor()) >= 0.5;

          return Icon(
            filled
                ? Icons.star_rounded
                : halfFilled
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
            color: AppColors.primary,
            size: 16,
          );
        }),
        AppSpacing.horizontalGapXs,
        Text(
          barber.formattedRating,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          ' (${barber.totalRatings})',
          style: textTheme.bodySmall?.copyWith(
            color: isDark
                ? AppColors.textTertiaryDark
                : AppColors.textTertiaryLight,
          ),
        ),
      ],
    );
  }

  Widget _buildSpecialties(bool isDark, TextTheme textTheme) {
    if (barber.specialties.isEmpty) {
      return Text(
        'Sem especialidades',
        style: textTheme.bodySmall?.copyWith(
          color: isDark
              ? AppColors.textTertiaryDark
              : AppColors.textTertiaryLight,
          fontStyle: FontStyle.italic,
        ),
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: barber.specialties.take(3).map((specialty) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: AppSpacing.borderRadiusFull,
          ),
          child: Text(
            specialty,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.primary,
            ),
          ),
        );
      }).toList(),
    );
  }
}

// Filter Bottom Sheet
class _FilterBottomSheet extends StatefulWidget {
  final List<String> specialties;
  final String? selectedSpecialty;
  final String sortBy;
  final Function(String?, String) onApply;

  const _FilterBottomSheet({
    required this.specialties,
    this.selectedSpecialty,
    required this.sortBy,
    required this.onApply,
  });

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late String? _selectedSpecialty;
  late String _sortBy;

  @override
  void initState() {
    super.initState();
    _selectedSpecialty = widget.selectedSpecialty;
    _sortBy = widget.sortBy;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: AppSpacing.paddingLg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                borderRadius: AppSpacing.borderRadiusFull,
              ),
            ),
          ),
          AppSpacing.verticalGapLg,

          // Title
          Text(
            'Filtros',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalGapLg,

          // Specialty Filter
          Text(
            'Especialidade',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          AppSpacing.verticalGapSm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'Todas',
                isSelected: _selectedSpecialty == null,
                onTap: () => setState(() => _selectedSpecialty = null),
              ),
              ...widget.specialties.map((specialty) {
                return _buildFilterChip(
                  label: specialty,
                  isSelected: _selectedSpecialty == specialty,
                  onTap: () => setState(() => _selectedSpecialty = specialty),
                );
              }),
            ],
          ),
          AppSpacing.verticalGapLg,

          // Sort By
          Text(
            'Ordenar por',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          AppSpacing.verticalGapSm,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip(
                label: 'Nome',
                isSelected: _sortBy == 'name',
                onTap: () => setState(() => _sortBy = 'name'),
              ),
              _buildFilterChip(
                label: 'Avaliacao',
                isSelected: _sortBy == 'rating',
                onTap: () => setState(() => _sortBy = 'rating'),
              ),
              _buildFilterChip(
                label: 'Popularidade',
                isSelected: _sortBy == 'totalRatings',
                onTap: () => setState(() => _sortBy = 'totalRatings'),
              ),
            ],
          ),
          AppSpacing.verticalGapXl,

          // Apply Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => widget.onApply(_selectedSpecialty, _sortBy),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusMd,
                ),
              ),
              child: const Text(
                'Aplicar Filtros',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          AppSpacing.verticalGapMd,
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: 0.1),
          borderRadius: AppSpacing.borderRadiusFull,
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
