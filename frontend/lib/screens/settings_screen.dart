import 'package:flutter/material.dart';

import '../state/expense_controller.dart';
import '../theme/app_theme.dart';
import '../utils/icon_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final ExpenseController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlController;
  bool _checking = false;
  bool? _lastHealthResult;

  static const List<String> _currencies = ['\$', '₹', '€', '£'];

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.controller.api.baseUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _saveAndTestUrl() async {
    final newUrl = _urlController.text.trim();
    if (newUrl.isEmpty) return;
    setState(() {
      _checking = true;
      _lastHealthResult = null;
    });
    await widget.controller.updateBaseUrl(newUrl);
    final ok = await widget.controller.testConnection();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _lastHealthResult = ok;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Connected to backend successfully!' : 'Could not reach backend.'),
      ),
    );
  }

  Future<void> _showAddCategoryDialog() async {
    final nameController = TextEditingController();
    String type = 'expense';
    String selectedIcon = IconHelper.availableIcons.first;
    String selectedColor = IconHelper.presetColors.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Category name'),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('Expense')),
                    ButtonSegment(value: 'income', label: Text('Income')),
                  ],
                  selected: {type},
                  onSelectionChanged: (sel) => setState(() => type = sel.first),
                ),
                const SizedBox(height: 12),
                const Text('Color', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: IconHelper.presetColors.map((hex) {
                    final isSelected = selectedColor == hex;
                    return InkWell(
                      onTap: () => setState(() => selectedColor = hex),
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: IconHelper.parseColor(hex),
                          shape: BoxShape.circle,
                          border: isSelected ? Border.all(color: Colors.white, width: 2.5) : null,
                          boxShadow: isSelected
                              ? [BoxShadow(color: Colors.black.withAlpha(80), blurRadius: 4)]
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('Icon', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: IconHelper.availableIcons.map((iconKey) {
                    final isSelected = selectedIcon == iconKey;
                    return IconButton.filledTonal(
                      isSelected: isSelected,
                      onPressed: () => setState(() => selectedIcon = iconKey),
                      icon: Icon(IconHelper.fromKey(iconKey), size: 18),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                try {
                  await widget.controller.createCategory(
                    name: name,
                    type: type,
                    icon: selectedIcon,
                    color: selectedColor,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } catch (err) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(err.toString())));
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Settings',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.panelDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Python Backend Connection',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Use http://10.0.2.2:8000 on Android emulator or http://127.0.0.1:8000 on desktop/web.',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _urlController,
                        decoration: InputDecoration(
                          labelText: 'API Base URL',
                          suffixIcon: _lastHealthResult == null
                              ? null
                              : Icon(
                                  _lastHealthResult! ? Icons.check_circle_rounded : Icons.error_rounded,
                                  color: _lastHealthResult! ? AppTheme.incomeGreen : AppTheme.expenseRed,
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _checking ? null : _saveAndTestUrl,
                            icon: _checking
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.sync_rounded, size: 18),
                            label: const Text('Save & Test'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              try {
                                final msg = await ctrl.loadDemoData(force: false);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(content: Text(msg)));
                                }
                              } catch (err) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(content: Text(err.toString())));
                                }
                              }
                            },
                            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                            label: const Text('Load Demo Data'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.panelDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Preferences',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(value: ThemeMode.system, label: Text('System')),
                          ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                          ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                        ],
                        selected: {ctrl.themeMode},
                        onSelectionChanged: (sel) => ctrl.setThemeMode(sel.first),
                      ),
                      const SizedBox(height: 16),
                      const Text('Currency Symbol', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _currencies
                            .map(
                              (symbol) => ChoiceChip(
                                label: Text(symbol, style: const TextStyle(fontSize: 16)),
                                selected: ctrl.currencySymbol == symbol,
                                onSelected: (_) => ctrl.setCurrencySymbol(symbol),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.panelDecoration(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Categories',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          TextButton.icon(
                            onPressed: _showAddCategoryDialog,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ctrl.categories.map((cat) {
                          final color = IconHelper.parseColor(cat.color);
                          return Chip(
                            avatar: Icon(IconHelper.fromKey(cat.icon), size: 16, color: color),
                            label: Text('${cat.name} (${cat.type})'),
                            onDeleted: () async {
                              try {
                                await ctrl.deleteCategory(cat.id);
                              } catch (err) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(content: Text(err.toString())));
                                }
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
