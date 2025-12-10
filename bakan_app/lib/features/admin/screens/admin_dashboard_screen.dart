import 'package:bakan_app/features/admin/screens/admin_team_screen.dart';
import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Premium Admin Dark/Professional aesthetic
    return Container(
      color: const Color(0xFFF1F5F9), // Slate 100
      child: ListView(
        padding: const EdgeInsets.all(32),
        children: [
          _buildHeader(),
          const SizedBox(height: 32),
          _buildQuickStats(context),
          const SizedBox(height: 32),
          const Text("Accesos Directos", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
          const SizedBox(height: 16),
          _buildModulesGrid(context),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF334155)], // Slate 900 to 700
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: BakanTheme.primaryColor,
            radius: 30,
            child: Icon(Icons.admin_panel_settings, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text("Portal Administrativo", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              Text("Control Total de Bakan", style: TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
            child: const Row(
              children: [
                 Icon(Icons.circle, color: Colors.green, size: 10),
                 SizedBox(width: 8),
                 Text("Sistema Operativo", style: TextStyle(color: Colors.white)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context) {
    return Row(
      children: [
        _buildStatBox("Usuarios", "1 (Tu)", Icons.people, Colors.purple),
        const SizedBox(width: 16),
        _buildStatBox("Disputas", "0", Icons.gavel, Colors.red),
        const SizedBox(width: 16),
        _buildStatBox("Ingresos (Mes)", "S/ 0.00", Icons.attach_money, Colors.green),
      ],
    );
  }

  Widget _buildStatBox(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
        ]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                  child: const Text("HOY", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                )
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildModulesGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildModuleCard(
          context, 
          "Transacciones", 
          "Verificar pagos y disputas", 
          Icons.sync_alt, 
          Colors.blue, 
          () => context.go('/admin/transactions'),
        ),
        _buildModuleCard(
          context, 
          "Seguridad", 
          "Validación de pagos manual", 
          Icons.security, 
          Colors.orange, 
          () => context.go('/admin/transactions?filter=verification'),
        ),
        _buildModuleCard(
          context, 
          "Mi Equipo", 
          "Gestionar moderadores", 
          Icons.groups, 
          Colors.teal, 
           // NOTE: We need a direct route or use push. 
           // Since AdminTeamScreen isn't in shell routes yet, let's allow push.
           // Ideally we add it to router, but pushing is fine for modal-like screens.
          () {
             // Hack: AdminTeamScreen was pushed via Navigator in other screen.
             // Let's reuse that or implement route.
             // For now, let's navigate to transactions and show team (since logic is there)
             // Or better, just push it here directly if we convert this to Stateful or use builder context properly.
             // Actually, we imported GoRouter. Let's redirect to transactions which has the button, or FIX ROUTER in next step.
             Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _TeamLoaderPlaceholder())); 
          },
        ),
      ],
    );
  }

  Widget _buildModuleCard(BuildContext context, String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white, 
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

// Temporary import fix helper
class _TeamLoaderPlaceholder extends StatelessWidget {
  const _TeamLoaderPlaceholder();
  @override
  Widget build(BuildContext context) {
    return const AdminTeamScreen();
  }
}
