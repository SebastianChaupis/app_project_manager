import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class EditUserPage extends StatefulWidget {
  final DocumentSnapshot? userDoc;

  const EditUserPage({super.key, this.userDoc});

  @override
  State<EditUserPage> createState() => _EditUserPageState();
}

class _EditUserPageState extends State<EditUserPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _passwordController;
  late String _selectedRole;

  bool get _isEditMode => widget.userDoc != null;

  @override
  void initState() {
    super.initState();
    final userData = widget.userDoc?.data() as Map<String, dynamic>?;
    _nameController = TextEditingController(text: userData?['name'] ?? '');
    _emailController = TextEditingController(text: userData?['email'] ?? '');
    _phoneController = TextEditingController(text: userData?['phone'] ?? '');
    _passwordController = TextEditingController();
    _selectedRole = userData?['type'] ?? 'user';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();

    try {
      if (_isEditMode) {
        await widget.userDoc!.reference.update({
          'name': name,
          'phone': phone,
          'type': _selectedRole,
        });
      } else {
        final password = _passwordController.text.trim();
        final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final uid = credential.user!.uid;

        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'name': name,
          'email': email,
          'phone': phone,
          'type': _selectedRole,
          'works': {},
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Usuario ${(_isEditMode ? "actualizado" : "creado")} con éxito')),
      );
      Navigator.pop(context);

    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error de autenticación: ${e.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ocurrió un error: $e')),
      );
    }
  }

  Future<void> _deleteUser() async {
    try {
      await widget.userDoc!.reference.delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Usuario eliminado con éxito')),
      );
      Navigator.pop(context);
      Navigator.pop(context);

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al eliminar el usuario: $e')),
      );
    }
  }

  void _showDeleteConfirmationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirmar Eliminación'),
        content: Text('¿Estás seguro de que quieres eliminar este usuario? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar'),
          ),
          TextButton(
            onPressed: _deleteUser,
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Editar Usuario' : 'Crear Usuario'),
        backgroundColor: Colors.blue.shade700,
        actions: [
          if (_isEditMode)
            IconButton(
              icon: Icon(Icons.delete_outline),
              onPressed: _showDeleteConfirmationDialog,
              tooltip: 'Eliminar Usuario',
            ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildTextFormField(
                  controller: _nameController,
                  labelText: 'Nombre',
                  validator: (value) => value!.isEmpty ? 'El nombre es requerido' : null,
                ),
                SizedBox(height: 16),
                _buildTextFormField(
                  controller: _emailController,
                  labelText: 'Correo Electrónico',
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_isEditMode,
                  validator: (value) => value!.isEmpty ? 'El correo es requerido' : null,
                ),
                SizedBox(height: 16),
                _buildTextFormField(
                  controller: _phoneController,
                  labelText: 'Teléfono',
                  keyboardType: TextInputType.phone,
                ),
                SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() => _selectedRole = newValue);
                    }
                  },
                  items: <String>['user', 'leader']
                      .map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value == 'leader' ? 'Administrador' : 'Usuario'),
                    );
                  }).toList(),
                  decoration: _inputDecoration('Rol de Usuario'),
                ),
                if (!_isEditMode)
                  Padding(
                    padding: EdgeInsets.only(top: 16.0),
                    child: _buildTextFormField(
                      controller: _passwordController,
                      labelText: 'Contraseña',
                      obscureText: true,
                      validator: (value) {
                        if (_isEditMode) return null;
                        return value!.length < 6 ? 'La contraseña debe tener al menos 6 caracteres' : null;
                      },
                    ),
                  ),
                SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _saveUser,
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Guardar'),
                ),
              ],
            ),
          ),
        ),
      ),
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

  TextFormField _buildTextFormField({
    required TextEditingController controller,
    required String labelText,
    TextInputType? keyboardType,
    bool obscureText = false,
    bool enabled = true,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: _inputDecoration(labelText),
      keyboardType: keyboardType,
      obscureText: obscureText,
      enabled: enabled,
      validator: validator,
    );
  }
}
