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
import '../widgets/common/confirm_dialog.dart';
import '../widgets/common/gradient_background.dart';

class ServiceEditScreen extends StatefulWidget {
  final Service service;

  const ServiceEditScreen({super.key, required this.service});

  @override
  State<ServiceEditScreen> createState() => _ServiceEditScreenState();
}

class _ServiceEditScreenState extends State<ServiceEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late TextEditingController _durationController;
  bool _isLoading = false;
  bool _hasChanges = false;

  // Store initial values to detect changes
  late String _initialName;
  late String _initialDescription;
  late String _initialPrice;
  late String _initialDuration;

  @override
  void initState() {
    super.initState();
    _initialName = widget.service.name;
    _initialDescription = widget.service.description;
    _initialPrice = widget.service.price.toString();
    _initialDuration = widget.service.duration.toString();

    _nameController = TextEditingController(text: _initialName);
    _descriptionController = TextEditingController(text: _initialDescription);
    _priceController = TextEditingController(text: _initialPrice);
    _durationController = TextEditingController(text: _initialDuration);

    // Listen for changes
    _nameController.addListener(_checkForChanges);
    _descriptionController.addListener(_checkForChanges);
    _priceController.addListener(_checkForChanges);
    _durationController.addListener(_checkForChanges);
  }

  void _checkForChanges() {
    final hasChanges = _nameController.text != _initialName ||
        _descriptionController.text != _initialDescription ||
        _priceController.text != _initialPrice ||
        _durationController.text != _initialDuration;

    if (_hasChanges != hasChanges) {
      setState(() => _hasChanges = hasChanges);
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

  Future<void> _updateService() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final updatedService = Service(
        id: widget.service.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text),
        duration: int.parse(_durationController.text),
      );

      await ServiceService().updateService(updatedService);

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          message: 'Erro ao atualizar servico: $e',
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
                        child: Text("Editar Servico", style: textTheme.headlineMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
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
                          text: 'Salvar Alteracoes',
                          onPressed: _isLoading ? null : _updateService,
                          isLoading: _isLoading,
                          icon: Iconsax.tick_circle,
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
