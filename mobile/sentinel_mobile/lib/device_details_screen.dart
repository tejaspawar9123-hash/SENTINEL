import 'package:flutter/material.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api_config.dart';

class DeviceDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> device;
  final List<Map<String, dynamic>> events;

  const DeviceDetailsScreen({
    super.key,
    required this.device,
    required this.events,
  });

  Future<void> requestRemoteLock(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remote Lock'),
        content: const Text(
          'Are you sure you want to lock your Windows laptop?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lock Laptop'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      const storage = FlutterSecureStorage();
      final token = await storage.read(key: 'access_token');

      if (token == null) {
        throw Exception('Please sign in again.');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/commands/'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'device_id': device['id'],
              'command_type': 'lock',
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (!context.mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Remote lock command sent successfully.'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request failed: ${response.body}')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = device['device_name'] ?? 'Unknown Device';
    final platform = device['platform'] ?? 'Unknown';
    final uid = device['device_uid'] ?? 'Not available';
    final id = device['id']?.toString() ?? 'Not available';

    final status = (device['status'] ?? 'offline').toString();
    final isOnline = status.toLowerCase() == 'online';

    final lastSeen = DateTime.tryParse((device['last_seen'] ?? '').toString());

    final lastSeenText = lastSeen == null
        ? 'Never connected'
        : lastSeen.toLocal().toString().substring(0, 16);

    final deviceEvents = events
        .where(
          (event) => event['device_id']?.toString() == device['id']?.toString(),
        )
        .toList();

    final isWindows = platform.toString().toLowerCase().contains('windows');

    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      appBar: AppBar(
        title: const Text('Device Details'),
        backgroundColor: const Color(0xFF0B1020),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6256D9), Color(0xFF2875C9)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Icon(
                  isWindows ? Icons.laptop_windows : Icons.phone_android,
                  size: 65,
                  color: Colors.white,
                ),
                const SizedBox(height: 15),
                Text(
                  name.toString(),
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(platform.toString()),
                const SizedBox(height: 15),
                const Chip(
                  avatar: Icon(
                    Icons.verified_user,
                    color: Colors.white,
                    size: 17,
                  ),
                  label: Text('Registered Device'),
                  backgroundColor: Color(0xFF344F91),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'Device Information',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          infoCard('Device ID', id),
          infoCard('Device UID', uid.toString()),
          infoCard('Platform', platform.toString()),

          infoCard('Connection Status', isOnline ? 'Online' : 'Offline'),

          infoCard('Last Connected', lastSeenText),

          const SizedBox(height: 25),

          const Text(
            'Protection Center',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          protectionCard(
            Icons.monitor_heart_outlined,
            'Security Monitoring',
            'Windows event monitoring is available in the desktop prototype.',
            Colors.green,
          ),

          protectionCard(
            Icons.lock_outline,
            'Remote Lock',
            'Planned feature. Secure device authentication is required before activation.',
            Colors.orange,
          ),

          protectionCard(
            Icons.shield_outlined,
            'Advanced Protection',
            'Under development.',
            Colors.blue,
          ),

          if (isWindows) ...[
            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: () => requestRemoteLock(context),
              icon: const Icon(Icons.lock),
              label: const Text('Request Remote Lock'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE45F70),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
              ),
            ),
          ],

          const SizedBox(height: 25),

          Text(
            'Device Security Events (${deviceEvents.length})',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          if (deviceEvents.isEmpty)
            infoCard('Activity', 'No events recorded for this device')
          else
            ...deviceEvents.map(
              (event) => ListTile(
                leading: const Icon(Icons.security, color: Colors.orange),
                title: Text(
                  event['event_type']?.toString() ?? 'Security Event',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  event['description']?.toString() ?? '',
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget infoCard(String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Color(0xFF9BA9C8), fontSize: 12),
          ),
          const SizedBox(height: 6),
          SelectableText(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget protectionCard(
    IconData icon,
    String title,
    String description,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF171F33),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF29334B)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: Color(0xFF9BA9C8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
