
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool loading = true;
  bool authenticated = false;

  @override
  void initState() {
    super.initState();
    checkSession();
  }

  Future<void> checkSession() async {
    final result = await FirebaseService.restoreSession();

    if (!mounted) return;

    setState(() {
      authenticated = result;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (authenticated) {
      return const DashboardPage();
    }

    return const LoginPage();
  }
}

class FirebaseService {
  static String? token;
  static String? email;
  static const storage = FlutterSecureStorage();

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

await storage.write(
  key: 'refreshToken',
  value: data['refreshToken'],
);

await storage.write(
  key: 'adminEmail',
  value: data['email'],
);

}
static Future<bool> restoreSession() async {
  final savedRefreshToken =
      await storage.read(key: 'refreshToken');

  if (savedRefreshToken == null ||
      savedRefreshToken.isEmpty) {
    return false;
  }

  try {
    final url = Uri.parse(
      'https://securetoken.googleapis.com/v1/token?key=$firebaseApiKey',
    );

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {
        'grant_type': 'refresh_token',
        'refresh_token': savedRefreshToken,
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      await logout();
      return false;
    }

    token = data['id_token'];

    if (data['refresh_token'] != null) {
      await storage.write(
        key: 'refreshToken',
        value: data['refresh_token'],
      );
    }

    email = await storage.read(key: 'adminEmail');

    return token != null;
    } catch (_) {
    return false;
  }
}

static Future<void> logout() async {
  token = null;
  email = null;

  await storage.delete(key: 'refreshToken');
  await storage.delete(key: 'adminEmail');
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

      nidNumber: value('nidNumber'),
      birthDate: value('birthDate'),
      gender: value('gender'),
      serviceType: value('serviceType'),
      fatherName: value('fatherName'),
      motherName: value('motherName'),
      currentAddress: value('currentAddress'),
      permanentAddress: value('permanentAddress'),
      monthlyIncome: value('monthlyIncome'),

      nomineeName: value('nomineeName'),
      nomineePhone: value('nomineePhone'),
      nomineeNid: value('nomineeNid'),
      nomineeRelation: value('nomineeRelation'),
      nomineeCurrentAddress: value('nomineeCurrentAddress'),
      nomineePermanentAddress: value('nomineePermanentAddress'),
    );
  }).toList();
}

static Future<String> addCustomer(Customer c) async {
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
        'nidNumber': {'stringValue': c.nidNumber},
        'birthDate': {'stringValue': c.birthDate},
        'gender': {'stringValue': c.gender},
        'serviceType': {'stringValue': c.serviceType},
        'fatherName': {'stringValue': c.fatherName},
        'motherName': {'stringValue': c.motherName},
        'currentAddress': {'stringValue': c.currentAddress},
        'permanentAddress': {'stringValue': c.permanentAddress},
        'monthlyIncome': {'stringValue': c.monthlyIncome},
        'nomineeName': {'stringValue': c.nomineeName},
        'nomineePhone': {'stringValue': c.nomineePhone},
        'nomineeNid': {'stringValue': c.nomineeNid},
        'nomineeRelation': {'stringValue': c.nomineeRelation},
        'nomineeCurrentAddress': {
          'stringValue': c.nomineeCurrentAddress,
        },
        'nomineePermanentAddress': {
          'stringValue': c.nomineePermanentAddress,
        },
      },
    }),
  );

  if (response.statusCode != 200) {
    throw Exception('Save failed: ${response.body}');
  }

  final responseData = jsonDecode(response.body);
  final documentName = responseData['name'] as String;

  return documentName.split('/').last;
}
  
static Future<void> saveCustomerPhotoPaths({
  required String customerId,
  String? customerPhotoPath,
  String? nidFrontPhotoPath,
  String? nidBackPhotoPath,
}) async {
  final raw = await storage.read(key: 'customerPhotoPaths');

  final Map<String, dynamic> all = raw == null
      ? {}
      : Map<String, dynamic>.from(jsonDecode(raw));

  all[customerId] = {
    'customerPhoto': customerPhotoPath,
    'nidFrontPhoto': nidFrontPhotoPath,
    'nidBackPhoto': nidBackPhotoPath,
  };

  await storage.write(
    key: 'customerPhotoPaths',
    value: jsonEncode(all),
  );
}

static Future<Map<String, String?>> getCustomerPhotoPaths(
  String customerId,
) async {
  final raw = await storage.read(key: 'customerPhotoPaths');

  if (raw == null) return {};

  final all = Map<String, dynamic>.from(jsonDecode(raw));

  final data = Map<String, dynamic>.from(
    all[customerId] ?? {},
  );

  return {
    'customerPhoto': data['customerPhoto'] as String?,
    'nidPhoto': data['nidPhoto'] as String?,
    'nidFrontPhoto': data['nidFrontPhoto'] as String?,
    'nidBackPhoto': data['nidBackPhoto'] as String?,
  };
}

static Future<void> updateCustomer(Customer c) async {
  final url = Uri.parse(
    'https://firestore.googleapis.com/v1/projects/'
    '$firebaseProjectId/databases/(default)/documents/customers/${c.id}'
    '?updateMask.fieldPaths=name'
    '&updateMask.fieldPaths=phone'
    '&updateMask.fieldPaths=device'
    '&updateMask.fieldPaths=price'
    '&updateMask.fieldPaths=downPayment'
    '&updateMask.fieldPaths=monthly'
    '&updateMask.fieldPaths=nextDue'
    '&updateMask.fieldPaths=nidNumber'
    '&updateMask.fieldPaths=birthDate'
    '&updateMask.fieldPaths=gender'
    '&updateMask.fieldPaths=serviceType'
    '&updateMask.fieldPaths=fatherName'
    '&updateMask.fieldPaths=motherName'
    '&updateMask.fieldPaths=currentAddress'
    '&updateMask.fieldPaths=permanentAddress'
    '&updateMask.fieldPaths=monthlyIncome'
    '&updateMask.fieldPaths=nomineeName'
    '&updateMask.fieldPaths=nomineePhone'
    '&updateMask.fieldPaths=nomineeNid'
    '&updateMask.fieldPaths=nomineeRelation'
    '&updateMask.fieldPaths=nomineeCurrentAddress'
    '&updateMask.fieldPaths=nomineePermanentAddress',
  );

  final response = await http.patch(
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
        'nidNumber': {'stringValue': c.nidNumber},
        'birthDate': {'stringValue': c.birthDate},
        'gender': {'stringValue': c.gender},
        'serviceType': {'stringValue': c.serviceType},
        'fatherName': {'stringValue': c.fatherName},
        'motherName': {'stringValue': c.motherName},
        'currentAddress': {'stringValue': c.currentAddress},
        'permanentAddress': {'stringValue': c.permanentAddress},
        'monthlyIncome': {'stringValue': c.monthlyIncome},
        'nomineeName': {'stringValue': c.nomineeName},
        'nomineePhone': {'stringValue': c.nomineePhone},
        'nomineeNid': {'stringValue': c.nomineeNid},
        'nomineeRelation': {'stringValue': c.nomineeRelation},
        'nomineeCurrentAddress': {
          'stringValue': c.nomineeCurrentAddress,
        },
        'nomineePermanentAddress': {
          'stringValue': c.nomineePermanentAddress,
        },
      },
    }),
  );

  if (response.statusCode != 200) {
    throw Exception('Customer Update failed: ${response.body}');
  }
}

static Future<void> deleteCustomer({
  required String id,
}) async {
  final url = Uri.parse(
    'https://firestore.googleapis.com/v1/projects/'
    '$firebaseProjectId/databases/(default)/documents/customers/$id',
  );

  final response = await http.delete(
    url,
    headers: {
      'Authorization': 'Bearer $token',
    },
  );

  if (response.statusCode != 200) {
    throw Exception('Customer Delete failed: ${response.body}');
  }
}

  static Future<void> addProduct({
  required String modelName,
  required String ram,
  required String storage,
  required String cashPrice,
}) async {
  final url = Uri.parse(
    'https://firestore.googleapis.com/v1/projects/'
    '$firebaseProjectId/databases/(default)/documents/products',
  );

  final response = await http.post(
    url,
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'fields': {
        'modelName': {'stringValue': modelName},
        'ram': {'stringValue': ram},
        'storage': {'stringValue': storage},
        'cashPrice': {'stringValue': cashPrice},
      },
    }),
  );

  if (response.statusCode != 200) {
    throw Exception('Product Save failed: ${response.body}');
  }
}
 static Future<List<Map<String, String>>> getProducts() async {
  final url = Uri.parse(
    'https://firestore.googleapis.com/v1/projects/'
    '$firebaseProjectId/databases/(default)/documents/products',
  );

  final response = await http.get(
    url,
    headers: {
      'Authorization': 'Bearer $token',
    },
  );

  if (response.statusCode != 200) {
    throw Exception('Failed to load products: ${response.body}');
  }

  final data = jsonDecode(response.body);
  final documents = data['documents'] ?? [];

  return List<Map<String, String>>.from(
    documents.map((doc) {
      final fields = doc['fields'];

      return {
        'id': doc['name'].toString().split('/').last,
        'modelName': fields['modelName']?['stringValue']?.toString() ?? '',
        'ram': fields['ram']?['stringValue']?.toString() ?? '',
        'storage': fields['storage']?['stringValue']?.toString() ?? '',
        'cashPrice': fields['cashPrice']?['stringValue']?.toString() ?? '',
      };
    }),
  );
}
 
static Future<void> updateProduct({
  required String id,
  required String modelName,
  required String ram,
  required String storage,
  required String cashPrice,
}) async {
  final url = Uri.parse(
    'https://firestore.googleapis.com/v1/projects/'
    '$firebaseProjectId/databases/(default)/documents/products/$id'
    '?updateMask.fieldPaths=modelName'
    '&updateMask.fieldPaths=ram'
    '&updateMask.fieldPaths=storage'
    '&updateMask.fieldPaths=cashPrice',
  );

  final response = await http.patch(
    url,
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'fields': {
        'modelName': {'stringValue': modelName},
        'ram': {'stringValue': ram},
        'storage': {'stringValue': storage},
        'cashPrice': {'stringValue': cashPrice},
      },
    }),
  );

  if (response.statusCode != 200) {
    throw Exception('Product Update failed: ${response.body}');
  }
}

static Future<void> deleteProduct({
  required String id,
}) async {
  final url = Uri.parse(
    'https://firestore.googleapis.com/v1/projects/'
    '$firebaseProjectId/databases/(default)/documents/products/$id',
  );

  final response = await http.delete(
    url,
    headers: {
      'Authorization': 'Bearer $token',
    },
  );

  if (response.statusCode != 200) {
    throw Exception('Product Delete failed: ${response.body}');
  }
}
}

// Customer Model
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
    this.nidNumber = '',
    this.birthDate = '',
    this.gender = '',
    this.serviceType = '',
    this.fatherName = '',
    this.motherName = '',
    this.currentAddress = '',
    this.permanentAddress = '',
    this.monthlyIncome = '',
    this.nomineeName = '',
    this.nomineePhone = '',
    this.nomineeNid = '',
    this.nomineeRelation = '',
    this.nomineeCurrentAddress = '',
    this.nomineePermanentAddress = '',
  });

  final String id;
  final String name;
  final String phone;
  final String device;
  final double price;
  final double downPayment;
  final double monthly;
  final DateTime nextDue;

  final String nidNumber;
  final String birthDate;
  final String gender;
  final String serviceType;
  final String fatherName;
  final String motherName;
  final String currentAddress;
  final String permanentAddress;
  final String monthlyIncome;

  final String nomineeName;
  final String nomineePhone;
  final String nomineeNid;
  final String nomineeRelation;
  final String nomineeCurrentAddress;
  final String nomineePermanentAddress;

  double get balance =>
      (price - downPayment).clamp(0, double.infinity).toDouble();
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
  final ImagePicker imagePicker = ImagePicker();
Future<String> saveImagePermanently(XFile image, String fileName) async {
  final directory = await getApplicationDocumentsDirectory();

  final photoDirectory = Directory(
    '${directory.path}/customer_photos',
  );

  if (!await photoDirectory.exists()) {
    await photoDirectory.create(recursive: true);
  }

  final filePath = '${photoDirectory.path}/$fileName';

  final savedFile = await File(image.path).copy(filePath);

  return savedFile.path;
}
Future<XFile?> pickCustomerImage({required bool fromCamera}) async {
  final XFile? image = await imagePicker.pickImage(
    source: fromCamera ? ImageSource.camera : ImageSource.gallery,
    imageQuality: 85,
  );

  if (image != null && fromCamera) {
    await Gal.putImage(image.path);
  }

  return image;
}
  static const Color navy = Color(0xFF14233F);
  static const Color gold = Color(0xFFE8A83E);

  int selectedIndex = 0;
  bool loading = true;
  String searchText = '';
  Widget _input(
    TextEditingController controller,
    String label, {
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: number
            ? TextInputType.number
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

Widget metricCard(String title, String value, IconData icon) {
  return Card(
    color: Colors.white,
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: gold, size: 28),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: navy,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

  List<Customer> customers = [];

  final money = NumberFormat.currency(
    locale: 'en_BD',
    symbol: '৳',
    decimalDigits: 0,
  );

  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadCustomers();
  }

  Future<void> loadCustomers() async {
    try {
      final data = await FirebaseService.getCustomers();
      if (!mounted) return;
      setState(() {
        customers = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Data load failed: $e')),
      );
    }
  }

  double get totalSales =>
      customers.fold(0, (sum, c) => sum + c.price);

  double get totalPaid =>
      customers.fold(0, (sum, c) => sum + c.downPayment);

  double get totalDue =>
      customers.fold(0, (sum, c) => sum + c.balance);

  List<Customer> get filteredCustomers {
    final q = searchText.toLowerCase();
    return customers.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          c.device.toLowerCase().contains(q);
    }).toList();
  }

  
Future<void> addCustomer() async {
  final name = TextEditingController();
  final phone = TextEditingController();
  final nid = TextEditingController();
  final birthDate = TextEditingController();
  final father = TextEditingController();
  final mother = TextEditingController();
  final currentAddress = TextEditingController();
  final permanentAddress = TextEditingController();
  final income = TextEditingController();

  final nomineeName = TextEditingController();
  final nomineePhone = TextEditingController();
  final nomineeNid = TextEditingController();
  final nomineeRelation = TextEditingController();
  final nomineeCurrentAddress = TextEditingController();
  final nomineePermanentAddress = TextEditingController();

  final device = TextEditingController();
  final price = TextEditingController();
  final down = TextEditingController();
  final monthly = TextEditingController();
  int selectedDuration = 3;
int selectedDownPercent = 20;

double cashPriceAmount() {
  final value = selectedProduct?['cashPrice'] ?? '0';
  final cleanValue = value.replaceAll(
    RegExp(r'[^0-9.]'),
    '',
  );
  return double.tryParse(cleanValue) ?? 0;
}

double downPaymentAmount() {
  return cashPriceAmount() * selectedDownPercent / 100;
}

double loanAmount() {
  return cashPriceAmount() - downPaymentAmount();
}

double hirePurchaseFee() {
  final rate = selectedDuration == 3 ? 0.20 : 0.35;
  return loanAmount() * rate;
}

double securityDeposit() {
  return cashPriceAmount() * 0.05;
}

double finalInstallment() {
  return (loanAmount() + hirePurchaseFee()) /
      selectedDuration -
      securityDeposit();
}
    List<Map<String, String>> products = [];
  Map<String, String>? selectedProduct;
  bool loadingProducts = false;
  int currentStep = 1;
  String searchQuery = '';
  
  XFile? customerPhoto;
  XFile? nidFrontPhoto;
  XFile? nidBackPhoto;
  
  String gender = '';
String serviceType = '';
  Future<void> loadProducts() async {
    loadingProducts = true;

    try {
      products = await FirebaseService.getProducts();
    } catch (e) {
      products = [];
    }

    loadingProducts = false;
  }
  DateTime dueDate = DateTime.now().add(
    const Duration(days: 30),
  );
await loadProducts();
  await showDialog(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, refreshDialog) {
          return AlertDialog(
            title: Text(
  currentStep == 1
      ? 'Step 1: Select HONOR Phone'
      : currentStep == 2
          ? 'Step 2: Product Details'
          : 'Step 3: Customer KYC',
),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [ if (currentStep == 1) ...[
  const Text(
    'Select Your HONOR Phone',
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: Color(0xFF14233F),
    ),
  ),
  const SizedBox(height: 12),

  TextField(
    decoration: const InputDecoration(
      hintText: 'Search Phone Model',
      prefixIcon: Icon(Icons.search),
      border: OutlineInputBorder(),
    ),
    onChanged: (value) {
      refreshDialog(() {
        searchQuery = value;
      });
    },
  ),

  const SizedBox(height: 12),

  if (loadingProducts)
    const Center(child: CircularProgressIndicator())
  else if (products.isEmpty)
    const Text('No HONOR Products Added Yet')
  else
    ...products.where((product) {
      return product['modelName']!
          .toLowerCase()
          .contains(searchQuery.toLowerCase());
    }).map((product) {
      final selected = selectedProduct?['id'] == product['id'];

      return Card(
        color: selected
            ? const Color(0xFFE3F2FD)
            : Colors.white,
        child: ListTile(
          title: Text(
            product['modelName']!,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            '${product['ram']} RAM | ${product['storage']}\n'
            'Cash Price: ৳${product['cashPrice']}',
          ),
          trailing: Icon(
            selected
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            color: selected ? Colors.blue : Colors.grey,
          ),
          onTap: () {
            refreshDialog(() {
              selectedProduct = product;
            });
          },
        ),
      );
    }),

  const SizedBox(height: 16),

  SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: selectedProduct == null
          ? null
          : () {
              refreshDialog(() {
                device.text = selectedProduct!['modelName']!;
                price.text = selectedProduct!['cashPrice']!;
                currentStep = 2;
              });
            },
      child: const Text('Continue'),
    ),
  ),
],
                     
if (currentStep == 2) ...[
  const Text(
    '2. Product Details & Installment',
    style: TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 17,
      color: Color(0xFF14233F),
    ),
  ),
  const SizedBox(height: 12),

  Text(
    'Selected Model: ${selectedProduct?['modelName'] ?? ''}',
    style: const TextStyle(fontWeight: FontWeight.bold),
  ),
  Text('RAM: ${selectedProduct?['ram'] ?? ''}'),
  Text('Storage: ${selectedProduct?['storage'] ?? ''}'),
  Text(
    'Cash Price: ৳${cashPriceAmount().toStringAsFixed(0)}',
  ),

  const SizedBox(height: 16),

  DropdownButtonFormField<int>(
    value: selectedDuration,
    decoration: const InputDecoration(
      labelText: 'Installment Duration',
      border: OutlineInputBorder(),
    ),
    items: const [
      DropdownMenuItem(value: 3, child: Text('3 Months')),
      DropdownMenuItem(value: 6, child: Text('6 Months')),
    ],
    onChanged: (value) {
      refreshDialog(() {
        selectedDuration = value ?? 3;
      });
    },
  ),

  const SizedBox(height: 12),

  DropdownButtonFormField<int>(
    value: selectedDownPercent,
    decoration: const InputDecoration(
      labelText: 'Down Payment',
      border: OutlineInputBorder(),
    ),
    items: const [
      DropdownMenuItem(value: 20, child: Text('20%')),
      DropdownMenuItem(value: 30, child: Text('30%')),
      DropdownMenuItem(value: 40, child: Text('40%')),
      DropdownMenuItem(value: 50, child: Text('50%')),
    ],
    onChanged: (value) {
      refreshDialog(() {
        selectedDownPercent = value ?? 20;
      });
    },
  ),

  const SizedBox(height: 16),

  const Text(
    'Hire Purchase Summary',
    style: TextStyle(
      fontWeight: FontWeight.bold,
      color: Color(0xFF14233F),
    ),
  ),
  const SizedBox(height: 8),

  Text('Phone Price: ৳${cashPriceAmount().toStringAsFixed(0)}'),
  Text('Down Payment: ৳${downPaymentAmount().toStringAsFixed(0)}'),
  Text('Loan Amount: ৳${loanAmount().toStringAsFixed(0)}'),
  Text('Hire Purchase Fee: ৳${hirePurchaseFee().toStringAsFixed(0)}'),

  const Divider(),

  Text(
    'Security Deposit (5%): ৳${securityDeposit().toStringAsFixed(0)}',
  ),
  Text(
    'Initial Payment: ৳${(downPaymentAmount() + securityDeposit()).toStringAsFixed(0)}',
    style: const TextStyle(fontWeight: FontWeight.bold),
  ),

  const Divider(),

  const Text(
    'Monthly Payment Schedule',
    style: TextStyle(
      fontWeight: FontWeight.bold,
      color: Color(0xFF14233F),
    ),
  ),
  const SizedBox(height: 8),

  Text(
    'Installment ${selectedDuration} months: '
    '৳${((loanAmount() + hirePurchaseFee()) / selectedDuration).toStringAsFixed(0)} '
    'per month before deposit adjustment',
  ),
  Text(
    'First ${selectedDuration - 1} installment(s): '
    '৳${((loanAmount() + hirePurchaseFee()) / selectedDuration).toStringAsFixed(0)} each',
  ),
  Text(
    'Final Installment: ৳${finalInstallment().toStringAsFixed(0)}',
    style: const TextStyle(
      fontWeight: FontWeight.bold,
      color: Colors.red,
    ),
  ),

  const SizedBox(height: 16),

  SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: () {
        refreshDialog(() {
          down.text = downPaymentAmount().toStringAsFixed(0);
          monthly.text = (
            (loanAmount() + hirePurchaseFee()) / selectedDuration
          ).toStringAsFixed(0);
          currentStep = 3;
        });
      },
      child: const Text('Continue to Customer Information'),
    ),
  ),
],
        
                    if (currentStep == 3) ...[
                    const Text(
                      '1. Customer Personal Information',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),

                    _input(name, 'Customer Full Name'),
                    _input(phone, 'Phone Number', number: true),
                    _input(nid, 'NID Number', number: true),
                    _input(birthDate, 'Date of Birth (DD-MM-YYYY)'),
                    const SizedBox(height: 12),

DropdownButtonFormField<String>(
  value: gender.isEmpty ? null : gender,
  decoration: const InputDecoration(
    labelText: 'Gender',
    border: OutlineInputBorder(),
  ),
  items: const [
    DropdownMenuItem(
      value: 'Male',
      child: Text('Male'),
    ),
    DropdownMenuItem(
      value: 'Female',
      child: Text('Female'),
    ),
  ],
  onChanged: (value) {
    refreshDialog(() {
      gender = value ?? '';
    });
  },
),

const SizedBox(height: 12),
                    _input(father, 'Father Name'),
                    _input(mother, 'Mother Name'),
                    
const SizedBox(height: 12),

DropdownButtonFormField<String>(
  value: serviceType.isEmpty ? null : serviceType,
  isExpanded: true,
  decoration: const InputDecoration(
    labelText: 'Service Type',
    border: OutlineInputBorder(),
  ),
  items: const [
    'Accounts & Banking',
    'Businessmen',
    'Daily Labor',
    'Driver',
    'Farmer',
    'Garments Factory Worker',
    'Government Job',
    'Healthcare Professionals',
    'Hotel & Restaurant',
    'Housewife',
    'Licensed Professional',
    'Private Job',
    'Teacher',
    'Sales and Marketing',
    'Security & Defence',
    'Self-employed Service',
    'Shop Owner',
    'Skilled Worker',
  ].map((type) {
    return DropdownMenuItem(
      value: type,
      child: Text(type),
    );
  }).toList(),
  onChanged: (value) {
    refreshDialog(() {
      serviceType = value ?? '';
    });
  },
),

const SizedBox(height: 12),

                  
const SizedBox(height: 12),
const Text(
  '4. Customer Photo',
  style: TextStyle(fontWeight: FontWeight.bold),
),
if (customerPhoto != null)
  Image.file(
    File(customerPhoto!.path),
    height: 120,
    width: 120,
    fit: BoxFit.cover,
  ),
Row(
  children: [
    TextButton.icon(
      onPressed: () async {
        final image = await pickCustomerImage(fromCamera: true);
        if (image != null) {
          refreshDialog(() => customerPhoto = image);
        }
      },
      icon: const Icon(Icons.camera_alt),
      label: const Text('Camera'),
    ),
    TextButton.icon(
      onPressed: () async {
        final image = await pickCustomerImage(fromCamera: false);
        if (image != null) {
          refreshDialog(() => customerPhoto = image);
        }
      },
      icon: const Icon(Icons.photo),
      label: const Text('Gallery'),
    ),
  ],
),
const Divider(height: 28),
const Text(
  '5. NID Front Photo',
  style: TextStyle(fontWeight: FontWeight.bold),
),

if (nidFrontPhoto != null)
  Image.file(
    File(nidFrontPhoto!.path),
    height: 120,
    width: 180,
    fit: BoxFit.contain,
  ),

Row(
  children: [
    TextButton.icon(
      onPressed: () async {
        final image = await pickCustomerImage(fromCamera: true);
        if (image != null) {
          refreshDialog(() => nidFrontPhoto = image);
        }
      },
      icon: const Icon(Icons.camera_alt),
      label: const Text('Camera'),
    ),
    TextButton.icon(
      onPressed: () async {
        final image = await pickCustomerImage(fromCamera: false);
        if (image != null) {
          refreshDialog(() => nidFrontPhoto = image);
        }
      },
      icon: const Icon(Icons.photo),
      label: const Text('Gallery'),
    ),
  ],
),

const Divider(height: 20),

const Text(
  '6. NID Back Photo',
  style: TextStyle(fontWeight: FontWeight.bold),
),

if (nidBackPhoto != null)
  Image.file(
    File(nidBackPhoto!.path),
    height: 120,
    width: 180,
    fit: BoxFit.contain,
  ),

Row(
  children: [
    TextButton.icon(
      onPressed: () async {
        final image = await pickCustomerImage(fromCamera: true);
        if (image != null) {
          refreshDialog(() => nidBackPhoto = image);
        }
      },
      icon: const Icon(Icons.camera_alt),
      label: const Text('Camera'),
    ),
    TextButton.icon(
      onPressed: () async {
        final image = await pickCustomerImage(fromCamera: false);
        if (image != null) {
          refreshDialog(() => nidBackPhoto = image);
        }
      },
      icon: const Icon(Icons.photo),
      label: const Text('Gallery'),
    ),
  ],
),

                    const Divider(height: 28),

                    const Text(
                      '2. Address & Income',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),

                    _input(currentAddress, 'Current Address'),
                    _input(permanentAddress, 'Permanent Address'),
                    _input(income, 'Monthly Income', number: true),

                    const Divider(height: 28),

                    const Text(
                      '3. Nominee Information',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),

                    _input(nomineeName, 'Nominee Full Name'),
                    _input(nomineePhone, 'Nominee Phone', number: true),
                    _input(nomineeNid, 'Nominee NID Number', number: true),
                    _input(nomineeRelation, 'Relation with Customer'),
                    _input(
                      nomineeCurrentAddress,
                      'Nominee Current Address',
                    ),
                    _input(
                      nomineePermanentAddress,
                      'Nominee Permanent Address',
                    ),

                    const Divider(height: 28),

                    const Text(
                      '4. Device & Installment Information',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),

                    _input(device, 'Device / Model'),
                    _input(price, 'Total Price', number: true),
                    _input(down, 'Down Payment', number: true),
                    _input(monthly, 'Monthly Installment', number: true),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: dueDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2100),
                        );

                        if (picked != null) {
                          refreshDialog(() => dueDate = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        'First Due: ${DateFormat('dd MMM yyyy').format(dueDate)}',
                    ),
                  ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              if (currentStep == 3)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (name.text.trim().isEmpty ||
                      phone.text.trim().isEmpty ||
                      device.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please fill required fields'),
                      ),
                    );
                    return;
                  }

                  final p = double.tryParse(price.text) ?? 0;
                  final d = double.tryParse(down.text) ?? 0;
                  final m = double.tryParse(monthly.text) ?? 0;

                  if (p <= 0 || d < 0 || d > p || m < 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please check the amount values'),
                      ),
                    );
                    return;
                  }

                  try {
  final customerId = await FirebaseService.addCustomer(
    Customer(
                        name: name.text.trim(),
                        phone: phone.text.trim(),
                        device: device.text.trim(),
                        price: p,
                        downPayment: d,
                        monthly: m,
                        nextDue: dueDate,

                        nidNumber: nid.text.trim(),
                        birthDate: birthDate.text.trim(),
                        gender: gender,
                        serviceType: serviceType,
                        fatherName: father.text.trim(),
                        motherName: mother.text.trim(),
                        currentAddress: currentAddress.text.trim(),
                        permanentAddress: permanentAddress.text.trim(),
                        monthlyIncome: income.text.trim(),

                        nomineeName: nomineeName.text.trim(),
                        nomineePhone: nomineePhone.text.trim(),
                        nomineeNid: nomineeNid.text.trim(),
                        nomineeRelation: nomineeRelation.text.trim(),
                        nomineeCurrentAddress:
                            nomineeCurrentAddress.text.trim(),
                        nomineePermanentAddress:
                            nomineePermanentAddress.text.trim(),
                      ),
                                        );
 String? customerPhotoPath;
String? nidFrontPhotoPath;
String? nidBackPhotoPath;

if (customerPhoto != null) {
  customerPhotoPath = await saveImagePermanently(
    customerPhoto!,
    '${customerId}_customer.jpg',
  );
}

if (nidFrontPhoto != null) {
  nidFrontPhotoPath = await saveImagePermanently(
    nidFrontPhoto!,
    '${customerId}_nid_front.jpg',
  );
}

if (nidBackPhoto != null) {
  nidBackPhotoPath = await saveImagePermanently(
    nidBackPhoto!,
    '${customerId}_nid_back.jpg',
  );
}

await FirebaseService.saveCustomerPhotoPaths(
  customerId: customerId,
  customerPhotoPath: customerPhotoPath,
  nidFrontPhotoPath: nidFrontPhotoPath,
  nidBackPhotoPath: nidBackPhotoPath,
);

                    if (!mounted) return;

                    Navigator.pop(dialogContext);
                    await loadCustomers();

                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text('Application saved successfully'),
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Save failed: $e')),
                    );
                  }
                },
                child: const Text('Save Application'),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> editCustomer(Customer c) async {
  final name = TextEditingController(text: c.name);
  final phone = TextEditingController(text: c.phone);
  final nid = TextEditingController(text: c.nidNumber);
  final birthDate = TextEditingController(text: c.birthDate);
  final father = TextEditingController(text: c.fatherName);
  final mother = TextEditingController(text: c.motherName);
  final currentAddress = TextEditingController(text: c.currentAddress);
  final permanentAddress = TextEditingController(text: c.permanentAddress);
  final income = TextEditingController(text: c.monthlyIncome);

  final nomineeName = TextEditingController(text: c.nomineeName);
  final nomineePhone = TextEditingController(text: c.nomineePhone);
  final nomineeNid = TextEditingController(text: c.nomineeNid);
  final nomineeRelation = TextEditingController(text: c.nomineeRelation);
  final nomineeCurrentAddress =
      TextEditingController(text: c.nomineeCurrentAddress);
  final nomineePermanentAddress =
      TextEditingController(text: c.nomineePermanentAddress);

  final device = TextEditingController(text: c.device);
  final price = TextEditingController(text: c.price.toString());
  final down = TextEditingController(text: c.downPayment.toString());
  final monthly = TextEditingController(text: c.monthly.toString());

  DateTime dueDate = c.nextDue;

  String gender = c.gender;
  String serviceType = c.serviceType;

  await showDialog(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, refreshDialog) {
          return AlertDialog(
            title: const Text('Edit Customer'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '1. Customer Personal Information',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _input(name, 'Customer Full Name'),
                    _input(phone, 'Phone Number', number: true),
                    _input(nid, 'NID Number', number: true),
                    _input(birthDate, 'Date of Birth'),
                    const SizedBox(height: 12),

DropdownButtonFormField<String>(
  value: gender.isEmpty ? null : gender,
  decoration: const InputDecoration(
    labelText: 'Gender',
    border: OutlineInputBorder(),
  ),
  items: const [
    DropdownMenuItem(value: 'Male', child: Text('Male')),
    DropdownMenuItem(value: 'Female', child: Text('Female')),
  ],
  onChanged: (value) {
    refreshDialog(() {
      gender = value ?? '';
    });
  },
),

const SizedBox(height: 12),
                    _input(father, 'Father Name'),
                    _input(mother, 'Mother Name'),
                    
const SizedBox(height: 12),

DropdownButtonFormField<String>(
  value: serviceType.isEmpty ? null : serviceType,
  isExpanded: true,
  decoration: const InputDecoration(
    labelText: 'Service Type',
    border: OutlineInputBorder(),
  ),
  items: const [
    'Accounts & Banking',
    'Businessmen',
    'Daily Labor',
    'Driver',
    'Farmer',
    'Garments Factory Worker',
    'Government Job',
    'Healthcare Professionals',
    'Hotel & Restaurant',
    'Housewife',
    'Licensed Professional',
    'Private Job',
    'Teacher',
    'Sales and Marketing',
    'Security & Defence',
    'Self-employed Service',
    'Shop Owner',
    'Skilled Worker',
  ].map((type) {
    return DropdownMenuItem(
      value: type,
      child: Text(type),
    );
  }).toList(),
  onChanged: (value) {
    refreshDialog(() {
      serviceType = value ?? '';
    });
  },
),

const SizedBox(height: 12),


                    const Divider(height: 28),

                    const Text(
                      '2. Address & Income',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _input(currentAddress, 'Current Address'),
                    _input(permanentAddress, 'Permanent Address'),
                    _input(income, 'Monthly Income', number: true),

                    const Divider(height: 28),

                    const Text(
                      '3. Nominee Information',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _input(nomineeName, 'Nominee Full Name'),
                    _input(nomineePhone, 'Nominee Phone', number: true),
                    _input(nomineeNid, 'Nominee NID Number', number: true),
                    _input(nomineeRelation, 'Relation with Customer'),
                    _input(nomineeCurrentAddress, 'Nominee Current Address'),
                    _input(nomineePermanentAddress, 'Nominee Permanent Address'),

                    const Divider(height: 28),

                    const Text(
                      '4. Device & Installment Information',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF14233F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _input(device, 'Device / Model'),
                    _input(price, 'Total Price', number: true),
                    _input(down, 'Down Payment', number: true),
                    _input(monthly, 'Monthly Installment', number: true),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: dueDate,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2100),
                        );

                        if (picked != null) {
                          refreshDialog(() => dueDate = picked);
                        }
                      },
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        'Next Due: ${DateFormat('dd MMM yyyy').format(dueDate)}',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (name.text.trim().isEmpty ||
                      phone.text.trim().isEmpty ||
                      device.text.trim().isEmpty) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text('Please fill required fields'),
                      ),
                    );
                    return;
                  }

                  final p = double.tryParse(price.text) ?? 0;
                  final d = double.tryParse(down.text) ?? 0;
                  final m = double.tryParse(monthly.text) ?? 0;

                  if (p <= 0 || d < 0 || d > p || m < 0) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text('Please check the amount values'),
                      ),
                    );
                    return;
                  }

                  try {
                    await FirebaseService.updateCustomer(
                      Customer(
                        id: c.id,
                        name: name.text.trim(),
                        phone: phone.text.trim(),
                        device: device.text.trim(),
                        price: p,
                        downPayment: d,
                        monthly: m,
                        nextDue: dueDate,
                        nidNumber: nid.text.trim(),
                        birthDate: birthDate.text.trim(),
                        fatherName: father.text.trim(),
                        motherName: mother.text.trim(),
                        currentAddress: currentAddress.text.trim(),
                        permanentAddress: permanentAddress.text.trim(),
                        monthlyIncome: income.text.trim(),
                        nomineeName: nomineeName.text.trim(),
                        nomineePhone: nomineePhone.text.trim(),
                        nomineeNid: nomineeNid.text.trim(),
                        nomineeRelation: nomineeRelation.text.trim(),
                        nomineeCurrentAddress:
                            nomineeCurrentAddress.text.trim(),
                        nomineePermanentAddress:
                            nomineePermanentAddress.text.trim(),
                        gender: gender,
                        serviceType: serviceType,
                      ),
                    );

                    if (!mounted) return;

                    Navigator.pop(dialogContext);
                    await loadCustomers();

                    if (!mounted) return;

                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text('Customer updated successfully'),
                      ),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(content: Text('Update failed: $e')),
                    );
                  }
                },
                child: const Text('Update Customer'),
              ),
            ],
          );
        },
      );
    },
  );

  name.dispose();
  phone.dispose();
  nid.dispose();
  birthDate.dispose();
  father.dispose();
  mother.dispose();
  currentAddress.dispose();
  permanentAddress.dispose();
  income.dispose();
  nomineeName.dispose();
  nomineePhone.dispose();
  nomineeNid.dispose();
  nomineeRelation.dispose();
  nomineeCurrentAddress.dispose();
  nomineePermanentAddress.dispose();
  device.dispose();
  price.dispose();
  down.dispose();
  monthly.dispose();
}



Widget customerTile(Customer c) {
  return Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      onTap: () => customerDetails(c),
      leading: CircleAvatar(
        backgroundColor: navy,
        child: Text(
          c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      title: Text(
        c.name,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text('${c.phone}\n${c.device}'),
      isThreeLine: true,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'DUE',
            style: TextStyle(fontSize: 10, color: Colors.redAccent),
          ),
          Text(
            money.format(c.balance),
            style: const TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ),
  );
}

void customerDetails(Customer c) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Customer Details'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FutureBuilder<Map<String, String?>>(
  future: FirebaseService.getCustomerPhotoPaths(c.id),
  builder: (context, snapshot) {
    if (!snapshot.hasData) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: CircularProgressIndicator(),
      );
    }

    final customerPath = snapshot.data!['customerPhoto'];
    final nidFrontPath = snapshot.data!['nidFrontPhoto'];
    final nidBackPath = snapshot.data!['nidBackPhoto'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (customerPath != null &&
            File(customerPath).existsSync()) ...[
          const Text(
            'Customer Photo',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Image.file(
            File(customerPath),
            height: 150,
            width: 150,
            fit: BoxFit.cover,
          ),
          const SizedBox(height: 16),
        ],

        if (nidFrontPath != null &&
            File(nidFrontPath).existsSync()) ...[
          const Text(
            'NID Front Photo',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Image.file(
            File(nidFrontPath),
            height: 150,
            width: 220,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 16),
        ],

        if (nidBackPath != null &&
            File(nidBackPath).existsSync()) ...[
          const Text(
            'NID Back Photo',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Image.file(
            File(nidBackPath),
            height: 150,
            width: 220,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 16),
        ],

        const Divider(),
      ],
    );
  },
),

                const Text(
                  'Customer Personal Information',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF14233F),
                  ),
                ),
                detailRow('Customer Name', c.name),
                detailRow('Phone Number', c.phone),
                detailRow('NID Number', c.nidNumber),
                detailRow('Date of Birth', c.birthDate),
                detailRow('Gender', c.gender),
                detailRow('Service Type', c.serviceType),
                detailRow('Father Name', c.fatherName),
                detailRow('Mother Name', c.motherName),

                const Divider(),

                const Text(
                  'Address & Income',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF14233F),
                  ),
                ),
                detailRow('Current Address', c.currentAddress),
                detailRow('Permanent Address', c.permanentAddress),
                detailRow('Monthly Income', c.monthlyIncome),

                const Divider(),

                const Text(
                  'Nominee Information',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF14233F),
                  ),
                ),
                detailRow('Nominee Name', c.nomineeName),
                detailRow('Nominee Phone', c.nomineePhone),
                detailRow('Nominee NID', c.nomineeNid),
                detailRow('Relationship', c.nomineeRelation),
                detailRow(
                  'Nominee Current Address',
                  c.nomineeCurrentAddress,
                ),
                detailRow(
                  'Nominee Permanent Address',
                  c.nomineePermanentAddress,
                ),

                const Divider(),

                const Text(
                  'Device & Installment Information',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF14233F),
                  ),
                ),
                detailRow('Device Model', c.device),
                detailRow('Total Price', money.format(c.price)),
                detailRow('Down Payment', money.format(c.downPayment)),
                detailRow('Outstanding', money.format(c.balance)),
                detailRow(
                  'Monthly Installment',
                  money.format(c.monthly),
                ),
                detailRow(
                  'Next Due Date',
                  DateFormat('dd MMM yyyy').format(c.nextDue),
                ),
              ],
            ),
          ),
        ),
        
actions: [
  TextButton(
    onPressed: () => Navigator.pop(dialogContext),
    child: const Text('Close'),
  ),
  TextButton.icon(
    onPressed: () {
      Navigator.pop(dialogContext);
      editCustomer(c);
    },
    icon: const Icon(Icons.edit, color: Colors.blue),
    label: const Text(
      'Edit',
      style: TextStyle(color: Colors.blue),
    ),
  ),
  TextButton.icon(
    onPressed: () async {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (confirmContext) => AlertDialog(
          title: const Text('Delete Customer?'),
          content: Text(
            'Are you sure you want to delete ${c.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(confirmContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(confirmContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );

      if (confirm != true) return;

      try {
        await FirebaseService.deleteCustomer(id: c.id);

        if (!mounted) return;

        Navigator.pop(context);
        await loadCustomers();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Customer deleted successfully'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    },
    icon: const Icon(Icons.delete, color: Colors.red),
    label: const Text(
      'Delete',
      style: TextStyle(color: Colors.red),
    ),
  ),
],

      );
    },
  );
}




Widget detailRow(String title, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(color: Colors.black54),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}

  

  Widget homePage() {
    return RefreshIndicator(
      onRefresh: loadCustomers,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'THINE LOCK',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'ADMIN CONTROL CENTER',
                  style: TextStyle(
                    color: gold,
                    fontSize: 11,
                    letterSpacing: 2,
                  ),
                ),
                SizedBox(height: 15),
                Text(
                  'Welcome, Admin',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Business Overview',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.45,
            children: [
              metricCard(
                'Total Applications',
                '${customers.length}',
                Icons.assignment,
              ),
              metricCard(
                'Total Sales',
                money.format(totalSales),
                Icons.trending_up,
              ),
              metricCard(
                'Down Payment',
                money.format(totalPaid),
                Icons.account_balance_wallet,
              ),
              metricCard(
                'Outstanding',
                money.format(totalDue),
                Icons.pending_actions,
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: addCustomer,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text(
                'CREATE APPLICATION',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: navy,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Recent Applications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 10),
          if (customers.isEmpty)
            const Center(child: Text('No applications yet'))
          else
            ...customers.reversed.take(5).map(customerTile),
          const SizedBox(height: 20),
          const Text(
            'Sales & Payments Overview',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.bar_chart, color: gold),
              title: const Text('Sales Summary'),
              subtitle: Text('Recorded sales: ${money.format(totalSales)}'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments, color: gold),
              title: const Text('Payment Summary'),
              subtitle: Text('Recorded down payments: ${money.format(totalPaid)}'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Note: These totals are calculated from customer records. '
              'They are not a separate payment transaction report.',
              style: TextStyle(color: Colors.black54, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget ordersPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'All Applications',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        const SizedBox(height: 12),
        if (customers.isEmpty)
          const Center(child: Text('No applications found'))
        else
          ...customers.reversed.map(customerTile),
      ],
    );
  }

  Widget customersPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Customers',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: searchController,
          onChanged: (value) {
            setState(() => searchText = value);
          },
          decoration: InputDecoration(
            hintText: 'Search name, phone or device',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...filteredCustomers.map(customerTile),
      ],
    );
  }

  Widget settingsPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Settings',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: navy,
          ),
        ),
        const SizedBox(height: 15),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: navy,
              child: Icon(Icons.admin_panel_settings, color: Colors.white),
            ),
            title: const Text('Administrator'),
            subtitle: Text(FirebaseService.email ?? 'Admin Account'),
          ),
        ),
        const Card(
          child: ListTile(
            leading: Icon(Icons.verified, color: gold),
            title: Text('THINE LOCK'),
            subtitle: Text('Admin Dashboard Version 3'),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.refresh, color: navy),
            title: const Text('Refresh Customer Data'),
            onTap: loadCustomers,
          ),
        ),
        
Card(
  child: ListTile(
    leading: const Icon(Icons.logout, color: Colors.red),
    title: const Text(
      'Logout',
      style: TextStyle(color: Colors.red),
    ),
    subtitle: const Text('Sign out from Admin Account'),
    onTap: () async {
      await FirebaseService.logout();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginPage(),
        ),
        (route) => false,
      );
    },
  ),
),

        const SizedBox(height: 15),
        const Text(
          'THINE LOCK Admin Panel',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black45),
        ),
      ],
    );
  }

  
@override
Widget build(BuildContext context) {
  final pages = [
    homePage(),
    ordersPage(),
    customersPage(),
    ProductManagementPage(),
    settingsPage(),
  ];


    const titles = [
  'Home',
  'Orders',
  'Customers',
  'Products',
  'Settings',
];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: Text(titles[selectedIndex]),
        actions: [
          IconButton(
            onPressed: loadCustomers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : pages[selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE8A83E).withValues(alpha: 0.2),
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Customers',
          ),
          NavigationDestination(
  icon: Icon(Icons.phone_android_outlined),
  selectedIcon: Icon(Icons.phone_android),
  label: 'Products',
),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

class ProductManagementPage extends StatefulWidget {
  const ProductManagementPage({super.key});

  @override
  State<ProductManagementPage> createState() =>
      _ProductManagementPageState();
}

class _ProductManagementPageState
    extends State<ProductManagementPage> {
  final modelController = TextEditingController();
  final ramController = TextEditingController();
  final storageController = TextEditingController();
  final priceController = TextEditingController();
  final searchController = TextEditingController();

  bool saving = false;
  bool loadingProducts = true;

  List<Map<String, String>> products = [];

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  Future<void> loadProducts() async {
    try {
      final result = await FirebaseService.getProducts();
      if (!mounted) return;

      setState(() {
        products = result;
        loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loadingProducts = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Load failed: $e')),
      );
    }
  }

  Future<void> saveProduct() async {
    if (modelController.text.trim().isEmpty ||
        ramController.text.trim().isEmpty ||
        storageController.text.trim().isEmpty ||
        priceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সব তথ্য পূরণ করো')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      await FirebaseService.addProduct(
        modelName: modelController.text.trim(),
        ram: ramController.text.trim(),
        storage: storageController.text.trim(),
        cashPrice: priceController.text.trim(),
      );

      modelController.clear();
      ramController.clear();
      storageController.clear();
      priceController.clear();

      await loadProducts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product Saved Successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
  
Future<void> editProduct(Map<String, String> product) async {
  final editModel = TextEditingController(
    text: product['modelName'] ?? '',
  );
  final editRam = TextEditingController(
    text: product['ram'] ?? '',
  );
  final editStorage = TextEditingController(
    text: product['storage'] ?? '',
  );
  final editPrice = TextEditingController(
    text: product['cashPrice'] ?? '',
  );

  final shouldSave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Edit Product'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: editModel,
                decoration: const InputDecoration(
                  labelText: 'Model Name',
                ),
              ),
              TextField(
                controller: editRam,
                decoration: const InputDecoration(
                  labelText: 'RAM',
                ),
              ),
              TextField(
                controller: editStorage,
                decoration: const InputDecoration(
                  labelText: 'Storage',
                ),
              ),
              TextField(
                controller: editPrice,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Cash Price',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Update'),
          ),
        ],
      );
    },
  );

  if (shouldSave == true) {
    if (editModel.text.trim().isEmpty ||
        editRam.text.trim().isEmpty ||
        editStorage.text.trim().isEmpty ||
        editPrice.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সব তথ্য পূরণ করো')),
      );
    } else {
      try {
        await FirebaseService.updateProduct(
          id: product['id']!,
          modelName: editModel.text.trim(),
          ram: editRam.text.trim(),
          storage: editStorage.text.trim(),
          cashPrice: editPrice.text.trim(),
        );

        await loadProducts();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product Updated Successfully'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update failed: $e')),
        );
      }
    }
  }

  editModel.dispose();
  editRam.dispose();
  editStorage.dispose();
  editPrice.dispose();
}

Future<void> deleteProduct(Map<String, String> product) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Delete Product?'),
        content: Text(
          'তুমি কি ${product['modelName']} মুছে ফেলতে চাও?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );

  if (confirm != true) return;

  try {
    await FirebaseService.deleteProduct(
      id: product['id']!,
    );

    await loadProducts();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Product Deleted Successfully'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Delete failed: $e')),
    );
  }
}


  @override
  void dispose() {
    modelController.dispose();
    ramController.dispose();
    storageController.dispose();
    priceController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add HONOR Product',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1769AA),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'Add New Product',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: modelController,
                    decoration: const InputDecoration(
                      labelText: 'Model Name',
                      hintText: 'HONOR X7d',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: ramController,
                    decoration: const InputDecoration(
                      labelText: 'RAM',
                      hintText: '8GB',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: storageController,
                    decoration: const InputDecoration(
                      labelText: 'Storage',
                      hintText: '256GB',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cash Price',
                      hintText: '23999',
                      suffixText: '৳',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: saving ? null : saveProduct,
                      child: saving
                          ? const CircularProgressIndicator()
                          : const Text('Save Product'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 25),
          
TextField(
  controller: searchController,
  decoration: InputDecoration(
    hintText: 'Search by Model, RAM, Storage or Price',
    prefixIcon: const Icon(Icons.search),
    suffixIcon: IconButton(
      icon: const Icon(Icons.clear),
      onPressed: () {
        searchController.clear();
        setState(() {});
      },
    ),
    border: const OutlineInputBorder(),
  ),
  onChanged: (value) {
    setState(() {});
  },
),
const SizedBox(height: 15),

          const Text(
            'HONOR Product Management',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: Color(0xFFD32F2F),
            ),
          ),
          const SizedBox(height: 12),
          if (loadingProducts)
            const Center(child: CircularProgressIndicator())
          else if (products.isEmpty)
            const Center(
              child: Text('No HONOR Products Added Yet'),
            )
          
else
  ...products.where((product) {
    final query = searchController.text.toLowerCase().trim();

    return (product['modelName'] ?? '').toLowerCase().contains(query) ||
        (product['ram'] ?? '').toLowerCase().contains(query) ||
        (product['storage'] ?? '').toLowerCase().contains(query) ||
        (product['cashPrice'] ?? '').toLowerCase().contains(query);
  }).map((product) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.phone_android),
        title: Text(product['modelName'] ?? ''),
        subtitle: Text(
          '${product['ram']} RAM • '
          '${product['storage']} Storage\n'
          'Cash Price: ৳${product['cashPrice']}',
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              editProduct(product);
            } else if (value == 'delete') {
              deleteProduct(product);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, color: Colors.blue),
                  SizedBox(width: 8),
                  Text('Edit'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }),

        ],
      ),
    );
  }
}


                                          
  

  
          
          
        
