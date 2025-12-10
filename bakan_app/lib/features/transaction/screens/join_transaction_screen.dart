import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class JoinTransactionScreen extends StatefulWidget {
  final String? initialCode;
  const JoinTransactionScreen({super.key, this.initialCode});

  @override
  State<JoinTransactionScreen> createState() => _JoinTransactionScreenState();
}

class _JoinTransactionScreenState extends State<JoinTransactionScreen> {
  late final TextEditingController _codeController;
  
  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.initialCode);
  }
  bool _isLoading = false;
  String? _error;

  Future<void> _joinTransaction() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final code = _codeController.text.trim().toUpperCase();
      if (code.isEmpty) throw "Ingresa un código válido";

      // Find transaction
      final data = await Supabase.instance.client
          .from('transacciones')
          .select()
          .eq('codigo_invitacion', code)
          .maybeSingle();

      if (data == null) {
        throw "Código no encontrado o inválido";
      }

      final transactionId = data['id'];
      final sellerId = data['vendedor_id'];
      final buyerId = data['comprador_id'];
      final currentUserId = Supabase.instance.client.auth.currentUser?.id;

      if (currentUserId == null) throw "No estás autenticado";

      if (currentUserId == sellerId) {
        // Owner entering
        if (mounted) context.go('/transaction/$transactionId');
        return;
      }

      if (buyerId != null) {
        if (buyerId == currentUserId) {
          // Already joined as buyer
          if (mounted) context.go('/transaction/$transactionId');
        } else {
          // Taken by someone else
          throw "Esta transacción ya tiene un comprador asignado.";
        }
        return;
      }

      // If no buyer, assign current user
      await Supabase.instance.client
          .from('transacciones')
          .update({'comprador_id': currentUserId})
          .eq('id', transactionId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("¡Te has unido a la compra exitosamente!")),
        );
        context.go('/transaction/$transactionId');
      }

    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Unirse a Compra")),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Icon(Icons.qr_code_scanner, size: 80, color: BakanTheme.primaryColor),
            const SizedBox(height: 32),
            const Text(
              "Ingresa el Código de Invitación",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              "El vendedor te debe proporcionar este código (ej. BK-X7ZBD)",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _codeController,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                hintText: "BK-XXXXX",
                errorText: _error,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              style: const TextStyle(fontSize: 24, letterSpacing: 2, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _joinTransaction,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Buscar y Unirse"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
