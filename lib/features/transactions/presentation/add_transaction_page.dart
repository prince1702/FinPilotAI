import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/money_formatter.dart';
import '../../../domain/entities/category_entity.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/transaction_entity.dart';
import '../../../domain/repositories/transaction_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import 'providers/transaction_providers.dart';

enum TransactionType { expense, income }

/// Add / Edit Income or Expense screen matching Stitch "3. Add Income / Expense"
/// (Emerald Cockpit), persisted via Drift using integer paise.
class AddTransactionPage extends ConsumerStatefulWidget {
  const AddTransactionPage({
    super.key,
    this.initialType = TransactionType.expense,
    this.transactionId,
  });

  final TransactionType initialType;
  final String? transactionId;

  bool get isEditing => transactionId != null && transactionId!.isNotEmpty;

  @override
  ConsumerState<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends ConsumerState<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type = widget.initialType;
  String? _selectedCategoryId;
  String _account = 'Cash';
  TransactionStatus _status = TransactionStatus.completed;
  DateTime _occurredAt = DateTime.now();
  bool _isSaving = false;
  bool _didHydrateEdit = false;

  static const _accounts = ['Cash', 'Checking', 'Savings'];

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _hydrateForEdit(TransactionEntity tx) {
    if (_didHydrateEdit) return;
    _didHydrateEdit = true;

    _type = tx.isIncome ? TransactionType.income : TransactionType.expense;
    final rupees = tx.amountPaise ~/ 100;
    final paise = (tx.amountPaise % 100).toString().padLeft(2, '0');
    _amountController.text = '$rupees.$paise';
    _merchantController.text = tx.title;
    _noteController.text = tx.note ?? '';
    _selectedCategoryId = tx.categoryId;
    _account = _accounts.contains(tx.accountName) ? tx.accountName : _accounts.first;
    _status = tx.status;
    _occurredAt = tx.occurredAt;
  }

  void _toggleTheme() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    ref
        .read(themeModeProvider.notifier)
        .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _occurredAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _occurredAt.hour,
          _occurredAt.minute,
        );
      });
    }
  }

  Future<void> _onSave(List<CategoryEntity> categories) async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amountPaise = MoneyFormatter.parseToPaise(_amountController.text);
    if (amountPaise == null || amountPaise <= 0) return;

    final categoryId = _selectedCategoryId ??
        (categories.isNotEmpty ? categories.first.id : null);
    if (categoryId == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Please select a category.')),
        );
      return;
    }

    final entryType = _type == TransactionType.income
        ? TransactionEntryType.income
        : TransactionEntryType.expense;
    final title = _merchantController.text.trim();
    final effectiveTitle =
        title.isNotEmpty ? title : (entryType == TransactionEntryType.income ? 'Income' : 'Expense');

    setState(() => _isSaving = true);
    try {
      final controller = ref.read(transactionControllerProvider.notifier);
      if (widget.isEditing) {
        await controller.updateEntry(
          UpdateTransactionInput(
            id: widget.transactionId!,
            title: effectiveTitle,
            amountPaise: amountPaise,
            type: entryType,
            categoryId: categoryId,
            accountName: _account,
            occurredAt: _occurredAt,
            status: _status,
            note: _noteController.text,
          ),
        );
      } else {
        await controller.create(
          CreateTransactionInput(
            title: effectiveTitle,
            amountPaise: amountPaise,
            type: entryType,
            categoryId: categoryId,
            accountName: _account,
            occurredAt: _occurredAt,
            status: _status,
            note: _noteController.text,
          ),
        );
      }

      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Could not save transaction: $e')),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEditing) {
      final txAsync = ref.watch(transactionByIdProvider(widget.transactionId!));
      return txAsync.when(
        loading: () => Scaffold(
          appBar: AppBar(title: const Text('Edit transaction')),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Scaffold(
          appBar: AppBar(title: const Text('Edit transaction')),
          body: Center(
            child: Padding(
              padding: AppSpacing.screenPadding,
              child: Text('Unable to load transaction: $err'),
            ),
          ),
        ),
        data: (tx) {
          if (tx == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Edit transaction')),
              body: const Center(child: Text('Transaction not found.')),
            );
          }
          _hydrateForEdit(tx);
          return _buildFormScaffold(context);
        },
      );
    }

    return _buildFormScaffold(context);
  }

  Widget _buildFormScaffold(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final entryType = _type == TransactionType.income
        ? TransactionEntryType.income
        : TransactionEntryType.expense;
    final categoriesAsync = ref.watch(categoriesProvider(entryType));
    final categories = categoriesAsync.value ?? const <CategoryEntity>[];

    if (categories.isNotEmpty &&
        !categories.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = categories.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(widget.isEditing ? 'Edit transaction' : 'New transaction'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: _toggleTheme,
            icon: const Icon(Icons.contrast_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.md,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxl,
                ),
                children: [
                  SegmentedButton<TransactionType>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text('Expense'),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text('Income'),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _type = selection.first;
                        _selectedCategoryId = null;
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppTextField(
                    controller: _amountController,
                    label: 'Amount (INR)',
                    hint: '0.00',
                    prefixIcon: Icons.currency_rupee_rounded,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      final paise = MoneyFormatter.parseToPaise(value ?? '');
                      if (paise == null || paise <= 0) {
                        return 'Enter an amount greater than ₹0.00';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _merchantController,
                    label: _type == TransactionType.expense
                        ? 'Merchant or payee'
                        : 'Source',
                    hint: _type == TransactionType.expense
                        ? 'e.g. Grocery store'
                        : 'e.g. Employer payroll',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Category', style: theme.textTheme.labelMedium),
                  const SizedBox(height: AppSpacing.sm),
                  if (categoriesAsync.isLoading && categories.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: LinearProgressIndicator(),
                    )
                  else
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final cat in categories)
                          ChoiceChip(
                            avatar: Icon(
                              CategoryIcons.fromKey(cat.iconKey),
                              size: 16,
                            ),
                            label: Text(cat.name),
                            selected: _selectedCategoryId == cat.id,
                            selectedColor: colorScheme.primaryContainer,
                            onSelected: (_) =>
                                setState(() => _selectedCategoryId = cat.id),
                          ),
                      ],
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Account', style: theme.textTheme.labelMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final account in _accounts)
                        ChoiceChip(
                          label: Text(account),
                          selected: _account == account,
                          selectedColor: colorScheme.primaryContainer,
                          onSelected: (_) => setState(() => _account = account),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                          label: Text(DateFormatters.fullDate(_occurredAt)),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      ChoiceChip(
                        label: Text(
                          _status == TransactionStatus.pending
                              ? 'Pending'
                              : 'Completed',
                        ),
                        selected: _status == TransactionStatus.pending,
                        selectedColor: colorScheme.secondaryContainer,
                        onSelected: (isPending) {
                          setState(() {
                            _status = isPending
                                ? TransactionStatus.pending
                                : TransactionStatus.completed;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _noteController,
                    label: 'Note (optional)',
                    hint: 'Add a short note',
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton(
                    label: widget.isEditing
                        ? 'Update transaction'
                        : (_type == TransactionType.expense
                            ? 'Save expense'
                            : 'Save income'),
                    isExpanded: true,
                    isLoading: _isSaving,
                    onPressed: () => _onSave(categories),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
