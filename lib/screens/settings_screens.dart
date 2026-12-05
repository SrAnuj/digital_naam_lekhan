import 'package:flutter/material.dart';
import '../core/services/app_services.dart';
import '../core/services/notification_service.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import '../features/family/data/family_repository.dart';
import '../features/home/data/user_sankalp_repository.dart';
import 'package:share_plus/share_plus.dart';

// ───────────────────────── 17. NOTIFICATION SETTINGS ─────────────────────────

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  int _sel = 0;
  TimeOfDay _custom = const TimeOfDay(hour: 21, minute: 0);

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSavedReminder();
  }

  Future<void> _loadSavedReminder() async {
    try {
      final response = await AppServices.api.dio.get('/reminders');
      final responseData = response.data;

      if (responseData is Map && responseData['success'] == true) {
        final data = responseData['data'];

        if (data is List && data.isNotEmpty && data.first is Map) {
          final reminder = data.first as Map;
          final reminderTime = reminder['reminder_time']?.toString();

          if (reminderTime != null && reminderTime.contains(':')) {
            final parts = reminderTime.split(':');
            final hour = int.tryParse(parts[0]);
            final minute = int.tryParse(parts[1]);

            if (hour != null &&
                minute != null &&
                hour >= 0 &&
                hour <= 23 &&
                minute >= 0 &&
                minute <= 59) {
              if (!mounted) return;

              setState(() {
                _setSelectedTime(hour, minute);
                _isLoading = false;
              });

              return;
            }
          }
        }
      }

      await _loadLocalReminder();
    } catch (e) {
      await _loadLocalReminder();
    }
  }

  Future<void> _loadLocalReminder() async {
    try {
      final saved = await NotificationService.instance.getSavedReminder();

      if (!mounted) return;

      setState(() {
        _sel = saved['selection'] as int? ?? 0;
        _custom = TimeOfDay(
          hour: saved['hour'] as int? ?? 21,
          minute: saved['minute'] as int? ?? 0,
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _setSelectedTime(int hour, int minute) {
    if (hour == 7 && minute == 0) {
      _sel = 0;
    } else if (hour == 12 && minute == 0) {
      _sel = 1;
    } else if (hour == 19 && minute == 0) {
      _sel = 2;
    } else {
      _sel = 3;
      _custom = TimeOfDay(hour: hour, minute: minute);
    }
  }

  Future<void> _saveReminder() async {
    if (_isSaving || _isLoading) return;

    setState(() => _isSaving = true);

    int hour;
    int minute;

    switch (_sel) {
      case 0:
        hour = 7;
        minute = 0;
        break;
      case 1:
        hour = 12;
        minute = 0;
        break;
      case 2:
        hour = 19;
        minute = 0;
        break;
      case 3:
        hour = _custom.hour;
        minute = _custom.minute;
        break;
      default:
        hour = 7;
        minute = 0;
    }

    try {
      final reminderTime = '${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')}';

      final response = await AppServices.api.dio.put(
        '/reminders',
        data: {
          'reminder_time': reminderTime,
          'timezone': 'Asia/Kolkata',
          'is_enabled': true,
        },
      );

      final responseData = response.data;

      if (responseData is! Map || responseData['success'] != true) {
        throw Exception('Unexpected reminder API response.');
      }

      final localSuccess =
          await NotificationService.instance.saveDailyReminder(
        selection: _sel,
        hour: hour,
        minute: minute,
      );

      if (!mounted) return;

      if (localSuccess) {
        showDemoSnack(context, 'Daily reminder saved 🙏');
        Navigator.maybePop(context);
      } else {
        showDemoSnack(
          context,
          'Reminder saved on server, but notifications are not allowed on this device. Please enable notification permission.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      showDemoSnack(
        context,
        'Unable to save reminder. Please check your internet connection and try again.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DevScaffold(
      title: 'Daily Reminder',
      subtitle: 'दैनिक समय',
      bottom: PrimaryButton(
        label: _isSaving ? 'Saving...' : 'Save Reminder',
        onTap: _isSaving || _isLoading ? () {} : _saveReminder,
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.goldLight.o(0.35),
            ),
            child: Icon(
              Icons.notifications_active_rounded,
              size: 44,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'A gentle reminder to write your Naam each day.',
            textAlign: TextAlign.center,
            style: AppText.body(12.5, c: AppColors.muted),
          ),
          const SizedBox(height: 22),
          SelectTile(
            label: 'Morning – 7:00 AM',
            selected: _sel == 0,
            onTap: () => setState(() => _sel = 0),
          ),
          SelectTile(
            label: 'Afternoon – 12:00 PM',
            selected: _sel == 1,
            onTap: () => setState(() => _sel = 1),
          ),
          SelectTile(
            label: 'Evening – 7:00 PM',
            selected: _sel == 2,
            onTap: () => setState(() => _sel = 2),
          ),
          SelectTile(
            label: 'Custom Time',
            trailing: _sel == 3 ? _custom.format(context) : null,
            selected: _sel == 3,
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: _custom,
              );

              if (time != null && mounted) {
                setState(() {
                  _sel = 3;
                  _custom = time;
                });
              }
            },
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── 23. PROFILE / SETTINGS ─────────────────────────

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final profile = await AppServices.auth.fetchProfile();

      if (!mounted) return;

      final name = profile['name']?.toString().trim() ?? '';

      setState(() {
        _profile = profile;
        _isLoading = false;
      });

      if (name.isNotEmpty) {
        AppState.name = name;
        await AppServices.session.setUserName(name);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = 'Unable to load profile. Please try again.';
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await AppServices.auth.logout();
    } catch (_) {}

    await AppServices.session.clearUser();
    AppState.name = 'Devotee';

    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/account',
        (r) => false,
      );
    }
  }

  Widget _row(
    BuildContext context,
    IconData icon,
    String label, {
    String? value,
    String? route,
    bool danger = false,
  }) {
    return InkWell(
      onTap: () {
        if (route == '/account') {
          _logout(context);
        } else if (route != null) {
          Navigator.pushNamed(context, route);
        } else {
          showDemoSnack(context, '$label – coming soon');
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(
              icon,
              size: 21,
              color: danger ? Colors.red.shade700 : AppColors.maroon,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: AppText.body(
                  14,
                  c: danger ? Colors.red.shade700 : AppColors.ink,
                  w: FontWeight.w500,
                ),
              ),
            ),
            if (value != null)
              Text(value, style: AppText.body(12.5, c: AppColors.muted)),
            if (!danger)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  Widget _profileAvatar(String name, String? avatarUrl) {
    final hasAvatar = avatarUrl != null && avatarUrl.trim().isNotEmpty;

    return Container(
      width: 84,
      height: 84,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.goldLight, AppColors.gold],
        ),
        border: Border.all(color: AppColors.maroon, width: 2),
      ),
      child: ClipOval(
        child: hasAvatar
            ? Image.network(
                avatarUrl,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Center(
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'D',
                      style: AppText.display(38, c: AppColors.maroon),
                    ),
                  );
                },
              )
            : Center(
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'D',
                  style: AppText.display(38, c: AppColors.maroon),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const div = Divider(height: 1, color: AppColors.line);

    final name = _profile?['name']?.toString().trim().isNotEmpty == true
        ? _profile!['name'].toString().trim()
        : 'Devotee';

    final email = _profile?['email']?.toString() ?? '';
    final phone = _profile?['phone']?.toString() ?? '';
    final avatar = _profile?['avatar']?.toString();
    final language = AppServices.session.language == 'hi' ? 'Hindi' : 'English';

    return DevScaffold(
      title: 'Profile',
      showBack: false,
      navIndex: 4,
      body: Column(
        children: [
          const SizedBox(height: 4),
          _profileAvatar(name, avatar),
          const SizedBox(height: 10),
          Text(name, style: AppText.display(22)),
          Text(
            email.isNotEmpty ? email : 'Email not added',
            style: AppText.body(12.5, c: AppColors.muted),
          ),
          if (phone.isNotEmpty)
            Text(phone, style: AppText.body(12, c: AppColors.muted)),
          if (_isLoading) ...[
            const SizedBox(height: 8),
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: AppText.body(12, c: Colors.red),
              textAlign: TextAlign.center,
            ),
            TextButton(onPressed: _loadProfile, child: const Text('Retry')),
          ],
          const SizedBox(height: 12),
          InkWell(
            onTap: () {
              Navigator.pushNamed(context, '/profile-update').then((_) {
                if (mounted) _loadProfile();
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.goldLight.o(0.25),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.maroon,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Edit Profile',
                    style: AppText.body(
                      13,
                      c: AppColors.maroon,
                      w: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.maroon,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          DevCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _row(context, Icons.auto_stories_rounded, 'My Sankalps',
                    route: '/my-sankalps'),
                div,
                _row(context, Icons.shopping_bag_outlined, 'My Purchases',
                    route: '/purchases'),
                div,
                _row(context, Icons.notifications_none_rounded, 'Notifications',
                    route: '/notifications'),
                div,
                _row(context, Icons.language_rounded, 'Language',
                    value: language),
                div,
                _row(context, Icons.workspace_premium_rounded, 'PRO Membership',
                    route: '/pro'),
                div,
                _row(context, Icons.family_restroom_rounded, 'Family Sankalp',
                    route: '/family'),
                div,
                _row(context, Icons.help_outline_rounded, 'Help & Support',
                    route: '/help-support'),
                div,
                _row(context, Icons.privacy_tip_outlined, 'Terms & Privacy',
                    route: '/terms-conditions'),
                div,
                _row(context, Icons.info_outline_rounded, 'About',
                    route: '/about'),
                div,
                _row(context, Icons.logout_rounded, 'Logout',
                    route: '/account', danger: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileUpdateScreen extends StatefulWidget {
  const ProfileUpdateScreen({super.key});

  @override
  State<ProfileUpdateScreen> createState() => _ProfileUpdateScreenState();
}

class _ProfileUpdateScreenState extends State<ProfileUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  String _email = '';
  String _phone = '';
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AppServices.auth.fetchProfile();

      if (!mounted) return;

      setState(() {
        _nameController.text = profile['name']?.toString() ?? '';
        _email = profile['email']?.toString() ?? '';
        _phone = profile['phone']?.toString() ?? '';
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = 'Unable to load profile. Please try again.';
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();

    setState(() => _isSaving = true);

    try {
      await AppServices.auth.updateName(name);
      AppState.name = name;
      await AppServices.session.setUserName(name);

      if (!mounted) return;

      showDemoSnack(context, 'Profile updated successfully.');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      showDemoSnack(context, 'Unable to update profile. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _readOnlyField({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.body(
            13,
            c: AppColors.ink,
            w: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
          decoration: BoxDecoration(
            color: AppColors.goldLight.o(0.18),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppColors.muted),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  value.isNotEmpty ? value : 'Not added',
                  style: AppText.body(13, c: AppColors.muted),
                ),
              ),
              const Icon(
                Icons.lock_outline_rounded,
                size: 17,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DevScaffold(
      title: 'Edit Profile',
      subtitle: 'अपनी जानकारी अपडेट करें',
      bottom: PrimaryButton(
        label: _isSaving ? 'Saving...' : 'Save Changes',
        onTap: _isLoading || _isSaving ? () {} : _saveProfile,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: AppText.body(13, c: Colors.red),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _loadProfile,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.goldLight,
                                AppColors.gold,
                              ],
                            ),
                            border: Border.all(
                              color: AppColors.maroon,
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              _nameController.text.trim().isNotEmpty
                                  ? _nameController.text.trim()[0].toUpperCase()
                                  : 'D',
                              style: AppText.display(
                                34,
                                c: AppColors.maroon,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text('Personal Information', style: AppText.display(18)),
                      const SizedBox(height: 14),
                      Text(
                        'Full Name',
                        style: AppText.body(
                          13,
                          c: AppColors.ink,
                          w: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 7),
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          hintText: 'Enter your full name',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 15,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: const BorderSide(color: AppColors.line),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: const BorderSide(color: AppColors.line),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(11),
                            borderSide: const BorderSide(color: AppColors.maroon),
                          ),
                        ),
                        validator: (value) {
                          final name = value?.trim() ?? '';
                          if (name.isEmpty) return 'Please enter your name.';
                          if (name.length < 2) {
                            return 'Name must be at least 2 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      _readOnlyField(
                        label: 'Email Address',
                        value: _email,
                        icon: Icons.email_outlined,
                      ),
                      const SizedBox(height: 18),
                      _readOnlyField(
                        label: 'Phone Number',
                        value: _phone,
                        icon: Icons.phone_outlined,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Email and phone number changes will be available '
                        'after secure verification.',
                        style: AppText.body(12, c: AppColors.muted),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }
}

// ───────────────────────── 24. FAMILY SANKALP ─────────────────────────

class FamilySankalpScreen extends StatefulWidget {
  const FamilySankalpScreen({super.key});

  @override
  State<FamilySankalpScreen> createState() => _FamilySankalpScreenState();
}

class _FamilySankalpScreenState extends State<FamilySankalpScreen> {
  final _familyNameController = TextEditingController();
  final _targetController = TextEditingController(text: '100000');
  final _displayNameController = TextEditingController();

  final _inviteEmailController = TextEditingController();
  final _invitePhoneController = TextEditingController();
  final _inviteRelationshipController = TextEditingController();

  // NEW: Join family invitation token.
  final _invitationTokenController = TextEditingController();

  bool _isLoading = true;
  bool _isCreating = false;
  bool _isLoadingInvitations = false;
  bool _isSendingInvitation = false;

  // NEW: Accept invitation loading state.
  bool _isAcceptingInvitation = false;

  String? _error;
  String? _invitationError;

  Map<String, dynamic>? _family;

  List<Map<String, dynamic>> _sankalps = [];
  List<Map<String, dynamic>> _invitations = [];

  int? _selectedSankalpId;
  int? _cancellingInvitationId;
  int? _removingMemberId;

  static const List<Color> _memberColors = [
    Color(0xFFD9708F),
    Color(0xFF4F8FD6),
    Color(0xFFE2791B),
    Color(0xFF2E7D32),
    Color(0xFF8E63B0),
    Color(0xFF008577),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _familyNameController.dispose();
    _targetController.dispose();
    _displayNameController.dispose();

    _inviteEmailController.dispose();
    _invitePhoneController.dispose();
    _inviteRelationshipController.dispose();

    // NEW
    _invitationTokenController.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // LOAD FAMILY + USER SANKALPS
  // --------------------------------------------------

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final results = await Future.wait([
        FamilyRepository.fetchFamily(),
        UserSankalpRepository.fetchMySankalps(),
      ]);

      final family = results[0] as Map<String, dynamic>?;
      final allSankalps = results[1] as List<Map<String, dynamic>>;

      final activeSankalps = allSankalps.where((item) {
        return item['status']?.toString().toLowerCase() == 'active';
      }).toList();

      List<Map<String, dynamic>> invitations = [];
      String? invitationError;

      if (family != null && family['can_manage'] == true) {
        try {
          final invitationData = await FamilyRepository.fetchInvitations();

          invitations = (invitationData['invitations'] as List? ?? [])
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        } catch (e) {
          invitationError = e.toString().replaceFirst('Exception: ', '');
        }
      }

      if (!mounted) return;

      setState(() {
        _family = family;
        _sankalps = activeSankalps;
        _invitations = invitations;
        _invitationError = invitationError;

        if (_selectedSankalpId == null && activeSankalps.isNotEmpty) {
          _selectedSankalpId =
              int.tryParse(activeSankalps.first['id'].toString());
        }

        // If previously selected Sankalp is no longer active,
        // select the first available active Sankalp.
        if (_selectedSankalpId != null &&
            !activeSankalps.any(
              (item) =>
                  int.tryParse(item['id'].toString()) == _selectedSankalpId,
            )) {
          _selectedSankalpId = activeSankalps.isNotEmpty
              ? int.tryParse(activeSankalps.first['id'].toString())
              : null;
        }

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // --------------------------------------------------
  // REFRESH INVITATIONS
  // --------------------------------------------------

  Future<void> _loadInvitations() async {
    if (_family?['can_manage'] != true) return;

    setState(() {
      _isLoadingInvitations = true;
      _invitationError = null;
    });

    try {
      final response = await FamilyRepository.fetchInvitations();

      final invitations = (response['invitations'] as List? ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _invitations = invitations;
        _isLoadingInvitations = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _invitationError = e.toString().replaceFirst('Exception: ', '');
        _isLoadingInvitations = false;
      });
    }
  }

  // --------------------------------------------------
  // SANKALP LABEL
  // --------------------------------------------------

  String _sankalpLabel(Map<String, dynamic> item) {
    final naam = item['naam'] is Map
        ? Map<String, dynamic>.from(item['naam'])
        : <String, dynamic>{};

    final target = item['target'] is Map
        ? Map<String, dynamic>.from(item['target'])
        : <String, dynamic>{};

    final member = item['member'] is Map
        ? Map<String, dynamic>.from(item['member'])
        : <String, dynamic>{};

    final naamName = naam['name_hindi']?.toString().trim().isNotEmpty == true
        ? naam['name_hindi'].toString()
        : naam['name']?.toString() ?? 'Naam Sankalp';

    final memberName = member['name']?.toString();

    final targetLabel = target['label']?.toString().trim().isNotEmpty == true
        ? target['label'].toString()
        : '${fmt(int.tryParse(item['target_count'].toString()) ?? 0)} Naam';

    return [
      naamName,
      if (memberName != null && memberName.isNotEmpty) memberName,
      targetLabel,
    ].join(' • ');
  }

  // --------------------------------------------------
  // CREATE FAMILY
  // --------------------------------------------------

  Future<void> _createFamily() async {
    FocusScope.of(context).unfocus();

    final name = _familyNameController.text.trim();
    final target = int.tryParse(_targetController.text.trim());

    if (name.isEmpty) {
      _showMessage('Please enter your family name.');
      return;
    }

    if (target == null || target < 1 || target > 100000000) {
      _showMessage('Please enter a valid family target.');
      return;
    }

    if (_selectedSankalpId == null) {
      _showMessage('Please select an active Sankalp.');
      return;
    }

    setState(() => _isCreating = true);

    try {
      await FamilyRepository.createFamily(
        familyName: name,
        targetCount: target,
        sankalpId: _selectedSankalpId!,
        displayName: _displayNameController.text.trim().isEmpty
            ? null
            : _displayNameController.text.trim(),
      );

      if (!mounted) return;

      _showMessage('Family Sankalp created successfully.');
      await _loadData();
    } catch (e) {
      if (mounted) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  // --------------------------------------------------
  // NEW: ACCEPT FAMILY INVITATION
  // --------------------------------------------------

  Future<void> _acceptInvitation() async {
    FocusScope.of(context).unfocus();

    if (_isAcceptingInvitation) return;

    final token = _invitationTokenController.text.trim();

    if (token.isEmpty) {
      _showMessage('Please enter your family invitation token.');
      return;
    }

    if (token.length < 32 || token.length > 128) {
      _showMessage('Invalid invitation token. Please check the token.');
      return;
    }

    if (_selectedSankalpId == null) {
      _showMessage(
        'Please create or activate a personal Sankalp before joining a family.',
      );
      return;
    }

    setState(() => _isAcceptingInvitation = true);

    try {
      await FamilyRepository.acceptInvitation(
        token: token,
        sankalpId: _selectedSankalpId!,
        displayName: _displayNameController.text.trim().isEmpty
            ? null
            : _displayNameController.text.trim(),
      );

      if (!mounted) return;

      // Clear the one-time token after successful acceptance.
      _invitationTokenController.clear();

      _showMessage('You have successfully joined the Family Sankalp.');

      // Reload family dashboard and membership information.
      await _loadData();
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isAcceptingInvitation = false);
      }
    }
  }

  // --------------------------------------------------
  // SEND INVITATION
  // --------------------------------------------------

  Future<void> _sendInvitation() async {
    FocusScope.of(context).unfocus();

    if (_family?['can_manage'] != true) {
      _showMessage('You cannot manage invitations right now.');
      return;
    }

    final email = _inviteEmailController.text.trim();
    final phone = _invitePhoneController.text.trim();
    final relationship = _inviteRelationshipController.text.trim();

    if (email.isEmpty && phone.isEmpty) {
      _showMessage('Please enter an email address or phone number.');
      return;
    }

    if (email.isNotEmpty && phone.isNotEmpty) {
      _showMessage('Enter either email or phone, not both.');
      return;
    }

    if (email.isNotEmpty && !email.contains('@')) {
      _showMessage('Please enter a valid email address.');
      return;
    }

    if (phone.isNotEmpty &&
        !RegExp(r'^[0-9+\-\s()]{7,20}$').hasMatch(phone)) {
      _showMessage('Please enter a valid phone number.');
      return;
    }

    setState(() => _isSendingInvitation = true);

    try {
      final response = await FamilyRepository.sendInvitation(
        email: email.isEmpty ? null : email,
        phone: phone.isEmpty ? null : phone,
        relationship: relationship.isEmpty ? null : relationship,
      );

      if (!mounted) return;

      final token = response['invitation_token']?.toString();

      _inviteEmailController.clear();
      _invitePhoneController.clear();
      _inviteRelationshipController.clear();

      await _loadInvitations();

      if (!mounted) return;

      _showMessage('Family invitation created successfully.');

      if (token != null && token.isNotEmpty) {
        await _shareInvitation(
          token: token,
          email: email,
          phone: phone,
        );
      } else {
        _showMessage(
          'Invitation created, but the server did not return a token.',
        );
      }
    } catch (e) {
      if (mounted) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isSendingInvitation = false);
    }
  }

  // --------------------------------------------------
  // SHARE INVITATION TOKEN
  // --------------------------------------------------

  Future<void> _shareInvitation({
    required String token,
    required String email,
    required String phone,
  }) async {
    final familyName = _family?['family_name']?.toString() ?? 'Family';
    final recipient = email.isNotEmpty ? email : phone;

    try {
      await SharePlus.instance.share(
        ShareParams(
          title: 'Family Sankalp Invitation',
          subject: 'Join $familyName on NaamVriddhi',
          text: '''
You have been invited to join "$familyName" on NaamVriddhi.

Invitation recipient: $recipient

Your one-time Family Sankalp invitation token:

$token

Open NaamVriddhi and enter this invitation token to accept the invitation.

This invitation expires in 7 days.
''',
        ),
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Invitation created. Sharing failed: $e');
      }
    }
  }

  // --------------------------------------------------
  // CANCEL INVITATION
  // --------------------------------------------------

  Future<void> _cancelInvitation(
    Map<String, dynamic> invitation,
  ) async {
    if (_family?['can_manage'] != true) return;

    final invitationId = int.tryParse(invitation['id']?.toString() ?? '');

    if (invitationId == null) {
      _showMessage('Invalid invitation ID.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Invitation?'),
        content: const Text(
          'Are you sure you want to cancel this pending invitation?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Invitation'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _cancellingInvitationId = invitationId);

    try {
      await FamilyRepository.cancelInvitation(invitationId);

      if (!mounted) return;

      _showMessage('Invitation cancelled successfully.');
      await _loadInvitations();
    } catch (e) {
      if (mounted) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _cancellingInvitationId = null);
    }
  }

  // --------------------------------------------------
  // REMOVE MEMBER
  // --------------------------------------------------

  Future<void> _removeMember(
    Map<String, dynamic> member,
  ) async {
    if (_family?['can_manage'] != true) return;

    if (member['role']?.toString().toLowerCase() == 'owner') {
      _showMessage('Family owner cannot be removed.');
      return;
    }

    if (member['status']?.toString().toLowerCase() != 'active') {
      _showMessage('Only active members can be removed.');
      return;
    }

    final memberId =
        int.tryParse(member['family_member_id']?.toString() ?? '');

    if (memberId == null) {
      _showMessage('Invalid family member ID.');
      return;
    }

    final name = member['display_name']?.toString() ?? 'this member';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Family Member?'),
        content: Text(
          'Remove $name from this family? Their previous contributions '
          'will remain in family history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _removingMemberId = memberId);

    try {
      await FamilyRepository.removeMember(memberId);

      if (!mounted) return;

      _showMessage('Family member removed successfully.');
      await _loadData();
    } catch (e) {
      if (mounted) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _removingMemberId = null);
    }
  }

  // --------------------------------------------------
  // MESSAGE
  // --------------------------------------------------

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.maroon,
      ),
    );
  }

  // --------------------------------------------------
  // COMMON TEXT FIELD
  // --------------------------------------------------

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: AppText.body(14, c: AppColors.ink),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.maroon),
        filled: true,
        fillColor: AppColors.creamLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.maroon,
            width: 1.4,
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // NEW: ACTIVE SANKALP DROPDOWN
  // --------------------------------------------------

  Widget _buildSankalpDropdown() {
    return DropdownButtonFormField<int>(
      initialValue: _selectedSankalpId,
      isExpanded: true,
      decoration: InputDecoration(
        prefixIcon: const Icon(
          Icons.self_improvement_rounded,
          color: AppColors.maroon,
        ),
        filled: true,
        fillColor: AppColors.creamLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
      hint: const Text('Choose an active Sankalp'),
      items: _sankalps
          .map((item) {
            final id = int.tryParse(item['id'].toString());

            return DropdownMenuItem<int>(
              value: id,
              child: Text(
                _sankalpLabel(item),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(12, c: AppColors.ink),
              ),
            );
          })
          .where((item) => item.value != null)
          .toList(),
      onChanged: (value) {
        setState(() => _selectedSankalpId = value);
      },
    );
  }

  // --------------------------------------------------
  // NEW: JOIN EXISTING FAMILY FORM
  // --------------------------------------------------

  Widget _buildJoinFamilySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        DevCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: AppColors.goldLight.o(0.35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.group_add_rounded,
                      color: AppColors.maroon,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Join Existing Family',
                      style: AppText.display(18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Already received a Family Sankalp invitation? Enter '
                'the invitation token shared by your family owner.',
                style: AppText.body(12, c: AppColors.muted),
              ),
              const SizedBox(height: 18),
              _field(
                controller: _invitationTokenController,
                label: 'Family Invitation Token',
                icon: Icons.vpn_key_outlined,
              ),
              const SizedBox(height: 16),
              _field(
                controller: _displayNameController,
                label: 'Your Display Name (Optional)',
                icon: Icons.person_outline_rounded,
              ),
              const SizedBox(height: 18),
              Text(
                'Select Your Active Personal Sankalp',
                style: AppText.body(
                  14,
                  c: AppColors.ink,
                  w: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              if (_sankalps.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.goldLight.o(0.20),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Text(
                    'You need an active personal Sankalp before accepting '
                    'a Family Sankalp invitation. Create or activate one '
                    'from My Sankalps first.',
                    style: AppText.body(12, c: AppColors.muted),
                  ),
                )
              else
                _buildSankalpDropdown(),
              const SizedBox(height: 12),
              Text(
                'You do not need a PRO subscription to join a family. '
                'Only the family owner needs active PRO to manage the family.',
                style: AppText.body(11, c: AppColors.muted),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: _isAcceptingInvitation
                    ? 'Joining Family...'
                    : 'Accept Family Invitation',
                leading: Icons.check_circle_outline_rounded,
                onTap: _isAcceptingInvitation || _sankalps.isEmpty
                    ? null
                    : _acceptInvitation,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // --------------------------------------------------
  // CREATE FAMILY FORM
  // --------------------------------------------------

  Widget _buildCreateForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const Icon(
          Icons.groups_rounded,
          size: 58,
          color: AppColors.maroon,
        ),
        const SizedBox(height: 12),
        Text(
          'Start Your Family Sankalp',
          textAlign: TextAlign.center,
          style: AppText.display(22),
        ),
        const SizedBox(height: 8),
        Text(
          'Bring your family together and complete a shared Naam Jaap goal.',
          textAlign: TextAlign.center,
          style: AppText.body(13, c: AppColors.muted),
        ),
        const SizedBox(height: 24),
        DevCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Family Details', style: AppText.display(17)),
              const SizedBox(height: 16),
              _field(
                controller: _familyNameController,
                label: 'Family Name',
                icon: Icons.family_restroom_rounded,
              ),
              const SizedBox(height: 14),
              _field(
                controller: _displayNameController,
                label: 'Your Display Name (Optional)',
                icon: Icons.person_outline_rounded,
              ),
              const SizedBox(height: 14),
              _field(
                controller: _targetController,
                label: 'Family Target Count',
                icon: Icons.flag_outlined,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 18),
              Text(
                'Select Your Active Sankalp',
                style: AppText.body(
                  14,
                  c: AppColors.ink,
                  w: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _buildSankalpDropdown(),
              const SizedBox(height: 14),
              Text(
                'Only your active Sankalps can be selected. Your family '
                'contribution will be calculated from your selected Sankalp.',
                style: AppText.body(11, c: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: _isCreating ? 'Creating Family...' : 'Create Family Sankalp',
          leading: Icons.groups_rounded,
          onTap: _isCreating ? null : _createFamily,
        ),
        const SizedBox(height: 12),
        Text(
          'An active PRO subscription is required to create a family.',
          textAlign: TextAlign.center,
          style: AppText.body(11, c: AppColors.muted),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // --------------------------------------------------
  // INVITATION MANAGEMENT UI
  // --------------------------------------------------

  Widget _buildInvitationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Family Invitations',
                style: AppText.display(17),
              ),
            ),
            IconButton(
              onPressed: _isLoadingInvitations ? null : _loadInvitations,
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.maroon,
              ),
              tooltip: 'Refresh invitations',
            ),
          ],
        ),
        const SizedBox(height: 8),
        DevCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Invite a Family Member',
                style: AppText.body(
                  15,
                  c: AppColors.ink,
                  w: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              _field(
                controller: _inviteEmailController,
                label: 'Email Address',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'OR',
                  style: AppText.body(
                    11,
                    c: AppColors.muted,
                    w: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _field(
                controller: _invitePhoneController,
                label: 'Phone Number with Country Code',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              _field(
                controller: _inviteRelationshipController,
                label: 'Relationship (Optional)',
                icon: Icons.people_outline_rounded,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: _isSendingInvitation
                    ? 'Sending Invitation...'
                    : 'Send Family Invitation',
                leading: Icons.person_add_alt_1_rounded,
                onTap: _isSendingInvitation ? null : _sendInvitation,
              ),
              const SizedBox(height: 8),
              Text(
                'An invitation token will be generated and can be shared '
                'with the invited person. It is valid for 7 days.',
                style: AppText.body(11, c: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Pending Invitations', style: AppText.display(17)),
        const SizedBox(height: 10),
        if (_isLoadingInvitations)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: CircularProgressIndicator(color: AppColors.maroon),
            ),
          )
        else if (_invitationError != null)
          DevCard(
            child: Column(
              children: [
                Text(
                  _invitationError!,
                  style: AppText.body(12, c: AppColors.muted),
                ),
                const SizedBox(height: 8),
                SecondaryButton(
                  label: 'Retry',
                  leading: Icons.refresh_rounded,
                  onTap: _loadInvitations,
                ),
              ],
            ),
          )
        else if (_invitations.isEmpty)
          DevCard(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'No pending invitations.',
                textAlign: TextAlign.center,
                style: AppText.body(13, c: AppColors.muted),
              ),
            ),
          )
        else
          DevCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < _invitations.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 19,
                          backgroundColor: AppColors.creamDark,
                          child: Icon(
                            Icons.mail_outline_rounded,
                            color: AppColors.maroon,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _invitations[i]['invited_email']
                                            ?.toString()
                                            .isNotEmpty ==
                                        true
                                    ? _invitations[i]['invited_email']
                                        .toString()
                                    : _invitations[i]['invited_phone']
                                            ?.toString() ??
                                        'Unknown recipient',
                                style: AppText.body(
                                  12,
                                  c: AppColors.ink,
                                  w: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${_invitations[i]['relationship'] ?? 'Member'} • Pending',
                                style: AppText.body(10, c: AppColors.muted),
                              ),
                              if (_invitations[i]['expires_at'] != null)
                                Text(
                                  'Expires: ${_invitations[i]['expires_at']}',
                                  style: AppText.body(10, c: AppColors.muted),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cancel invitation',
                          onPressed: _cancellingInvitationId ==
                                  int.tryParse(
                                    _invitations[i]['id'].toString(),
                                  )
                              ? null
                              : () => _cancelInvitation(_invitations[i]),
                          icon: _cancellingInvitationId ==
                                  int.tryParse(
                                    _invitations[i]['id'].toString(),
                                  )
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.maroon,
                                  ),
                                )
                              : const Icon(
                                  Icons.cancel_outlined,
                                  color: AppColors.maroon,
                                ),
                        ),
                      ],
                    ),
                  ),
                  if (i != _invitations.length - 1)
                    const Divider(height: 1, color: AppColors.line),
                ],
              ],
            ),
          ),
      ],
    );
  }

  // --------------------------------------------------
  // FAMILY DASHBOARD
  // --------------------------------------------------

  Widget _buildFamilyDashboard() {
    final family = _family ?? {};

    final familyName = family['family_name']?.toString() ?? 'My Family';

    final target = int.tryParse(family['target_count']?.toString() ?? '') ?? 0;

    final total =
        int.tryParse(family['total_contribution']?.toString() ?? '') ?? 0;

    final remaining =
        int.tryParse(family['remaining_count']?.toString() ?? '') ?? 0;

    final percentage =
        double.tryParse(family['progress_percentage']?.toString() ?? '') ?? 0;

    final readOnly = family['family_read_only'] == true;
    final canManage = family['can_manage'] == true;
    final canLeave = family['can_leave'] == true;

    final members = (family['members'] as List? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    return Column(
      children: [
        const SizedBox(height: 8),
        if (readOnly)
          DevCard(
            color: AppColors.creamDark,
            child: Row(
              children: [
                const Icon(Icons.lock_outline, color: AppColors.maroon),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Family is in read-only mode because the owner PRO '
                    'subscription is inactive. Existing contributions '
                    'and history are preserved.',
                    style: AppText.body(12, c: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: 88,
          child: members.isEmpty
              ? const Icon(
                  Icons.groups_rounded,
                  size: 58,
                  color: AppColors.maroon,
                )
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var i = 0; i < members.length && i < 6; i++)
                      Transform.translate(
                        offset: Offset(
                          (i - (members.length.clamp(1, 6) - 1) / 2) * 43.0,
                          0,
                        ),
                        child: Container(
                          width: 58,
                          height: 58,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _memberColors[i % _memberColors.length],
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: Text(
                            (members[i]['display_name']
                                        ?.toString()
                                        .isNotEmpty ==
                                    true
                                ? members[i]['display_name'].toString()[0]
                                : '?'),
                            style: AppText.display(23, c: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 8),
        Text(familyName, style: AppText.display(24)),
        const SizedBox(height: 18),
        Text(
          '${fmt(total)} / ${fmt(target)}',
          style: AppText.body(17, w: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GradientProgress(
                value: (percentage / 100).clamp(0.0, 1.0),
                height: 10,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${percentage.toStringAsFixed(2)}%',
              style: AppText.body(
                12,
                c: AppColors.maroon,
                w: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${fmt(remaining)} Naam remaining',
          style: AppText.body(12, c: AppColors.muted),
        ),
        const SizedBox(height: 22),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('Family Contributions', style: AppText.display(17)),
        ),
        const SizedBox(height: 10),
        DevCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: members.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'No family members found.',
                    style: AppText.body(13, c: AppColors.muted),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < members.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor:
                                  _memberColors[i % _memberColors.length],
                              child: Text(
                                members[i]['display_name']
                                            ?.toString()
                                            .isNotEmpty ==
                                        true
                                    ? members[i]['display_name'].toString()[0]
                                    : '?',
                                style: AppText.body(
                                  12,
                                  c: Colors.white,
                                  w: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    members[i]['display_name']?.toString() ??
                                        'Family Member',
                                    style: AppText.body(
                                      13,
                                      w: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${members[i]['relationship'] ?? 'Member'}'
                                    ' • ${members[i]['status'] ?? 'unknown'}',
                                    style: AppText.body(
                                      10,
                                      c: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              fmt(
                                int.tryParse(
                                      members[i]['contribution_count']
                                              ?.toString() ??
                                          '',
                                    ) ??
                                    0,
                              ),
                              style: AppText.body(
                                14,
                                c: AppColors.maroon,
                                w: FontWeight.w700,
                              ),
                            ),
                            if (canManage &&
                                members[i]['role']?.toString().toLowerCase() !=
                                    'owner' &&
                                members[i]['status']
                                        ?.toString()
                                        .toLowerCase() ==
                                    'active')
                              IconButton(
                                tooltip: 'Remove member',
                                onPressed: _removingMemberId ==
                                        int.tryParse(
                                          members[i]['family_member_id']
                                                  ?.toString() ??
                                              '',
                                        )
                                    ? null
                                    : () => _removeMember(members[i]),
                                icon: _removingMemberId ==
                                        int.tryParse(
                                          members[i]['family_member_id']
                                                  ?.toString() ??
                                              '',
                                        )
                                    ? const SizedBox(
                                        width: 17,
                                        height: 17,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.maroon,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.person_remove_outlined,
                                        color: AppColors.maroon,
                                        size: 20,
                                      ),
                              ),
                          ],
                        ),
                      ),
                      if (i != members.length - 1)
                        const Divider(height: 1, color: AppColors.line),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 18),
        if (canManage) _buildInvitationSection(),
        if (canLeave)
          SecondaryButton(
            label: 'Leave Family',
            leading: Icons.logout_rounded,
            onTap: _confirmLeave,
          ),
        const SizedBox(height: 20),
      ],
    );
  }

  // --------------------------------------------------
  // LEAVE FAMILY
  // --------------------------------------------------

  Future<void> _confirmLeave() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave Family?'),
        content: const Text(
          'Your previous contributions will remain in family history. '
          'Are you sure you want to leave?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await FamilyRepository.leaveFamily();

      if (!mounted) return;

      _showMessage('You have left the family.');
      await _loadData();
    } catch (e) {
      if (mounted) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  // --------------------------------------------------
  // SCREEN BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return DevScaffold(
      title: 'Family Sankalp',
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.gold,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'PRO',
            style: AppText.body(
              10,
              c: Colors.white,
              w: FontWeight.w700,
            ),
          ),
        ),
      ],
      body: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.maroon),
              ),
            )
          : _error != null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: AppColors.maroon,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppText.body(13, c: AppColors.muted),
                    ),
                    const SizedBox(height: 16),
                    SecondaryButton(
                      label: 'Retry',
                      leading: Icons.refresh_rounded,
                      onTap: _loadData,
                    ),
                  ],
                )
              : _family == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Join must be available even if user has no active
                        // Sankalp. In that case the accept button is disabled
                        // and the user is shown the reason.
                        _buildJoinFamilySection(),
                        const Divider(
                          height: 1,
                          color: AppColors.line,
                        ),
                        const SizedBox(height: 8),
                        _buildCreateForm(),
                      ],
                    )
                  : _buildFamilyDashboard(),
    );
  }
}