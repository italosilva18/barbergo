import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/appointment_model.dart';
import 'package:app/models/customer_model.dart';
import 'package:app/models/service_model.dart';
import 'package:app/services/appointment_service.dart';
import 'package:app/services/customer_service.dart';
import 'package:app/services/service_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/gradient_background.dart';

class AppointmentEditScreen extends StatefulWidget {
  final Appointment appointment;

  const AppointmentEditScreen({super.key, required this.appointment});

  @override
  State<AppointmentEditScreen> createState() => _AppointmentEditScreenState();
}

class _AppointmentEditScreenState extends State<AppointmentEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _notesController;
  bool _isLoading = false;
  bool _isLoadingData = true;

  List<Customer> _customers = [];
  List<Service> _services = [];
  Customer? _selectedCustomer;
  Service? _selectedService;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late String _selectedStatus;

  final List<Map<String, dynamic>> _statusOptions = [
    {'value': 'scheduled', 'label': 'Agendado', 'icon': Iconsax.calendar, 'color': AppColors.primary},
    {'value': 'completed', 'label': 'Concluido', 'icon': Iconsax.tick_circle, 'color': AppColors.success},
    {'value': 'cancelled', 'label': 'Cancelado', 'icon': Iconsax.close_circle, 'color': AppColors.error},
  ];

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.appointment.notes);
    _selectedDate = widget.appointment.scheduledAt;
    _selectedTime = TimeOfDay.fromDateTime(widget.appointment.scheduledAt);
    _selectedStatus = widget.appointment.status;
    _loadData();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoadingData = true);

    try {
      final customers = await CustomerService().getCustomers();
      final services = await ServiceService().getServices();

      if (mounted) {
        setState(() {
          _customers = customers;
          _services = services;

          // Pre-select customer and service
          if (widget.appointment.customerId != null) {
            _selectedCustomer = _customers.firstWhere(
              (c) => c.id == widget.appointment.customerId,
              orElse: () => _customers.isNotEmpty ? _customers.first : _customers.first,
            );
          }

          if (widget.appointment.serviceId != null) {
            _selectedService = _services.firstWhere(
              (s) => s.id == widget.appointment.serviceId,
              orElse: () => _services.isNotEmpty ? _services.first : _services.first,
            );
          }

          _isLoadingData = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingData = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao carregar dados: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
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
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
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
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _updateAppointment() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione um cliente'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_selectedService == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione um servico'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final scheduledAt = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      final updatedAppointment = Appointment(
        id: widget.appointment.id,
        customerId: _selectedCustomer!.id,
        serviceId: _selectedService!.id,
        scheduledAt: scheduledAt,
        status: _selectedStatus,
        notes: _notesController.text.trim(),
      );

      await AppointmentService().updateAppointment(updatedAppointment);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Agendamento atualizado com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao atualizar agendamento: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
              Padding(
                padding: AppSpacing.screenPadding,
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Iconsax.arrow_left,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                    AppSpacing.horizontalGapSm,
                    Text(
                      "Editar Agendamento",
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms),
              Expanded(
                child: _isLoadingData
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : SingleChildScrollView(
                        padding: AppSpacing.screenPaddingLarge,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppSpacing.verticalGapMd,

                              // Status Selector
                              _buildStatusSelector(isDark).animate().fadeIn(
                                duration: 400.ms,
                                delay: 100.ms,
                              ),

                              AppSpacing.verticalGapMd,

                              // Customer Dropdown
                              _buildCustomerDropdown(isDark).animate().fadeIn(
                                duration: 400.ms,
                                delay: 200.ms,
                              ),

                              AppSpacing.verticalGapMd,

                              // Service Dropdown
                              _buildServiceDropdown(isDark).animate().fadeIn(
                                duration: 400.ms,
                                delay: 300.ms,
                              ),

                              // Service Summary Card
                              if (_selectedService != null) ...[
                                AppSpacing.verticalGapMd,
                                _buildServiceSummary(isDark).animate().fadeIn(
                                  duration: 400.ms,
                                  delay: 400.ms,
                                ),
                              ],

                              AppSpacing.verticalGapMd,

                              // Date Picker
                              _buildDatePicker(isDark).animate().fadeIn(
                                duration: 400.ms,
                                delay: 500.ms,
                              ),

                              AppSpacing.verticalGapMd,

                              // Time Picker
                              _buildTimePicker(isDark).animate().fadeIn(
                                duration: 400.ms,
                                delay: 600.ms,
                              ),

                              AppSpacing.verticalGapMd,

                              // Notes Field
                              AppTextField(
                                controller: _notesController,
                                label: 'Observacoes',
                                hint: 'Adicione observacoes sobre o agendamento (opcional)',
                                prefixIcon: Iconsax.note_text,
                                maxLines: 3,
                              ).animate().fadeIn(
                                duration: 400.ms,
                                delay: 700.ms,
                              ),

                              AppSpacing.verticalGapXl,

                              // Update Button
                              AppButton(
                                text: 'Salvar Alteracoes',
                                onPressed: _isLoading ? null : _updateAppointment,
                                isLoading: _isLoading,
                                icon: Iconsax.tick_circle,
                              ).animate().fadeIn(
                                duration: 400.ms,
                                delay: 800.ms,
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusSelector(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Status',
          style: TextStyle(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: _statusOptions.map((status) {
            final isSelected = _selectedStatus == status['value'];
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () {
                    setState(() => _selectedStatus = status['value'] as String);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (status['color'] as Color).withOpacity(0.1)
                          : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? (status['color'] as Color)
                            : (isDark ? AppColors.borderDark : AppColors.borderLight),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          status['icon'] as IconData,
                          color: isSelected
                              ? (status['color'] as Color)
                              : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                          size: 24,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          status['label'] as String,
                          style: TextStyle(
                            color: isSelected
                                ? (status['color'] as Color)
                                : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                            fontSize: 11,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCustomerDropdown(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DropdownButtonFormField<Customer>(
        decoration: InputDecoration(
          labelText: 'Cliente',
          labelStyle: TextStyle(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
          prefixIcon: Icon(
            Iconsax.user,
            color: AppColors.primary,
          ),
          border: InputBorder.none,
        ),
        value: _selectedCustomer,
        dropdownColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        style: TextStyle(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        items: _customers.map((customer) {
          return DropdownMenuItem<Customer>(
            value: customer,
            child: Text(customer.name),
          );
        }).toList(),
        onChanged: (customer) {
          setState(() => _selectedCustomer = customer);
        },
        validator: (value) => value == null ? 'Selecione um cliente' : null,
      ),
    );
  }

  Widget _buildServiceDropdown(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DropdownButtonFormField<Service>(
        decoration: InputDecoration(
          labelText: 'Servico',
          labelStyle: TextStyle(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
          prefixIcon: Icon(
            Iconsax.scissor,
            color: AppColors.primary,
          ),
          border: InputBorder.none,
        ),
        value: _selectedService,
        dropdownColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        style: TextStyle(
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        items: _services.map((service) {
          return DropdownMenuItem<Service>(
            value: service,
            child: Text(service.name),
          );
        }).toList(),
        onChanged: (service) {
          setState(() => _selectedService = service);
        },
        validator: (value) => value == null ? 'Selecione um servico' : null,
      ),
    );
  }

  Widget _buildServiceSummary(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.1),
            AppColors.secondary.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Iconsax.info_circle,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Resumo do Servico',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Preco',
                    style: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedService!.formattedPrice,
                    style: TextStyle(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Duracao',
                    style: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedService!.formattedDuration,
                    style: TextStyle(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (_selectedService!.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _selectedService!.description,
              style: TextStyle(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDatePicker(bool isDark) {
    return InkWell(
      onTap: () => _selectDate(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Iconsax.calendar,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Data',
                    style: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                    style: TextStyle(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Iconsax.arrow_right_3,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePicker(bool isDark) {
    return InkWell(
      onTap: () => _selectTime(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Iconsax.clock,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Horario',
                    style: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Iconsax.arrow_right_3,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ],
        ),
      ),
    );
  }
}
