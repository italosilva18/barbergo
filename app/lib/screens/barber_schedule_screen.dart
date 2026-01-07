import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/barber_model.dart';
import 'package:app/services/barber_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_loading.dart';
import '../widgets/common/gradient_background.dart';

class BarberScheduleScreen extends StatefulWidget {
  final Barber barber;

  const BarberScheduleScreen({
    super.key,
    required this.barber,
  });

  @override
  State<BarberScheduleScreen> createState() => _BarberScheduleScreenState();
}

class _BarberScheduleScreenState extends State<BarberScheduleScreen> {
  final _barberService = BarberService();

  late List<WorkSchedule> _schedules;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _initializeSchedules();
  }

  void _initializeSchedules() {
    // Initialize with existing schedules or create default ones
    if (widget.barber.workSchedules.isNotEmpty) {
      _schedules = List.from(widget.barber.workSchedules);
      // Fill in missing days
      for (int i = 0; i < 7; i++) {
        if (!_schedules.any((s) => s.dayOfWeek == i)) {
          _schedules.add(_createDefaultSchedule(i));
        }
      }
    } else {
      _schedules = List.generate(7, (i) => _createDefaultSchedule(i));
    }
    _schedules.sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
    _isLoading = false;
    setState(() {});
  }

  WorkSchedule _createDefaultSchedule(int dayOfWeek) {
    // Sunday (0) and Saturday (6) are non-working days by default
    final isWeekend = dayOfWeek == 0 || dayOfWeek == 6;
    return WorkSchedule(
      dayOfWeek: dayOfWeek,
      startTime: '09:00',
      endTime: '18:00',
      breakStartTime: '12:00',
      breakEndTime: '13:00',
      isWorkingDay: !isWeekend,
    );
  }

  void _updateSchedule(int dayOfWeek, WorkSchedule newSchedule) {
    final index = _schedules.indexWhere((s) => s.dayOfWeek == dayOfWeek);
    if (index != -1) {
      setState(() {
        _schedules[index] = newSchedule;
        _hasChanges = true;
      });
    }
  }

  Future<void> _saveSchedules() async {
    setState(() => _isSaving = true);

    try {
      await _barberService.updateSchedule(widget.barber.id, _schedules);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Horarios salvos com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: AppSpacing.screenPadding,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        if (_hasChanges) {
                          _showDiscardDialog();
                        } else {
                          Navigator.pop(context);
                        }
                      },
                      icon: Icon(
                        Iconsax.arrow_left,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    AppSpacing.horizontalGapSm,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Horarios de Trabalho",
                            style: textTheme.headlineSmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            widget.barber.name,
                            style: textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms),

              AppSpacing.verticalGapMd,

              // Schedule List
              Expanded(
                child: _isLoading
                    ? const Center(child: AppLoading())
                    : ListView.builder(
                        padding: AppSpacing.screenPadding,
                        itemCount: _schedules.length,
                        itemBuilder: (context, index) {
                          final schedule = _schedules[index];
                          return _ScheduleDayCard(
                            schedule: schedule,
                            onChanged: (newSchedule) {
                              _updateSchedule(schedule.dayOfWeek, newSchedule);
                            },
                          ).animate().fadeIn(
                                duration: 400.ms,
                                delay: Duration(milliseconds: 50 * index),
                              );
                        },
                      ),
              ),

              // Save Button
              Container(
                padding: AppSpacing.screenPadding,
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
                    text: 'Salvar Horarios',
                    icon: Iconsax.tick_circle,
                    onPressed: _isSaving || !_hasChanges ? null : _saveSchedules,
                    isLoading: _isSaving,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDiscardDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        title: const Text('Descartar alteracoes?'),
        content: const Text(
          'Voce tem alteracoes nao salvas. Deseja descartar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text(
              'Descartar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleDayCard extends StatelessWidget {
  final WorkSchedule schedule;
  final ValueChanged<WorkSchedule> onChanged;

  const _ScheduleDayCard({
    required this.schedule,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      variant: schedule.isWorkingDay
          ? AppCardVariant.premium
          : AppCardVariant.outlined,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: schedule.isWorkingDay
                          ? AppColors.primaryGradient
                          : null,
                      color: schedule.isWorkingDay
                          ? null
                          : (isDark
                              ? AppColors.darkSurfaceVariant
                              : AppColors.lightSurfaceVariant),
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Center(
                      child: Text(
                        schedule.shortDayName,
                        style: textTheme.labelMedium?.copyWith(
                          color: schedule.isWorkingDay
                              ? Colors.white
                              : (isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  AppSpacing.horizontalGapMd,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        schedule.dayName,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        schedule.isWorkingDay
                            ? schedule.workingHours
                            : 'Dia de folga',
                        style: textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Switch(
                value: schedule.isWorkingDay,
                onChanged: (value) {
                  onChanged(schedule.copyWith(isWorkingDay: value));
                },
                activeColor: AppColors.success,
              ),
            ],
          ),

          // Time Settings (only show when working day)
          if (schedule.isWorkingDay) ...[
            AppSpacing.verticalGapMd,
            const Divider(height: 1),
            AppSpacing.verticalGapMd,

            // Work Hours
            Row(
              children: [
                Expanded(
                  child: _TimePickerField(
                    label: 'Inicio',
                    time: schedule.startTime,
                    icon: Iconsax.sun_1,
                    onChanged: (time) {
                      onChanged(schedule.copyWith(startTime: time));
                    },
                  ),
                ),
                AppSpacing.horizontalGapMd,
                Expanded(
                  child: _TimePickerField(
                    label: 'Fim',
                    time: schedule.endTime,
                    icon: Iconsax.moon,
                    onChanged: (time) {
                      onChanged(schedule.copyWith(endTime: time));
                    },
                  ),
                ),
              ],
            ),

            AppSpacing.verticalGapMd,

            // Break Time Toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Iconsax.coffee,
                      size: 16,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                    AppSpacing.horizontalGapSm,
                    Text(
                      'Intervalo',
                      style: textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: schedule.breakStartTime != null,
                  onChanged: (hasBreak) {
                    if (hasBreak) {
                      onChanged(schedule.copyWith(
                        breakStartTime: '12:00',
                        breakEndTime: '13:00',
                      ));
                    } else {
                      onChanged(WorkSchedule(
                        id: schedule.id,
                        barberId: schedule.barberId,
                        dayOfWeek: schedule.dayOfWeek,
                        startTime: schedule.startTime,
                        endTime: schedule.endTime,
                        breakStartTime: null,
                        breakEndTime: null,
                        isWorkingDay: schedule.isWorkingDay,
                      ));
                    }
                  },
                  activeColor: AppColors.primary,
                ),
              ],
            ),

            // Break Hours
            if (schedule.breakStartTime != null) ...[
              AppSpacing.verticalGapSm,
              Row(
                children: [
                  Expanded(
                    child: _TimePickerField(
                      label: 'Inicio Intervalo',
                      time: schedule.breakStartTime!,
                      icon: Iconsax.pause,
                      onChanged: (time) {
                        onChanged(schedule.copyWith(breakStartTime: time));
                      },
                    ),
                  ),
                  AppSpacing.horizontalGapMd,
                  Expanded(
                    child: _TimePickerField(
                      label: 'Fim Intervalo',
                      time: schedule.breakEndTime ?? '13:00',
                      icon: Iconsax.play,
                      onChanged: (time) {
                        onChanged(schedule.copyWith(breakEndTime: time));
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _TimePickerField extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  final ValueChanged<String> onChanged;

  const _TimePickerField({
    required this.label,
    required this.time,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: () => _showTimePicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurfaceVariant
              : AppColors.lightSurfaceVariant,
          borderRadius: AppSpacing.borderRadiusSm,
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: AppColors.primary,
            ),
            AppSpacing.horizontalGapSm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textTheme.labelSmall?.copyWith(
                      color: isDark
                          ? AppColors.textTertiaryDark
                          : AppColors.textTertiaryLight,
                    ),
                  ),
                  Text(
                    time,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Iconsax.arrow_down_1,
              size: 16,
              color: isDark ? AppColors.iconDark : AppColors.iconLight,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTimePicker(BuildContext context) async {
    final parts = time.split(':');
    final initialTime = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts[1]) ?? 0,
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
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

    if (picked != null) {
      final formattedTime =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      onChanged(formattedTime);
    }
  }
}
