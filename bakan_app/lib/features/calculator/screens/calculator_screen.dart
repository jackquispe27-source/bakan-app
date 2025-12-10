import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _amountController = TextEditingController();
  double _amount = 0.0;
  bool _sellerPays = true;

  void _calculate() {
    setState(() {
      _amount = double.tryParse(_amountController.text) ?? 0.0;
    });
  }
  
  // Commission: 5%
  double get _commission => _amount * 0.05;
  
  double get _toReceive => _sellerPays ? (_amount - _commission) : _amount;
  double get _toPay =>_sellerPays ? _amount : (_amount + _commission);


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Calculadora de Comisiones')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Monto de venta (S/)',
                prefixText: 'S/ ',
              ),
              onChanged: (val) => _calculate(),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Text("¿Quién paga la comisión?", style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                ToggleButtons(
                  isSelected: [_sellerPays, !_sellerPays],
                  onPressed: (index) {
                    setState(() {
                      _sellerPays = index == 0;
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  children: const [
                    Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text("Vendedor")),
                    Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text("Comprador")),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                     _buildRowDetail("Monto venta:", "S/ ${_amount.toStringAsFixed(2)}"),
                     const SizedBox(height: 8),
                     _buildRowDetail("Comisión Bakan:", "S/ ${_commission.toStringAsFixed(2)}", isRed: true),
                     const Divider(height: 32),
                     _buildRowDetail(
                        _sellerPays ? "Recibes:" : "Comprador paga:", 
                        "S/ ${(_sellerPays ? _toReceive : _toPay).toStringAsFixed(2)}", 
                        isBold: true
                     ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRowDetail(String label, String value, {bool isRed = false, bool isBold = false}) {
      return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
              Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
              Text(
                value, 
                style: TextStyle(
                    fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                    color: isRed ? BakanTheme.errorColor : (isBold ? BakanTheme.primaryColor : Colors.black)
                )
             ),
          ],
      );
  }
}
