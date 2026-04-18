import 'package:cloud_firestore/cloud_firestore.dart';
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
  final _db = FirebaseFirestore.instance;

  List<_User> _users = [];
  bool _loading = true;
  String _filter = 'All';
  String? _toDelete;
  String? _toDeleteRole;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _loading = true);

    final results = await Future.wait([
      _db.collection('owners').get(),
      _db.collection('customers').get(),
    ]);

    final ownerDocs    = results[0].docs;
    final customerDocs = results[1].docs;

    final users = <_User>[];

    for (final doc in ownerDocs) {
      final d = doc.data();
      users.add(_User(
        id:     doc.id,
        name:   d['fullName'] ?? 'Unknown',
        role:   'Owner',
        email:  d['email']    ?? '',
        joined: _formatDate(d['createdAt']),
      ));
    }

    for (final doc in customerDocs) {
      final d = doc.data();
      users.add(_User(
        id:     doc.id,
        name:   d['name']  ?? 'Unknown',
        role:   'Customer',
        email:  d['email'] ?? '',
        joined: _formatDate(d['createdAt']),
      ));
    }

    // sort newest first
    users.sort((a, b) => b.joined.compareTo(a.joined));

    if (mounted) setState(() { _users = users; _loading = false; });
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
    }
    return '—';
  }

  List<_User> get _filtered {
    if (_filter == 'All')      return _users;
    if (_filter == 'Owner')    return _users.where((u) => u.role == 'Owner').toList();
    if (_filter == 'Customer') return _users.where((u) => u.role == 'Customer').toList();
    return _users;
  }

  Future<void> _deleteUser(String id, String role) async {
    final col = role == 'Owner' ? 'owners' : 'customers';
    await _db.collection(col).doc(id).delete();
    setState(() {
      _users.removeWhere((u) => u.id == id);
      _toDelete = null;
      _toDeleteRole = null;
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
                  Row(
                    children: [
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
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _loadUsers,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.refresh,
                              color: AppColors.adminOrange, size: 18),
                        ),
                      ),
                    ],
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
                  final key = f == 'Customers'
                      ? 'Customer'
                      : f == 'Owners'
                          ? 'Owner'
                          : 'All';
                  final active = _filter == key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _filter = key),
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
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(12)),
              ),
              child: const Row(
                children: [
                  SizedBox(width: 60, child: _TH('USER')),
                  SizedBox(width: 68, child: _TH('ROLE')),
                  Expanded(child: _TH('EMAIL')),
                  SizedBox(width: 72, child: _TH('JOINED')),
                  SizedBox(width: 32, child: _TH('')),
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
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.adminOrange))
                    : filtered.isEmpty
                        ? const Center(
                            child: Text('No users found.',
                                style: TextStyle(
                                    color: AppColors.textGray)))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (ctx, i) =>
                                const Divider(
                                    height: 1,
                                    color: Color(0xFFF0F0F0)),
                            itemBuilder: (_, i) {
                              final u = filtered[i];
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 10),
                                child: Row(
                                  children: [
                                    // Name pill
                                    SizedBox(
                                      width: 60,
                                      child: Container(
                                        padding:
                                            const EdgeInsets
                                                .symmetric(
                                                horizontal: 8,
                                                vertical: 5),
                                        decoration: BoxDecoration(
                                          color:
                                              AppColors.adminOrange,
                                          borderRadius:
                                              BorderRadius.circular(
                                                  20),
                                        ),
                                        child: Text(
                                          u.name,
                                          textAlign:
                                              TextAlign.center,
                                          overflow:
                                              TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight:
                                                FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Role badge
                                    SizedBox(
                                      width: 68,
                                      child: _RoleBadge(u.role),
                                    ),

                                    // Email
                                    Expanded(
                                      child: Text(
                                        u.email,
                                        overflow:
                                            TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color:
                                                AppColors.textGray),
                                      ),
                                    ),

                                    // Date
                                    SizedBox(
                                      width: 72,
                                      child: Text(
                                        u.joined,
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textGray),
                                      ),
                                    ),

                                    // Actions
                                    SizedBox(
                                      width: 32,
                                      child: Row(
                                        children: [
                                          _ActionIcon(
                                            icon: Icons.delete_outline,
                                            color: AppColors.iconGray,
                                            onTap: () => setState(() {
                                              _toDelete = u.id;
                                              _toDeleteRole = u.role;
                                            }),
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
                    color: AppColors.error.withValues(alpha: 0.1),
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
                      fontSize: 13, color: AppColors.textGray),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () =>
                        _deleteUser(_toDelete!, _toDeleteRole!),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Confirm Deletion',
                        style:
                            TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      _toDelete = null;
                      _toDeleteRole = null;
                    }),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textGray,
                      side: const BorderSide(
                          color: AppColors.inputBorder),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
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
