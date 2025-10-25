import 'package:appmetro/pages/admin/edit_user_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminUsersPage extends StatelessWidget {
  const AdminUsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:  Text('Gestionar Usuarios',style: TextStyle(
          color : Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        )),
        backgroundColor: Colors.blue.shade700,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').orderBy('name').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return  Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return  Center(child: Text('No se encontraron usuarios.'));
          }

          final userDocs = snapshot.data!.docs;

          return ListView.builder(
            padding:  EdgeInsets.all(8.0),
            itemCount: userDocs.length,
            itemBuilder: (context, index) {
              final userDoc = userDocs[index];
              final userData = userDoc.data() as Map<String, dynamic>;
              final String name = userData['name'] ?? 'Usuario sin nombre';
              final String email = userData['email'] ?? 'Sin email';
              final String role = userData['type'] ?? 'user';

              return Card(
                elevation: 2,
                margin:  EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    child: Text(
                      name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'U',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade800),
                    ),
                  ),
                  title: Text(name, style:  TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(email),
                       SizedBox(height: 4),
                      Chip(
                        label: Text(role),
                        backgroundColor: role == 'leader' ? Colors.amber.shade100 : Colors.grey.shade200,
                        padding: EdgeInsets.zero,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: role == 'leader' ? Colors.amber.shade900 : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon:  Icon(Icons.edit_outlined),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditUserPage(userDoc: userDoc),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>  EditUserPage(),
            ),
          );
        },
        label:  Text('Crear Usuario'),
        icon:  Icon(Icons.add),
      ),
    );
  }
}
