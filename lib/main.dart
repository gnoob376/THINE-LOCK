
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

// Firebase Console-এর Web API Key এখানে বসাও
const String firebaseApiKey = 'AIzaSyC4nFByaSeoSIjyUH7Y18ou6ZmBGx9kW68';
const String firebaseProjectId = 'thine-lock';

void main() {
  runApp(const ThineLockApp());
}

class ThineLockApp extends StatelessWidget {
  const ThineLockApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF14233F);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'THINE LOCK',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
        ),
      ),
      home: const LoginPage(),
    );
  }
}

class FirebaseService {
  static String? token;
  static String? email;

  static Future<void> login(String user, String password) async {
    final url = Uri.parse(
      'https://identitytoolkit.googleapis.com/v1/'
      'accounts:signInWithPassword?key=$firebaseApiKey',
    );

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': user.trim(),
        'password': password,
        'returnSecureToken': true,
      }),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw Exception(data['error']?['message'] ?? 'Login failed');
    }

    token = data['idToken'];
    email = data['email'];
  }

  static Future<List<Customer>> getCustomers() async {
    final url = Uri.parse(
      'https://firestore.googleapis.com/v1/projects/'
      '$firebaseProjectId/databases/(default)/documents/customers',
    );

    final response = await http.get(url, headers: {
      'Authorization': 'Bearer $token',
    });

    if (response.statusCode != 200) {
      throw Exception('Customer data load failed: ${response.body}');
    }

    final data = jsonDecode(response.body);
    final documents = data['documents'] as List? ?? [];

    return documents.map((doc) {
      final fields = doc['fields'] as Map<String, dynamic>;
      String value(String key) =>
          fields[key]?['stringValue']?.toString() ?? '';

      return Customer(
        id: doc['name'].toString().split('/').last,
        name: value('name'),
        phone: value('phone'),
        device: value('device'),
        price: double.tryParse(value('price')) ?? 0,
        downPayment: double.tryParse(value('downPayment')) ?? 0,
        monthly: double.tryParse(value('monthly')) ?? 0,
        nextDue: DateTime.tryParse(value('nextDue')) ?? DateTime.now(),
      );
    }).toList();
  }

  static Future<void> addCustomer(Customer c) async {
    final url = Uri.parse(
      'https://firestore.googleapis.com/v1/projects/'
      '$firebaseProjectId/databases/(default)/documents/customers',
    );

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'fields': {
          'name': {'stringValue': c.name},
          'phone': {'stringValue': c.phone},
          'device': {'stringValue': c.device},
          'price': {'stringValue': c.price.toString()},
          'downPayment': {'stringValue': c.downPayment.toString()},
          'monthly': {'stringValue': c.monthly.toString()},
          'nextDue': {'stringValue': c.nextDue.toIso8601String()},
        }
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Save failed: ${response.body}');
    }
  }
}

class Customer {
  Customer({
    this.id = '',
    required this.name,
    required this.phone,
    required this.device,
    required this.price,
    required this.downPayment,
    required this.monthly,
    required this.nextDue,
  });

  final String id;
  final String name;
  final String phone;
  final String device;
  final double price;
  final double downPayment;
  final double monthly;
  final DateTime nextDue;

  double get balance => (price - downPayment).clamp(0, double.infinity).toDouble();
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool hidePassword = true;

  Future<void> signIn() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email ও Password দিন')),
      );
      return;
    }

    setState(() => loading = true);
    try {
      if (firebaseApiKey == 'PASTE_YOUR_FIREBASE_API_KEY_HERE') {
        throw Exception('আগে Firebase API Key কোডে বসান');
      }

      await FirebaseService.login(email.text, password.text);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardPage()),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const Icon(Icons.lock_person, size: 75, color: Color(0xFF14233F)),
                  const SizedBox(height: 15),
                  const Text(
                    'THINE LOCK',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const Text('Admin Login', style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 35),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Admin Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: password,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => hidePassword = !hidePassword),
                        icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: loading ? null : signIn,
                      child: loading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('LOGIN', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Authorized Admin Only',
                    style: TextStyle(color: Colors.black45),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final money = NumberFormat.currency(
    locale: 'en_BD',
    symbol: '৳',
    decimalDigits: 0,
  );

  List<Customer> customers = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadCustomers();
  }

  Future<void> loadCustomers() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await FirebaseService.getCustomers();
      if (mounted) setState(() => customers = result);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  double get totalSales => customers.fold(0, (s, c) => s + c.price);
  double get outstanding => customers.fold(0, (s, c) => s + c.balance);

  Future<void> addCustomer() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final phone = TextEditingController();
    final device = TextEditingController();
    final price = TextEditingController();
    final down = TextEditingController();
    final monthly = TextEditingController();
    DateTime due = DateTime.now().add(const Duration(days: 30));

    final result = await showDialog<Customer>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('নতুন কাস্টমার'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    field(name, 'কাস্টমারের নাম'),
                    field(phone, 'মোবাইল নম্বর', keyboard: TextInputType.phone),
                    field(device, 'ফোনের মডেল'),
                    field(price, 'বিক্রয় মূল্য', keyboard: TextInputType.number),
                    field(down, 'ডাউন পেমেন্ট', keyboard: TextInputType.number),
                    field(monthly, 'মাসিক কিস্তি', keyboard: TextInputType.number),
                    ListTile(
                      title: const Text('প্রথম কিস্তির তারিখ'),
                      subtitle: Text(DateFormat('dd MMM yyyy').format(due)),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: due,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                        );
                        if (picked != null) setDialogState(() => due = picked);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('বাতিল'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final p = double.tryParse(price.text) ?? 0;
                final d = double.tryParse(down.text) ?? 0;
                final m = double.tryParse(monthly.text) ?? 0;
                if (p <= 0 || d < 0 || d >= p || m <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('টাকার পরিমাণ সঠিক নয়')),
                  );
                  return;
                }
                Navigator.pop(ctx, Customer(
                  name: name.text.trim(),
                  phone: phone.text.trim(),
                  device: device.text.trim(),
                  price: p,
                  downPayment: d,
                  monthly: m,
                  nextDue: due,
                ));
              },
              child: const Text('সেভ করুন'),
            ),
          ],
        ),
      ),
    );

    name.dispose();
    phone.dispose();
    device.dispose();
    price.dispose();
    down.dispose();
    monthly.dispose();

    if (result == null) return;

    try {
      await FirebaseService.addCustomer(result);
      await loadCustomers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('কাস্টমার সেভ হয়েছে')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সেভ হয়নি: $e')),
        );
      }
    }
  }

  Widget field(
    TextEditingController controller,
    String label, {
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label),
        validator: (v) =>
            v == null || v.trim().isEmpty ? 'এই তথ্যটি প্রয়োজন' : null,
      ),
    );
  }

  Widget stat(String title, String value, IconData icon) {
    return Card(
      elevation: 0,
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF14233F)),
        title: Text(title, style: const TextStyle(fontSize: 12)),
        subtitle: Text(
          value,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('THINE LOCK Admin'),
        actions: [
          IconButton(
            onPressed: loadCustomers,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: () {
              FirebaseService.token = null;
              FirebaseService.email = null;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addCustomer,
        icon: const Icon(Icons.add),
        label: const Text('নতুন কাস্টমার'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'স্বাগতম: ${FirebaseService.email ?? 'Admin'}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                stat('মোট বিক্রি', money.format(totalSales), Icons.point_of_sale),
                stat('মোট বকেয়া', money.format(outstanding), Icons.account_balance_wallet),
                stat('মোট কাস্টমার', '${customers.length}', Icons.people),
                const SizedBox(height: 18),
                const Text(
                  'কাস্টমার তালিকা',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'ডাটা লোড হয়নি: $error',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                if (customers.isEmpty && error == null)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('এখনো কোনো কাস্টমার নেই'),
                  ),
                ...customers.map((c) => Card(
                  elevation: 0,
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.phone_android),
                    ),
                    title: Text(c.name),
                    subtitle: Text(
                      '${c.phone}\n${c.device}\nবাকি: ${money.format(c.balance)}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      DateFormat('dd MMM').format(c.nextDue),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                )),
              ],
            ),
    );
  }
}
