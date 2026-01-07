import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/models/service_model.dart';
import 'package:app/services/service_service.dart';
import 'package:app/services/cache_service.dart';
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
import 'service_create_screen.dart';
import 'service_edit_screen.dart';

class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({super.key});
  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  final _serviceService = ServiceService();
  final _cacheService = CacheService();
  List<Service>? _services;
  List<Service>? _filteredServices;
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  bool _isFromCache = false;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices({bool forceRefresh = false}) async {
    setState(() { _isLoading = true; _error = null; });

    try {
      // Try to load from cache first (for faster initial load)
      if (!forceRefresh) {
        final cachedServices = await _cacheService.getCachedServices();
        final isCacheValid = await _cacheService.isServicesCacheValid();

        if (cachedServices != null && cachedServices.isNotEmpty) {
          if (mounted) {
            setState(() {
              _services = cachedServices;
              _filteredServices = _applySearch(cachedServices);
              _isLoading = false;
              _isFromCache = true;
            });
          }

          // If cache is valid, we can skip the network request
          if (isCacheValid) return;
        }
      }

      // Fetch fresh data from API
      final data = await _serviceService.getServices();

      // Cache the fresh data
      await _cacheService.cacheServices(data);
      await _cacheService.updateLastSyncTime();

      if (mounted) {
        setState(() {
          _services = data;
          _filteredServices = _applySearch(data);
          _isLoading = false;
          _isFromCache = false;
        });
      }
    } catch (e) {
      // If network fails, try to use cached data
      final cachedServices = await _cacheService.getCachedServices();
      if (cachedServices != null && cachedServices.isNotEmpty) {
        if (mounted) {
          setState(() {
            _services = cachedServices;
            _filteredServices = _applySearch(cachedServices);
            _isLoading = false;
            _isFromCache = true;
          });
          AppSnackbar.showWarning(
            context,
            message: 'Usando dados em cache. Verifique sua conexao.',
          );
        }
      } else {
        if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
      }
    }
  }

  List<Service> _applySearch(List<Service> services) {
    if (_searchQuery.isEmpty) return services;
    final query = _searchQuery.toLowerCase();
    return services.where((s) =>
      s.name.toLowerCase().contains(query) ||
      s.description.toLowerCase().contains(query)
    ).toList();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _filteredServices = _applySearch(_services ?? []);
    });
  }

  Future<void> _deleteService(Service service) async {
    final confirm = await ConfirmDialog.showDelete(
      context: context,
      itemName: 'servico',
      customMessage: 'Tem certeza que deseja excluir "${service.name}"? Esta acao nao pode ser desfeita.',
    );

    if (confirm) {
      try {
        await _serviceService.deleteService(service.id);

        if (mounted) {
          AppSnackbar.showSuccess(
            context,
            message: 'Servico "${service.name}" excluido com sucesso.',
          );
        }

        _loadServices(forceRefresh: true);
      } catch (e) {
        if (mounted) {
          AppSnackbar.showError(
            context,
            message: 'Erro ao excluir servico: $e',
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
            const ServiceCreateScreen(),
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
      _loadServices(forceRefresh: true);
      if (mounted) {
        AppSnackbar.showSuccess(context, message: 'Servico criado com sucesso!');
      }
    }
  }

  Future<void> _navigateToEdit(Service service) async {
    final result = await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            ServiceEditScreen(service: service),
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
      _loadServices(forceRefresh: true);
      if (mounted) {
        AppSnackbar.showSuccess(context, message: 'Servico atualizado com sucesso!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GradientBackground(
      child: OfflineIndicator(
        onRetry: () => _loadServices(forceRefresh: true),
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
                            "Servicos",
                            style: textTheme.headlineMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            if (_isFromCache)
                              Tooltip(
                                message: 'Dados em cache',
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  margin: const EdgeInsets.only(right: AppSpacing.sm),
                                  decoration: BoxDecoration(
                                    color: AppColors.warning.withValues(alpha: 0.2),
                                    borderRadius: AppSpacing.borderRadiusFull,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Iconsax.archive,
                                        size: 12,
                                        color: AppColors.warning,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Cache',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppColors.warning,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            Semantics(
                              button: true,
                              label: 'Adicionar novo servico',
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [AppColors.primary, AppColors.secondary],
                                  ),
                                  borderRadius: AppSpacing.borderRadiusSm,
                                ),
                                child: Tooltip(
                                  message: 'Adicionar servico',
                                  child: IconButton(
                                    icon: const Icon(Iconsax.add, color: Colors.white),
                                    onPressed: _navigateToCreate,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ).animate().fadeIn(duration: 600.ms),
                    AppSpacing.verticalGapMd,
                    // Search field
                    SearchField(
                      hintText: 'Buscar servicos...',
                      onChanged: _onSearchChanged,
                    ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                  ],
                ),
              ),
              AppSpacing.verticalGapSm,
              // List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _loadServices(forceRefresh: true),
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
    if (_isLoading && _services == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: ShimmerList(itemCount: 5),
      );
    }
    if (_error != null) {
      return ErrorState(message: _error, onRetry: _loadServices);
    }
    if (_filteredServices == null || _filteredServices!.isEmpty) {
      if (_searchQuery.isNotEmpty) {
        return EmptyState(
          icon: Iconsax.search_normal,
          title: 'Nenhum resultado',
          description: 'Nenhum servico encontrado para "$_searchQuery".',
        );
      }
      return NoServicesEmpty(
        onAddPressed: _navigateToCreate,
      );
    }

    return ListView.builder(
      padding: AppSpacing.screenPadding,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _filteredServices!.length,
      itemBuilder: (ctx, i) {
        final svc = _filteredServices![i];
        return Semantics(
          label: '${svc.name}, ${svc.formattedPrice}, ${svc.formattedDuration}',
          child: ListItemCard(
            title: svc.name,
            subtitle: svc.formattedDuration,
            trailing: svc.formattedPrice,
            leadingIcon: Iconsax.scissor,
            onTap: () => _navigateToEdit(svc),
            onDelete: () => _deleteService(svc),
          ),
        ).animate().fadeIn(duration: 400.ms, delay: Duration(milliseconds: 50 * i));
      },
    );
  }
}
