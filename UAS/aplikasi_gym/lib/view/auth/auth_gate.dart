import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controller/workout_log_controller.dart';
import '../../service/account_context.dart';
import '../../service/catalog_store.dart';
import '../../service/local_auth.dart';
import '../../service/notification_service.dart';
import '../../service/schedule_repository.dart';
import '../../service/workout_log_repository.dart';
import '../home/home_page.dart';
import 'pose_illustration.dart';

class AuthGate extends StatefulWidget {
  final LocalAuth? auth;
  const AuthGate({super.key, this.auth});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final LocalAuth auth = widget.auth ?? LocalAuth();
  LocalUser? user;
  bool loading = true, register = false, busy = false;
  String error = '';
  final email = TextEditingController(), password = TextEditingController();
  final name = TextEditingController(),
      weight = TextEditingController(),
      height = TextEditingController();
  String goal = 'Health', experience = 'Beginner';
  int? frequency;
  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      _bind(await auth.restore());
    } catch (_) {
      _bind(null);
    }
  }

  void _bind(LocalUser? next) {
    if (!mounted) return;
    AccountContext.bind(next?.id);
    CatalogStore.instance.bindOwner(next?.id);
    if (Get.isRegistered<WorkoutLogController>()) {
      Get.delete<WorkoutLogController>(force: true);
    }
    if (next != null && next.onboarded) {
      Get.put(
        WorkoutLogController(
          repository: LocalWorkoutLogRepository(owner: next.id),
        ),
        permanent: true,
      );
      _reconcile();
    }
    if (mounted) {
      setState(() {
        user = next;
        loading = false;
        busy = false;
      });
    }
  }

  Future<void> _reconcile() async {
    try {
      final reminders = NotificationService.instance;
      if (reminders.supported) {
        await reminders.reconcile(
          await LocalScheduleRepository(
            owner: AccountContext.owner,
          ).watch().first,
        );
      }
    } catch (e) {
      debugPrint('Pengingat belum tersedia: $e');
    }
  }

  Future<void> _submit() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final next = register
          ? await auth.register(email.text, password.text)
          : await auth.login(email.text, password.text);
      if (next == null) throw StateError('Email atau kata sandi salah');
      await auth.setSession(next.id);
      _bind(next);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e
              .toString()
              .replaceFirst('Bad state: ', '')
              .replaceFirst('Invalid argument(s): ', '');
          busy = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await auth.completeProfile(
        user!.id,
        name: name.text,
        weightKg: double.parse(weight.text),
        heightCm: double.parse(height.text),
        goal: goal,
        experience: experience,
        frequency: frequency,
      );
      _bind(await auth.getUser(user!.id));
    } catch (_) {
      if (mounted) {
        setState(() {
          error =
              'Periksa nama, berat (20–500 kg), tinggi (80–250 cm), dan tujuan.';
          busy = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    // Clear stale reminders before making another account available.
    try {
      await NotificationService.instance.reconcile([]);
    } catch (e) {
      debugPrint('Gagal membatalkan pengingat: $e');
    }
    await auth.logout();
    _bind(null);
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    weight.dispose();
    height.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (user != null && user!.onboarded) {
      return HomePage(
        displayName: user!.name,
        profile: ProfilePage(
          user: user!,
          auth: auth,
          onChanged: () async => _bind(await auth.getUser(user!.id)),
          onLogout: _logout,
        ),
      );
    }
    final onboarding = user != null;
    return Scaffold(
      backgroundColor: const Color(0xFF101419),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                32,
                24,
                32 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!onboarding) ...[
                    const Text(
                      'GET FIT GYM',
                      style: TextStyle(
                        color: Color(0xFF00F0FF),
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 18),
                    PoseIllustration(flexing: !register),
                    const SizedBox(height: 24),
                  ],
                  Text(
                    onboarding
                        ? 'Lengkapi profil'
                        : register
                        ? 'Buat akun'
                        : 'Masuk',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    onboarding
                        ? 'Informasi ini hanya tersimpan di perangkat ini.'
                        : register
                        ? 'Mulai perjalanan latihanmu. Akun tetap offline di perangkat ini.'
                        : 'Selamat datang kembali. Lanjutkan progres latihanmu.',
                    style: const TextStyle(color: Color(0xFFB5C3C9)),
                  ),
                  const SizedBox(height: 22),
                  if (onboarding) ...[
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Nama'),
                    ),
                    TextField(
                      controller: weight,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Berat badan (kg)',
                      ),
                    ),
                    TextField(
                      controller: height,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Tinggi badan (cm)',
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: goal,
                      decoration: const InputDecoration(
                        labelText: 'Tujuan gym',
                      ),
                      items:
                          const ['Health', 'Strength', 'Muscle', 'Weight loss']
                              .map(
                                (v) =>
                                    DropdownMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => goal = v!),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: experience,
                      decoration: const InputDecoration(
                        labelText: 'Pengalaman (opsional)',
                      ),
                      items: const ['Beginner', 'Intermediate', 'Advanced']
                          .map(
                            (v) => DropdownMenuItem(value: v, child: Text(v)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => experience = v!),
                    ),
                    DropdownButtonFormField<int>(
                      initialValue: frequency,
                      decoration: const InputDecoration(
                        labelText: 'Latihan per minggu (opsional)',
                      ),
                      items: List.generate(
                        7,
                        (i) => DropdownMenuItem(
                          value: i + 1,
                          child: Text('${i + 1} hari'),
                        ),
                      ),
                      onChanged: (v) => setState(() => frequency = v),
                    ),
                  ] else ...[
                    TextField(
                      key: const Key('email'),
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    TextField(
                      key: const Key('password'),
                      controller: password,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Kata sandi (min. 10 karakter)',
                      ),
                    ),
                  ],
                  if (error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        error,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  const SizedBox(height: 22),
                  FilledButton(
                    key: Key(onboarding ? 'save-profile' : 'auth-submit'),
                    onPressed: busy
                        ? null
                        : onboarding
                        ? _saveProfile
                        : _submit,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: busy
                          ? Row(
                              key: const Key('auth-progress'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    onboarding
                                        ? 'Menyimpan profil...'
                                        : register
                                        ? 'Membuat akun...'
                                        : 'Sedang masuk...',
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              onboarding
                                  ? 'Simpan profil'
                                  : register
                                  ? 'Buat akun'
                                  : 'Masuk',
                            ),
                    ),
                  ),
                  if (!onboarding)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              register = !register;
                              error = '';
                            }),
                      child: Text(
                        register ? 'Sudah punya akun? Masuk' : 'Daftar',
                      ),
                    ),
                  if (onboarding)
                    TextButton(
                      onPressed: busy ? null : _logout,
                      child: const Text('Keluar'),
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

class ProfilePage extends StatefulWidget {
  final LocalUser user;
  final LocalAuth auth;
  final Future<void> Function() onChanged, onLogout;
  const ProfilePage({
    super.key,
    required this.user,
    required this.auth,
    required this.onChanged,
    required this.onLogout,
  });
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final name = TextEditingController(text: widget.user.name);
  late final weight = TextEditingController(
    text: widget.user.weightKg?.toString() ?? '',
  );
  late final height = TextEditingController(
    text: widget.user.heightCm?.toString() ?? '',
  );
  late String goal = widget.user.goal ?? 'Health';
  String error = '';

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user != widget.user) {
      name.text = widget.user.name;
      weight.text = widget.user.weightKg?.toString() ?? '';
      height.text = widget.user.heightCm?.toString() ?? '';
      goal = widget.user.goal ?? 'Health';
    }
  }

  @override
  void dispose() {
    name.dispose();
    weight.dispose();
    height.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF1C1C1E),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'PROFIL SAYA',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF2C2C2E),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFF00F0FF).withValues(alpha: .35),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF00F0FF),
                  child: Text(
                    widget.user.name.isEmpty
                        ? '?'
                        : widget.user.name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF101419),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.user.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        widget.user.email,
                        style: const TextStyle(color: Color(0xFFB5C3C9)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'DATA LATIHAN',
            style: TextStyle(
              color: Color(0xFF00F0FF),
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Nama'),
          ),
          TextField(
            controller: weight,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Berat (kg)'),
          ),
          TextField(
            controller: height,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Tinggi (cm)'),
          ),
          DropdownButtonFormField<String>(
            initialValue: goal,
            decoration: const InputDecoration(labelText: 'Tujuan gym'),
            items: const [
              'Health',
              'Strength',
              'Muscle',
              'Weight loss',
            ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setState(() => goal = v!),
          ),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.redAccent)),
          FilledButton(
            onPressed: () async {
              try {
                await widget.auth.completeProfile(
                  widget.user.id,
                  name: name.text,
                  weightKg: double.parse(weight.text),
                  heightCm: double.parse(height.text),
                  goal: goal,
                  experience: widget.user.experience,
                  frequency: widget.user.frequency,
                );
                await widget.onChanged();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profil berhasil disimpan')),
                  );
                }
              } catch (_) {
                setState(() => error = 'Data profil tidak valid');
              }
            },
            child: const Text('Simpan'),
          ),
          OutlinedButton(
            onPressed: () async {
              await widget.onLogout();
            },
            child: const Text('Keluar akun'),
          ),
        ],
      ),
    ),
  );
}
