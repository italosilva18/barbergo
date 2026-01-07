import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/appointment_model.dart';
import 'package:app/models/barber_model.dart';
import 'package:app/models/customer_model.dart';
import 'package:app/models/service_model.dart';
import 'package:app/services/appointment_service.dart';
import 'package:app/services/barber_service.dart';
import 'package:app/services/customer_service.dart';
import 'package:app/services/service_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_loading.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/gradient_background.dart';

class AppointmentCreateScreen extends StatefulWidget {
  final Barber? preselectedBarber;
  final DateTime? preselectedDate;
  final String? preselectedTime;

  const AppointmentCreateScreen({
    super.key,
    this.preselectedBarber,
    this.preselectedDate,
    this.preselectedTime,
  });

  @override
  State<AppointmentCreateScreen> createState() => _AppointmentCreateScreenState();
}

class _AppointmentCreateScreenState extends State<AppointmentCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  bool _isLoading = false;
  bool _isLoadingData = true;
  bool _isLoadingAvailability = false;

  List<Customer> _customers = [];
  List<Service> _services = [];
  List<Barber> _barbers = [];
  BarberAvailability? _availability;

  Customer? _selectedCustomer;
  Service? _selectedService;
  Barber? _selectedBarber;
  DateTime? _selectedDate;
  String? _selectedTimeSlot;

  @override
  void initState() {
    super.initState();
    _selectedBarber = widget.preselectedBarber;
    _selectedDate = widget.preselectedDate;
    _selectedTimeSlot = widget.preselectedTime;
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
      final barbers = await BarberService().getBarbers(activeOnly: true);

      if (mounted) {
        setState(() {
          _customers = customers;
          _services = services;
          _barbers = barbers;
          _isLoadingData = false;
        });

        // Load availability if barber and date are preselected
        if (_selectedBarber != null && _selectedDate != null) {
          _loadAvailability();
        }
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

  Future<void> _loadAvailability() async {
    if (_selectedBarber == null || _selectedDate == null) return;

    setState(() => _isLoadingAvailability = true);

    try {
      final availability = await BarberService().getBarberAvailability(
        _selectedBarber!.id,
        _selectedDate!,
      );

      if (mounted) {
        setState(() {
          _availability = availability;
          _isLoadingAvailability = false;
          // Clear selected time if not in new availability
          if (_selectedTimeSlot != null &&
              !availability.availableSlots.any((s) => s.time == _selectedTimeSlot)) {
            _selectedTimeSlot = null;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingAvailability = false);
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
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

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedTimeSlot = null;
      });
      _loadAvailability();
    }
  }

  Future<void> _createAppointment() async {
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

    if (_selectedBarber == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione um barbeiro'),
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

    if (_selectedDate == null || _selectedTimeSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione data e horario'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final timeParts = _selectedTimeSlot!.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      final scheduledAt = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        hour,
        minute,
      );

      final newAppointment = Appointment(
        id: 0,
        customerId: _selectedCustomer!.id,
        serviceId: _selectedService!.id,
        scheduledAt: scheduledAt,
        status: 'scheduled',
        notes: _notesController.text.trim(),
      );

      await AppointmentService().createAppointment(newAppointment);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Agendamento criado com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao criar agendamento: $e'),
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
                      "Novo Agendamento",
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
                    ? const Center(child: AppLoading())
                    : SingleChildScrollView(
                        padding: AppSpacing.screenPaddingLarge,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppSpacing.verticalGapMd,

                              // Customer Dropdown
                              _buildCustomerDropdown(isDark).animate().fadeIn(
                                duration: 400.ms,
                                delay: 100.ms,
                              ),

                              AppSpacing.verticalGapMd,

                              // Barber Selection
                              _buildBarberSelection(isDark, textTheme).animate().fadeIn(
                                duration: 400.ms,
                                delay: 150.ms,
                              ),

                              AppSpacing.verticalGapMd,

                              // Service Dropdown
                              _buildServiceDropdown(isDark).animate().fadeIn(
                                duration: 400.ms,
                                delay: 200.ms,
                              ),

                              // Service Summary Card
                              if (_selectedService != null) ...[
                                AppSpacing.verticalGapMd,
                                _buildServiceSummary(isDark).animate().fadeIn(
                                  duration: 400.ms,
                                  delay: 250.ms,
                                ),
                              ],

                              AppSpacing.verticalGapMd,

                              // Date and Time Selection
                              _buildDateTimeSelection(isDark, textTheme).animate().fadeIn(
                                duration: 400.ms,
                                delay: 300.ms,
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
                                delay: 350.ms,
                              ),

                              AppSpacing.verticalGapXl,

                              // Create Button
                              AppButton(
                                text: 'Criar Agendamento',
                                onPressed: _isLoading ? null : _createAppointment,
                                isLoading: _isLoading,
                                icon: Iconsax.calendar_add,
                              ).animate().fadeIn(
                                duration: 400.ms,
                                delay: 400.ms,
                              ),

                              AppSpacing.verticalGapXl,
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
          prefixIcon: const Icon(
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

  Widget _buildBarberSelection(bool isDark, TextTheme textTheme) {
    return AppCard(
      variant: AppCardVariant.outlined,
      padding: AppSpacing.paddingMd,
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
                  Iconsax.user_octagon,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              AppSpacing.horizontalGapSm,
              Text(
                'Barbeiro',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          AppSpacing.verticalGapMd,
          if (_barbers.isEmpty)
            Center(
              child: Text(
                'Nenhum barbeiro disponivel',
                style: textTheme.bodyMedium?.copyWith(
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiaryLight,
                ),
              ),
            )
          else
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _barbers.length,
                itemBuilder: (context, index) {
                  final barber = _barbers[index];
                  final isSelected = _selectedBarber?.id == barber.id;

                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < _barbers.length - 1 ? 12 : 0,
                    ),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedBarber = barber;
                          _selectedTimeSlot = null;
                        });
                        if (_selectedDate != null) {
                          _loadAvailability();
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 80,
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppColors.primaryGradient : null,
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
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: AppSpacing.borderRadiusSm,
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
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                            ),
                            AppSpacing.verticalGapXs,
                            Text(
                              barber.name.split(' ').first,
                              style: textTheme.labelSmall?.copyWith(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight),
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 12,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.primary,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  barber.formattedRating,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.primary,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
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
          prefixIcon: const Icon(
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
            AppColors.primary.withValues(alpha: 0.1),
            AppColors.secondary.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Iconsax.info_circle,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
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

  Widget _buildDateTimeSelection(bool isDark, TextTheme textTheme) {
    return AppCard(
      variant: AppCardVariant.premium,
      padding: AppSpacing.paddingMd,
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
                      Iconsax.calendar,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  AppSpacing.horizontalGapSm,
                  Text(
                    'Data e Horario',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => _selectDate(context),
                icon: const Icon(Iconsax.calendar_edit, size: 18),
                label: Text(
                  _selectedDate != null
                      ? '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}'
                      : 'Selecionar',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
          ),

          AppSpacing.verticalGapMd,

          // Date chips (next 7 days)
          SizedBox(
            height: 70,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 7,
              itemBuilder: (context, index) {
                final date = DateTime.now().add(Duration(days: index));
                final isSelected = _selectedDate?.day == date.day &&
                    _selectedDate?.month == date.month &&
                    _selectedDate?.year == date.year;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedDate = date;
                        _selectedTimeSlot = null;
                      });
                      _loadAvailability();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 56,
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppColors.primaryGradient : null,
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
          if (_selectedBarber == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Selecione um barbeiro para ver os horarios',
                  style: textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else if (_selectedDate == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Selecione uma data para ver os horarios',
                  style: textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else if (_isLoadingAvailability)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: AppLoading(size: 30),
              ),
            )
          else if (_availability == null || !_availability!.hasAvailability)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      Iconsax.calendar_remove,
                      size: 40,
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
                      gradient: isSelected ? AppColors.primaryGradient : null,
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
                        color: isSelected ? Colors.white : AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  String _getDayAbbreviation(int weekday) {
    const days = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sab', 'Dom'];
    return days[weekday - 1];
  }
}
