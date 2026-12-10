import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://bjeslfzrcebnqaalvpsa.supabase.co',
    anonKey: 'sb_publishable_zU0NIVKNyUtPpLnGAhzFCA_1fyPgZpL',
  );

  runApp(const BallTrackerApp());
}

class BallTrackerApp extends StatelessWidget {
  const BallTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Kamuolio duomenys',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      home: session != null
          ? const HomePage()
          : const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool obscurePassword = true;
  String message = '';

  Future<void> login() async {
    setState(() {
      loading = true;
      message = '';
    });

    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomePage(),
        ),
      );
    } catch (e) {
      setState(() {
        message = e.toString();
      });
    }

    setState(() {
      loading = false;
    });
  }

  Future<void> register() async {
    setState(() {
      loading = true;
      message = '';
    });

    try {
      await Supabase.instance.client.auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      setState(() {
        message = 'Paskyra sukurta. Patikrink savo el. paštą.';
      });
    } catch (e) {
      setState(() {
        message = 'Nepavyko sukurti paskyros.';
      });
    }

    setState(() {
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Image.asset(
  'assets/logo.png',
  width: 90,
  height: 90,
  fit: BoxFit.contain,
),
                const SizedBox(height: 20),
                const Text(
                  'Kamuolio duomenys',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Kamuolio greičio matavimo sistema',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 35),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'El. paštas',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Slaptažodis',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: obscurePassword
                          ? 'Rodyti slaptažodį'
                          : 'Slėpti slaptažodį',
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: loading ? null : login,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      loading ? 'Jungiamasi...' : 'Prisijungti',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: loading ? null : register,
                  child: const Text('Sukurti paskyrą'),
                ),
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<void> checkForUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();

      final currentVersion = packageInfo.version;

      final response = await http.get(
        Uri.parse(
          'https://api.github.com/repos/adodambrauskas-collab/Ball_tracker/releases/latest',
        ),
        headers: {
          'Accept': 'application/vnd.github+json',
        },
      );

      if (response.statusCode != 200) {
        return;
      }

      final data = jsonDecode(response.body);

      final latestTag = data['tag_name']?.toString() ?? '';
      final latestVersion = latestTag.replaceFirst('v', '');

      if (latestVersion.isEmpty) {
        return;
      }

      final assets = data['assets'] as List<dynamic>? ?? [];

      String? apkUrl;

      for (final asset in assets) {
        if (asset['name'] == 'app-release-$latestVersion.apk') {
          apkUrl = asset['browser_download_url']?.toString();
          break;
        }
      }

      if (apkUrl == null || !mounted) {
        return;
      }

      if (_isNewerVersion(latestVersion, currentVersion)) {
        showDialog(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Yra naujas atnaujinimas'),
              content: Text(
                'Nauja Ball Tracker versija: v$latestVersion\n'
                'Dabartinė versija: v$currentVersion',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Vėliau'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);

                    await launchUrl(
                      Uri.parse(apkUrl!),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  child: const Text('Atnaujinti'),
                ),
              ],
            );
          },
        );
      }
    } catch (e) {
      print('Update check error: $e');
    }
  }

  bool _isNewerVersion(String latest, String current) {
    final latestParts =
        latest.split('.').map(int.parse).toList();

    final currentParts =
        current.split('.').map(int.parse).toList();

    while (latestParts.length < 3) {
      latestParts.add(0);
    }

    while (currentParts.length < 3) {
      currentParts.add(0);
    }

    for (int i = 0; i < 3; i++) {
      if (latestParts[i] > currentParts[i]) {
        return true;
      }

      if (latestParts[i] < currentParts[i]) {
        return false;
      }
    }

    return false;
  }

  List<Map<String, dynamic>> measurements = [];
  List<Map<String, dynamic>> groups = [];

  bool loading = true;
  String error = '';

  bool selectionMode = false;
  final Set<int> selectedMeasurements = {};

  @override
  void initState() {
    super.initState();

    loadData();
    checkForUpdate();
  }

  Future<void> loadData() async {
    if (measurements.isEmpty && groups.isEmpty) {
      setState(() {
        loading = true;
      });
    }

    try {
      final results = await Future.wait([
        Supabase.instance.client
            .from('measurements')
            .select()
            .order('created_at', ascending: false),
        Supabase.instance.client
            .from('measurement_groups')
            .select()
            .order('created_at', ascending: false),
      ]);

      if (!mounted) return;

      setState(() {
        measurements =
            List<Map<String, dynamic>>.from(results[0] as List);

        groups =
            List<Map<String, dynamic>>.from(results[1] as List);

        loading = false;
        error = '';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  String formatDate(String dateString) {
    final date = DateTime.parse(dateString).toLocal();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day.$month.$year $hour:$minute';
  }

  void openMeasurement(Map<String, dynamic> measurement) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MeasurementDetailsPage(
          measurement: measurement,
          date: formatDate(
            measurement['created_at'].toString(),
          ),
        ),
      ),
    );
  }

  void openGroup(Map<String, dynamic> group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GroupDetailsPage(
          group: group,
        ),
      ),
    ).then((_) {
      loadData();
    });
  }

  void toggleSelection(int id) {
    setState(() {
      if (selectedMeasurements.contains(id)) {
        selectedMeasurements.remove(id);
      } else {
        selectedMeasurements.add(id);
      }

      if (selectedMeasurements.isEmpty) {
        selectionMode = false;
      }
    });
  }

  void startSelection(int id) {
    setState(() {
      selectionMode = true;
      selectedMeasurements.add(id);
    });
  }

  void cancelSelection() {
    setState(() {
      selectionMode = false;
      selectedMeasurements.clear();
    });
  }

  Future<void> deleteSelectedMeasurements() async {
    if (selectedMeasurements.isEmpty) return;

    final count = selectedMeasurements.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Ištrinti matavimus?'),
          content: Text(
            'Bus ištrinti $count pasirinkti matavimai ir jų matavimo taškai.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Atšaukti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ištrinti'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      for (final id in selectedMeasurements) {
        await Supabase.instance.client
            .from('measurements')
            .delete()
            .eq('id', id);
      }

      if (!mounted) return;

      setState(() {
        selectionMode = false;
        selectedMeasurements.clear();
      });

      await loadData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count matavimai ištrinti.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nepavyko ištrinti matavimų: $e'),
        ),
      );
    }
  }

  Future<void> createGroup() async {
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nauja matavimų grupė'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Grupės pavadinimas',
              hintText: 'Pvz. Fizikos užduotis',
            ),
            onSubmitted: (value) {
              final trimmed = value.trim();

              if (trimmed.isNotEmpty) {
                Navigator.pop(context, trimmed);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Atšaukti'),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = controller.text.trim();

                if (trimmed.isNotEmpty) {
                  Navigator.pop(context, trimmed);
                }
              },
              child: const Text('Sukurti'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (name == null || name.trim().isEmpty) return;

    try {
      await Supabase.instance.client
          .from('measurement_groups')
          .insert({
        'name': name.trim(),
      });

      await loadData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Grupė „${name.trim()}“ sukurta.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nepavyko sukurti grupės: $e'),
        ),
      );
    }
  }

  Future<void> addSelectedToGroup(
    Map<String, dynamic> group,
  ) async {
    if (selectedMeasurements.isEmpty) return;

    final groupId = group['id'] as int;
    final groupName = group['name'].toString();
    final count = selectedMeasurements.length;

    try {
      for (final measurementId in selectedMeasurements) {
        await Supabase.instance.client
            .from('measurements')
            .update({
          'group_id': groupId,
        }).eq('id', measurementId);
      }

      if (!mounted) return;

      setState(() {
        selectionMode = false;
        selectedMeasurements.clear();
      });

      await loadData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$count matavimai pridėti į „$groupName“.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nepavyko pridėti matavimų: $e'),
        ),
      );
    }
  }

  Future<void> chooseGroupForSelected() async {
    if (selectedMeasurements.isEmpty) return;

    if (groups.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pirmiausia sukurk bent vieną matavimų grupę.',
          ),
        ),
      );
      return;
    }

    final group = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Pasirink grupę'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: groups.length,
              itemBuilder: (context, index) {
                final group = groups[index];

                return ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.folder_outlined),
                  ),
                  title: Text(group['name'].toString()),
                  onTap: () => Navigator.pop(
                    context,
                    group,
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Atšaukti'),
            ),
          ],
        );
      },
    );

    if (group == null) return;

    await addSelectedToGroup(group);
  }

  Future<void> deleteGroup(Map<String, dynamic> group) async {
    final groupId = group['id'] as int;
    final groupName = group['name'].toString();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Ištrinti grupę?'),
          content: Text(
            'Grupė „$groupName“ bus ištrinta. '
            'Patys matavimai liks istorijoje.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Atšaukti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ištrinti'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await Supabase.instance.client
          .from('measurement_groups')
          .delete()
          .eq('id', groupId);

      await loadData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Grupė „$groupName“ ištrinta.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nepavyko ištrinti grupės: $e'),
        ),
      );
    }
  }

  Widget measurementCard(
    Map<String, dynamic> measurement,
    int index,
  ) {
    final id = measurement['id'] as int;

    final maxSpeed =
        (measurement['max_speed'] as num?)?.toDouble() ?? 0.0;

    final speed =
        (measurement['speed'] as num?)?.toDouble() ?? 0.0;

    final time =
        (measurement['elapsed_time'] as num?)?.toDouble() ?? 0.0;

    final distance =
        (measurement['distance'] as num?)?.toDouble() ?? 0.0;

    final createdAt =
        measurement['created_at']?.toString() ?? '';

    final isSelected = selectedMeasurements.contains(id);

    return GestureDetector(
      onLongPress: () => startSelection(id),
      child: InkWell(
        onTap: () {
          if (selectionMode) {
            toggleSelection(id);
          } else {
            openMeasurement(measurement);
          }
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.blue.withOpacity(0.08)
                : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? Colors.blue
                  : Colors.grey.shade200,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    if (selectionMode)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Checkbox(
                          value: isSelected,
                          onChanged: (_) => toggleSelection(id),
                        ),
                      ),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.speed,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Metimas #${measurements.length - index}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            formatDate(createdAt),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${maxSpeed.toStringAsFixed(2)} m/s',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _StatItem(
                        icon: Icons.speed,
                        label: 'Greitis',
                        value:
                            '${speed.toStringAsFixed(2)} m/s',
                      ),
                    ),
                    Expanded(
                      child: _StatItem(
                        icon: Icons.timer_outlined,
                        label: 'Laikas',
                        value:
                            '${time.toStringAsFixed(2)} s',
                      ),
                    ),
                    Expanded(
                      child: _StatItem(
                        icon: Icons.straighten,
                        label: 'Atstumas',
                        value:
                            '${distance.toStringAsFixed(2)} m',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Peržiūrėti grafiką',
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      color: Colors.blue.shade700,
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

  Widget groupCard(Map<String, dynamic> group) {
    final groupId = group['id'] as int;

    final groupMeasurements = measurements
        .where(
          (measurement) =>
              measurement['group_id'] == groupId,
        )
        .toList();

    double averageSpeed = 0.0;
    double maxSpeed = 0.0;

    if (groupMeasurements.isNotEmpty) {
      final speeds = groupMeasurements.map(
        (measurement) =>
            (measurement['max_speed'] as num?)
                ?.toDouble() ??
            0.0,
      );

      final speedList = speeds.toList();

      averageSpeed =
          speedList.reduce((a, b) => a + b) /
              speedList.length;

      maxSpeed = speedList.reduce(
        (a, b) => a > b ? a : b,
      );
    }

    return InkWell(
      onTap: () => openGroup(group),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.folder,
                color: Colors.blue,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    group['name'].toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${groupMeasurements.length} matavimų',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (groupMeasurements.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Vidurkis: ${averageSpeed.toStringAsFixed(2)} m/s',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'Didžiausias greitis: ${maxSpeed.toStringAsFixed(2)} m/s',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') {
                  deleteGroup(group);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline),
                      SizedBox(width: 10),
                      Text('Ištrinti grupę'),
                    ],
                  ),
                ),
              ],
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest =
        measurements.isNotEmpty
            ? measurements.first
            : null;

    final latestMaxSpeed = latest != null
        ? (latest['max_speed'] as num?)?.toDouble() ?? 0.0
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: selectionMode
            ? IconButton(
                tooltip: 'Atšaukti',
                onPressed: cancelSelection,
                icon: const Icon(Icons.close),
              )
            : null,
        title: selectionMode
            ? Text(
                '${selectedMeasurements.length} pasirinkta',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              )
            : Row(
  children: [
    Image.asset(
      'assets/logo.png',
      width: 32,
      height: 32,
    ),
    const SizedBox(width: 10),
    const Text(
      'Kamuolio duomenys',
      style: TextStyle(
        fontWeight: FontWeight.bold,
      ),
    ),
  ],
),
        actions: selectionMode
            ? [
                IconButton(
                  tooltip: 'Pridėti į grupę',
                  onPressed: chooseGroupForSelected,
                  icon: const Icon(Icons.folder_outlined),
                ),
                IconButton(
                  tooltip: 'Ištrinti',
                  onPressed: deleteSelectedMeasurements,
                  icon: const Icon(Icons.delete_outline),
                ),
                const SizedBox(width: 8),
              ]
            : [
                IconButton(
                  tooltip: 'Nauja grupė',
                  onPressed: createGroup,
                  icon: const Icon(
                    Icons.create_new_folder_outlined,
                  ),
                ),
                IconButton(
                  tooltip: 'Pasirinkti matavimus',
                  onPressed: measurements.isEmpty
                      ? null
                      : () {
                          setState(() {
                            selectionMode = true;
                          });
                        },
                  icon: const Icon(Icons.checklist),
                ),
                IconButton(
                  tooltip: 'Atnaujinti',
                  onPressed: loadData,
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: 'Atsijungti',
                  onPressed: () async {
                    await Supabase.instance.client.auth.signOut();

                    if (!mounted) return;

                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginPage(),
                      ),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout),
                ),
                const SizedBox(width: 8),
              ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      error,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadData,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      12,
                      18,
                      30,
                    ),
                    children: [
                      const Text(
                        'Paskutinis matavimas',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (latest != null)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius:
                                BorderRadius.circular(24),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'MAKSIMALUS GREITIS',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                latestMaxSpeed.toStringAsFixed(2),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 56,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Text(
                                'm/s',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MainStat(
                                      label: 'Greitis',
                                      value:
                                          '${((latest['speed'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)} m/s',
                                    ),
                                  ),
                                  Expanded(
                                    child: _MainStat(
                                      label: 'Laikas',
                                      value:
                                          '${((latest['elapsed_time'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)} s',
                                    ),
                                  ),
                                  Expanded(
                                    child: _MainStat(
                                      label: 'Atstumas',
                                      value:
                                          '${((latest['distance'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)} m',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(30),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(20),
                          ),
                          child: Column(
  children: [
    Image.asset(
      'assets/logo.png',
      width: 80,
      height: 80,
      fit: BoxFit.contain,
    ),
    const SizedBox(height: 12),
    const Text(
      'Matavimų dar nėra.',
      style: TextStyle(fontSize: 18),
    ),
  ],
),
                        ),
                      const SizedBox(height: 30),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Matavimų grupės',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${groups.length} grup.',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (groups.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.grey.shade200,
                            ),
                          ),
                          child: const Column(
                            children: [
                              Icon(
                                Icons.folder_open_outlined,
                                size: 40,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Grupių dar nėra.',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Paspausk aplanko mygtuką viršuje ir sukurk pirmą grupę.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...groups.map(groupCard),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Matavimų istorija',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${measurements.length} met.',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (measurements.isEmpty)
                        const SizedBox()
                      else
                        ...List.generate(
                          measurements.length,
                          (index) => measurementCard(
                            measurements[index],
                            index,
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class GroupDetailsPage extends StatefulWidget {
  final Map<String, dynamic> group;

  const GroupDetailsPage({
    super.key,
    required this.group,
  });

  @override
  State<GroupDetailsPage> createState() =>
      _GroupDetailsPageState();
}

class _GroupDetailsPageState
    extends State<GroupDetailsPage> {
  List<Map<String, dynamic>> measurements = [];

  bool loading = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    loadMeasurements();
  }

  Future<void> loadMeasurements() async {
    try {
      final groupId = widget.group['id'] as int;

      final data = await Supabase.instance.client
          .from('measurements')
          .select()
          .eq('group_id', groupId)
          .order('created_at', ascending: true);

      if (!mounted) return;

      setState(() {
        measurements =
            List<Map<String, dynamic>>.from(data);

        loading = false;
        error = '';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  String formatDate(String dateString) {
    final date = DateTime.parse(dateString).toLocal();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day.$month.$year $hour:$minute';
  }

  double get averageSpeed {
    if (measurements.isEmpty) return 0.0;

    final speeds = measurements.map(
      (measurement) =>
          (measurement['max_speed'] as num?)
              ?.toDouble() ??
          0.0,
    );

    final list = speeds.toList();

    return list.reduce((a, b) => a + b) /
        list.length;
  }

  double get bestSpeed {
    if (measurements.isEmpty) return 0.0;

    double best = 0.0;

    for (final measurement in measurements) {
      final speed =
          (measurement['max_speed'] as num?)?.toDouble() ??
              0.0;

      if (speed > best) {
        best = speed;
      }
    }

    return best;
  }

  Future<void> removeFromGroup(
    Map<String, dynamic> measurement,
  ) async {
    final measurementId = measurement['id'] as int;

    try {
      await Supabase.instance.client
          .from('measurements')
          .update({
        'group_id': null,
      }).eq('id', measurementId);

      await loadMeasurements();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Matavimas pašalintas iš grupės.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nepavyko pašalinti matavimo: $e',
          ),
        ),
      );
    }
  }

  void openMeasurement(Map<String, dynamic> measurement) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MeasurementDetailsPage(
          measurement: measurement,
          date: formatDate(
            measurement['created_at'].toString(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.group['name'].toString(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      error,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadMeasurements,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      18,
                      12,
                      18,
                      30,
                    ),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius:
                              BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _GroupStat(
                                label: 'Matavimų',
                                value:
                                    '${measurements.length}',
                              ),
                            ),
                            Expanded(
                              child: _GroupStat(
                                label: 'Vidurkis',
                                value:
                                    '${averageSpeed.toStringAsFixed(2)} m/s',
                              ),
                            ),
                            Expanded(
                              child: _GroupStat(
                                label: 'Didžiausias greitis',
                                value:
                                    '${bestSpeed.toStringAsFixed(2)} m/s',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Grupės matavimai',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (measurements.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(25),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(18),
                          ),
                          child: const Column(
                            children: [
                              Icon(
                                Icons.folder_open_outlined,
                                size: 45,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Šioje grupėje matavimų nėra.',
                              ),
                            ],
                          ),
                        )
                      else
                        ...measurements.asMap().entries.map(
                          (entry) {
                            final index = entry.key;
                            final measurement = entry.value;

                            final speed =
                                (measurement['max_speed']
                                            as num?)
                                        ?.toDouble() ??
                                    0.0;

                            final time =
                                (measurement['elapsed_time']
                                            as num?)
                                        ?.toDouble() ??
                                    0.0;

                            return InkWell(
                              onTap: () =>
                                  openMeasurement(measurement),
                              borderRadius:
                                  BorderRadius.circular(18),
                              child: Container(
                                margin: const EdgeInsets.only(
                                  bottom: 12,
                                ),
                                padding:
                                    const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                      BorderRadius.circular(18),
                                  border: Border.all(
                                    color:
                                        Colors.grey.shade200,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: Colors.blue
                                            .withOpacity(0.1),
                                        borderRadius:
                                            BorderRadius.circular(
                                          12,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.speed,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment
                                                .start,
                                        children: [
                                          Text(
                                            'Metimas #${index + 1}',
                                            style:
                                                const TextStyle(
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(
                                            height: 4,
                                          ),
                                          Text(
                                            formatDate(
                                              measurement[
                                                      'created_at']
                                                  .toString(),
                                            ),
                                            style: TextStyle(
                                              color: Colors.grey
                                                  .shade600,
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(
                                            height: 4,
                                          ),
                                          Text(
                                            'Laikas: ${time.toStringAsFixed(2)} s',
                                            style: TextStyle(
                                              color: Colors.grey
                                                  .shade700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${speed.toStringAsFixed(2)} m/s',
                                          style:
                                              const TextStyle(
                                            color: Colors.blue,
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 17,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        IconButton(
                                          tooltip:
                                              'Pašalinti iš grupės',
                                          onPressed: () =>
                                              removeFromGroup(
                                            measurement,
                                          ),
                                          icon: const Icon(
                                            Icons
                                                .remove_circle_outline,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _GroupStat extends StatelessWidget {
  final String label;
  final String value;

  const _GroupStat({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class MeasurementDetailsPage extends StatefulWidget {
  final Map<String, dynamic> measurement;
  final String date;

  const MeasurementDetailsPage({
    super.key,
    required this.measurement,
    required this.date,
  });

  @override
  State<MeasurementDetailsPage> createState() =>
      _MeasurementDetailsPageState();
}

class _MeasurementDetailsPageState
    extends State<MeasurementDetailsPage> {
  List<Map<String, dynamic>> points = [];

  bool loading = true;
  String error = '';

  double selectedInterval = 0.1;

  final List<double> intervals = [
    0.1,
    0.2,
    0.5,
    1.0,
    2.0,
  ];

  @override
  void initState() {
    super.initState();
    loadPoints();
  }

  Future<void> loadPoints() async {
    try {
      final measurementId = widget.measurement['id'];

      final data = await Supabase.instance.client
          .from('measurement_points')
          .select()
          .eq('measurement_id', measurementId)
          .order('time_seconds', ascending: true);

      if (!mounted) return;

      setState(() {
        points = List<Map<String, dynamic>>.from(data);
        loading = false;
        error = '';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  List<Map<String, dynamic>> get filteredPoints {
    if (points.isEmpty) return [];

    final result = <Map<String, dynamic>>[];

    double lastTime = -999;

    for (final point in points) {
      final time =
          (point['time_seconds'] as num?)?.toDouble() ?? 0.0;

      if (time - lastTime >=
          selectedInterval - 0.001) {
        result.add(point);
        lastTime = time;
      }
    }

    return result;
  }

  double get maxSpeed {
    return (widget.measurement['max_speed'] as num?)
            ?.toDouble() ??
        0.0;
  }

  double get elapsedTime {
    return (widget.measurement['elapsed_time'] as num?)
            ?.toDouble() ??
        0.0;
  }

  double get distance {
    return (widget.measurement['distance'] as num?)
            ?.toDouble() ??
        0.0;
  }

  double getChartMaxY() {
    if (points.isEmpty) return 1;

    double max = 0;

    for (final point in filteredPoints) {
      final speed =
          (point['speed'] as num?)?.toDouble() ?? 0.0;

      if (speed > max) {
        max = speed;
      }
    }

    if (max == 0) return 1;

    return max * 1.2;
  }

  double getChartMaxX() {
    if (points.isEmpty) return 1;

    final lastPoint = points.last;

    final time =
        (lastPoint['time_seconds'] as num?)?.toDouble() ?? 1.0;

    if (time <= 0) return 1;

    return time;
  }

  String formatSpeed(double speed) {
    return '${speed.toStringAsFixed(2)} m/s';
  }

  @override
  Widget build(BuildContext context) {
    final visiblePoints = filteredPoints;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Matavimo detalės',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      error,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadPoints,
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius:
                              BorderRadius.circular(24),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'MAKSIMALUS GREITIS',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              maxSpeed.toStringAsFixed(2),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 52,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text(
                              'm/s',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.date,
                              style: const TextStyle(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _DetailStat(
                              icon: Icons.timer_outlined,
                              label: 'Laikas',
                              value:
                                  '${elapsedTime.toStringAsFixed(2)} s',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DetailStat(
                              icon: Icons.straighten,
                              label: 'Atstumas',
                              value:
                                  '${distance.toStringAsFixed(2)} m',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DetailStat(
                              icon: Icons.data_usage,
                              label: 'Taškai',
                              value: '${points.length}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Greičio grafikas',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                              BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Rodymo intervalas',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                DropdownButton<double>(
                                  value: selectedInterval,
                                  underline: const SizedBox(),
                                  items:
                                      intervals.map((interval) {
                                    return DropdownMenuItem<double>(
                                      value: interval,
                                      child: Text(
                                        '${interval.toStringAsFixed(1)} s',
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    if (value == null) return;

                                    setState(() {
                                      selectedInterval = value;
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            if (visiblePoints.isEmpty)
                              const SizedBox(
                                height: 250,
                                child: Center(
                                  child: Text(
                                    'Matavimo taškų nėra.',
                                  ),
                                ),
                              )
                            else
                              SizedBox(
                                height: 300,
                                child: LineChart(
                                  LineChartData(
                                    minX: 0,
                                    maxX: getChartMaxX(),
                                    minY: 0,
                                    maxY: getChartMaxY(),
                                    gridData: FlGridData(
                                      show: true,
                                      drawVerticalLine: true,
                                      drawHorizontalLine: true,
                                    ),
                                    borderData: FlBorderData(
                                      show: true,
                                      border: Border.all(
                                        color:
                                            Colors.grey.shade300,
                                      ),
                                    ),
                                    titlesData: FlTitlesData(
                                      topTitles: const AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                      rightTitles: const AxisTitles(
                                        sideTitles: SideTitles(
                                          showTitles: false,
                                        ),
                                      ),
                                      bottomTitles: AxisTitles(
                                        axisNameWidget: const Text(
                                          'Laikas (s)',
                                        ),
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          reservedSize: 30,
                                          interval:
                                              getChartMaxX() > 5
                                                  ? 1
                                                  : 0.5,
                                          getTitlesWidget:
                                              (value, meta) {
                                            return Text(
                                              value.toStringAsFixed(
                                                1,
                                              ),
                                              style:
                                                  const TextStyle(
                                                fontSize: 10,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      leftTitles: AxisTitles(
                                        axisNameWidget: const Text(
                                          'Greitis (m/s)',
                                        ),
                                        sideTitles: SideTitles(
                                          showTitles: true,
                                          reservedSize: 42,
                                          interval:
                                              getChartMaxY() > 5
                                                  ? 1
                                                  : 0.5,
                                          getTitlesWidget:
                                              (value, meta) {
                                            return Text(
                                              value.toStringAsFixed(
                                                1,
                                              ),
                                              style:
                                                  const TextStyle(
                                                fontSize: 10,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    lineTouchData:
                                        LineTouchData(
                                      enabled: true,
                                      touchTooltipData:
                                          LineTouchTooltipData(
                                        getTooltipItems:
                                            (touchedSpots) {
                                          return touchedSpots
                                              .map((spot) {
                                            return LineTooltipItem(
                                              '${spot.x.toStringAsFixed(2)} s\n'
                                              '${spot.y.toStringAsFixed(2)} m/s',
                                              const TextStyle(
                                                color: Colors.white,
                                                fontWeight:
                                                    FontWeight.bold,
                                              ),
                                            );
                                          }).toList();
                                        },
                                      ),
                                    ),
                                    lineBarsData: [
                                      LineChartBarData(
                                        spots: visiblePoints
                                            .map((point) {
                                          final time =
                                              (point[
                                                          'time_seconds']
                                                      as num?)
                                                  ?.toDouble() ??
                                                  0.0;

                                          final speed =
                                              (point['speed']
                                                      as num?)
                                                  ?.toDouble() ??
                                                  0.0;

                                          return FlSpot(
                                            time,
                                            speed,
                                          );
                                        }).toList(),
                                        isCurved: true,
                                        barWidth: 3,
                                        dotData: FlDotData(
                                          show:
                                              visiblePoints.length <
                                                  50,
                                        ),
                                        belowBarData:
                                            BarAreaData(
                                          show: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Matavimo taškai',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (visiblePoints.isEmpty)
                        const Text(
                          'Taškų nėra.',
                        )
                      else
                        ...visiblePoints.asMap().entries.map(
                          (entry) {
                            final point = entry.value;

                            final time =
                                (point['time_seconds']
                                            as num?)
                                        ?.toDouble() ??
                                    0.0;

                            final speed =
                                (point['speed'] as num?)
                                        ?.toDouble() ??
                                    0.0;

                            final pointMaxSpeed =
                                (point['max_speed'] as num?)
                                        ?.toDouble() ??
                                    0.0;

                            final pointDistance =
                                (point['distance'] as num?)
                                        ?.toDouble() ??
                                    0.0;

                            return Container(
                              margin: const EdgeInsets.only(
                                bottom: 10,
                              ),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      Colors.grey.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: Colors.blue
                                          .withOpacity(0.1),
                                      borderRadius:
                                          BorderRadius.circular(
                                        12,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.timeline,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${time.toStringAsFixed(2)} s',
                                          style:
                                              const TextStyle(
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Maks.: ${formatSpeed(pointMaxSpeed)}',
                                          style: TextStyle(
                                            color: Colors
                                                .grey.shade600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatSpeed(speed),
                                        style:
                                            const TextStyle(
                                          color: Colors.blue,
                                          fontWeight:
                                              FontWeight.bold,
                                          fontSize: 17,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${pointDistance.toStringAsFixed(2)} m',
                                        style: TextStyle(
                                          color:
                                              Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _MainStat extends StatelessWidget {
  final String label;
  final String value;

  const _MainStat({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icon,
          size: 20,
          color: Colors.blue,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _DetailStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: Colors.blue,
            size: 22,
          ),
          const SizedBox(height: 7),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}