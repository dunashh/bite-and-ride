import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class OwnerManageMenuScreen extends StatefulWidget {
  const OwnerManageMenuScreen({super.key});

  @override
  State<OwnerManageMenuScreen> createState() => _OwnerManageMenuScreenState();
}

class _OwnerManageMenuScreenState extends State<OwnerManageMenuScreen> {
  final List<_MenuItem> _items = [
    _MenuItem(name: 'Taco Bowl', price: 35.00, category: 'Main', available: true),
    _MenuItem(name: 'Grilled Fish', price: 45.00, category: 'Main', available: true),
    _MenuItem(name: 'Brisket Fries', price: 30.00, category: 'Sides', available: false),
    _MenuItem(name: 'Cola', price: 10.00, category: 'Drinks', available: true),
    _MenuItem(name: 'Coconut Red Bull', price: 20.00, category: 'Drinks', available: true),
  ];

  void _showAddDialog() {
    _showItemDialog(null);
  }

  void _showEditDialog(_MenuItem item) {
    _showItemDialog(item);
  }

  void _showItemDialog(_MenuItem? existing) {
    final nameCtrl =
        TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.price.toStringAsFixed(2) : '');
    final categoryCtrl =
        TextEditingController(text: existing?.category ?? '');
    bool available = existing?.available ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null ? 'Add Item' : 'Edit Item',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.titleDark,
                  ),
                ),
                const SizedBox(height: 16),
                _dialogField('Item Name', nameCtrl),
                const SizedBox(height: 12),
                _dialogField('Price (SAR)', priceCtrl,
                    inputType: TextInputType.number),
                const SizedBox(height: 12),
                _dialogField('Category', categoryCtrl),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Available',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.titleDark)),
                    Switch(
                      value: available,
                      onChanged: (v) =>
                          setDialogState(() => available = v),
                      activeThumbColor: AppColors.sageDark,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel',
                          style: TextStyle(color: AppColors.textGray)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        final price =
                            double.tryParse(priceCtrl.text) ?? 0;
                        final category = categoryCtrl.text.trim();
                        if (name.isEmpty) return;
                        setState(() {
                          if (existing == null) {
                            _items.add(_MenuItem(
                              name: name,
                              price: price,
                              category: category,
                              available: available,
                            ));
                          } else {
                            final idx = _items.indexOf(existing);
                            _items[idx] = _MenuItem(
                              name: name,
                              price: price,
                              category: category,
                              available: available,
                            );
                          }
                        });
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.sageDark,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(existing == null ? 'Add' : 'Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dialogField(String hint, TextEditingController ctrl,
      {TextInputType inputType = TextInputType.text}) {
    return TextField(
      controller: ctrl,
      keyboardType: inputType,
      style: const TextStyle(fontSize: 14, color: AppColors.titleDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            const TextStyle(color: AppColors.placeholder, fontSize: 14),
        filled: true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.sageDark, width: 1.5),
        ),
      ),
    );
  }

  void _deleteItem(_MenuItem item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Item',
            style: TextStyle(
                fontWeight: FontWeight.w700, color: AppColors.titleDark)),
        content: Text('Remove "${item.name}" from the menu?',
            style: const TextStyle(color: AppColors.textGray)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textGray)),
          ),
          TextButton(
            onPressed: () {
              setState(() => _items.remove(item));
              Navigator.pop(ctx);
            },
            child: const Text('Delete',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Manage Menu',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: _showAddDialog,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.sageDark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, color: AppColors.white, size: 16),
                    SizedBox(width: 4),
                    Text(
                      'Add Item',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _items.isEmpty
          ? const Center(
              child: Text(
                'No menu items yet.\nTap "Add Item" to get started.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textGray, fontSize: 15),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _MenuItemCard(
                item: _items[i],
                onEdit: () => _showEditDialog(_items[i]),
                onDelete: () => _deleteItem(_items[i]),
                onToggle: (v) => setState(() => _items[i].available = v),
              ),
            ),
    );
  }
}

// ── Menu item card ─────────────────────────────────────────────────────────────

class _MenuItemCard extends StatelessWidget {
  final _MenuItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;

  const _MenuItemCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Category chip
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.sageDark.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.fastfood_outlined,
                color: AppColors.sageDark, size: 22),
          ),
          const SizedBox(width: 12),

          // Name + category
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      item.category,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textGray),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'SAR ${item.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.sageDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Toggle availability
          Switch(
            value: item.available,
            onChanged: onToggle,
            activeThumbColor: AppColors.sageDark,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),

          // Edit
          IconButton(
            icon: const Icon(Icons.edit_outlined,
                color: AppColors.sageDark, size: 20),
            onPressed: onEdit,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),

          // Delete
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: Colors.red, size: 20),
            onPressed: onDelete,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

// ── Data model ─────────────────────────────────────────────────────────────────

class _MenuItem {
  String name;
  double price;
  String category;
  bool available;

  _MenuItem({
    required this.name,
    required this.price,
    required this.category,
    required this.available,
  });
}
