import 'dart:async';
import 'package:bakan_app/core/config/env.dart';
import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:bakan_app/shared/models/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart'; // Added image_picker

class TransactionRoomScreen extends StatelessWidget {
  final String transactionId;

  const TransactionRoomScreen({super.key, required this.transactionId});

  int _getStepIndex(EstadoTransaccion status) {
    switch (status) {
      case EstadoTransaccion.iniciada:
        return 0;
      case EstadoTransaccion.pendientePago:
        return 1;
      case EstadoTransaccion.pagoEnVerificacion:
        return 2;
      case EstadoTransaccion.pagadaRetenida:
        return 3;
      case EstadoTransaccion.enviado:
        return 4;
      case EstadoTransaccion.completada:
        return 5;
      default:
        return 0;
    }
  }

  Future<String?> _uploadFile(String path, String bucket) async {
      try {
        final bytes = await XFile(path).readAsBytes();
        final fileExt = path.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        
        // Ensure bucket exists or use standard 'uploads'
        await Supabase.instance.client.storage.from(bucket).uploadBinary(fileName, bytes);
        final url = Supabase.instance.client.storage.from(bucket).getPublicUrl(fileName);
        return url;
      } catch (e) {
        debugPrint("Error uploading: $e");
        return null;
      }
  }

  Future<void> _updateStatus(BuildContext context, String transactionId, String newState) async {
    try {
      await Supabase.instance.client
          .from('transacciones')
          .update({'estado': newState})
          .eq('id', transactionId);
          
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Estado actualizado exitosamente")));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final steps = ['Inicio', 'Pago', 'Verificación', 'Custodia', 'Envío', 'Fin'];

    return StreamBuilder(
      stream: Supabase.instance.client
          .from('transacciones')
          .stream(primaryKey: ['id'])
          .eq('id', transactionId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
           return const Scaffold(body: Center(child: Text("Transacción no encontrada")));
        }

        final data = snapshot.data!.first;
        final transaction = Transaccion.fromJson(data);
        final currentStep = _getStepIndex(transaction.estado);
        final isSeller = transaction.vendedorId == userId;

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: const Text('Sala de Transacción', style: TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: Colors.white,
            actions: [
                IconButton(
                    icon: const Icon(Icons.info_outline),
                    onPressed: () => _showDetailsSheet(context, transaction),
                )
            ],
          ),
          body: Column(
            children: [
              // 1. Progress Stepper
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                color: Colors.white, // White background for header
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(steps.length, (index) {
                    final isActive = index <= currentStep;
                    return Expanded(
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: isActive ? BakanTheme.primaryColor : Colors.grey[200],
                              shape: BoxShape.circle,
                            ),
                            child: isActive
                                ? const Icon(Icons.check, size: 14, color: Colors.white)
                                : Center(child: Text('${index + 1}', style: TextStyle(fontSize: 10, color: Colors.grey[600]))),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            steps[index],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9,
                              color: isActive ? BakanTheme.primaryColor : Colors.grey[400],
                              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const Divider(height: 1),

              // 2. Main Content Area (Scrollable)
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Invitation Card (Only for Seller when Waiting)
                      if (isSeller && transaction.estado == EstadoTransaccion.iniciada)
                        _buildInvitationCard(context, transaction),

                      // Transaction Summary
                      _buildSummaryCard(transaction),

                      // Chat Area Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                        child: Row(
                          children: [
                            const Icon(Icons.question_answer_outlined, size: 18, color: Color(0xFF64748B)),
                            const SizedBox(width: 8),
                            Text("Mensajes", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      
                      // Chat Widget (Fixed Height)
                      SizedBox(
                        height: 400, // Fixed height for chat or use Expanded logic differently
                        child: _ChatSection(transactionId: transactionId),
                      ),
                    ],
                  ),
                ),
              ),
              
              // 3. Admin & Actions Footer
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
                ),
                 child: Column(
                   mainAxisSize: MainAxisSize.min,
                   children: [
                      // Admin Bypass
                      if (transaction.estado == EstadoTransaccion.pagoEnVerificacion)
                         Builder(
                          builder: (context) {
                            final currentUserEmail = Supabase.instance.client.auth.currentUser?.email;
                            if (currentUserEmail != null && Env.adminEmails.contains(currentUserEmail)) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _updateStatus(context, transactionId, 'pagada_retenida'),
                                  icon: const Icon(Icons.admin_panel_settings, color: Colors.amber),
                                  label: const Text("ADMIN: Validar Pago", style: TextStyle(color: Colors.amber)),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.amber),
                                  ),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          }
                         ),

                     // Main Action Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            final action = _getActionForState(context, transaction.estado, isSeller);
                            if (action != null) action();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _getActionColorForState(transaction.estado),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: Text(_getActionTextForState(transaction.estado, isSeller), style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                   ],
                 ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- Widgets Components ---

  Widget _buildInvitationCard(BuildContext context, Transaccion transaction) {
    // Construct the shareable link. 
    // In a real app, this should be your actual domain.
    // Since we are checking local behavior, using a generic structure.
    // If on web, we could use html.window.location.origin but to avoid platform specific imports here:
    const String baseUrl = "https://bakan.app/join"; 
    final String joinUrl = "$baseUrl?code=${transaction.codigoInvitacion}";

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [BakanTheme.primaryColor, BakanTheme.primaryColor.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: BakanTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          const Text("¡Invita a tu Comprador!", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
            "Comparte este enlace para que el comprador se una directamente:",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          
          // Code Display (still useful to see)
          Text(
            transaction.codigoInvitacion,
            style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 4, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Copy Link Button
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: joinUrl));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Enlace copiado al portapapeles")));
            },
            icon: const Icon(Icons.link, color: BakanTheme.primaryColor),
            label: const Text("Copiar Enlace de Invitación", style: TextStyle(color: BakanTheme.primaryColor, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: BakanTheme.primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(Transaccion transaction) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined, color: BakanTheme.primaryColor),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(transaction.tituloProducto, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                      const SizedBox(height: 4),
                      Text("ID: ${transaction.id.substring(0, 8)}", style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("S/ ${transaction.precioProducto.toStringAsFixed(2)}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: BakanTheme.primaryColor)),
                    const Text("Precio", style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                  ],
                ),
              ],
            ),
            if (transaction.descripcion != null && transaction.descripcion!.isNotEmpty) ...[
              const Divider(height: 24),
              Text(transaction.descripcion!, style: const TextStyle(color: Color(0xFF64748B), fontStyle: FontStyle.italic)),
            ],
        ],
      ),
    );
  }

  void _showDetailsSheet(BuildContext context, Transaccion transaction) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Detalle Financiero", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildDetailRow("Precio del Producto", "S/ ${transaction.precioProducto.toStringAsFixed(2)}"),
            _buildDetailRow("Comisión Bakan (5%)", "- S/ ${transaction.comisionBakan.toStringAsFixed(2)}", isNegative: true),
            const Divider(height: 32),
            _buildDetailRow("Monto a Liberar", "S/ ${transaction.montoALiberar.toStringAsFixed(2)}", isBold: true, color: Colors.green),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text("Cerrar")),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isNegative = false, bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF64748B))),
          Text(
            value, 
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color ?? (isNegative ? Colors.red : const Color(0xFF0F172A)),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  // --- Logic Helpers ---

  String _getActionTextForState(EstadoTransaccion state, bool isSeller) {
    if (isSeller) {
       switch(state) {
         case EstadoTransaccion.iniciada: return "ESPERANDO AL COMPRADOR";
         case EstadoTransaccion.pendientePago: return "ESPERANDO PAGO DEL COMPRADOR";
         case EstadoTransaccion.pagoEnVerificacion: return "VERIFICANDO PAGO...";
         case EstadoTransaccion.pagadaRetenida: return "MARCAR COMO ENVIADO"; 
         case EstadoTransaccion.enviado: return "PRODUCTO ENVIADO";
         default: return "TRANSACCIÓN COMPLETADA";
       }
    } else {
       switch(state) {
         case EstadoTransaccion.iniciada: return "UNIRSE A COMPRA"; 
         case EstadoTransaccion.pendientePago: return "REALIZAR PAGO AHORA"; 
         case EstadoTransaccion.pagoEnVerificacion: return "VERIFICANDO TU PAGO...";
         case EstadoTransaccion.pagadaRetenida: return "ESPERANDO ENVÍO";
         case EstadoTransaccion.enviado: return "CONFIRMAR RECEPCIÓN"; 
         default: return "TRANSACCIÓN COMPLETADA";
       }
    }
  }

  VoidCallback? _getActionForState(BuildContext context, EstadoTransaccion state, bool isSeller) {
    if (isSeller) {
       if (state == EstadoTransaccion.pagadaRetenida) {
         return () => _updateStatus(context, transactionId, 'enviado');
       }
    } else {
       if (state == EstadoTransaccion.pendientePago) {
         return () => showDialog(
           context: context, 
           builder: (c) {
             final codeController = TextEditingController();
             bool isSubmitting = false;

             return StatefulBuilder(
               builder: (context, setState) {
                 return AlertDialog(
                   title: const Row(
                     children: [
                       Icon(Icons.shield_outlined, color: BakanTheme.primaryColor),
                       SizedBox(width: 8),
                       Expanded(child: Text("Pago Seguro (Escrow)", style: TextStyle(fontSize: 18))),
                     ],
                   ),
                   content: SingleChildScrollView(
                     child: Column(
                       mainAxisSize: MainAxisSize.min,
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         const Text(
                           "Transfiere el monto exacto a una de nuestras cuentas de custodia:",
                           style: TextStyle(fontSize: 13, color: Colors.grey),
                         ),
                         const SizedBox(height: 16),
                         _buildBankOption("BCP", "193-12345678-0-99", "002-193-12345678099-12"),
                         const SizedBox(height: 8),
                         _buildBankOption("Interbank", "200-3001234567", "003-200-300123456700-45"),
                         const SizedBox(height: 24),
                         const Text("Validación de Pago", style: TextStyle(fontWeight: FontWeight.bold)),
                         const SizedBox(height: 8),
                         
                         // Option A: Code
                         TextField(
                           controller: codeController,
                           decoration: const InputDecoration(
                             labelText: "Código de Operación / # Voucher",
                             border: OutlineInputBorder(),
                             hintText: "Ej. 123456",
                           ),
                         ),
                         const SizedBox(height: 12),
                         const Center(child: Text("- O -", style: TextStyle(color: Colors.grey))),
                         const SizedBox(height: 12),

                         // Option B: Upload Image
                         SizedBox(
                           width: double.infinity,
                           child: OutlinedButton.icon(
                             onPressed: () async {
                                final picker = ImagePicker();
                                final image = await picker.pickImage(source: ImageSource.gallery);
                                if (image == null) return;

                                setState(() => isSubmitting = true);
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Subiendo comprobante...")));
                                
                                final url = await _uploadFile(image.path, 'comprobantes');
                                
                                if (url != null) {
                                  // Log proof
                                  final userId = Supabase.instance.client.auth.currentUser!.id;
                                  await Supabase.instance.client.from('pruebas_transaccion').insert({
                                     'transaccion_id': transactionId,
                                     'usuario_id': userId,
                                     'tipo_prueba': 'pago',
                                     'url_archivo': url,
                                     'descripcion': "Subido por usuario"
                                  });

                                  // Send Msg
                                  await Supabase.instance.client.from('mensajes').insert({
                                    'transaccion_id': transactionId,
                                    'emisor_id': userId,
                                    'contenido': "Comprobante de pago subido.",
                                    'url_archivo': url,
                                    'tipo_mensaje': 'sistema_automatico',
                                  });

                                  if (context.mounted) {
                                     await _updateStatus(context, transactionId, 'pago_en_verificacion');
                                  }
                                  if (context.mounted) Navigator.pop(c);
                                } else {
                                   setState(() => isSubmitting = false);
                                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error subiendo imagen")));
                                }
                             },
                             icon: const Icon(Icons.upload_file),
                             label: const Text("Subir Foto del Voucher"),
                           ),
                         ),
                       ],
                     ),
                   ),
                   actions: [
                     TextButton(onPressed: () => Navigator.pop(c), child: const Text("Cancelar")),
                     ElevatedButton(
                       onPressed: isSubmitting ? null : () async {
                         final code = codeController.text.trim();
                         if (code.isEmpty) {
                           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ingresa el código o sube foto")));
                           return;
                         }

                         setState(() => isSubmitting = true);
                         final userId = Supabase.instance.client.auth.currentUser!.id;
                         try {
                           await Supabase.instance.client.from('mensajes').insert({
                             'transaccion_id': transactionId,
                             'emisor_id': userId,
                             'contenido': "Dinero enviado. Código de Operación: $code",
                             'tipo_mensaje': 'sistema_automatico',
                           });
                           if (context.mounted) await _updateStatus(context, transactionId, 'pago_en_verificacion');
                           if (context.mounted) Navigator.pop(c);
                         } catch (e) {
                            setState(() => isSubmitting = false);
                         }
                       }, 
                       child: isSubmitting 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text("Informar Pago")
                     ),
                   ],
                 );
               }
             );
           },
         );
       }
       if (state == EstadoTransaccion.enviado) {
          return () => showDialog(
           context: context, 
           builder: (c) => AlertDialog(
             title: const Text("Confirmar Recepción"),
             content: const Text("¿Has recibido el producto correctamente? Al confirmar, el dinero será liberado al vendedor."),
             actions: [
               TextButton(onPressed: () => Navigator.pop(c), child: const Text("Cancelar")),
               FilledButton(
                 onPressed: () { 
                   Navigator.pop(c);
                   _updateStatus(context, transactionId, 'completada');
                 }, 
                 child: const Text("Confirmar y Liberar")
               ),
             ],
           ),
         );
       }
    }
    return null;
  }
  
  Color _getActionColorForState(EstadoTransaccion state) {
    if (state == EstadoTransaccion.pendientePago || state == EstadoTransaccion.pagadaRetenida || state == EstadoTransaccion.enviado) {
      return BakanTheme.primaryColor;
    }
    return Colors.grey;
  }

  Widget _buildBankOption(String bank, String account, String cci) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(bank, style: const TextStyle(fontWeight: FontWeight.bold, color: BakanTheme.primaryColor)),
          const SizedBox(height: 4),
          Row(
            children: [
              const Text("Cuenta: ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              SelectableText(account, style: const TextStyle(fontSize: 12)),
            ],
          ),
          Row(
            children: [
              const Text("CCI: ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              SelectableText(cci, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatSection extends StatefulWidget {
  final String transactionId;
  const _ChatSection({required this.transactionId});

  @override
  State<_ChatSection> createState() => _ChatSectionState();
}

class _ChatSectionState extends State<_ChatSection> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  Timer? _pollingTimer;
  
  @override
  void initState() {
    super.initState();
    _fetchMessages();
    // Poll every 3 seconds to ensure reliability without Realtime
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) => _fetchMessages());
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  // Need reference to uploadFile from parent or implementing it here again.
  // Ideally implementation_plan.md says parent. 
  // For quick implementation, defining helper here too or passing it.
  Future<String?> _uploadImage(String path) async {
       try {
        final bytes = await XFile(path).readAsBytes();
        final fileExt = path.split('.').last;
        final fileName = 'chat/${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        
        // Using 'chat-images' or 'uploads'
        await Supabase.instance.client.storage.from('uploads').uploadBinary(fileName, bytes);
        final url = Supabase.instance.client.storage.from('uploads').getPublicUrl(fileName);
        return url;
      } catch (e) {
        debugPrint("Error chat upload: $e");
        return null;
      }
  }

  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    
    // Optimistic UI or just loader
    final url = await _uploadImage(image.path);
    if (url == null) return;

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    await Supabase.instance.client.from('mensajes').insert({
      'transaccion_id': widget.transactionId,
      'emisor_id': userId,
      'contenido': "📷 Imagen enviada", // Text fallback
      'url_archivo': url,
      'tipo_mensaje': 'usuario_normal',
    });
    
    _fetchMessages();
  }

  Future<void> _fetchMessages() async {
    try {
      final response = await Supabase.instance.client
          .from('mensajes')
          .select()
          .eq('transaccion_id', widget.transactionId)
          .order('timestamp', ascending: false);
      
      if (mounted) {
        setState(() {
          _messages = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching messages: $e');
    }
  }
  
  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    
    _controller.clear();
    
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // Check if admin
      final roleData = await Supabase.instance.client.from('user_roles').select().eq('user_id', userId).maybeSingle();
      final isAdmin = roleData != null && (roleData['role'] == 'admin' || roleData['role'] == 'moderador');

      await Supabase.instance.client.from('mensajes').insert({
        'transaccion_id': widget.transactionId,
        'emisor_id': userId,
        'contenido': text,
        'tipo_mensaje': isAdmin ? 'admin' : 'usuario_normal',
      });
      
      await _fetchMessages(); // Instant refresh
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : _messages.isEmpty 
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text("Inicia la conversación", style: TextStyle(color: Colors.grey)),
                    ],
                  )
                )
              : ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    final userId = Supabase.instance.client.auth.currentUser?.id;
                    final isMe = msg['emisor_id'] == userId;
                    final time = DateTime.parse(msg['timestamp']).toLocal();
                    final timeStr = DateFormat('HH:mm').format(time); 
                    
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        decoration: BoxDecoration(
                          color: isMe ? BakanTheme.primaryColor : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
                            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
                          ),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (msg['tipo_mensaje'] == 'admin')
                              const Padding(
                                padding: EdgeInsets.only(bottom: 4.0),
                                child: Text("SOPORTE BAKAN", style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            Text(
                              msg['contenido'] ?? '',
                              style: TextStyle(color: isMe ? Colors.white : const Color(0xFF1E293B), fontSize: 14),
                            ),
                            if (msg['url_archivo'] != null)
                               Padding(
                                 padding: const EdgeInsets.only(top: 8.0),
                                 child: ClipRRect(
                                   borderRadius: BorderRadius.circular(8),
                                   child: Image.network(
                                     msg['url_archivo'], 
                                     height: 150, 
                                     fit: BoxFit.cover,
                                     errorBuilder: (c,e,s) => const Icon(Icons.broken_image, color: Colors.white70),
                                   ),
                                 ),
                               ),
                            const SizedBox(height: 4),
                            Text(
                              timeStr,
                              style: TextStyle(color: isMe ? Colors.white.withValues(alpha: 0.7) : Colors.grey[400], fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: "Escribe un mensaje...",
                    hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(onPressed: _pickAndSendImage, icon: const Icon(Icons.image, color: Colors.grey)),
              const SizedBox(width: 8),
              Container(
                decoration: const BoxDecoration(
                  color: BakanTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  onPressed: _sendMessage, 
                  icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
