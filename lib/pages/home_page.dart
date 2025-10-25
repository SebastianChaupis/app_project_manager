import 'package:appmetro/pages/admin/admin_dashboard_page.dart';
import 'package:appmetro/pages/admin/admin_users_page.dart';
import 'package:appmetro/pages/login_page.dart';
import 'package:appmetro/pages/user/profile_page.dart';
import 'package:appmetro/pages/admin/tareas_admin_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:appmetro/pages/user/tareas_page.dart';

class HomePage extends StatefulWidget {
  final Map<String, dynamic> userData;

  const HomePage({super.key, required this.userData});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _userStream;

  @override
  void initState() {
    super.initState();
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      _userStream = FirebaseFirestore.instance.collection('users').doc(userId).snapshots();
    } else {
      _userStream = Stream.error('Usuario no autenticado');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            body: Center(
              child: Text('Error al cargar los datos del usuario.'),
            ),
          );
        }

        final userData = snapshot.data!.data()!;
        final bool isLeader = userData['type'] == 'leader';

        return Scaffold(
          appBar: AppBar(
            title: Text(isLeader ? 'PANEL ADMINISTRADOR' : 'INICIO', 
              style: TextStyle(
              color : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            )
            ),
            elevation: 0,
            backgroundColor: isLeader ? Colors.blue.shade700 : Colors.blue.shade500,
            centerTitle: true,
          ),
          drawer: _buildDrawer(context, userId, userData),
          body: _buildBody(context, userId, isLeader, userData),
        );
      },
    );
  }

  Drawer _buildDrawer(BuildContext context, String? userId, Map<String, dynamic> userData) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(userData['name'] ?? 'Usuario', style: TextStyle(fontWeight: FontWeight.bold,fontSize: 20)),
            accountEmail: null,
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                (userData['name']?.substring(0, 1).toUpperCase() ?? 'U'),
                style: TextStyle(fontSize: 24, color: Colors.blue),
              ),
            ),
            decoration: BoxDecoration(
              color: userData['type'] == 'leader' ? Colors.blue.shade700 : Colors.blue.shade500,
            ),
          ),
          if (userData['type'] == 'leader') ...[
            ListTile(
              leading: Icon(Icons.dashboard),
              title: Text('Dashboard'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AdminDashboardPage()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.edit_document),
              title: Text('Administrar Tareas'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => TareasAdminPage()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.manage_accounts),
              title: Text('Gestionar Usuarios'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AdminUsersPage()),
                );
              },
            ),
          ],
          if (userData['type'] == 'user')
            ListTile(
              leading: Icon(Icons.book),
              title: Text('Mis Tareas'),
              onTap: () {
                Navigator.pop(context);
                if (userId != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => TareasPage(userId: userId)),
                  );
                }
              },
            ),
          Divider(),
          ListTile(
            leading: Icon(Icons.person_outline),
            title: Text('Mi Perfil'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ProfilePage(userData: userData)),
              );
            },
          ),
          ListTile(
            leading: Icon(Icons.logout),
            title: Text('Cerrar sesión'),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => LoginPage()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, String? userId, bool isLeader, Map<String, dynamic> userData) {
    return ListView(
      padding: EdgeInsets.all(16.0),
      children: [
        Text(
          'Bienvenido, ${userData['name'] ?? 'Usuario'}!',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 24),
        if (isLeader)
          _buildAdminView(context)
        else
          _buildUserView(context, userId, userData),
      ],
    );
  }

  Widget _buildUserView(BuildContext context, String? userId, Map<String, dynamic> userData) {
    final works = (userData['works'] ?? {}) as Map<String, dynamic>;
    int pendingTasks = 0;
    int completedTasks = 0;

    for (var task in works.values) {
      if (task is Map && (task['is_completed'] ?? false)) {
        completedTasks++;
      } else {
        pendingTasks++;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resumen de tus tareas',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildStatCard('Pendientes', pendingTasks.toString(), Icons.list_alt_outlined, Colors.orange)),
            SizedBox(width: 16),
            Expanded(child: _buildStatCard('Completadas', completedTasks.toString(), Icons.check_circle_outline, Colors.green)),
          ],
        ),
        SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: Icon(Icons.arrow_forward),
            label: Text('Ver mis tareas'),
            onPressed: () {
              if (userId != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => TareasPage(userId: userId)),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 16),
              textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAdminView(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Acceso Rapido :',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.grey[600],  
          )
        ),
        SizedBox(height: 16),
        _buildActionCard(
          context,
          title: 'Dashboard',
          icon: Icons.dashboard_outlined,
          color: Colors.teal,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => AdminDashboardPage())),
        ),
        SizedBox(height: 12),
        _buildActionCard(
          context,
          title: 'Gestionar Usuarios',
          icon: Icons.manage_accounts_outlined,
          color: Colors.indigo,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => AdminUsersPage())),
        ),
        SizedBox(height: 12),
        _buildActionCard(
          context,
          title: 'Administrar Tareas',
          icon: Icons.edit_document,
          color: Colors.amber.shade800,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => TareasAdminPage())),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: color),
            SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(title, style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, {required String title, required IconData icon, required Color color, required VoidCallback onTap}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, size: 40, color: color),
              SizedBox(width: 16),
              Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              Spacer(),
              Icon(Icons.arrow_forward_ios, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}