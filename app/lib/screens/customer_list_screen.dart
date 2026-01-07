import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/customer_model.dart';
import 'package:app/services/customer_service.dart';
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
import 'customer_create_screen.dart';
import 'customer_edit_screen.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});
  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final _customerService = CustomerService();
  List<Customer>? _customers;
  List<Customer>? _filteredCustomers;
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await _customerService.getCustomers();
      if (mounted) {
        setState(() {
          _customers = data;
          _filteredCustomers = _applySearch(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  List<Customer> _applySearch(List<Customer> customers) {
    if (_searchQuery.isEmpty) return customers;
    final query = _searchQuery.toLowerCase();
    return customers.where((c) =>
      c.name.toLowerCase().contains(query) ||
      c.email.toLowerCase().contains(query) ||
      c.phone.contains(query)
    ).toList();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _filteredCustomers = _applySearch(_customers ?? []);
    });
  }

  Future<void> _deleteCustomer(Customer customer) async {
    final confirm = await ConfirmDialog.showDelete(
      context: context,
      itemName: 'cliente',
      customMessage: 'Tem certeza que deseja excluir "${customer.name}"? Esta acao nao pode ser desfeita.',
    );

    if (confirm) {
      try {
        await _customerService.deleteCustomer(customer.id);

        if (mounted) {
          AppSnackbar.showSuccess(
            context,
            message: 'Cliente "${customer.name}" excluido com sucesso.',
          );
        }

        _loadCustomers();
      } catch (e) {
        if (mounted) {
          AppSnackbar.showError(
            context,
            message: 'Erro ao excluir cliente: $e',
          );
        }
      }
    }
  }

  Widget _buildAvatar(String name, String initials) {
    return Semantics(
      label: 'Avatar de $name',
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: AppSpacing.borderRadiusSm,
        ),
        child: Center(
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToCreate() async {
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const CustomerCreateScreen(),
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
      _loadCustomers();
      if (mounted) {
        AppSnackbar.showSuccess(context, message: 'Cliente criado com sucesso!');
      }
    }
  }

  Future<void> _navigateToEdit(Customer customer) async {
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            CustomerEditScreen(customer: customer),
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
      _loadCustomers();
      if (mounted) {
        AppSnackbar.showSuccess(context, message: 'Cliente atualizado com sucesso!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GradientBackground(
      child: OfflineIndicator(
        onRetry: _loadCustomers,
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
                            "Clientes",
                            style: textTheme.headlineMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Adicionar novo cliente',
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.primary, AppColors.secondary],
                              ),
                              borderRadius: AppSpacing.borderRadiusSm,
                            ),
                            child: Tooltip(
                              message: 'Adicionar cliente',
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
                      hintText: 'Buscar clientes...',
                      onChanged: _onSearchChanged,
                    ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                  ],
                ),
              ),
              AppSpacing.verticalGapSm,
              // List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadCustomers,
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

  Widget _buildContent() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: ShimmerList(itemCount: 5),
      );
    }
    if (_error != null) {
      return ErrorState(message: _error, onRetry: _loadCustomers);
    }
    if (_filteredCustomers == null || _filteredCustomers!.isEmpty) {
      if (_searchQuery.isNotEmpty) {
        return EmptyState(
          icon: Iconsax.search_normal,
          title: 'Nenhum resultado',
          description: 'Nenhum cliente encontrado para "$_searchQuery".',
        );
      }
      return NoCustomersEmpty(
        onAddPressed: _navigateToCreate,
      );
    }

    return ListView.builder(
      padding: AppSpacing.screenPadding,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _filteredCustomers!.length,
      itemBuilder: (ctx, i) {
        final cust = _filteredCustomers![i];
        return Semantics(
          label: '${cust.name}, ${cust.phone.isNotEmpty ? cust.phone : "Sem telefone"}, ${cust.email}',
          child: ListItemCard(
            title: cust.name,
            subtitle: cust.phone.isNotEmpty ? cust.phone : 'Sem telefone',
            trailing: cust.email.length > 15 ? '${cust.email.substring(0, 12)}...' : cust.email,
            leading: _buildAvatar(cust.name, cust.initials),
            onTap: () => _navigateToEdit(cust),
            onDelete: () => _deleteCustomer(cust),
          ),
        ).animate().fadeIn(duration: 400.ms, delay: Duration(milliseconds: 50 * i));
      },
    );
  }
}
