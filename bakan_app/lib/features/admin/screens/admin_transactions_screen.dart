
import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:bakan_app/features/admin/screens/admin_team_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminTransactionsScreen extends StatefulWidget {
  const AdminTransactionsScreen({super.key});

  @override
  State<AdminTransactionsScreen> createState() => _AdminTransactionsScreenState();
}

class _AdminTransactionsScreenState extends State<AdminTransactionsScreen> {
  bool _isSuperAdmin = false;
  String _filter = 'all'; // all, verification, dispute

  @override
  void initState() {
    super.initState();
    _checkRole();
  }

  Future<void> _checkRole() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid != null) {
      final roleData = await Supabase.instance.client.from('user_roles').select().eq('user_id', uid).maybeSingle();
      if (mounted && roleData != null && roleData['role'] == 'admin') {
        setState(() => _isSuperAdmin = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Note: This query might fail if RLS prevents listing all transactions. 
    // We assume Admin RLS policy is set.
    // Start with the selection
    var query = Supabase.instance.client
        .from('transacciones')
        .select('*, profiles:vendedor_id(nombre_completo)');
    
    // Apply filters BEFORE order/modifiers
    if (_filter == 'verification') {
        query = query.eq('estado', 'pago_en_verificacion');
    }

    // Apply sorting LAST
    final finalQuery = query.order('created_at', ascending: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"), 
        actions: _isSuperAdmin ? [
          IconButton(
            icon: const Icon(Icons.people_alt),
            tooltip: "Gestionar Equipo",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminTeamScreen())),
          )
        ] : null,
      ),
      body: Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Transacciones", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: _filter,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text("Todas")),
                  DropdownMenuItem(value: 'verification', child: Text("Por Verificar")),
                ],
                onChanged: (val) => setState(() => _filter = val!),
              )
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder(
              future: finalQuery,
              builder: (context, snapshot) {
                 if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                 if (snapshot.hasError) return Center(child: Text("Error (RLS?): ${snapshot.error}"));
                 
                 final list = snapshot.data as List<dynamic>;
                 if (list.isEmpty) return const Center(child: Text("No hay transacciones"));

                   return Card(
                     child: ListView.separated(
                       itemCount: list.length,
                       separatorBuilder: (context, index) => const Divider(),
                       itemBuilder: (context, index) {
                         final item = list[index];
                         final id = item['id'];
                         return ListTile(
                           leading: CircleAvatar(
                              backgroundColor: _getColor(item['estado']),
                              child: const Icon(Icons.attach_money, color: Colors.white),
                           ),
                           title: Text(item['titulo_producto'] ?? 'Producto'),
                           subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Estado: ${item['estado']} • ID: ${id.toString().substring(0,8)}"),
                              if (item['estado'] == 'pago_en_verificacion')
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Row(
                                    children: [
                                      // ONLY SUPER ADMIN CAN APPROVE
                                      if (_isSuperAdmin)
                                        ElevatedButton(
                                          onPressed: () => _updateStatus(context, id, 'pagada_retenida'),
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(horizontal: 12)),
                                          child: const Text("Aprobar Pago", style: TextStyle(fontSize: 12)),
                                        )
                                      else
                                        const Chip(label: Text("Solo Admin Aprobad."), backgroundColor: Colors.grey),

                                      const SizedBox(width: 8),
                                      // Mods can reject? Let's say yes for now, or restrict too. Let's restrict approval mostly.
                                      if (_isSuperAdmin)
                                        OutlinedButton(
                                          onPressed: () => _updateStatus(context, id, 'pendiente_pago'),
                                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red, padding: const EdgeInsets.symmetric(horizontal: 12)),
                                          child: const Text("Rechazar", style: TextStyle(fontSize: 12)),
                                        ),
                                    ],
                                  ),
                                )
                            ],
                           ),
                           onTap: () => context.push('/transaction/$id'),
                         );
                       },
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

  Color _getColor(String state) {
    if (state == 'completada') return Colors.green;
    if (state == 'cancelada') return Colors.red;
    if (state == 'pago_en_verificacion') return Colors.amber;
    return BakanTheme.primaryColor;
  }

  Future<void> _updateStatus(BuildContext context, String transactionId, String newState) async {
    try {
      await Supabase.instance.client
          .from('transacciones')
          .update({'estado': newState})
          .eq('id', transactionId);
          
      if (mounted) {
        setState(() {}); // Refresh list
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Transacción actualizada a $newState")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    }
  }
}
