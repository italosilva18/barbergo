import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/barber_model.dart';
import 'package:app/services/barber_service.dart';
import 'package:app/services/auth_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_loading.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/gradient_background.dart';
import 'barber_form_screen.dart';
import 'barber_schedule_screen.dart';

class BarberDetailScreen extends StatefulWidget {
  final int barberId;

  const BarberDetailScreen({
    super.key,
    required this.barberId,
  });

  @override
  State<BarberDetailScreen> createState() => _BarberDetailScreenState();
}

class _BarberDetailScreenState extends State<BarberDetailScreen> {
  final _barberService = BarberService();
  final _authService = AuthService();

  Barber? _barber;
  BarberAvailability? _availability;
  bool _isLoading = true;
  bool _isLoadingAvailability = false;
  bool _isAdmin = false;
  String? _error;
  DateTime _selectedDate = DateTime.now();
  String? _selectedTimeSlot;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = await _authService.getCurrentUser();
      final barber = await _barberService.getBarber(widget.barberId);

      if (mounted) {
        setState(() {
          _isAdmin = user?.isAdmin ?? false;
          _barber = barber;
          _isLoading = false;
        });
        _loadAvailability();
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

  Future<void> _loadAvailability() async {
    setState(() => _isLoadingAvailability = true);

    try {
      final availability = await _barberService.getBarberAvailability(
        widget.barberId,
        _selectedDate,
      );

      if (mounted) {
        setState(() {
          _availability = availability;
          _isLoadingAvailability = false;
          _selectedTimeSlot = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingAvailability = false;
        });
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimaryLight,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _loadAvailability();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: _isLoading
              ? const Center(child: AppLoading())
              : _error != null
                  ? ErrorState(message: _error, onRetry: _loadData)
                  : _barber == null
                      ? const EmptyState(
                          icon: Iconsax.user_octagon,
                          title: 'Barbeiro nao encontrado',
                        )
                      : CustomScrollView(
                          slivers: [
                            // Header
                            SliverToBoxAdapter(
                              child: _buildHeader(isDark, textTheme),
                            ),

                            // Bio Section
                            if (_barber!.bio.isNotEmpty)
                              SliverToBoxAdapter(
                                child: _buildBioSection(isDark, textTheme),
                              ),

                            // Specialties Section
                            SliverToBoxAdapter(
                              child: _buildSpecialtiesSection(isDark, textTheme),
                            ),

                            // Availability Section
                            SliverToBoxAdapter(
                              child: _buildAvailabilitySection(isDark, textTheme),
                            ),

                            // Admin Actions
                            if (_isAdmin)
                              SliverToBoxAdapter(
                                child: _buildAdminActions(isDark, textTheme),
                              ),

                            // Bottom padding
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 100),
                            ),
                          ],
                        ),
        ),
      ),
      // Bottom Action Button
      bottomNavigationBar: _barber != null && !_isAdmin
          ? _buildBottomAction(isDark)
          : null,
    );
  }

  Widget _buildHeader(bool isDark, TextTheme textTheme) {
    return Container(
      padding: AppSpacing.screenPadding,
      child: Column(
        children: [
          // Back button and actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(
                  Iconsax.arrow_left,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              if (_isAdmin)
                Row(
                  children: [
                    IconButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BarberFormScreen(barber: _barber),
                          ),
                        );
                        _loadData();
                      },
                      icon: const Icon(
                        Iconsax.edit,
                        color: AppColors.primary,
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BarberScheduleScreen(barber: _barber!),
                          ),
                        );
                        _loadData();
                      },
                      icon: const Icon(
                        Iconsax.calendar,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
            ],
          ).animate().fadeIn(duration: 400.ms),

          AppSpacing.verticalGapMd,

          // Profile Image
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: _barber!.hasProfileImage
                  ? null
                  : AppColors.primaryGradient,
              borderRadius: AppSpacing.borderRadiusLg,
              image: _barber!.hasProfileImage
                  ? DecorationImage(
                      image: NetworkImage(_barber!.profileImage!),
                      fit: BoxFit.cover,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: _barber!.hasProfileImage
                ? null
                : Center(
                    child: Text(
                      _barber!.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
          ).animate().fadeIn(duration: 500.ms).scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 500.ms,
              ),

          AppSpacing.verticalGapLg,

          // Name
          Text(
            _barber!.name,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

          AppSpacing.verticalGapSm,

          // Rating
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ...List.generate(5, (index) {
                final filled = index < _barber!.rating.floor();
                final halfFilled = index == _barber!.rating.floor() &&
                    (_barber!.rating - _barber!.rating.floor()) >= 0.5;

                return Icon(
                  filled
                      ? Icons.star_rounded
                      : halfFilled
                          ? Icons.star_half_rounded
                          : Icons.star_outline_rounded,
                  color: AppColors.primary,
                  size: 24,
                );
              }),
              AppSpacing.horizontalGapSm,
              Text(
                '${_barber!.formattedRating} (${_barber!.totalRatings} avaliacoes)',
                style: textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ).animate().fadeIn(duration: 400.ms, delay: 200.ms),

          // Status badge
          if (!_barber!.isActive) ...[
            AppSpacing.verticalGapMd,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: AppSpacing.borderRadiusFull,
                border: Border.all(color: AppColors.error),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Iconsax.warning_2, color: AppColors.error, size: 16),
                  AppSpacing.horizontalGapXs,
                  Text(
                    'Barbeiro Inativo',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBioSection(bool isDark, TextTheme textTheme) {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: AppCard(
        variant: AppCardVariant.outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: AppSpacing.paddingSm,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppSpacing.borderRadiusSm,
                  ),
                  child: const Icon(
                    Iconsax.user,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                AppSpacing.horizontalGapSm,
                Text(
                  'Sobre',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            AppSpacing.verticalGapMd,
            Text(
              _barber!.bio,
              style: textTheme.bodyMedium?.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 300.ms);
  }

  Widget _buildSpecialtiesSection(bool isDark, TextTheme textTheme) {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: AppCard(
        variant: AppCardVariant.outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: AppSpacing.paddingSm,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: AppSpacing.borderRadiusSm,
                  ),
                  child: const Icon(
                    Iconsax.scissor,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                AppSpacing.horizontalGapSm,
                Text(
                  'Especialidades',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            AppSpacing.verticalGapMd,
            if (_barber!.specialties.isEmpty)
              Text(
                'Nenhuma especialidade cadastrada',
                style: textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiaryLight,
                  fontStyle: FontStyle.italic,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _barber!.specialties.map((specialty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: AppSpacing.borderRadiusFull,
                    ),
                    child: Text(
                      specialty,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 400.ms);
  }

  Widget _buildAvailabilitySection(bool isDark, TextTheme textTheme) {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: AppCard(
        variant: AppCardVariant.premium,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: AppSpacing.paddingSm,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: const Icon(
                        Iconsax.clock,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    AppSpacing.horizontalGapSm,
                    Text(
                      'Horarios Disponiveis',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => _selectDate(context),
                  icon: const Icon(Iconsax.calendar, size: 18),
                  label: Text(
                    '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ],
            ),
            AppSpacing.verticalGapMd,

            // Date chips
            SizedBox(
              height: 70,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 7,
                itemBuilder: (context, index) {
                  final date = DateTime.now().add(Duration(days: index));
                  final isSelected = _selectedDate.day == date.day &&
                      _selectedDate.month == date.month &&
                      _selectedDate.year == date.year;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedDate = date);
                        _loadAvailability();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 56,
                        decoration: BoxDecoration(
                          gradient:
                              isSelected ? AppColors.primaryGradient : null,
                          color: isSelected
                              ? null
                              : (isDark
                                  ? AppColors.darkSurfaceVariant
                                  : AppColors.lightSurfaceVariant),
                          borderRadius: AppSpacing.borderRadiusMd,
                          border: Border.all(
                            color: isSelected
                                ? Colors.transparent
                                : (isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _getDayAbbreviation(date.weekday),
                              style: textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? Colors.white70
                                    : (isDark
                                        ? AppColors.textTertiaryDark
                                        : AppColors.textTertiaryLight),
                              ),
                            ),
                            AppSpacing.verticalGapXs,
                            Text(
                              date.day.toString(),
                              style: textTheme.titleMedium?.copyWith(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            AppSpacing.verticalGapMd,

            // Time slots
            if (_isLoadingAvailability)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: AppLoading(size: 30),
                ),
              )
            else if (_availability == null || !_availability!.hasAvailability)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Iconsax.calendar_remove,
                        size: 48,
                        color: isDark
                            ? AppColors.textTertiaryDark
                            : AppColors.textTertiaryLight,
                      ),
                      AppSpacing.verticalGapSm,
                      Text(
                        'Sem horarios disponiveis',
                        style: textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? AppColors.textTertiaryDark
                              : AppColors.textTertiaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availability!.availableSlots.map((slot) {
                  final isSelected = _selectedTimeSlot == slot.time;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedTimeSlot = slot.time);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient:
                            isSelected ? AppColors.primaryGradient : null,
                        color: isSelected
                            ? null
                            : (isDark
                                ? AppColors.darkSurfaceVariant
                                : AppColors.lightSurfaceVariant),
                        borderRadius: AppSpacing.borderRadiusSm,
                        border: Border.all(
                          color: isSelected
                              ? Colors.transparent
                              : AppColors.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        slot.time,
                        style: textTheme.bodyMedium?.copyWith(
                          color: isSelected
                              ? Colors.white
                              : AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 500.ms);
  }

  Widget _buildAdminActions(bool isDark, TextTheme textTheme) {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Acoes do Administrador',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalGapMd,
          Row(
            children: [
              Expanded(
                child: AppButton(
                  text: 'Editar Barbeiro',
                  variant: AppButtonVariant.outline,
                  icon: Iconsax.edit,
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BarberFormScreen(barber: _barber),
                      ),
                    );
                    _loadData();
                  },
                ),
              ),
              AppSpacing.horizontalGapMd,
              Expanded(
                child: AppButton(
                  text: 'Horarios',
                  variant: AppButtonVariant.secondary,
                  icon: Iconsax.calendar,
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BarberScheduleScreen(barber: _barber!),
                      ),
                    );
                    _loadData();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 600.ms);
  }

  Widget _buildBottomAction(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: AppButton(
          text: _selectedTimeSlot != null
              ? 'Agendar as $_selectedTimeSlot'
              : 'Selecione um horario',
          icon: Iconsax.calendar_add,
          onPressed: _selectedTimeSlot != null && _barber!.isActive
              ? () {
                  // Navigate to appointment creation with pre-selected barber and time
                  Navigator.pop(context, {
                    'barber': _barber,
                    'date': _selectedDate,
                    'time': _selectedTimeSlot,
                  });
                }
              : null,
        ),
      ),
    );
  }

  String _getDayAbbreviation(int weekday) {
    const days = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sab', 'Dom'];
    return days[weekday - 1];
  }
}
