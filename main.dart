import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

// Firebase Console থেকে Web API Key ও Project ID নিয়ে এখানে বসাও।
// খালি থাকলে অ্যাপ Demo mode-এ চলবে; বাস্তব Login/Cloud save হবে না।
const String firebaseApiKey = 'PASTE_FIREBASE_WEB_API_KEY_HERE';
const String firebaseProjectId = 'PASTE_FIREBASE_PROJECT_ID_HERE';

void main() => runApp(const ThineLockApp());

class ThineLockApp extends StatelessWidget {
  const ThineLockApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'THINE LOCK',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF123B70), useMaterial3: true),
    home: const LoginPage(),
  );
}

class FirebaseRest {
  static bool get configured =>
      firebaseApiKey != 'PASTE_FIREBASE_WEB_API_KEY_HERE' &&
      firebaseProjectId != 'PASTE_FIREBASE_PROJECT_ID_HERE';

  static Future<String> signIn(String email, String password) async {
    final uri = Uri.https('identitytoolkit.googleapis.com', '/v1/accounts:signInWithPassword',
      {'key': firebaseApiKey});
    final r = await http.post(uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password, 'returnSecureToken': true}));
    final data = jsonDecode(r.body);
    if (r.statusCode != 200) {
      final code = data['error']?['message'] ?? 'LOGIN_FAILED';
      throw Exception(code.toString().replaceAll('_', ' '));
    }
    return data['idToken'] as String;
  }

  static Future<List<Map<String, dynamic>>> customers(String token) async {
    final uri = Uri.https('firestore.googleapis.com',
      '/v1/projects/$firebaseProjectId/databases/(default)/documents/customers');
    final r = await http.get(uri, headers: {'Authorization': 'Bearer $token'});
    if (r.statusCode == 404) return [];
    if (r.statusCode != 200) throw Exception('Customer data load failed (${r.statusCode})');
    final docs = (jsonDecode(r.body)['documents'] as List? ?? []);
    return docs.map((d) {
      final f = d['fields'] as Map<String, dynamic>? ?? {};
      String s(String k) => f[k]?['stringValue']?.toString() ?? '';
      return {'name': s('name'), 'phone': s('phone'), 'device': s('device')};
    }).toList();
  }

  static Future<void> addCustomer(String token, String name, String phone, String device) async {
    final uri = Uri.https('firestore.googleapis.com',
      '/v1/projects/$firebaseProjectId/databases/(default)/documents/customers');
    final r = await http.post(uri,
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'fields': {
        'name': {'stringValue': name},
        'phone': {'stringValue': phone},
        'device': {'stringValue': device},
        'createdAt': {'timestampValue': DateTime.now().toUtc().toIso8601String()}
      }}));
    if (r.statusCode != 200) throw Exception('Save failed (${r.statusCode}): ${r.body}');
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, obscure = true;
  String? error;
  Future<void> login() async {
    if (!FirebaseRest.configured) {
      setState(() => error = 'Firebase সেটআপ এখনো করা হয়নি। পরের ধাপে API Key ও Project ID বসাতে হবে।');
      return;
    }
    setState(() {busy = true; error = null;});
    try {
      final token = await FirebaseRest.signIn(email.text.trim(), password.text);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DashboardPage(token: token)));
    } catch (e) { setState(() => error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.phonelink_lock, size: 64, color: Color(0xFF123B70)),
          const SizedBox(height: 12),
          const Text('THINE LOCK', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const Text('Admin Login', textAlign: TextAlign.center),
          const SizedBox(height: 32),
          TextField(controller: email, keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'ইমেইল / Email', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: obscure,
            decoration: InputDecoration(labelText: 'পাসওয়ার্ড / Password', prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(icon: Icon(obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => obscure = !obscure)),
              border: const OutlineInputBorder())),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : login, child: Padding(padding: const EdgeInsets.all(12),
            child: Text(busy ? 'Please wait...' : 'Login'))),
          const SizedBox(height: 12),
          const Text('শুধু অনুমোদিত Admin অ্যাকাউন্ট ব্যবহার করুন।', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 12))
        ])))));
}

class DashboardPage extends StatefulWidget {
  final String token;
  const DashboardPage({super.key, required this.token});
  @override State<DashboardPage> createState() => _DashboardPageState();
}
class _DashboardPageState extends State<DashboardPage> {
  List<Map<String,dynamic>> rows = [];
  bool busy = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    try { rows = await FirebaseRest.customers(widget.token); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
    if (mounted) setState(() => busy = false);
  }
  Future<void> add() async {
    final n = TextEditingController(), p = TextEditingController(), d = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('নতুন কাস্টমার'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: n, decoration: const InputDecoration(labelText: 'নাম')),
        TextField(controller: p, decoration: const InputDecoration(labelText: 'ফোন নম্বর'), keyboardType: TextInputType.phone),
        TextField(controller: d, decoration: const InputDecoration(labelText: 'ফোনের মডেল')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(c,false), child: const Text('বাতিল')),
        FilledButton(onPressed: () => Navigator.pop(c,true), child: const Text('সংরক্ষণ'))]));
    if (ok != true || n.text.trim().isEmpty) return;
    try { await FirebaseRest.addCustomer(widget.token,n.text.trim(),p.text.trim(),d.text.trim()); await load(); }
    catch(e) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'))); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('THINE LOCK Admin'), actions: [
      IconButton(onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage())), icon: const Icon(Icons.logout))
    ]),
    floatingActionButton: FloatingActionButton.extended(onPressed: add, icon: const Icon(Icons.add), label: const Text('কাস্টমার যোগ')),
    body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Customer Management', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text('মোট কাস্টমার: ${rows.length}', style: const TextStyle(fontSize: 16)),
      ]))),
      if (busy) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      if (!busy && rows.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('এখনো কোনো কাস্টমার নেই। + বাটনে চাপ দিয়ে যোগ করুন।', textAlign: TextAlign.center)),
      ...rows.map((r) => Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(r['name'] ?? ''), subtitle: Text('${r['phone'] ?? ''} • ${r['device'] ?? ''}')))),
      const SizedBox(height: 80)
    ])));
}
