import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminTeamScreen extends StatefulWidget {
  const AdminTeamScreen({super.key});

  @override
  State<AdminTeamScreen> createState() => _AdminTeamScreenState();
}

class _AdminTeamScreenState extends State<AdminTeamScreen> {
  // final _emailController = TextEditingController(); // Unused
  List<Map<String, dynamic>> _staff = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTeam();
  }

  Future<void> _loadTeam() async {
    setState(() => _isLoading = true);
    try {
      // Join profiles to get names. 
      // Note: Supabase join syntax requires foreign key. user_roles.user_id -> profiles.id
      final data = await Supabase.instance.client
          .from('user_roles')
          .select('*, profiles(nombre_completo, id)')
          .inFilter('role', ['admin', 'moderador'])
          .order('created_at');
          
      setState(() {
        _staff = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
       if (mounted) setState(() => _isLoading = false);
       // debugPrint('Error loading team: $e');
    }
  }

  Future<void> _promoteUser(String userId, String role) async {
    try {
      // Check if role exists for user, update or insert
      final existing = await Supabase.instance.client
          .from('user_roles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (existing != null) {
        await Supabase.instance.client
            .from('user_roles')
            .update({'role': role})
            .eq('id', existing['id']);
      } else {
        await Supabase.instance.client.from('user_roles').insert({
          'user_id': userId,
          'role': role,
        });
      }
      
      _loadTeam();
      if (mounted) Navigator.pop(context);
      
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _showAddMemberDialog() async {
     // Since we cannot easily search by Email without an Edge Function (due to security),
     // We will rely on "Search by User ID" or "Search by Exact Name in Profiles" for MVP.
     // To make it friendly, let's assume we can paste a User ID (found in their profile? no, bad UX).
     // BETTER MVP: List ALL users (paginated) and have a "Promote" button.
     
     showModalBottomSheet(
       context: context, 
       isScrollControlled: true,
       builder: (context) => _UserSearchSheet(onPromote: _promoteUser),
     );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gestión de Equipo")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddMemberDialog,
        icon: const Icon(Icons.person_add),
        label: const Text("Agregar Staff"),
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _staff.length,
              itemBuilder: (context, index) {
                final item = _staff[index];
                final profile = item['profiles'];
                final String name = profile != null ? profile['nombre_completo'] : 'Usuario Desconocido';
                final String role = item['role'];
                final bool isMe = Supabase.instance.client.auth.currentUser?.id == item['user_id'];

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: role == 'admin' ? Colors.purple : Colors.blue,
                    child: Icon(role == 'admin' ? Icons.security : Icons.support_agent, color: Colors.white),
                  ),
                  title: Text(name),
                  subtitle: Text(role.toUpperCase()),
                  trailing: isMe 
                      ? const Chip(label: Text("Tú")) 
                      : IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                          onPressed: () async {
                             // Demote to 'usuario' or delete row
                             await Supabase.instance.client.from('user_roles').delete().eq('id', item['id']);
                             _loadTeam();
                          },
                        ),
                );
              },
            ),
    );
  }
}

class _UserSearchSheet extends StatefulWidget {
  final Function(String, String) onPromote;
  const _UserSearchSheet({required this.onPromote});

  @override
  State<_UserSearchSheet> createState() => _UserSearchSheetState();
}

class _UserSearchSheetState extends State<_UserSearchSheet> {
  final _searchCtrl = TextEditingController();
  List<dynamic> _results = [];
  bool _searching = false;

  Future<void> _search() async {
    if (_searchCtrl.text.length < 3) return;
    setState(() => _searching = true);
    
    // Search in profiles
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .ilike('nombre_completo', '%${_searchCtrl.text}%')
          .limit(10);
          
      setState(() {
        _results = data;
        _searching = false;
      });
    } catch (e) {
      setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 16),
      child: SizedBox(
        height: 500,
        child: Column(
          children: [
            const Text("Buscar Usuario para Contratar", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                labelText: "Buscar por nombre",
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _search),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _searching 
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final user = _results[index];
                        return ListTile(
                          title: Text(user['nombre_completo']),
                          subtitle: Text("ID: ${user['id'].toString().substring(0,6)}..."),
                          trailing: ElevatedButton(
                            onPressed: () => widget.onPromote(user['id'], 'moderador'), // Default promote to Mod
                            child: const Text("Hacer Mod"),
                          ),
                        );
                      },
                    ),
            )
          ],
        ),
      ),
    );
  }
}
