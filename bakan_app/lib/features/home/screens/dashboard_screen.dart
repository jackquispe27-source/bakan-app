import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = Supabase.instance.client.auth.currentUser?.id;

    if (userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from('transacciones')
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: false)
          .map((data) => data.where((tx) => 
            tx['vendedor_id'] == userId || tx['comprador_id'] == userId
          ).toList()),
      builder: (context, snapshotTransactions) {
        final transactions = snapshotTransactions.data ?? [];
        
        final activeCount = transactions.where((tx) => 
          !['completada', 'cancelada'].contains(tx['estado'])
        ).length;

        final asSellerCount = transactions.where((tx) => tx['vendedor_id'] == userId).length;
        final asBuyerCount = transactions.where((tx) => tx['comprador_id'] == userId).length;

        return StreamBuilder(
          stream: Supabase.instance.client
              .from('profiles')
              .stream(primaryKey: ['id'])
              .eq('id', userId),
          builder: (context, snapshotProfile) {
            final profileData = snapshotProfile.data?.isNotEmpty == true ? snapshotProfile.data!.first : null;
            final fullUserName = (profileData?['nombre_completo'] as String?) ?? 'Usuario';
            final userName = fullUserName.split(' ').first;

            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: Supabase.instance.client
                  .from('perfiles_financieros')
                  .stream(primaryKey: ['id'])
                  .eq('usuario_id', userId),
              builder: (context, snapshotAccounts) {
                final hasBankAccounts = snapshotAccounts.data?.isNotEmpty == true;

                return Scaffold(
                  backgroundColor: const Color(0xFFF8FAFC),
                  body: CustomScrollView(
                    slivers: [
                      // 1. Premium Gradient Header
                      SliverToBoxAdapter(
                        child: _buildGradientHeader(context, userName, activeCount, userId),
                      ),

                      // 2. Main Content
                      SliverPadding(
                        padding: const EdgeInsets.all(24.0),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            // Contextual Warning
                            if (!hasBankAccounts) _buildSetupWarning(context),

                            // Quick Actions Grid (The "Fast" Part)
                            const Text("Acciones Rápidas", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
                            const SizedBox(height: 16),
                            _buildQuickActionsGrid(context),
                            const SizedBox(height: 32),

                            // Activity Summary
                            Row(
                              children: [
                                _buildMiniStat(Icons.sync_alt, "$activeCount Activas", Colors.blue),
                                const SizedBox(width: 12),
                                _buildMiniStat(Icons.store, "$asSellerCount Ventas", Colors.purple),
                                const SizedBox(width: 12),
                                _buildMiniStat(Icons.shopping_bag, "$asBuyerCount Compras", Colors.teal),
                              ],
                            ),
                            const SizedBox(height: 32),

                            // Recent Transactions Header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Actividad Reciente", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                                TextButton(onPressed: () {}, child: const Text("Ver todo")),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ]),
                        ),
                      ),

                      // 3. Transactions List
                      if (transactions.isEmpty)
                        const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(32), child: Text("Sin movimientos aún", style: TextStyle(color: Colors.grey)))))
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final tx = transactions[index];
                                final isSeller = tx['vendedor_id'] == userId;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildTransactionTile(context, tx, isSeller),
                                );
                              },
                              childCount: transactions.length,
                            ),
                          ),
                        ),
                        
                       const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildGradientHeader(BuildContext context, String userName, int activeCount, String userId) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [BakanTheme.primaryColor, Color(0xFF1E40AF)], // Blue 600 to 800
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("¡Hola, $userName!", style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text("Tu dinero seguro hoy", style: TextStyle(color: Colors.white70, fontSize: 14)),
                ],
              ),
              Row(
                children: [
                  // Admin/Profile Shortcut
                  IconButton(
                    onPressed: () => context.push('/profile'),
                    icon: const CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                  ),
                ],
              )
            ],
          ),
          const SizedBox(height: 32),
          // Active Transaction Card (if any)
           if (activeCount > 0)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active, color: Colors.amber, size: 28),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Tienes $activeCount transacciones en curso", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      const Text("Revisa el estado ahora", style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  const Spacer(),
                  const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context) {
    return Row(
      children: [
        _buildActionTile(context, "Vender", Icons.add_circle, Colors.blue, () => context.push('/create-transaction'), isPrimary: true),
        const SizedBox(width: 16),
        _buildActionTile(context, "Comprar", Icons.shopping_cart, Colors.purple, () => context.push('/join')),
        const SizedBox(width: 16),
        _buildActionTile(context, "Calculadora", Icons.calculate, Colors.orange, () => context.push('/calculator')),
      ],
    );
  }

  Widget _buildActionTile(BuildContext context, String label, IconData icon, Color color, VoidCallback onTap, {bool isPrimary = false}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 100,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: isPrimary ? Border.all(color: color.withValues(alpha: 0.5), width: 2) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetupWarning(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: Colors.orange),
          const SizedBox(width: 12),
          const Expanded(child: Text("Falta configurar tu cuenta bancaria", style: TextStyle(color: Color(0xFF9A3412), fontWeight: FontWeight.bold))),
          TextButton(
             onPressed: () => context.push('/profile'), 
             child: const Text("Configurar", style: TextStyle(fontWeight: FontWeight.bold))
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionTile(BuildContext context, Map<String, dynamic> tx, bool isSeller) {
    final status = tx['estado'].toString();
    Color statusColor;
    String statusText;

    switch (status) {
      case 'completada': statusColor = Colors.green; statusText = "Completada"; break;
      case 'cancelada': statusColor = Colors.red; statusText = "Cancelada"; break;
      default: statusColor = Colors.orange; statusText = "En Proceso"; break;
    }

    return GestureDetector(
      onTap: () => context.push('/transaction/${tx['id']}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSeller ? Colors.blue.withValues(alpha: 0.1) : Colors.purple.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSeller ? Icons.sell : Icons.shopping_cart, 
                color: isSeller ? Colors.blue : Colors.purple,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx['titulo_producto'] ?? 'Producto desconocida', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(statusText, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text("S/ ${tx['precio_producto']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(isSeller ? "Venta" : "Compra", style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
