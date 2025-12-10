
import 'package:bakan_app/shared/models/models.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

class CreateTransactionScreen extends StatefulWidget {
  const CreateTransactionScreen({super.key});

  @override
  State<CreateTransactionScreen> createState() => _CreateTransactionScreenState();
}

class _CreateTransactionScreenState extends State<CreateTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  TipoProducto _selectedType = TipoProducto.fisico;
  bool _isLoading = false;

  String _generateInvitationCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rnd = Random();
    return String.fromCharCodes(Iterable.generate(
        6, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
  }

  double _commission = 0.0;
  double _releaseAmount = 0.0;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_updateCalculations);
  }

  @override
  void dispose() {
    _amountController.removeListener(_updateCalculations);
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _updateCalculations() {
    setState(() {
      final amount = double.tryParse(_amountController.text) ?? 0.0;
      _commission = amount * 0.05;
      _releaseAmount = amount - _commission;
    });
  }

  Future<void> _createTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception("No autenticado");

      final amount = double.parse(_amountController.text);
      // Recalculate safely before submit
      final commission = amount * 0.05;
      final releaseAmount = amount - commission;
      final code = _generateInvitationCode();

      // Create transaction object (locally) to use toMap logic if we had it, or just direct insert
      final transactionData = {
        'vendedor_id': user.id,
        'titulo_producto': _titleController.text,
        'descripcion': _descriptionController.text,
        'tipo_producto': _selectedType.toString().split('.').last,
        'precio_producto': amount,
        'comision_bakan': commission,
        'monto_a_liberar': releaseAmount,
        'codigo_invitacion': 'BK-$code',
        'estado': 'iniciada',
        'estado_pago_vendedor': 'pendiente_de_pago',
      };

      final response = await Supabase.instance.client
          .from('transacciones')
          .insert(transactionData)
          .select()
          .single();

      if (mounted) {
        context.go('/transaction/${response['id']}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al crear: $e'), backgroundColor: Colors.red),
        );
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
      appBar: AppBar(title: const Text('Crear Nueva Venta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text("Detalles del Producto", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Nombre del producto', hintText: 'Ej. MacBook Pro M1'),
                validator: (v) => v?.isEmpty == true ? 'Requerido' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(labelText: 'Precio (S/)', prefixText: 'S/ '),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Requerido';
                  final n = double.tryParse(v);
                  if (n == null) return 'Inválido';
                  if (n <= 0) return 'Mayor a 0';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TipoProducto>(
                value: _selectedType,
                decoration: const InputDecoration(labelText: 'Tipo de Entrega'),
                items: TipoProducto.values.map((t) {
                  return DropdownMenuItem(
                    value: t,
                    child: Text(t == TipoProducto.fisico ? 'Producto Físico (Envío)' : 'Producto Digital'),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _selectedType = v!),
              ),
              const SizedBox(height: 24),
              
              // Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Comisión Bakan (5%)"),
                        Text("S/ ${_commission.toStringAsFixed(2)}"),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Recibirás aprox."),
                        Text(
                          "S/ ${_releaseAmount.toStringAsFixed(2)}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        )
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "La comisión exacta se calculará al guardar.",
                      style: TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isLoading ? null : _createTransaction,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Crear Venta Segura'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
