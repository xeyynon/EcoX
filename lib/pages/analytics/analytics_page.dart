import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _data = [];
  DateTimeRange? _selectedRange;

  double _co2Avg = 0;
  double _no2Avg = 0;
  double _pm25Avg = 0;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    QuerySnapshot snapshot = await _firestore
        .collection('devices')
        .orderBy('timestamp')
        .get();

    List<Map<String, dynamic>> tempData = snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'timestamp': (data['timestamp'] as Timestamp).toDate(),
        'CO2': (data['CO2'] ?? 0).toDouble(),
        'NO2': (data['NO2'] ?? 0).toDouble(),
        'PM25': (data['PM2.5'] ?? 0).toDouble(),
      };
    }).toList();

    setState(() {
      _data = tempData;
      _computeAverages();
    });
  }

  void _computeAverages() {
    if (_data.isEmpty) return;
    final filtered = _selectedRange == null
        ? _data
        : _data
              .where(
                (d) =>
                    d['timestamp'].isAfter(_selectedRange!.start) &&
                    d['timestamp'].isBefore(_selectedRange!.end),
              )
              .toList();

    if (filtered.isEmpty) return;

    _co2Avg =
        filtered.map((e) => e['CO2'] as double).reduce((a, b) => a + b) /
        filtered.length;
    _no2Avg =
        filtered.map((e) => e['NO2'] as double).reduce((a, b) => a + b) /
        filtered.length;
    _pm25Avg =
        filtered.map((e) => e['PM25'] as double).reduce((a, b) => a + b) /
        filtered.length;
  }

  Future<void> _pickDateRange() async {
    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedRange = picked;
        _computeAverages();
      });
    }
  }

  Widget _buildSummaryCard(String title, double value, Color color) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 6,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.6), color],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value.toStringAsFixed(2),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _getSpots(String gas) {
    final filtered = _selectedRange == null
        ? _data
        : _data
              .where(
                (d) =>
                    d['timestamp'].isAfter(_selectedRange!.start) &&
                    d['timestamp'].isBefore(_selectedRange!.end),
              )
              .toList();

    return filtered.asMap().entries.map((entry) {
      final idx = entry.key.toDouble();
      final val = entry.value[gas] as double;
      return FlSpot(idx, val);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Analytics"),
        centerTitle: true,
        backgroundColor: Colors.blue[700],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
            // or use AppRoutes.dashboard if you have a routes class
          },
        ),
      ),
      body: _data.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Date range picker
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedRange == null
                            ? "All Time"
                            : "${DateFormat.yMd().format(_selectedRange!.start)} - ${DateFormat.yMd().format(_selectedRange!.end)}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _pickDateRange,
                        child: const Text("Pick Date Range"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Summary cards
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildSummaryCard("CO2 Avg", _co2Avg, Colors.green),
                      _buildSummaryCard("NO2 Avg", _no2Avg, Colors.orange),
                      _buildSummaryCard("PM2.5 Avg", _pm25Avg, Colors.red),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Line Charts
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 6,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      height: 300,
                      child: LineChart(
                        LineChartData(
                          minY: 0,
                          maxY: 1500,
                          gridData: FlGridData(show: true),
                          borderData: FlBorderData(
                            show: true,
                            border: Border.all(
                              color: Colors.grey.withOpacity(0.3),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: _getSpots("CO2"),
                              isCurved: true,
                              color: Colors.green,
                              barWidth: 3,
                              belowBarData: BarAreaData(
                                show: true,
                                color: Colors.green.withOpacity(0.2),
                              ),
                            ),
                            LineChartBarData(
                              spots: _getSpots("NO2"),
                              isCurved: true,
                              color: Colors.orange,
                              barWidth: 3,
                              belowBarData: BarAreaData(
                                show: true,
                                color: Colors.orange.withOpacity(0.2),
                              ),
                            ),
                            LineChartBarData(
                              spots: _getSpots("PM25"),
                              isCurved: true,
                              color: Colors.red,
                              barWidth: 3,
                              belowBarData: BarAreaData(
                                show: true,
                                color: Colors.red.withOpacity(0.2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
