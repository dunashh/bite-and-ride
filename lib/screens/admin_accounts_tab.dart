import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class _User {
  final String id, name, role, email, joined;
  _User({
    required this.id,
    required this.name,
    required this.role,
    required this.email,
    required this.joined,
  });
}

class AdminAccountsTab extends StatefulWidget {
  const AdminAccountsTab({super.key});

  @override
  State<AdminAccountsTab> createState() => _AdminAccountsTabState();
}

class _AdminAccountsTabState extends State<AdminAccountsTab> {
  final List<_User> _users = [
    _User(id: '1', name: 'Khaled',   role: 'Customer', email: 'khaled@t...',  joined: '2025/12/05'),
    _User(id: '2', name: 'Omar',     role: 'Owner',    email: 'omar@t...',    joined: '2025/12/05'),
    _User(id: '3', name: 'Sarah',    role: 'Customer', email: 'sarah@t...',   joined: '2025/11/03'),
    _User(id: '4', name: 'Lana',     role: 'Owner',    email: 'lana@te...',   joined: '2025/10/08'),
    _User(id: '5', name: 'Abdullah', role: 'Owner',    email: 'abdu@t...',    joined: '2025/09/20'),
    _User(id: '6', name: 'Hude',     role: 'Customer', email: 'hude@t...',    joined: '2025/12/01'),
    _User(id: '7', name: 'Rahaf',    role: 'Customer', email: 'rahaf@t...',   joined: '2026/01/10'),
  ];

  String _filter = 'All';
  String? _toDelete;

  List<_User> get _filtered {
    if (_filter == 'All') return _users;
    return _users.where((u) => u.role == _filter).toList();
  }

  void _deleteUser(String id) {
    setState(() {
      _users.removeWhere((u) => u.id == id);
      _toDelete = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Accounts Management',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.titleDark,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${filtered.length} users',
                      style: const TextStyle(
                        color: AppColors.adminOrange,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── Filter tabs ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children:
                    ['All', 'Customers', 'Owners'].map((f) {
                  // map filter label to role key
                  final key = f == 'Customers'
                      ? 'Customer'
                      : f == 'Owners'
                          ? 'Owner'
                          : 'All';
                  final active = _filter == key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _filter = key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 8),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.adminOrange
                              : Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: active
                                ? AppColors.adminOrange
                                : AppColors.inputBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (f == 'All')
                              Icon(Icons.group,
                                  size: 14,
                                  color: active
                                      ? Colors.white
                                      : AppColors.iconGray),
                            if (f == 'Customers')
                              Icon(Icons.person,
                                  size: 14,
                                  color: active
                                      ? Colors.white
                                      : AppColors.iconGray),
                            if (f == 'Owners')
                              Icon(Icons.local_shipping,
                                  size: 14,
                                  color: active
                                      ? Colors.white
                                      : AppColors.iconGray),
                            const SizedBox(width: 4),
                            Text(
                              f,
                              style: TextStyle(
                                color: active
                                    ? Colors.white
                                    : AppColors.textGray,
                                fontSize: 13,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            // ── Table header ──────────────────────────────────────
            Container(
              margin:
                  const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12)),
              ),
              child: Row(
                children: const [
                  SizedBox(width: 72, child: _TH('USER')),
                  SizedBox(width: 70, child: _TH('ROLE')),
                  Expanded(child: _TH('EMAIL')),
                  SizedBox(width: 72, child: _TH('JOINED')),
                  SizedBox(width: 52, child: _TH('ACTIONS')),
                ],
              ),
            ),

            // ── User rows ─────────────────────────────────────────
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(12)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(
                      height: 1, color: Color(0xFFF0F0F0)),
                  itemBuilder: (_, i) {
                    final u = filtered[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          // Name pill
                          SizedBox(
                            width: 72,
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.adminOrange,
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(
                                u.name,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),

                          // Role badge
                          SizedBox(
                            width: 70,
                            child: _RoleBadge(u.role),
                          ),

                          // Email
                          Expanded(
                            child: Text(
                              u.email,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textGray),
                            ),
                          ),

                          // Date
                          SizedBox(
                            width: 72,
                            child: Text(
                              u.joined,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textGray),
                            ),
                          ),

                          // Actions
                          SizedBox(
                            width: 52,
                            child: Row(
                              children: [
                                _ActionIcon(
                                  icon: Icons.edit_outlined,
                                  color: AppColors.adminOrange,
                                  onTap: () {},
                                ),
                                const SizedBox(width: 6),
                                _ActionIcon(
                                  icon: Icons.delete_outline,
                                  color: AppColors.iconGray,
                                  onTap: () => setState(
                                      () => _toDelete = u.id),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),

        // Delete confirmation
        if (_toDelete != null) _buildDeleteDialog(context),
      ],
    );
  }

  Widget _buildDeleteDialog(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.5),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.error
                        .withValues(alpha: 0.1),
                  ),
                  child: const Icon(Icons.warning_amber_rounded,
                      color: AppColors.error, size: 28),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Delete Account',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.titleDark,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'This action cannot be undone. Are you sure?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textGray),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () =>
                        _deleteUser(_toDelete!),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12)),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          vertical: 14),
                    ),
                    child: const Text('Confirm Deletion',
                        style: TextStyle(
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () =>
                        setState(() => _toDelete = null),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textGray,
                      side: const BorderSide(
                          color: AppColors.inputBorder),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(
                          vertical: 14),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Table header cell ──────────────────────────────────────────
class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.iconGray,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ── Role badge ─────────────────────────────────────────────────
class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge(this.role);

  @override
  Widget build(BuildContext context) {
    final isOwner = role == 'Owner';
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOwner
            ? const Color(0xFFFFF3E0)
            : AppColors.blueLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOwner
              ? AppColors.adminOrange.withValues(alpha: 0.5)
              : AppColors.blue.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        role,
        style: TextStyle(
          color: isOwner ? AppColors.adminOrange : AppColors.blue,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── Action icon button ─────────────────────────────────────────
class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }
}
