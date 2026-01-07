import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/appointment_model.dart';
import 'package:app/services/appointment_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_loading.dart';
import '../widgets/common/app_snackbar.dart';
import '../widgets/common/confirm_dialog.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/gradient_background.dart';
import '../widgets/common/offline_indicator.dart';
import '../widgets/common/search_field.dart';
import 'appointment_create_screen.dart';
import 'appointment_edit_screen.dart';

class AppointmentListScreen extends StatefulWidget {
  const AppointmentListScreen({super.key});
  @override
  State<AppointmentListScreen> createState() => _AppointmentListScreenState();
}

class _AppointmentListScreenState extends State<AppointmentListScreen> {
  final _appointmentService = AppointmentService();
  List<Appointment>? _appointments;
  List<Appointment>? _filteredAppointments;
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String _statusFilter = 'all'; // all, pending, confirmed, completed, cancelled

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  Future<void> _loadAppointments() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await _appointmentService.getAppointments();
      if (mounted) {
        setState(() {
          _appointments = data;
          _filteredAppointments = _applyFilters(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  List<Appointment> _applyFilters(List<Appointment> appointments) {
    var filtered = appointments;

    // Apply status filter
    if (_statusFilter != 'all') {
      filtered = filtered.where((a) => a.status == _statusFilter).toList();
    }

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((a) =>
        (a.customerName?.toLowerCase().contains(query) ?? false) ||
        (a.serviceName?.toLowerCase().contains(query) ?? false) ||
        a.formattedDate.toLowerCase().contains(query)
      ).toList();
    }

    return filtered;
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _filteredAppointments = _applyFilters(_appointments ?? []);
    });
  }

  void _onStatusFilterChanged(String status) {
    setState(() {
      _statusFilter = status;
      _filteredAppointments = _applyFilters(_appointments ?? []);
    });
  }

  Future<void> _deleteAppointment(Appointment appointment) async {
    final displayName = appointment.customerName ??
        appointment.serviceName ??
        'Agendamento #${appointment.id}';

    final confirm = await ConfirmDialog.showDelete(
      context: context,
      itemName: 'agendamento',
      customMessage: 'Tem certeza que deseja excluir "$displayName"? Esta acao nao pode ser desfeita.',
    );

    if (confirm) {
      try {
        await _appointmentService.deleteAppointment(appointment.id);

        if (mounted) {
          AppSnackbar.showSuccess(
            context,
            message: 'Agendamento excluido com sucesso.',
          );
        }

        _loadAppointments();
      } catch (e) {
        if (mounted) {
          AppSnackbar.showError(
            context,
            message: 'Erro ao excluir agendamento: $e',
          );
        }
      }
    }
  }

  Future<void> _navigateToCreate() async {
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const AppointmentCreateScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: AppSpacing.durationMedium,
      ),
    );

    if (result == true) {
      _loadAppointments();
      if (mounted) {
        AppSnackbar.showSuccess(context, message: 'Agendamento criado com sucesso!');
      }
    }
  }

  Future<void> _navigateToEdit(Appointment appointment) async {
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            AppointmentEditScreen(appointment: appointment),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: AppSpacing.durationMedium,
      ),
    );

    if (result == true) {
      _loadAppointments();
      if (mounted) {
        AppSnackbar.showSuccess(context, message: 'Agendamento atualizado com sucesso!');
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      case 'completed':
        return AppColors.info;
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondaryDark;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'confirmed':
        return Iconsax.tick_circle;
      case 'pending':
        return Iconsax.clock;
      case 'completed':
        return Iconsax.verify;
      case 'cancelled':
        return Iconsax.close_circle;
      default:
        return Iconsax.calendar;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GradientBackground(
      child: OfflineIndicator(
        onRetry: _loadAppointments,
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
                        Semantics(
                          header: true,
                          child: Text(
                            "Agendamentos",
                            style: textTheme.headlineMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Adicionar novo agendamento',
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.primary, AppColors.secondary],
                              ),
                              borderRadius: AppSpacing.borderRadiusSm,
                            ),
                            child: Tooltip(
                              message: 'Adicionar agendamento',
                              child: IconButton(
                                icon: const Icon(Iconsax.add, color: Colors.white),
                                onPressed: _navigateToCreate,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(duration: 600.ms),
                    AppSpacing.verticalGapMd,
                    // Search field
                    SearchField(
                      hintText: 'Buscar agendamentos...',
                      onChanged: _onSearchChanged,
                    ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                    AppSpacing.verticalGapSm,
                    // Status filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('all', 'Todos', isDark),
                          AppSpacing.horizontalGapSm,
                          _buildFilterChip('pending', 'Pendentes', isDark),
                          AppSpacing.horizontalGapSm,
                          _buildFilterChip('confirmed', 'Confirmados', isDark),
                          AppSpacing.horizontalGapSm,
                          _buildFilterChip('completed', 'Concluidos', isDark),
                          AppSpacing.horizontalGapSm,
                          _buildFilterChip('cancelled', 'Cancelados', isDark),
                        ],
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
                  ],
                ),
              ),
              AppSpacing.verticalGapSm,
              // List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadAppointments,
                  color: AppColors.primary,
                  child: _buildContent(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String status, String label, bool isDark) {
    final isSelected = _statusFilter == status;
    final statusColor = status == 'all'
        ? AppColors.primary
        : _getStatusColor(status);

    return Semantics(
      button: true,
      label: 'Filtrar por $label',
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onStatusFilterChanged(status),
          borderRadius: AppSpacing.borderRadiusFull,
          child: AnimatedContainer(
            duration: AppSpacing.durationFast,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? statusColor.withValues(alpha: 0.2)
                  : (isDark ? AppColors.darkSurfaceVariant : AppColors.lightSurfaceVariant),
              borderRadius: AppSpacing.borderRadiusFull,
              border: Border.all(
                color: isSelected
                    ? statusColor
                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? statusColor
                    : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: ShimmerList(itemCount: 5),
      );
    }
    if (_error != null) {
      return ErrorState(message: _error, onRetry: _loadAppointments);
    }
    if (_filteredAppointments == null || _filteredAppointments!.isEmpty) {
      if (_searchQuery.isNotEmpty || _statusFilter != 'all') {
        return EmptyState(
          icon: Iconsax.search_normal,
          title: 'Nenhum resultado',
          description: _searchQuery.isNotEmpty
              ? 'Nenhum agendamento encontrado para "$_searchQuery".'
              : 'Nenhum agendamento com o status selecionado.',
        );
      }
      return NoAppointmentsEmpty(
        onAddPressed: _navigateToCreate,
      );
    }

    return ListView.builder(
      padding: AppSpacing.screenPadding,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _filteredAppointments!.length,
      itemBuilder: (ctx, i) {
        final apt = _filteredAppointments![i];
        final displayName = apt.customerName ?? apt.serviceName ?? 'Agendamento #${apt.id}';

        return Semantics(
          label: '$displayName, ${apt.formattedDate} as ${apt.formattedTime}, ${apt.statusLabel}',
          child: ListItemCard(
            title: displayName,
            subtitle: '${apt.formattedDate} as ${apt.formattedTime} - ${apt.statusLabel}',
            trailing: apt.price != null ? 'R\$ ${apt.price!.toStringAsFixed(2)}' : null,
            leadingIcon: _getStatusIcon(apt.status),
            onTap: () => _navigateToEdit(apt),
            onDelete: () => _deleteAppointment(apt),
          ),
        ).animate().fadeIn(duration: 400.ms, delay: Duration(milliseconds: 50 * i));
      },
    );
  }
}
