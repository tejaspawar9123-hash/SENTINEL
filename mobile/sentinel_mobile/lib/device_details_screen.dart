import 'package:flutter/material.dart';

class DeviceDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> device;
  final List<Map<String, dynamic>> events;

  const DeviceDetailsScreen({
    super.key,
    required this.device,
    required this.events,
  });

  @override
  Widget build(BuildContext context) {
    final name = device['device_name'] ?? 'Unknown Device';
    final platform = device['platform'] ?? 'Unknown';
    final uid = device['device_uid'] ?? 'Not available';
    final id = device['id']?.toString() ?? 'Not available';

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
