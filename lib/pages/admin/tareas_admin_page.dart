import 'package:appmetro/widgets/admin_task_list.dart';
import 'package:flutter/material.dart';

class TareasAdminPage extends StatefulWidget {
  const TareasAdminPage({super.key});

  @override
  State<TareasAdminPage> createState() => _TareasAdminPageState();
}

class _TareasAdminPageState extends State<TareasAdminPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Administrar Tareas',style: TextStyle(
          color : Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        )),
        backgroundColor: Colors.blue.shade700,
      ),
      body: UserTaskExpansionList(),
    );
  }
}