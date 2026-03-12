import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  late Future<_AnalyticsData> _analyticsFuture;

  @override
  void initState() {
    super.initState();
    _analyticsFuture = _loadAnalytics();
  }

  // -----------------------------
  // Data loading & processing
  // -----------------------------
  Future<_AnalyticsData> _loadAnalytics() async {
    // We only need createdAt and role fields -> fetch docs but extract minimal fields
    final usersSnap = await _db.collection('users').get();
    final sellersSnap = await _db.collection('sellers').get();
    final propsSnap = await _db.collection('properties').get();

    // collect timestamps and roles from users + sellers (sellers may be in sellers collection)
    final List<Timestamp?> userCreated = usersSnap.docs
        .map((d) => (d.data()['createdAt'] as Timestamp?))
        .toList();
    final List<String> userRoles = usersSnap.docs
        .map((d) => (d.data()['role'] as String?) ?? 'user')
        .toList();

    final List<Timestamp?> sellerCreated = sellersSnap.docs
        .map((d) => (d.data()['createdAt'] as Timestamp?))
        .toList();
    final List<String> sellerRoles = sellersSnap.docs
        .map((d) => (d.data()['role'] as String?) ?? 'seller')
        .toList();

    final List<Timestamp?> propCreated = propsSnap.docs
        .map((d) => (d.data()['createdAt'] as Timestamp?))
        .toList();

    // build combined lists for role distribution: prefer 'role' in users collection,
    // sellers collection items count as role 'seller' (but if seller docs have role field, we use it)
    final List<String> rolesCombined = [...userRoles, ...sellerRoles];

    // Build monthly buckets for last 12 months
    final DateTime now = DateTime.now();
    final List<DateTime> months = List.generate(12, (i) {
      final d = DateTime(now.year, now.month - (11 - i), 1);
      return d;
    });

    // helper to convert timestamp to monthKey like '2025-07'
    String monthKeyFromTS(Timestamp? ts) {
      if (ts == null) return '';
      final dt = ts.toDate();
      return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
    }

    // prepare maps
    final Map<String, int> usersByMonth = {
      for (var m in months)
        '${m.year}-${m.month.toString().padLeft(2, '0')}': 0,
    };
    final Map<String, int> propsByMonth = {
      for (var m in months)
        '${m.year}-${m.month.toString().padLeft(2, '0')}': 0,
    };

    // Count users (users collection)
    for (var ts in userCreated) {
      if (ts == null) continue;
      final key = monthKeyFromTS(ts);
      if (usersByMonth.containsKey(key)) {
        usersByMonth[key] = usersByMonth[key]! + 1;
      }
    }

    // Count properties
    for (var ts in propCreated) {
      if (ts == null) continue;
      final key = monthKeyFromTS(ts);
      if (propsByMonth.containsKey(key)) {
        propsByMonth[key] = propsByMonth[key]! + 1;
      }
    }

    // Role distribution counts
    final Map<String, int> roleCounts = {'user': 0, 'seller': 0, 'admin': 0};
    for (var r in rolesCombined) {
      final rr = (r ?? 'user').toString().toLowerCase();
      if (roleCounts.containsKey(rr)) {
        roleCounts[rr] = roleCounts[rr]! + 1;
      } else {
        // treat unknown as user
        roleCounts['user'] = roleCounts['user']! + 1;
      }
    }

    // Summary (last 30 days)
    final DateTime last30 = now.subtract(const Duration(days: 30));
    int signups30 = 0;
    for (var ts in userCreated) {
      if (ts == null) continue;
      if (ts.toDate().isAfter(last30)) signups30++;
    }
    int props30 = 0;
    for (var ts in propCreated) {
      if (ts == null) continue;
      if (ts.toDate().isAfter(last30)) props30++;
    }

    return _AnalyticsData(
      months: months,
      usersByMonth: usersByMonth,
      propsByMonth: propsByMonth,
      roleCounts: roleCounts,
      signups30: signups30,
      props30: props30,
    );
  }

  // -----------------------------
  // UI & Chart helpers
  // -----------------------------
  List<FlSpot> _mapToSpots(Map<String, int> map) {
    final entries = map.entries.toList();
    // We will position x as index 0..n-1
    return List.generate(
      entries.length,
      (i) => FlSpot(i.toDouble(), (entries[i].value).toDouble()),
    );
  }

  List<String> _mapKeysFormatted(Map<String, int> map) {
    return map.keys.map((k) {
      final parts = k.split('-');
      if (parts.length < 2) return k;
      final month = int.tryParse(parts[1]) ?? 1;
      final year = int.tryParse(parts[0]) ?? 0;
      return DateFormat('MMM yy').format(DateTime(year, month));
    }).toList();
  }

  Widget _lineChartWidget(
    List<FlSpot> spots,
    List<String> labels,
    Color color,
  ) {
    if (spots.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= labels.length) {
                    return const SizedBox.shrink();
                  }

                  return SideTitleWidget(
                    axisSide: AxisSide.bottom,
                    space: 8,
                    child: Transform.rotate(
                      angle: -0.5,
                      child: Text(
                        labels[idx],
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 40),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          minY: 0,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              dotData: FlDotData(show: true),
              color: color,
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.15),
              ),
              barWidth: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _pieChart(Map<String, int> roleCounts) {
    final total = roleCounts.values.fold<int>(0, (a, b) => a + b);
    final sections = <PieChartSectionData>[];

    final colors = {
      'user': Colors.blue,
      'seller': Colors.green,
      'admin': Colors.orange,
    };

    int i = 0;
    roleCounts.forEach((k, v) {
      final percent = total == 0 ? 0.0 : (v / total) * 100;
      sections.add(
        PieChartSectionData(
          color: colors[k] ?? Colors.grey,
          value: v.toDouble(),
          title: v == 0 ? '' : '${percent.toStringAsFixed(0)}%',
          radius: 50,
          titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
      i++;
    });

    return SizedBox(
      height: 200,
      child: PieChart(
        PieChartData(
          sections: sections,
          sectionsSpace: 2,
          centerSpaceRadius: 28,
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }

  // -----------------------------
  // Main build
  // -----------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: FutureBuilder<_AnalyticsData>(
        future: _analyticsFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final data = snap.data!;
          final userSpots = _mapToSpots(data.usersByMonth);
          final propSpots = _mapToSpots(data.propsByMonth);
          final labels = _mapKeysFormatted(data.usersByMonth);

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _analyticsFuture = _loadAnalytics());
              await _analyticsFuture;
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary cards row
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          'New signups (30d)',
                          data.signups30.toString(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(
                          'New properties (30d)',
                          data.props30.toString(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Monthly User Signups - Line Chart
                  const Text(
                    'Monthly User Signups (last 12 months)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  _lineChartWidget(userSpots, labels, Colors.blue),
                  const SizedBox(height: 18),

                  // Monthly Property Uploads - Line Chart
                  const Text(
                    'Monthly Property Uploads (last 12 months)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  _lineChartWidget(propSpots, labels, Colors.green),
                  const SizedBox(height: 18),

                  // Role distribution pie
                  const Text(
                    'Role Distribution',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _pieChart(data.roleCounts)),
                      const SizedBox(width: 12),
                      // legend
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: data.roleCounts.entries.map((e) {
                            final color = (e.key == 'user')
                                ? Colors.blue
                                : (e.key == 'seller')
                                ? Colors.green
                                : Colors.orange;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6.0,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    color: color,
                                  ),
                                  const SizedBox(width: 8),
                                  Text('${e.key.toUpperCase()} — ${e.value}'),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Small raw table of months -> counts (useful for quick cross-check)
                  const Text(
                    'Monthly Data (debug)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        children: data.usersByMonth.entries.map((entry) {
                          final label = DateFormat('MMM yy').format(
                            DateTime(
                              int.parse(entry.key.split('-')[0]),
                              int.parse(entry.key.split('-')[1]),
                            ),
                          );
                          final pcount = data.propsByMonth[entry.key] ?? 0;
                          return ListTile(
                            dense: true,
                            title: Text(label),
                            trailing: Text(
                              'Users ${entry.value}  •  Props $pcount',
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _summaryCard(String title, String value) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------
// Internal data holder
// -----------------------------
class _AnalyticsData {
  final List<DateTime> months;
  final Map<String, int> usersByMonth;
  final Map<String, int> propsByMonth;
  final Map<String, int> roleCounts;
  final int signups30;
  final int props30;

  _AnalyticsData({
    required this.months,
    required this.usersByMonth,
    required this.propsByMonth,
    required this.roleCounts,
    required this.signups30,
    required this.props30,
  });
}
