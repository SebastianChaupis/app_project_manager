import 'package:flutter/material.dart';

class TareasList extends StatelessWidget {
  final Map<String, dynamic> works;

  const TareasList({super.key, required this.works});

  @override
  Widget build(BuildContext context) {
    if (works.isEmpty) {
      return Text(
        'No hay tareas asignadas 😴',
        style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
      );
    }

    // Convertimos el mapa en una lista de entradas
    final tareas = works.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '📋 Mis tareas',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 12),

        // Listado de tarjetas
        ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: tareas.length,
          itemBuilder: (context, index) {
            final tarea = tareas[index];
            final data = tarea.value as Map<String, dynamic>;

            return Card(
              elevation: 3,
              margin: EdgeInsets.symmetric(vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: Icon(Icons.task, color: Colors.blue),
                title: Text(
                  data['name'] ?? 'Tarea sin nombre',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '🕓 Inicio: ${data['time_start'] ?? 'Sin fecha'}',
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}