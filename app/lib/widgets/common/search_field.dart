import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../utils/debouncer.dart';

/// A search text field with built-in debouncing
class SearchField extends StatefulWidget {
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final int debounceMs;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool enabled;
  final String? initialValue;

  const SearchField({
    super.key,
    this.hintText = 'Buscar...',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.debounceMs = 500,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.enabled = true,
    this.initialValue,
  });

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late TextEditingController _controller;
  late Debouncer _debouncer;
  bool _hasText = false;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _debouncer = Debouncer(milliseconds: widget.debounceMs);

    if (widget.initialValue != null) {
      _controller.text = widget.initialValue!;
      _hasText = widget.initialValue!.isNotEmpty;
    }

    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _debouncer.dispose();
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _controller.text.isNotEmpty;
    if (_hasText != hasText) {
      setState(() => _hasText = hasText);
    }

    if (widget.onChanged != null) {
      setState(() => _isSearching = true);
      _debouncer.run(() {
        if (mounted) {
          setState(() => _isSearching = false);
          widget.onChanged!(_controller.text);
        }
      });
    }
  }

  void _clearSearch() {
    _controller.clear();
    widget.onClear?.call();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      label: widget.hintText ?? 'Campo de busca',
      textField: true,
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurfaceVariant
              : AppColors.lightSurfaceVariant,
          borderRadius: AppSpacing.borderRadiusMd,
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: _isSearching
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : Icon(
                      Iconsax.search_normal,
                      color: isDark
                          ? AppColors.iconDark
                          : AppColors.iconLight,
                      size: 20,
                      semanticLabel: 'Buscar',
                    ),
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: widget.focusNode,
                autofocus: widget.autofocus,
                enabled: widget.enabled,
                style: TextStyle(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                ),
                onSubmitted: widget.onSubmitted,
                textInputAction: TextInputAction.search,
              ),
            ),
            if (_hasText)
              Tooltip(
                message: 'Limpar busca',
                child: IconButton(
                  onPressed: _clearSearch,
                  icon: Icon(
                    Iconsax.close_circle,
                    color: isDark
                        ? AppColors.iconDark
                        : AppColors.iconLight,
                    size: 20,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A collapsible search field for app bars
class CollapsibleSearchField extends StatefulWidget {
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int debounceMs;

  const CollapsibleSearchField({
    super.key,
    this.hintText = 'Buscar...',
    this.onChanged,
    this.onSubmitted,
    this.debounceMs = 500,
  });

  @override
  State<CollapsibleSearchField> createState() => _CollapsibleSearchFieldState();
}

class _CollapsibleSearchFieldState extends State<CollapsibleSearchField>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late Debouncer _debouncer;

  @override
  void initState() {
    super.initState();
    _debouncer = Debouncer(milliseconds: widget.debounceMs);
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    if (widget.onChanged != null) {
      _debouncer.run(() {
        widget.onChanged!(_controller.text);
      });
    }
  }

  void _toggleSearch() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _focusNode.requestFocus();
      } else {
        _controller.clear();
        widget.onChanged?.call('');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: AppSpacing.durationMedium,
      curve: Curves.easeInOut,
      width: _isExpanded ? 200 : 40,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: _isExpanded ? 'Fechar busca' : 'Abrir busca',
            child: IconButton(
              onPressed: _toggleSearch,
              icon: Icon(
                _isExpanded ? Iconsax.close_circle : Iconsax.search_normal,
                color: AppColors.primary,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ),
          if (_isExpanded)
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: TextStyle(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.textTertiaryDark
                        : AppColors.textTertiaryLight,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: widget.onSubmitted,
                textInputAction: TextInputAction.search,
              ),
            ),
        ],
      ),
    );
  }
}
