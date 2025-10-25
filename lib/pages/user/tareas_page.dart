import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/tarea_card.dart';

class TareasPage extends StatelessWidget {
  final String userId;

  const TareasPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Mis Tareas', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.blue.shade700,
          bottom: TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Pendientes', icon: Icon(Icons.list_alt)),
              Tab(text: 'Completadas', icon: Icon(Icons.check_circle)),
            ],
          ),
        ),
        body: StreamBuilder<DocumentSnapshot>(
          stream: userRef.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return Center(child: Text('No se encontró el usuario'));
            }

            final userData = snapshot.data!.data() as Map<String, dynamic>;
            final works = (userData['works'] ?? {}) as Map<String, dynamic>;

            if (works.isEmpty) {
              return Center(child: Text('No hay tareas asignadas 😴'));
            }

            final pendingTasks = <MapEntry<String, dynamic>>[];
            final completedTasks = <MapEntry<String, dynamic>>[];
            for (final task in works.entries) {
              final taskData = task.value as Map<String, dynamic>;
              if (taskData['is_completed'] ?? false) {
                completedTasks.add(task);
              } else {
                pendingTasks.add(task);
              }
            }

            return TabBarView(
              children: [
                if (pendingTasks.isEmpty)
                  Center(child: Text('¡No tienes tareas pendientes! 🎉'))
                else
                  ListView.builder(
                    padding: EdgeInsets.all(8.0),
                    itemCount: pendingTasks.length,
                    itemBuilder: (context, index) {
                      final task = pendingTasks[index];
                      return TareaCard(
                        userId: userId,
                        taskKey: task.key,
                        taskData: task.value as Map<String, dynamic>,
                      );
                    },
                  ),

                if (completedTasks.isEmpty)
                  Center(child: Text('Aún no has completado ninguna tarea.'))
                else
                  ListView.builder(
                    padding: EdgeInsets.all(8.0),
                    itemCount: completedTasks.length,
                    itemBuilder: (context, index) {
                      final task = completedTasks[index];
                      return TareaCard(
                        userId: userId,
                        taskKey: task.key,
                        taskData: task.value as Map<String, dynamic>,
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}