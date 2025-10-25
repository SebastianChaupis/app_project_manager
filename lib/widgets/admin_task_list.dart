import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserTaskExpansionList extends StatefulWidget {
  const UserTaskExpansionList({super.key});

  @override
  State<UserTaskExpansionList> createState() => _UserTaskExpansionListState();
}

class _UserTaskExpansionListState extends State<UserTaskExpansionList> {

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('type', isEqualTo: 'user')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text('No hay usuarios con el rol "user".'),
          );
        }

        final userDocs = snapshot.data!.docs;

        return ListView.builder(
          padding: EdgeInsets.all(8.0),
          itemCount: userDocs.length,
          itemBuilder: (context, index) {
            final userDoc = userDocs[index];
            final userData = userDoc.data() as Map<String, dynamic>;
            final String name = userData['name'] ?? 'Usuario sin nombre';
            final works = userData['works'] as Map<String, dynamic>? ?? {};
            final taskEntries = works.entries.toList();

            return Card(
              elevation: 2,
              margin: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias, // Ensures the ExpansionTile respects the Card's shape
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue.shade100,
                  child: Text(
                    name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'U',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade800),
                  ),
                ),
                title: Text(name.toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${taskEntries.length} tareas'),
                children: [
                  Padding(
                    padding: EdgeInsets.all(16.0).copyWith(top: 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (taskEntries.isEmpty)
                          Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 16.0),
                              child: Text('Este usuario no tiene tareas asignadas.'),
                            ),
                          )
                        else
                          ...taskEntries.map((taskEntry) {
                            final taskData = taskEntry.value as Map<String, dynamic>;
                            final taskName = taskData['name'] ?? 'Sin nombre';
                            final isCompleted = taskData['is_completed'] ?? false;

                            return ListTile(
                              title: Text(taskName),
                              subtitle: Padding(
                                padding: EdgeInsets.only(top: 4.0),
                                child: Chip(
                                  label: Text(
                                    isCompleted ? 'Terminado' : 'Pendiente',
                                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                  backgroundColor: isCompleted ? Colors.green : Colors.orange,
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              dense: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.edit_outlined, color: Colors.blue),
                                    onPressed: () => _showEditTaskDialog(userDoc, taskEntry.key, taskName),
                                    tooltip: 'Editar Tarea',
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _showDeleteTaskDialog(userDoc, taskEntry.key),
                                    tooltip: 'Eliminar Tarea',
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        Divider(),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            icon: Icon(Icons.add),
                            label: Text('Añadir Tarea'),
                            onPressed: () => _showAddTaskDialog(userDoc),
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration(String labelText) {
    return InputDecoration(
      labelText: labelText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Future<void> _showEditTaskDialog(
      DocumentSnapshot userDoc, String taskKey, String currentTaskName) async {
    final taskNameController = TextEditingController(text: currentTaskName);
    return showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Editar Tarea'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: TextField(
            controller: taskNameController,
            decoration: _inputDecoration('Nuevo nombre de la tarea'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newTaskName = taskNameController.text.trim();
                if (newTaskName.isEmpty) return;

                Navigator.pop(dialogContext);

                final userRef = userDoc.reference;
                final userData = userDoc.data() as Map<String, dynamic>? ?? {};
                final works = Map<String, dynamic>.from(userData['works'] as Map? ?? {});

                if (works.containsKey(taskKey)) {
                  works[taskKey]['name'] = newTaskName;
                  try {
                    await userRef.update({'works': works});
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Tarea actualizada con éxito')),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al actualizar la tarea: $e')),
                    );
                  }
                }
              },
              child: Text('Guardar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDeleteTaskDialog(DocumentSnapshot userDoc, String taskKey) async {
    return showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Confirmar Eliminación'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Text('¿Estás seguro de que quieres eliminar esta tarea? Esta acción no se puede deshacer.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(dialogContext);

                final userRef = userDoc.reference;
                final userData = userDoc.data() as Map<String, dynamic>? ?? {};
                final works = Map<String, dynamic>.from(userData['works'] as Map? ?? {});

                if (works.containsKey(taskKey)) {
                  works.remove(taskKey);
                  try {
                    await userRef.update({'works': works});
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Tarea eliminada con éxito')),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al eliminar la tarea: $e')),
                    );
                  }
                }
              },
              child: Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddTaskDialog(DocumentSnapshot userDoc) async {
    final taskNameController = TextEditingController();
    return showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Añadir Nueva Tarea'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: TextField(
            controller: taskNameController,
            decoration: _inputDecoration('Nombre de la tarea'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final taskName = taskNameController.text.trim();
                if (taskName.isEmpty) return;

                Navigator.pop(dialogContext);

                final userRef = userDoc.reference;
                final userData = userDoc.data() as Map<String, dynamic>? ?? {};
                final works = Map<String, dynamic>.from(userData['works'] as Map? ?? {});
                final newTaskId = 'tarea_${DateTime.now().millisecondsSinceEpoch}';

                works[newTaskId] = {
                  'name': taskName,
                  'is_completed': false,
                  'is_running': false,
                  'duration': 0,
                  'time_start': null,
                  'time_end': null,
                };

                try {
                  await userRef.update({'works': works});
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Tarea añadida con éxito')),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error al añadir tarea: $e')),
                  );
                }
              },
              child: Text('Añadir'),
            ),
          ],
        );
      },
    );
  }
}