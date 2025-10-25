import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  Future<Map<String, dynamic>>? _dashboardData;

  @override
  void initState() {
    super.initState();
    _dashboardData = _fetchDashboardData();
  }

  Future<Map<String, dynamic>> _fetchDashboardData() async {
    final usersSnapshot = await FirebaseFirestore.instance.collection('users').get();
    
    int totalUsers = usersSnapshot.docs.length;
    int pendingTasks = 0;
    int completedTasks = 0;
    Map<String, int> userTaskCounts = {};

    for (var userDoc in usersSnapshot.docs) {
      final userData = userDoc.data();
      int userCompletedTasks = 0;

      if (userData.containsKey('works') && userData['works'] is Map) {
        final works = userData['works'] as Map<String, dynamic>;
        
        for (var task in works.values) {
          if (task is Map && (task['is_completed'] ?? false)) {
            completedTasks++;
            userCompletedTasks++;
          } else {
            pendingTasks++;
          }
        }
      }

      if (userData['type'] != 'leader') {
        userTaskCounts[userData['name'] ?? 'Usuario desconocido'] = userCompletedTasks;
      }
    }

    final sortedUsers = userTaskCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    final leaderboard = Map.fromEntries(sortedUsers.take(5));

    return {
      'totalUsers': totalUsers,
      'pendingTasks': pendingTasks,
      'completedTasks': completedTasks,
      'leaderboard': leaderboard,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:  Text('Dashboard de Administrador',style: TextStyle(
          color : Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        )),
        backgroundColor: Colors.blue.shade700,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dashboardData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return  Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: \${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data == null) {
            return  Center(child: Text('No se pudieron cargar los datos.'));
          }

          final data = snapshot.data!;

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _dashboardData = _fetchDashboardData();
              });
            },
            child: ListView(
              padding:  EdgeInsets.all(16.0),
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics:  NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: [
                    _buildStatCard('Usuarios Totales', data['totalUsers'].toString(), Icons.people, Colors.blue),
                    _buildStatCard('Tareas Pendientes', data['pendingTasks'].toString(), Icons.list_alt, Colors.orange),
                    _buildStatCard('Tareas Completadas', data['completedTasks'].toString(), Icons.check_circle, Colors.green),
                  ],
                ),
                 SizedBox(height: 24),
                Text(
                  'Top 5 Empleados (por tareas completadas)',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                 SizedBox(height: 8),
                Card(
                  child: Column(
                    children: (data['leaderboard'] as Map<String, int>).entries.map((entry) {
                      return ListTile(
                        leading:  Icon(Icons.emoji_events, color: Colors.amber),
                        title: Text(entry.key),
                        trailing: Text(
                          entry.value.toString(),
                          style:  TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding:  EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: color),
             SizedBox(height: 8),
            Text(
              title,
              style:  TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            Text(
              value,
              style:  TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
