import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

// ============================================
// KONFIGURASI - ISI DENGAN DATA SUPABASE ANDA
// ============================================
const String supabaseUrl = 'https://bfbzuootymcgvzyyousb.supabase.co';
const String supabaseAnonKey = 'sb_publishable_9SttwfcIPXJreiigRBCiYA_t9kKAKuO';

// Data DANA Admin (Ganti dengan data Anda)
const String danaNumber = "081234567890";
const String danaName = "Nama Toko PS Anda";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sewa PS Murah',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  
  List<Map<String, dynamic>> _consoles = [];
  bool _isLoading = true;

  // Data Form
  String? _selectedConsoleId;
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  int _duration = 1;

  // Warna-warna yang sering dipakai (biar gak ribet sama const)
  final Color _greyBg = Colors.grey.shade50;
  final Color _blueLight = Colors.blue.shade50;
  final Color _blueBorder = Colors.blue.shade200;
  final Color _amberBg = Colors.amber.shade50;
  final Color _amberBorder = Colors.amber.shade200;
  final Color _amberIcon = Colors.amber.shade800;

  @override
  void initState() {
    super.initState();
    _fetchConsoles();
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    super.dispose();
  }

    Future<void> _fetchConsoles() async {
    try {
      print("🔍 Mulai fetch data consoles...");
      print("🔗 URL: $supabaseUrl");
      
      final response = await _supabase.from('consoles').select('*');
      
      print("✅ Response: $response");
      print("📊 Jumlah data: ${response.length}");
      
      if (response.isEmpty) {
        print("⚠️ Data kosong!");
      }
      
      setState(() {
        _consoles = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      print("❌ Error fetching consoles: $e");
      print("❌ Error type: ${e.runtimeType}");
      
      setState(() => _isLoading = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _submitRental() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedConsoleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Pilih unit PS terlebih dahulu")),
      );
      return;
    }

    // Cari harga konsol terpilih
    final selectedConsole = _consoles.firstWhere(
      (c) => c['id'].toString() == _selectedConsoleId,
    );
    final int pricePerHour = selectedConsole['price_per_hour'];
    final int totalPrice = pricePerHour * _duration;

    try {
      await _supabase.from('rentals').insert({
        'customer_name': _customerNameController.text,
        'customer_phone': _customerPhoneController.text,
        'console_id': int.parse(_selectedConsoleId!),
        'start_time': DateTime.now().toIso8601String(),
        'duration_hours': _duration,
        'total_price': totalPrice,
        'status': 'pending',
      });

      if (mounted) {
        _showPaymentDialog(totalPrice, selectedConsole['name']);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal memesan: $e")),
        );
      }
    }
  }

  void _showPaymentDialog(int totalPrice, String consoleName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.payment, color: Colors.blue),
            const SizedBox(width: 8),
            const Text("Pembayaran DANA"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _blueLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Unit: $consoleName", style: const TextStyle(fontWeight: FontWeight.w500)),
                  Text("Durasi: $_duration Jam"),
                  const Divider(),
                  Text(
                    "Total: Rp ${totalPrice.toStringAsFixed(0)}",
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text("Transfer ke DANA:", style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  danaNumber,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Nomor disalin!")),
                    );
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            Text("A.n: $danaName", style: const TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 12),
            const Text(
              "Setelah transfer, kirim bukti ke WhatsApp admin untuk konfirmasi.",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _resetForm();
            },
            child: const Text("Tutup"),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.chat_bubble),
            label: const Text("Konfirmasi WA"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              _sendWhatsApp(totalPrice, consoleName);
              Navigator.pop(ctx);
              _resetForm();
            },
          ),
        ],
      ),
    );
  }

  void _resetForm() {
    setState(() {
      _customerNameController.clear();
      _customerPhoneController.clear();
      _selectedConsoleId = null;
      _duration = 1;
    });
  }

  void _sendWhatsApp(int totalPrice, String consoleName) {
    final message = "Halo Admin, saya sudah bayar sewa PS via DANA.%0A"
        "Nama: ${_customerNameController.text}%0A"
        "No HP: ${_customerPhoneController.text}%0A"
        "Unit: $consoleName%0A"
        "Durasi: $_duration Jam%0A"
        "Total: Rp $totalPrice%0A%0A"
        "Berikut bukti transfernya (saya kirim di chat ini).%0A"
        "Mohon dicek mutasinya ya. Terima kasih!";
    
    // Hapus leading 0 dari nomor WA untuk format internasional
    String waNumber = danaNumber;
    if (waNumber.startsWith('0')) {
      waNumber = '62${waNumber.substring(1)}';
    }
    
    final url = Uri.parse("https://wa.me/$waNumber?text=$message");
    launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Sewa PS Online"),
        centerTitle: true,
        elevation: 0,
      ),
           body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _consoles.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        "Data unit PS kosong",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Silakan cek database Supabase Anda",
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() => _isLoading = true);
                          _fetchConsoles();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text("Coba Lagi"),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Section Pilih Unit
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _greyBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "1. Pilih Unit PS",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              ..._consoles.map((console) {
                                final isSelected = _selectedConsoleId == console['id'].toString();
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(
                                      color: isSelected ? Colors.blue : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  color: isSelected ? _blueLight : null,
                                  child: ListTile(
                                    leading: const Icon(Icons.sports_esports, color: Colors.blue),
                                    title: Text(
                                      console['name'],
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text("Rp ${console['price_per_hour']}/jam"),
                                    trailing: Radio<String>(
                                      value: console['id'].toString(),
                                      groupValue: _selectedConsoleId,
                                      activeColor: Colors.blue,
                                      onChanged: (val) {
                                        setState(() => _selectedConsoleId = val);
                                      },
                                    ),
                                    onTap: () {
                                      setState(() => _selectedConsoleId = console['id'].toString());
                                    },
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Section Data Pemesan
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _greyBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "2. Data Pemesan",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _customerNameController,
                                decoration: InputDecoration(
                                  labelText: "Nama Lengkap",
                                  prefixIcon: const Icon(Icons.person),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                validator: (val) => val == null || val.isEmpty ? 'Nama wajib diisi' : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _customerPhoneController,
                                decoration: InputDecoration(
                                  labelText: "No. WhatsApp / HP",
                                  prefixIcon: const Icon(Icons.phone),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                keyboardType: TextInputType.phone,
                                validator: (val) => val == null || val.isEmpty ? 'No HP wajib diisi' : null,
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Section Durasi
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _greyBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "3. Durasi Sewa",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<int>(
                                decoration: InputDecoration(
                                  labelText: "Pilih Durasi",
                                  prefixIcon: const Icon(Icons.timer),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                items: [1, 2, 3, 4, 5, 6, 7, 8]
                                    .map((e) => DropdownMenuItem(
                                          value: e,
                                          child: Text("$e Jam"),
                                        ))
                                    .toList(),
                                onChanged: (val) => setState(() => _duration = val ?? 1),
                                value: _duration,
                              ),
                              
                              // Preview Total
                              if (_selectedConsoleId != null) ...[
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _blueLight,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: _blueBorder),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text("Estimasi Total:", style: TextStyle(fontWeight: FontWeight.w500)),
                                      Text(
                                        "Rp ${(_consoles.firstWhere((c) => c['id'].toString() == _selectedConsoleId)['price_per_hour'] * _duration).toStringAsFixed(0)}",
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // Tombol Submit
                        ElevatedButton.icon(
                          onPressed: _submitRental,
                          icon: const Icon(Icons.payment),
                          label: const Text(
                            "Pesan & Bayar via DANA",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Info Footer
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _amberBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _amberBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline, color: _amberIcon, size: 20),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  "Setelah memesan, silakan transfer ke DANA dan konfirmasi via WhatsApp.",
                                  style: TextStyle(fontSize: 12, color: Colors.black87),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}