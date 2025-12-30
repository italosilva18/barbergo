import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/service_model.dart';
import 'package:app/services/service_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';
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

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.service.name);
    _descriptionController = TextEditingController(text: widget.service.description);
    _priceController = TextEditingController(text: widget.service.price.toString());
    _durationController = TextEditingController(text: widget.service.duration.toString());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Servico atualizado com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao atualizar servico: $e'),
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
                      icon: Icon(Iconsax.arrow_left, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                    ),
                    AppSpacing.horizontalGapSm,
                    Text("Editar Servico", style: textTheme.headlineMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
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
