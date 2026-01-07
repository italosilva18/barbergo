import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/barber_model.dart';
import 'package:app/services/barber_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/gradient_background.dart';

class BarberFormScreen extends StatefulWidget {
  final Barber? barber;

  const BarberFormScreen({
    super.key,
    this.barber,
  });

  @override
  State<BarberFormScreen> createState() => _BarberFormScreenState();
}

class _BarberFormScreenState extends State<BarberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _barberService = BarberService();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;
  late final TextEditingController _profileImageController;
  late final TextEditingController _specialtyInputController;

  List<String> _specialties = [];
  bool _isActive = true;
  bool _isLoading = false;

  bool get _isEditing => widget.barber != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.barber?.name ?? '');
    _emailController = TextEditingController(text: widget.barber?.email ?? '');
    _phoneController = TextEditingController(text: widget.barber?.phone ?? '');
    _bioController = TextEditingController(text: widget.barber?.bio ?? '');
    _profileImageController = TextEditingController(
      text: widget.barber?.profileImage ?? '',
    );
    _specialtyInputController = TextEditingController();
    _specialties = List.from(widget.barber?.specialties ?? []);
    _isActive = widget.barber?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _profileImageController.dispose();
    _specialtyInputController.dispose();
    super.dispose();
  }

  void _addSpecialty() {
    final specialty = _specialtyInputController.text.trim();
    if (specialty.isNotEmpty && !_specialties.contains(specialty)) {
      setState(() {
        _specialties.add(specialty);
        _specialtyInputController.clear();
      });
    }
  }

  void _removeSpecialty(String specialty) {
    setState(() {
      _specialties.remove(specialty);
    });
  }

  Future<void> _saveBarber() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final data = {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'bio': _bioController.text.trim(),
        'profile_image': _profileImageController.text.trim(),
        'specialties': _specialties,
        'is_active': _isActive,
      };

      if (_isEditing) {
        await _barberService.updateBarber(widget.barber!.id, data);
      } else {
        await _barberService.createBarber(data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Barbeiro atualizado com sucesso!'
                  : 'Barbeiro criado com sucesso!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro: $e'),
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
              // Header
              Padding(
                padding: AppSpacing.screenPadding,
                child: Row(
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
                    AppSpacing.horizontalGapSm,
                    Text(
                      _isEditing ? "Editar Barbeiro" : "Novo Barbeiro",
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms),

              // Form
              Expanded(
                child: SingleChildScrollView(
                  padding: AppSpacing.screenPaddingLarge,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Profile Image Preview
                        _buildProfileImagePreview(isDark),
                        AppSpacing.verticalGapLg,

                        // Name Field
                        AppTextField(
                          controller: _nameController,
                          label: 'Nome Completo',
                          hint: 'Digite o nome do barbeiro',
                          prefixIcon: Iconsax.user,
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Digite o nome do barbeiro';
                            }
                            return null;
                          },
                        ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

                        AppSpacing.verticalGapMd,

                        // Email Field
                        AppTextField(
                          controller: _emailController,
                          label: 'Email',
                          hint: 'Digite o email do barbeiro',
                          prefixIcon: Iconsax.sms,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Digite o email';
                            }
                            if (!v.contains('@')) {
                              return 'Email invalido';
                            }
                            return null;
                          },
                        ).animate().fadeIn(duration: 400.ms, delay: 150.ms),

                        AppSpacing.verticalGapMd,

                        // Phone Field
                        AppTextField(
                          controller: _phoneController,
                          label: 'Telefone',
                          hint: '(00) 00000-0000',
                          prefixIcon: Iconsax.call,
                          keyboardType: TextInputType.phone,
                        ).animate().fadeIn(duration: 400.ms, delay: 200.ms),

                        AppSpacing.verticalGapMd,

                        // Bio Field
                        AppTextField(
                          controller: _bioController,
                          label: 'Biografia',
                          hint: 'Conte um pouco sobre o barbeiro...',
                          prefixIcon: Iconsax.document_text,
                          maxLines: 4,
                        ).animate().fadeIn(duration: 400.ms, delay: 250.ms),

                        AppSpacing.verticalGapMd,

                        // Profile Image URL
                        AppTextField(
                          controller: _profileImageController,
                          label: 'URL da Foto de Perfil',
                          hint: 'https://exemplo.com/foto.jpg',
                          prefixIcon: Iconsax.image,
                          onChanged: (_) => setState(() {}),
                        ).animate().fadeIn(duration: 400.ms, delay: 300.ms),

                        AppSpacing.verticalGapLg,

                        // Specialties Section
                        _buildSpecialtiesSection(isDark, textTheme),

                        AppSpacing.verticalGapLg,

                        // Active Status Toggle
                        _buildActiveToggle(isDark, textTheme),

                        AppSpacing.verticalGapXl,

                        // Save Button
                        AppButton(
                          text: _isEditing ? 'Salvar Alteracoes' : 'Criar Barbeiro',
                          onPressed: _isLoading ? null : _saveBarber,
                          isLoading: _isLoading,
                          icon: _isEditing ? Iconsax.tick_circle : Iconsax.add_circle,
                        ).animate().fadeIn(duration: 400.ms, delay: 500.ms),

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

  Widget _buildProfileImagePreview(bool isDark) {
    final imageUrl = _profileImageController.text.trim();
    final hasImage = imageUrl.isNotEmpty;

    return Center(
      child: Stack(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: hasImage ? null : AppColors.primaryGradient,
              borderRadius: AppSpacing.borderRadiusLg,
              image: hasImage
                  ? DecorationImage(
                      image: NetworkImage(imageUrl),
                      fit: BoxFit.cover,
                      onError: (_, __) {},
                    )
                  : null,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: hasImage
                ? null
                : const Icon(
                    Iconsax.user,
                    size: 48,
                    color: Colors.white,
                  ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: AppSpacing.borderRadiusFull,
                border: Border.all(
                  color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
                  width: 2,
                ),
              ),
              child: const Icon(
                Iconsax.camera,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1, 1),
          duration: 400.ms,
        );
  }

  Widget _buildSpecialtiesSection(bool isDark, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Especialidades',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        AppSpacing.verticalGapSm,

        // Specialty Input
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceVariant
                      : AppColors.lightSurface,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                child: TextField(
                  controller: _specialtyInputController,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Ex: Corte Degradê',
                    hintStyle: TextStyle(
                      color: isDark
                          ? AppColors.textTertiaryDark
                          : AppColors.textTertiaryLight,
                    ),
                    prefixIcon: Icon(
                      Iconsax.scissor,
                      color: isDark ? AppColors.iconDark : AppColors.iconLight,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                  ),
                  onSubmitted: (_) => _addSpecialty(),
                ),
              ),
            ),
            AppSpacing.horizontalGapSm,
            Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: AppSpacing.borderRadiusMd,
              ),
              child: IconButton(
                onPressed: _addSpecialty,
                icon: const Icon(Iconsax.add, color: Colors.white),
              ),
            ),
          ],
        ),

        AppSpacing.verticalGapMd,

        // Specialty Chips
        if (_specialties.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _specialties.map((specialty) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: AppSpacing.borderRadiusFull,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      specialty,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    AppSpacing.horizontalGapXs,
                    GestureDetector(
                      onTap: () => _removeSpecialty(specialty),
                      child: Icon(
                        Iconsax.close_circle,
                        size: 16,
                        color: AppColors.primary.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          )
        else
          Container(
            padding: AppSpacing.paddingMd,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceVariant.withValues(alpha: 0.5)
                  : AppColors.lightSurfaceVariant.withValues(alpha: 0.5),
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
                style: BorderStyle.solid,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Iconsax.info_circle,
                  size: 16,
                  color: isDark
                      ? AppColors.textTertiaryDark
                      : AppColors.textTertiaryLight,
                ),
                AppSpacing.horizontalGapSm,
                Text(
                  'Adicione as especialidades do barbeiro',
                  style: textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                  ),
                ),
              ],
            ),
          ),

        AppSpacing.verticalGapSm,

        // Common Specialties Suggestions
        Text(
          'Sugestoes:',
          style: textTheme.labelSmall?.copyWith(
            color: isDark
                ? AppColors.textTertiaryDark
                : AppColors.textTertiaryLight,
          ),
        ),
        AppSpacing.verticalGapXs,
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            'Corte Masculino',
            'Barba',
            'Degrade',
            'Navalhado',
            'Pigmentacao',
            'Relaxamento',
          ].where((s) => !_specialties.contains(s)).map((suggestion) {
            return GestureDetector(
              onTap: () {
                setState(() {
                  _specialties.add(suggestion);
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceVariant
                      : AppColors.lightSurfaceVariant,
                  borderRadius: AppSpacing.borderRadiusFull,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Iconsax.add,
                      size: 12,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      suggestion,
                      style: textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms, delay: 350.ms);
  }

  Widget _buildActiveToggle(bool isDark, TextTheme textTheme) {
    return Container(
      padding: AppSpacing.paddingMd,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: AppSpacing.paddingSm,
                decoration: BoxDecoration(
                  color: (_isActive ? AppColors.success : AppColors.error)
                      .withValues(alpha: 0.1),
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: Icon(
                  _isActive ? Iconsax.tick_circle : Iconsax.close_circle,
                  color: _isActive ? AppColors.success : AppColors.error,
                  size: 20,
                ),
              ),
              AppSpacing.horizontalGapMd,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status do Barbeiro',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _isActive ? 'Ativo - Disponivel para agendamentos' : 'Inativo',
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
            value: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
            activeColor: AppColors.success,
            inactiveThumbColor: AppColors.error,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms, delay: 400.ms);
  }
}
