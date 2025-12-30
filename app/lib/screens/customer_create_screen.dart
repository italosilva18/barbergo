import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/customer_model.dart';
import 'package:app/services/customer_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_text_field.dart';
import '../widgets/common/gradient_background.dart';

class CustomerCreateScreen extends StatefulWidget {
  const CustomerCreateScreen({super.key});

  @override
  State<CustomerCreateScreen> createState() => _CustomerCreateScreenState();
}

class _CustomerCreateScreenState extends State<CustomerCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _createCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final newCustomer = Customer(
        id: 0,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        notes: _notesController.text.trim(),
      );

      await CustomerService().createCustomer(newCustomer);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cliente criado com sucesso!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao criar cliente: $e'),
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
                    Text("Novo Cliente", style: textTheme.headlineMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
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
                          label: 'Nome Completo',
                          hint: 'Ex: Joao Silva',
                          prefixIcon: Iconsax.user,
                          validator: (v) => v == null || v.isEmpty ? 'Digite o nome do cliente' : null,
                        ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
                        AppSpacing.verticalGapMd,
                        AppEmailField(
                          controller: _emailController,
                          label: 'Email',
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Digite o email';
                            if (!v.contains('@')) return 'Email invalido';
                            return null;
                          },
                        ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                        AppSpacing.verticalGapMd,
                        AppTextField(
                          controller: _phoneController,
                          label: 'Telefone',
                          hint: 'Ex: (11) 99999-9999',
                          prefixIcon: Iconsax.call,
                          keyboardType: TextInputType.phone,
                        ).animate().fadeIn(duration: 400.ms, delay: 300.ms),
                        AppSpacing.verticalGapMd,
                        AppTextField(
                          controller: _notesController,
                          label: 'Observacoes',
                          hint: 'Observacoes sobre o cliente (opcional)',
                          prefixIcon: Iconsax.note_text,
                          maxLines: 3,
                        ).animate().fadeIn(duration: 400.ms, delay: 400.ms),
                        AppSpacing.verticalGapXl,
                        AppButton(
                          text: 'Criar Cliente',
                          onPressed: _isLoading ? null : _createCustomer,
                          isLoading: _isLoading,
                          icon: Iconsax.user_add,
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
