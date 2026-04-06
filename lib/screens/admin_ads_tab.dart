import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class _Ad {
  final String id;
  final String type, aud, title, desc, date;
  _Ad({
    required this.id,
    required this.type,
    required this.aud,
    required this.title,
    required this.desc,
    required this.date,
  });
}

class AdminAdsTab extends StatefulWidget {
  const AdminAdsTab({super.key});

  @override
  State<AdminAdsTab> createState() => _AdminAdsTabState();
}

class _AdminAdsTabState extends State<AdminAdsTab> {
  final List<_Ad> _ads = [
    _Ad(
      id: '1',
      type: 'System Update',
      aud: 'All',
      title: 'Scheduled Maintenance Notice',
      desc:
          'Our services will undergo essential maintenance on December 20th, from 2 AM to 4 AM UTC.',
      date: 'Sent: 2025/11/24',
    ),
    _Ad(
      id: '2',
      type: 'Upcoming Festival',
      aud: 'Customer',
      title: 'Riyadh Food Festival 2025',
      desc: 'Join us at the annual food festival at King Abdullah Park.',
      date: 'Sent: 2025/11/20',
    ),
    _Ad(
      id: '3',
      type: 'Upcoming Event',
      aud: 'Owner',
      title: 'Free Spot at King Fahd Stadium Event',
      desc: 'Register now to secure your food truck spot.',
      date: 'Sent: 2025/11/15',
    ),
  ];

  bool _showForm = false;
  String _fType = 'System Update';
  String _fAud  = 'All';
  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();
  final _dateCtrl  = TextEditingController();
  final _locCtrl   = TextEditingController();

  final List<String> _typeOptions = [
    'System Update',
    'Upcoming Festival',
    'Upcoming Event',
  ];
  final List<String> _audOptions = ['All', 'Customer', 'Owner'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _dateCtrl.dispose();
    _locCtrl.dispose();
    super.dispose();
  }

  void _send() {
    if (_titleCtrl.text.trim().isEmpty ||
        _descCtrl.text.trim().isEmpty) { return; }
    setState(() {
      _ads.insert(
        0,
        _Ad(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: _fType,
          aud: _fAud,
          title: _titleCtrl.text.trim(),
          desc: _descCtrl.text.trim(),
          date:
              'Sent: ${DateTime.now().toString().substring(0, 10).replaceAll('-', '/')}',
        ),
      );
      _showForm = false;
      _titleCtrl.clear();
      _descCtrl.clear();
      _dateCtrl.clear();
      _locCtrl.clear();
    });
  }

  void _remove(String id) {
    setState(() => _ads.removeWhere((a) => a.id == id));
  }

  InputDecoration _fieldDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
          color: AppColors.placeholder, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF5F5F5),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
            color: AppColors.adminOrange, width: 1.5),
      ),
    );
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'Upcoming Festival':
        return Icons.celebration_outlined;
      case 'Upcoming Event':
        return Icons.event_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Advertisements Management',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.titleDark,
                ),
              ),
              GestureDetector(
                onTap: () =>
                    setState(() => _showForm = !_showForm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.adminOrange, width: 1.5),
                  ),
                  child: Text(
                    _showForm ? 'Cancel' : '+ Create Ad',
                    style: const TextStyle(
                      color: AppColors.adminOrange,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              if (_showForm) ...[
                _buildForm(),
                const SizedBox(height: 16),
              ],
              ..._ads.map((ad) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AdCard(
                      ad: ad,
                      typeIcon: _typeIcon(ad.type),
                      onRemove: () => _remove(ad.id),
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Create Advertisement',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.titleDark,
                ),
              ),
              GestureDetector(
                onTap: () =>
                    setState(() => _showForm = false),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Cancel',
                      style: TextStyle(
                          fontSize: 13,
                          color: AppColors.titleDark)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          const Text('Notification Title:',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _fType, // ignore: deprecated_member_use
            decoration: _fieldDeco('Select type'),
            items: _typeOptions
                .map((t) =>
                    DropdownMenuItem(value: t, child: Text(t)))
                .toList(),
            onChanged: (v) =>
                setState(() => _fType = v ?? _fType),
          ),
          const SizedBox(height: 12),

          const Text('Description Title:',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark)),
          const SizedBox(height: 8),
          TextField(
            controller: _titleCtrl,
            decoration:
                _fieldDeco('Scheduled Maintenance Notice'),
          ),
          const SizedBox(height: 12),

          const Text('Description:',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark)),
          const SizedBox(height: 8),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Write description...',
              hintStyle: const TextStyle(
                  color: AppColors.placeholder, fontSize: 14),
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                    color: AppColors.adminOrange, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),

          const Text('Target Audience:',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _fAud, // ignore: deprecated_member_use
            decoration: _fieldDeco('Select audience'),
            items: _audOptions
                .map((a) =>
                    DropdownMenuItem(value: a, child: Text(a)))
                .toList(),
            onChanged: (v) =>
                setState(() => _fAud = v ?? _fAud),
          ),
          const SizedBox(height: 12),

          const Text('Event Date (optional)',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark)),
          const SizedBox(height: 8),
          TextField(
              controller: _dateCtrl,
              decoration: _fieldDeco('YYYY/MM/DD')),
          const SizedBox(height: 12),

          const Text('Location (optional)',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark)),
          const SizedBox(height: 8),
          TextField(
              controller: _locCtrl,
              decoration: _fieldDeco('...')),
          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _send,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminOrange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Text(
                'Send Advertisement',
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdCard extends StatelessWidget {
  final _Ad ad;
  final IconData typeIcon;
  final VoidCallback onRemove;

  const _AdCard({
    required this.ad,
    required this.typeIcon,
    required this.onRemove,
  });

  Color get _audBg {
    switch (ad.aud) {
      case 'Customer':
        return AppColors.blueLight;
      case 'Owner':
        return const Color(0xFFFFF3E0);
      default:
        return const Color(0xFFF0F0F0);
    }
  }

  Color get _audText {
    switch (ad.aud) {
      case 'Customer':
        return AppColors.blue;
      case 'Owner':
        return AppColors.adminOrange;
      default:
        return AppColors.textGray;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(typeIcon,
                      color: AppColors.adminOrange, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    ad.type,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.adminOrange,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: _audBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: _audText.withValues(alpha: 0.3),
                      width: 1),
                ),
                child: Text(
                  ad.aud,
                  style: TextStyle(
                    color: _audText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            ad.title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.titleDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ad.desc,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textGray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                ad.date,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.placeholder),
              ),
              GestureDetector(
                onTap: onRemove,
                child: const Row(
                  children: [
                    Icon(Icons.delete_outline,
                        size: 15, color: AppColors.error),
                    SizedBox(width: 4),
                    Text(
                      'Remove',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
