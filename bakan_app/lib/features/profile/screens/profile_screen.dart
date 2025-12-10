import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:bakan_app/shared/models/models.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  Profile? _profile;
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();

  // Bank Accounts state
  List<Map<String, dynamic>> _bankAccounts = [];
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _checkAdminRole();
  }

  Future<void> _checkAdminRole() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      
      final List<dynamic> roles = await Supabase.instance.client
          .from('user_roles')
          .select()
          .eq('user_id', userId);
      
      // print('Roles found: $roles'); 
      final isAdmin = roles.any((r) => r['role'] == 'admin' || r['role'] == 'moderador');

      if (mounted) {
        if (isAdmin) {
          setState(() => _isAdmin = true);
          // Temporary feedback to confirm it worked
          // ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("DEBUG: Rol Admin Detectado"), duration: Duration(seconds: 1)));
        } else {
             // Debug why not found?
             // ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("DEBUG: Roles encontrados: ${roles.length}"), duration: Duration(seconds: 1)));
        }
      }
    } catch (e) {
      if (mounted) {
         // Show error if it failed seriously
         // ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error verificando rol: $e")));
      }
    }
  }

  Future<void> _loadProfile() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      
      // Load Profile
      final profileData = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();
      
      // Load Bank Accounts
      final accountsData = await Supabase.instance.client
          .from('perfiles_financieros')
          .select()
          .eq('usuario_id', userId);

      setState(() {
        _profile = Profile.fromJson(profileData);
        _bankAccounts = List<Map<String, dynamic>>.from(accountsData);
        _nameController.text = _profile?.nombreCompleto ?? '';
        _phoneController.text = _profile?.telefono ?? '';
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateProfile() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;
      await Supabase.instance.client.from('profiles').update({
        'telefono': _phoneController.text,
        // Name usually read-only after ID check, but allowed here for demo
        'nombre_completo': _nameController.text, 
      }).eq('id', userId);
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil actualizado')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _addBankAccount() async {
    // Show dialog to add account
    final bancoController = TextEditingController();
    final cuentaController = TextEditingController();
    
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Agregar Cuenta Bancaria"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: bancoController, decoration: const InputDecoration(labelText: "Banco (ej. BCP)")),
            TextField(controller: cuentaController, decoration: const InputDecoration(labelText: "Número de Cuenta / CCI")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () async {
              try {
                final userId = Supabase.instance.client.auth.currentUser!.id;
                await Supabase.instance.client.from('perfiles_financieros').insert({
                  'usuario_id': userId,
                  'banco': bancoController.text,
                  'numero_cuenta': cuentaController.text,
                  'tipo_cuenta': 'ahorros', // Default
                  'esta_activo': true,
                });
                if (!context.mounted) return;
                Navigator.pop(context);
                _loadProfile(); // Refresh
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text("Guardar"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: const Text("Mi Perfil"),
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined, color: BakanTheme.primaryColor),
              onPressed: () => context.push('/admin'),
              tooltip: "Panel Admin",
            )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Identity Header
            Center(
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: Color(0xFFE2E8F0),
                    child: Icon(Icons.person, size: 40, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 16),
                  Text(_profile?.nombreCompleto ?? "Usuario", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                    Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getVerificationColor(_profile?.estadoVerificacion).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getVerificationText(_profile?.estadoVerificacion),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _getVerificationColor(_profile?.estadoVerificacion),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Personal Info Form
            const Text("Datos Personales", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Nombre Completo", prefixIcon: Icon(Icons.person_outline)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: "Teléfono", prefixIcon: Icon(Icons.phone_outlined)),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _updateProfile,
                child: const Text("Guardar Cambios"),
              ),
            ),
            const SizedBox(height: 48),

            // Bank Accounts Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Cuentas Bancarias", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: _addBankAccount,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text("Agregar"),
                )
              ],
            ),
            const SizedBox(height: 8),
            if (_bankAccounts.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(8)),
                child: const Center(child: Text("No tienes cuentas registradas para recibir pagos.", style: TextStyle(color: Colors.grey))),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _bankAccounts.length,
                itemBuilder: (context, index) {
                  final acc = _bankAccounts[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.account_balance, color: BakanTheme.primaryColor),
                      title: Text(acc['banco'] ?? 'Banco'),
                      subtitle: Text(acc['numero_cuenta'] ?? '****'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () async {
                           // Delete logic
                           await Supabase.instance.client.from('perfiles_financieros').delete().eq('id', acc['id']);
                           _loadProfile();
                        },
                      ),
                    ),
                  );
                },
              ),
              
            const SizedBox(height: 48),
            // Verification Section (Mock for now)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(12),
                color: Colors.blue.withValues(alpha: 0.05),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_user_outlined, color: BakanTheme.primaryColor),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Verificación de Identidad", style: TextStyle(fontWeight: FontWeight.bold)),
                        Text("Sube tu DNI para aumentar tus límites.", style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Funcionalidad de carga de documentos próximamente no disponible.")),
                      );
                    },
                    child: const Text("Verificar"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
             // BOOTSTRAP: Claim Owner Button (Only if no role)
             if (!_isAdmin)
               Center(
                 child: TextButton(
                   onPressed: () async {
                     try {
                        await Supabase.instance.client.rpc('claim_owner_role');
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("¡Felicidades! Ahora eres el Administrador.")));
                          _checkAdminRole();
                        }
                     } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error: Ya existe un admin o ocurrió un problema.")));
                        }
                     }
                   },
                   child: const Text("CLICK AQUÍ PARA RECLAMAR ROL DE DUEÑO", style: TextStyle(color: BakanTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 14)),
                 ),
               )
          ],
        ),
      ),
      bottomNavigationBar: null,
    );
  }
  Color _getVerificationColor(EstadoVerificacion? status) {
    switch (status) {
      case EstadoVerificacion.verificado: return Colors.green;
      case EstadoVerificacion.pendiente: return Colors.blue;
      case EstadoVerificacion.rechazado: return Colors.red;
      default: return Colors.orange;
    }
  }

  String _getVerificationText(EstadoVerificacion? status) {
    if (status == null) return "NO VERIFICADO";
    switch (status) {
      case EstadoVerificacion.noVerificado: return "NO VERIFICADO";
      case EstadoVerificacion.pendiente: return "PENDIENTE";
      case EstadoVerificacion.verificado: return "VERIFICADO";
      case EstadoVerificacion.rechazado: return "RECHAZADO";
    }
  }
}
