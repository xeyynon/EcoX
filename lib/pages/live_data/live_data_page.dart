import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class LiveDataPage extends StatefulWidget {
  const LiveDataPage({super.key});

  @override
  State<LiveDataPage> createState() => _LiveDataPageState();
}

class _LiveDataPageState extends State<LiveDataPage> {
  final List<FlSpot> _dataPoints = [];
  double _latestPPM = 0;
  int _xCounter = 0;
  static const int maxPoints = 20;
  double _maxY = 600;
  bool _hasData = false;

  late final StreamSubscription<QuerySnapshot> _subscription;

  @override
  @override
  void initState() {
    super.initState();

    _subscription = FirebaseFirestore.instance
        .collection('readings')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .listen((snapshot) {
          // 🔹 Check if there's any valid reading
          if (snapshot.docs.isEmpty) {
            // Only set "no data" if we *never* had data before
            if (!_hasData) {
              setState(() {
                _hasData = false;
              });
            }
            return;
          }

          final lastDoc = snapshot.docs.last.data() as Map<String, dynamic>?;

          if (lastDoc == null || lastDoc['coLevel'] == null) {
            // Still no valid data — stay in waiting mode
            if (!_hasData) {
              setState(() {
                _hasData = false;
              });
            }
            return;
          }

          // ✅ Valid numeric data found
          final double ppm =
              double.tryParse(lastDoc['coLevel'].toString()) ?? 0.0;

          setState(() {
            _hasData = true;
            _latestPPM = ppm;
            _dataPoints.add(FlSpot(_xCounter.toDouble(), ppm));
            _xCounter++;

            if (_dataPoints.length > maxPoints) {
              _dataPoints.removeAt(0);
            }

            // ✅ Dynamic Y-axis scaling
            final highestY = _dataPoints
                .map((e) => e.y)
                .reduce((a, b) => a > b ? a : b);
            _maxY = (highestY / 100).ceil() * 100 + 100;
          });
        });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Live PPM Data"),
        centerTitle: true,
        backgroundColor: Colors.green[700],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: !_hasData
          ? _buildWaitingScreen()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildLiveCard(),
                  const SizedBox(height: 20),
                  _buildGraph(),
                ],
              ),
            ),
    );
  }

  Widget _buildWaitingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Colors.green),
          const SizedBox(height: 20),
          Text(
            "Waiting for live data...",
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "Your sensor will start transmitting shortly 🌱",
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveCard() {
    return Card(
      elevation: 6,
      color: Colors.green[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Live PPM: ",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              _latestPPM.toStringAsFixed(2),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _latestPPM > 600
                    ? Colors.red
                    : (_latestPPM > 300 ? Colors.orange : Colors.green),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGraph() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SizedBox(
        height: 300,
        child: LineChart(
          LineChartData(
            minY: 0,
            maxY: _maxY,
            gridData: FlGridData(show: true),
            borderData: FlBorderData(
              show: true,
              border: Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                axisNameWidget: const Text(
                  "PPM",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 42,
                  getTitlesWidget: (value, meta) {
                    if (value % 200 == 0) {
                      return Text(value.toInt().toString());
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                axisNameWidget: const Text(
                  "Time",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: _dataPoints,
                isCurved: true,
                gradient: const LinearGradient(
                  colors: [Colors.green, Colors.orange, Colors.red],
                ),
                barWidth: 4,
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.green.withOpacity(0.3),
                      Colors.orange.withOpacity(0.2),
                      Colors.red.withOpacity(0.1),
                    ],
                  ),
                ),
                dotData: FlDotData(show: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
