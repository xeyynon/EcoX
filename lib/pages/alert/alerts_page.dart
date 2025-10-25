import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:eco_x/routes/app_routes.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  final List<Map<String, dynamic>> _alerts = [];
  late final StreamSubscription<QuerySnapshot> _subscription;

  @override
  void initState() {
    super.initState();

    // Listen to alerts collection in Firestore
    _subscription = FirebaseFirestore.instance
        .collection('alerts')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((snapshot) {
          final newAlerts = <Map<String, dynamic>>[];

          for (var doc in snapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            newAlerts.add({
              "gas": data['gas'] ?? "Unknown",
              "value": data['value']?.toStringAsFixed(2) ?? "0",
              "status": data['status'] ?? "Safe",
            });

            // Show popup for High or Dangerous alerts
            if ((data['status'] ?? "") == "High" ||
                (data['status'] ?? "") == "Dangerous") {
              _showAlertPopup(data['gas'], data['value']);
            }
          }

          setState(() {
            _alerts
              ..clear()
              ..addAll(newAlerts);
          });
        });
  }

  void _showAlertPopup(String gas, dynamic value) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text("⚠️ $gas Alert"),
          content: Text(
            "Current level: ${value?.toStringAsFixed(2) ?? value} exceeds threshold!",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
    });
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "High":
        return Colors.red;
      case "Dangerous":
        return Colors.red.shade900;
      case "Moderate":
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // When physical back button is pressed → go to Dashboard
        Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
        return false; // prevent app from closing
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Alerts"),
          centerTitle: true,
          backgroundColor: Colors.red[700],
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () =>
                Navigator.pushReplacementNamed(context, AppRoutes.dashboard),
          ),
        ),
        body: _alerts.isEmpty
            ? const Center(child: Text("No alerts yet"))
            : ListView.builder(
                itemCount: _alerts.length,
                itemBuilder: (context, index) {
                  final alert = _alerts[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(
                        Icons.warning,
                        color: _getStatusColor(alert['status']!),
                        size: 36,
                      ),
                      title: Text("${alert['gas']} Level"),
                      subtitle: Text("Value: ${alert['value']}"),
                      trailing: Text(
                        alert['status']!,
                        style: TextStyle(
                          color: _getStatusColor(alert['status']!),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
