import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'dart:convert';
import 'dart:async';

import 'device_details_screen.dart';

import 'api_config.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final storage = const FlutterSecureStorage();
  final searchController = TextEditingController();

  List<Map<String, dynamic>> devices = [];
  List<Map<String, dynamic>> events = [];

  bool loading = true;
  String error = '';
  String selectedFilter = 'All';
  String searchText = '';

  Timer? heartbeatTimer;
  Timer? statusRefreshTimer;

  int? androidDeviceId;

  String heartbeatStatus = 'Not connected';

  bool sendingHeartbeat = false;

  @override
  void initState() {
    super.initState();
    loadDashboard();
    startStatusRefresh();
  }

  void startStatusRefresh() {
    statusRefreshTimer?.cancel();

    statusRefreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => loadDashboard(),
    );
  }

  Future<void> loadDashboard() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final token = await storage.read(key: 'access_token');

      if (token == null) {
        throw Exception('Please sign in again.');
      }

      final headers = {'Authorization': 'Bearer $token'};

      final results = await Future.wait([
        http.get(Uri.parse('$baseUrl/devices/'), headers: headers),
        http.get(Uri.parse('$baseUrl/events/'), headers: headers),
      ]);

      if (results[0].statusCode == 401 || results[1].statusCode == 401) {
        throw Exception('Session expired. Please sign in again.');
      }

      if (results[0].statusCode != 200 || results[1].statusCode != 200) {
        throw Exception('Unable to load dashboard data.');
      }

      final deviceData = jsonDecode(results[0].body) as List;
      final eventData = jsonDecode(results[1].body) as List;

      if (!mounted) return;

      setState(() {
        devices = deviceData
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        events = eventData
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        androidDeviceId = null;

        for (var device in devices) {
          if (device['platform'] == 'Android') {
            androidDeviceId = device['id'];
            break;
          }
        }

        loading = false;
      });

      if (androidDeviceId != null) {
        startHeartbeat(token);
      } else {
        setState(() {
          heartbeatStatus = 'Android device not registered';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        loading = false;
      });
    }
  }

  int get highEvents => events
      .where((e) => e['severity']?.toString().toLowerCase() == 'high')
      .length;

  int get mediumEvents => events
      .where((e) => e['severity']?.toString().toLowerCase() == 'medium')
      .length;

  List<Map<String, dynamic>> get filteredEvents {
    return events.where((event) {
      final type = (event['event_type'] ?? '').toString().toLowerCase();
      final description = (event['description'] ?? '').toString().toLowerCase();
      final severity = (event['severity'] ?? '').toString().toLowerCase();

      final matchesSearch =
          type.contains(searchText) || description.contains(searchText);

      final matchesFilter =
          selectedFilter == 'All' ||
          severity == selectedFilter.toLowerCase() ||
          type.contains(selectedFilter.toLowerCase());

      return matchesSearch && matchesFilter;
    }).toList();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void startHeartbeat(String token) {
    heartbeatTimer?.cancel();

    if (androidDeviceId == null) return;

    sendHeartbeat(token);

    heartbeatTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => sendHeartbeat(token),
    );
  }

  Future<void> sendHeartbeat(String token) async {
    if (androidDeviceId == null || sendingHeartbeat) return;

    sendingHeartbeat = true;

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/devices/$androidDeviceId/heartbeat'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 5));

      if (!mounted) return;

      setState(() {
        heartbeatStatus = response.statusCode == 200
            ? 'Online'
            : 'Heartbeat failed';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        heartbeatStatus = 'Connection failed';
      });
    } finally {
      sendingHeartbeat = false;
    }
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Do you want to sign out of SENTINEL?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    heartbeatTimer?.cancel();

    await storage.delete(key: 'access_token');

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
  }

  @override
  void dispose() {
    heartbeatTimer?.cancel();
    statusRefreshTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1020),
        title: const Row(
          children: [
            Icon(Icons.shield_moon, color: Color(0xFF8175FF)),
            SizedBox(width: 10),
            Text(
              'SENTINEL',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error.isNotEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 50, color: Colors.orange),
                    const SizedBox(height: 15),
                    Text(error, textAlign: TextAlign.center),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: loadDashboard,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: loadDashboard,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'SECURITY OVERVIEW',
                    style: TextStyle(
                      color: Color(0xFF8D9AB8),
                      letterSpacing: 2,
                      fontSize: 11,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Your protection hub',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 15),

                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFF171F33),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.smartphone, color: Color(0xFF8175FF)),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('This phone connection')),
                        Text(
                          heartbeatStatus,
                          style: TextStyle(
                            color: heartbeatStatus == 'Online'
                                ? Colors.greenAccent
                                : Colors.orangeAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6256D9), Color(0xFF2875C9)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SENTINEL PROTECTION',
                                style: TextStyle(
                                  fontSize: 11,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Stay aware.\nStay protected.',
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.security, size: 65, color: Colors.white),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  const Text(
                    'Security statistics',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 12),

                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.45,
                    children: [
                      statCard(
                        'Registered devices',
                        devices.length.toString(),
                        Icons.devices,
                        const Color(0xFF7770F5),
                      ),
                      statCard(
                        'Total events',
                        events.length.toString(),
                        Icons.timeline,
                        const Color(0xFF38A9DC),
                      ),
                      statCard(
                        'High severity',
                        highEvents.toString(),
                        Icons.warning_rounded,
                        const Color(0xFFE45F70),
                      ),
                      statCard(
                        'Medium severity',
                        mediumEvents.toString(),
                        Icons.error_outline,
                        const Color(0xFFF0A64A),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  sectionTitle('Your devices', '${devices.length} registered'),

                  const SizedBox(height: 12),

                  if (devices.isEmpty)
                    emptyCard('No devices registered yet')
                  else
                    ...devices.map(deviceCard),

                  const SizedBox(height: 28),

                  sectionTitle('Security activity', '${events.length} events'),

                  const SizedBox(height: 12),

                  TextField(
                    controller: searchController,
                    onChanged: (value) {
                      setState(() {
                        searchText = value.toLowerCase();
                      });
                    },
                    decoration: const InputDecoration(
                      hintText: 'Search security events...',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 8,
                    children: ['All', 'High', 'Medium', 'Low']
                        .map(
                          (filter) => FilterChip(
                            label: Text(filter),
                            selected: selectedFilter == filter,
                            onSelected: (_) {
                              setState(() {
                                selectedFilter = filter;
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 12),

                  if (filteredEvents.isEmpty)
                    emptyCard('No matching security events')
                  else
                    ...filteredEvents.take(30).map(activityCard),

                  const SizedBox(height: 25),

                  const Center(
                    child: Text(
                      'SENTINEL • DEVICE SECURITY PLATFORM',
                      style: TextStyle(
                        color: Color(0xFF687692),
                        fontSize: 10,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF29334B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 25),
          Text(
            value,
            style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            style: const TextStyle(color: Color(0xFF9BA9C8), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: Color(0xFF8D9AB8), fontSize: 11),
        ),
      ],
    );
  }

  Widget deviceCard(Map<String, dynamic> device) {
    final platform = (device['platform'] ?? 'Device').toString();

    final icon = platform.toLowerCase().contains('windows')
        ? Icons.laptop_windows
        : Icons.phone_android;

    final isOnline = device['status'] == 'online';
    final statusColor = isOnline ? Colors.greenAccent : Colors.grey;

    return InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DeviceDetailsScreen(device: device, events: events),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF171F33),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFF29334B)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFF292B55),
              child: Icon(icon, color: const Color(0xFF958AFF)),
            ),
            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device['device_name'] ?? 'Unknown device',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    platform,
                    style: const TextStyle(
                      color: Color(0xFF9BA9C8),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 7),

                  Row(
                    children: [
                      Icon(Icons.circle, size: 9, color: statusColor),
                      const SizedBox(width: 6),
                      Text(
                        isOnline ? 'Online' : 'Offline',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.arrow_forward_ios,
              color: Color(0xFF9BA9C8),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget emptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF9BA9C8)),
      ),
    );
  }

  Widget activityCard(Map<String, dynamic> event) {
    final severity = (event['severity'] ?? 'low').toString().toLowerCase();

    final color = severity == 'high'
        ? const Color(0xFFE45F70)
        : severity == 'medium'
        ? const Color(0xFFF0A64A)
        : const Color(0xFF58C99B);

    final date = DateTime.tryParse((event['created_at'] ?? '').toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.circle, size: 12, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (event['event_type'] ?? 'Security event')
                      .toString()
                      .replaceAll('_', ' ')
                      .toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  event['description']?.toString() ?? '',
                  style: const TextStyle(
                    color: Color(0xFF9BA9C8),
                    fontSize: 12,
                  ),
                ),
                if (date != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    date.toLocal().toString().substring(0, 16),
                    style: const TextStyle(
                      color: Color(0xFF687692),
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            severity.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
