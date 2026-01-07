import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/service_model.dart';
import 'package:app/services/service_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_snackbar.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/gradient_background.dart';
import '../widgets/common/confirm_dialog.dart';

class ServiceCreateScreen extends StatefulWidget {
  const ServiceCreateScreen({super.key});

  @override
  State<ServiceCreateScreen> createState() => _ServiceCreateScreenState();
}

class _ServiceCreateScreenState extends State<ServiceCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController();
  bool _isLoading = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    // Listen for changes
    _nameController.addListener(_onFieldChanged);
    _descriptionController.addListener(_onFieldChanged);
    _priceController.addListener(_onFieldChanged);
    _durationController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;
    return await ConfirmDialog.showDiscardChanges(context);
  }

  Future<void> _createService() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final newService = Service(
        id: 0,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text),
        duration: int.parse(_durationController.text),
      );

      await ServiceService().createService(newService);

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          message: 'Erro ao criar servico: $e',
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

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        body: GradientBackground(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Voltar',
                        child: IconButton(
                          onPressed: () async {
                            if (await _onWillPop()) {
                              if (context.mounted) Navigator.pop(context);
                            }
                          },
                          icon: Icon(Iconsax.arrow_left, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                        ),
                      ),
                      AppSpacing.horizontalGapSm,
                      Semantics(
                        header: true,
                        child: Text("Novo Servico", style: textTheme.headlineMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 400.ms),
              Expanded(
                child: SingleChildScrollView(
                  padding: AppSpacing.screenPaddingLarge,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppSpacing.verticalGapMd,
                        AppTextField(
                          controller: _nameController,
                          label: 'Nome do Servico',
                          hint: 'Ex: Corte Masculino',
                          prefixIcon: Iconsax.scissor,
                          validator: (v) => v == null || v.isEmpty ? 'Digite o nome do servico' : null,
                        ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
                        AppSpacing.verticalGapMd,
                        AppTextField(
                          controller: _descriptionController,
                          label: 'Descricao',
                          hint: 'Descricao do servico (opcional)',
                          prefixIcon: Iconsax.document_text,
                          maxLines: 3,
                        ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                        AppSpacing.verticalGapMd,
                        AppTextField(
                          controller: _priceController,
                          label: 'Preco (R\$)',
                          hint: 'Ex: 35.00',
                          prefixIcon: Iconsax.money,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Digite o preco';
                            if (double.tryParse(v) == null) return 'Preco invalido';
                            if (double.parse(v) <= 0) return 'Preco deve ser maior que zero';
                            return null;
                          },
                        ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
                        AppSpacing.verticalGapMd,
                        AppTextField(
                          controller: _durationController,
                          label: 'Duracao (minutos)',
                          hint: 'Ex: 30',
                          prefixIcon: Iconsax.clock,
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Digite a duracao';
                            if (int.tryParse(v) == null) return 'Duracao invalida';
                            if (int.parse(v) <= 0) return 'Duracao deve ser maior que zero';
                            return null;
                          },
                        ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                        AppSpacing.verticalGapXl,
                        AppButton(
                          text: 'Criar Servico',
                          onPressed: _isLoading ? null : _createService,
                          isLoading: _isLoading,
                          icon: Iconsax.add_circle,
                        ).animate().fadeIn(duration: 400.ms, delay: 500.ms),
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
}
