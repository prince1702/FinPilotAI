import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_paths.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/transaction_list_tile.dart';
import 'providers/transaction_providers.dart';

enum _TransactionFilter {
  all('All'),
  income('Income'),
  expense('Expense'),
  pending('Pending');

  const _TransactionFilter(this.label);
  final String label;
}

/// Transactions screen matching Stitch "2. Transactions & Details"
/// (Emerald Cockpit), backed by live Drift SQLite streams and integer paise.
class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  final _searchController = TextEditingController();
  _TransactionFilter _selectedFilter = _TransactionFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleTheme() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    ref
        .read(themeModeProvider.notifier)
        .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _selectedFilter = _TransactionFilter.all;
    });
  }

  List<TransactionEntity> _applyFilters(List<TransactionEntity> items) {
    final query = _searchController.text.trim().toLowerCase();

    return items.where((tx) {
      final matchesFilter = switch (_selectedFilter) {
        _TransactionFilter.all => true,
        _TransactionFilter.income => tx.isIncome,
        _TransactionFilter.expense => !tx.isIncome,
        _TransactionFilter.pending => tx.status == TransactionStatus.pending,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;

      final formatted = MoneyFormatter.formatPaise(tx.amountPaise).toLowerCase();
      return tx.title.toLowerCase().contains(query) ||
          tx.categoryName.toLowerCase().contains(query) ||
          tx.accountName.toLowerCase().contains(query) ||
          formatted.contains(query);
    }).toList();
  }

  Future<void> _showDetailsSheet(TransactionEntity tx) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusHero),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            0,
            AppSpacing.pageHorizontal,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transaction details',
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          tx.title,
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    MoneyFormatter.formatPaise(
                      tx.isIncome ? tx.amountPaise : -tx.amountPaise,
                      showPlusSign: true,
                    ),
                    style: AppTextStyles.tabular(
                      theme.textTheme.titleLarge!.copyWith(
                        color: tx.isIncome
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _DetailCell(label: 'Category', value: tx.categoryName),
                  ),
                  Expanded(
                    child: _DetailCell(label: 'Account', value: tx.accountName),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _DetailCell(
                      label: 'Date',
                      value: DateFormatters.fullDate(tx.occurredAt),
                    ),
                  ),
                  Expanded(
                    child: _DetailCell(
                      label: 'Status',
                      value: tx.status == TransactionStatus.pending
                          ? 'Pending'
                          : 'Completed',
                      valueColor: tx.status == TransactionStatus.pending
                          ? colorScheme.secondary
                          : colorScheme.primary,
                    ),
                  ),
                ],
              ),
              if (tx.note != null && tx.note!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _DetailCell(label: 'Note', value: tx.note!),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Delete',
                      variant: AppButtonVariant.secondary,
                      icon: Icons.delete_outline_rounded,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _confirmDelete(tx);
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppButton(
                      label: 'Edit',
                      icon: Icons.edit_outlined,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        context.push('${RoutePaths.addTransaction}?id=${tx.id}');
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(TransactionEntity tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text('Remove "${tx.title}" from your transactions?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(transactionControllerProvider.notifier).delete(tx.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final transactionsAsync = ref.watch(transactionsStreamProvider);
    final summary = ref.watch(transactionSummaryProvider);
    final hasActiveFilter = _selectedFilter != _TransactionFilter.all ||
        _searchController.text.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.lg,
                AppSpacing.pageHorizontal,
                AppSpacing.xxl,
              ),
              children: [
                _TransactionsHeader(
                  onToggleTheme: _toggleTheme,
                  onAddTap: () => context.push(RoutePaths.addTransaction),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _searchController,
                  hint: 'Search merchant, category, or amount',
                  prefixIcon: Icons.search_rounded,
                  textInputAction: TextInputAction.search,
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () => setState(_searchController.clear),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in _TransactionFilter.values) ...[
                        _FilterPill(
                          label: filter.label,
                          selected: _selectedFilter == filter,
                          onTap: () =>
                              setState(() => _selectedFilter = filter),
                        ),
                        if (filter != _TransactionFilter.values.last)
                          const SizedBox(width: AppSpacing.xs + 2),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _SummaryStrip(summary: summary),
                const SizedBox(height: AppSpacing.lg),
                transactionsAsync.when(
                  loading: () => const AppCard(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unable to load transactions',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text('$error', style: theme.textTheme.bodyMedium),
                        const SizedBox(height: AppSpacing.md),
                        AppButton(
                          label: 'Retry',
                          variant: AppButtonVariant.secondary,
                          onPressed: () =>
                              ref.invalidate(transactionsStreamProvider),
                        ),
                      ],
                    ),
                  ),
                  data: (allItems) {
                    final filtered = _applyFilters(allItems);
                    if (filtered.isEmpty) {
                      return AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.xxl,
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.receipt_long_outlined,
                                size: 24,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              hasActiveFilter
                                  ? 'No matching transactions'
                                  : 'No transactions yet',
                              style: theme.textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              hasActiveFilter
                                  ? 'Try clearing your search or filter to see all entries.'
                                  : 'Income, expenses, and scanned receipts will appear here once added.',
                              style: theme.textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppButton(
                              label: hasActiveFilter
                                  ? 'Reset filters'
                                  : 'Add transaction',
                              variant: hasActiveFilter
                                  ? AppButtonVariant.secondary
                                  : AppButtonVariant.primary,
                              onPressed: hasActiveFilter
                                  ? _resetFilters
                                  : () =>
                                      context.push(RoutePaths.addTransaction),
                            ),
                          ],
                        ),
                      );
                    }

                    final grouped = <String, List<TransactionEntity>>{};
                    for (final tx in filtered) {
                      final label = DateFormatters.dayGroupLabel(tx.occurredAt);
                      grouped.putIfAbsent(label, () => []).add(tx);
                    }

                    return Column(
                      children: [
                        for (final entry in grouped.entries) ...[
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.key,
                                  style: theme.textTheme.labelMedium,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                for (var i = 0; i < entry.value.length; i++) ...[
                                  TransactionListTile(
                                    icon: CategoryIcons.fromKey(
                                      entry.value[i].categoryIconKey,
                                    ),
                                    title: entry.value[i].title,
                                    subtitle:
                                        '${entry.value[i].categoryName} · ${entry.value[i].accountName}',
                                    amount: MoneyFormatter.formatPaise(
                                      entry.value[i].isIncome
                                          ? entry.value[i].amountPaise
                                          : -entry.value[i].amountPaise,
                                      showPlusSign: true,
                                    ),
                                    isIncome: entry.value[i].isIncome,
                                    onTap: () =>
                                        _showDetailsSheet(entry.value[i]),
                                  ),
                                  if (i < entry.value.length - 1)
                                    const Divider(height: 1),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailCell extends StatelessWidget {
  const _DetailCell({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            color: valueColor ?? theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _TransactionsHeader extends StatelessWidget {
  const _TransactionsHeader({
    required this.onToggleTheme,
    required this.onAddTap,
  });

  final VoidCallback onToggleTheme;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Transactions', style: theme.textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.xxs),
              Text('All accounts', style: theme.textTheme.labelSmall),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Toggle theme',
          onPressed: onToggleTheme,
          style: IconButton.styleFrom(
            fixedSize: const Size(40, 40),
            backgroundColor: colorScheme.surfaceContainerLowest,
            foregroundColor: colorScheme.onSurfaceVariant,
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          icon: const Icon(Icons.contrast_rounded, size: AppSpacing.iconMd),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton(
          tooltip: 'Add transaction',
          onPressed: onAddTap,
          style: IconButton.styleFrom(
            fixedSize: const Size(40, 40),
            backgroundColor: colorScheme.surfaceContainerLowest,
            foregroundColor: colorScheme.onSurfaceVariant,
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          icon: const Icon(Icons.add_rounded, size: AppSpacing.iconMd),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainerLowest,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? colorScheme.primaryContainer
              : colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + 2,
            vertical: AppSpacing.xs + 3,
          ),
          child: Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.summary});

  final TransactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Inflow', style: theme.textTheme.labelSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  MoneyFormatter.formatPaise(
                    summary.inflowPaise,
                    showPlusSign: true,
                  ),
                  style: AppTextStyles.tabular(
                    theme.textTheme.titleMedium!.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Outflow', style: theme.textTheme.labelSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  MoneyFormatter.formatPaise(
                    summary.outflowPaise == 0 ? 0 : -summary.outflowPaise,
                  ),
                  style: AppTextStyles.tabular(theme.textTheme.titleMedium!),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
