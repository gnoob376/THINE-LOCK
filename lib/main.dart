import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

void main() => runApp(const ThineLockApp());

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
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: const DashboardPage(),
    );
  }
}

class Customer {
  Customer({
    required this.name,
    required this.phone,
    required this.device,
    required this.price,
    required this.downPayment,
    required this.monthly,
    required this.nextDue,
  });

  final String name;
  final String phone;
  final String device;
  final double price;
  final double downPayment;
  final double monthly;
  DateTime nextDue;

  double get balance => (price - downPayment).clamp(0, double.infinity);
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _money = NumberFormat.currency(locale: 'en_BD', symbol: '৳', decimalDigits: 0);
  final List<Customer> _customers = [
    Customer(
      name: 'Rahim Uddin',
      phone: '017XXXXXXXX',
      device: 'HONOR X7d',
      price: 23999,
      downPayment: 8000,
      monthly: 2000,
      nextDue: DateTime.now().add(const Duration(days: 5)),
    ),
    Customer(
      name: 'Karim Ahmed',
      phone: '018XXXXXXXX',
      device: 'Samsung Galaxy A series',
      price: 28999,
      downPayment: 10000,
      monthly: 2100,
      nextDue: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  double get _totalSales => _customers.fold(0, (s, c) => s + c.price);
  double get _totalOutstanding => _customers.fold(0, (s, c) => s + c.balance);
  int get _overdue => _customers.where((c) => c.nextDue.isBefore(DateTime.now())).length;

  String _date(DateTime d) => DateFormat('dd MMM yyyy').format(d);

  Future<void> _addCustomer() async {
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
          title: const Text('নতুন কাস্টমার / New Customer'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _field(name, 'কাস্টমারের নাম / Customer name'),
                    const SizedBox(height: 10),
                    _field(phone, 'মোবাইল নম্বর / Phone', keyboard: TextInputType.phone),
                    const SizedBox(height: 10),
                    _field(device, 'ফোনের মডেল / Device model'),
                    const SizedBox(height: 10),
                    _field(price, 'বিক্রয় মূল্য / Selling price', keyboard: TextInputType.number),
                    const SizedBox(height: 10),
                    _field(down, 'ডাউন পেমেন্ট / Down payment', keyboard: TextInputType.number),
                    const SizedBox(height: 10),
                    _field(monthly, 'মাসিক কিস্তি / Monthly installment', keyboard: TextInputType.number),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('প্রথম কিস্তির তারিখ / First due date'),
                      subtitle: Text(_date(due)),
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
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল / Cancel')),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final p = double.tryParse(price.text.trim()) ?? 0;
                final d = double.tryParse(down.text.trim()) ?? 0;
                final m = double.tryParse(monthly.text.trim()) ?? 0;
                if (p <= 0 || d < 0 || d >= p || m <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('মূল্য, ডাউন পেমেন্ট ও কিস্তির পরিমাণ যাচাই করুন।')),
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
              child: const Text('সেভ করুন / Save'),
            ),
          ],
        ),
      ),
    );

    if (result != null) setState(() => _customers.insert(0, result));
  }

  Widget _field(TextEditingController c, String label, {TextInputType keyboard = TextInputType.text}) {
    return TextFormField(
      controller: c,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label),
      validator: (v) => (v == null || v.trim().isEmpty) ? 'এই তথ্যটি প্রয়োজন / Required' : null,
    );
  }

  Widget _stat(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(backgroundColor: color.withOpacity(.12), child: Icon(icon, color: color)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 5),
                Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('THINE LOCK', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
          Text('Device Financing Admin', style: TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 14),
            child: CircleAvatar(
              backgroundColor: Colors.white24,
              child: Icon(Icons.person, color: Colors.white),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCustomer,
        icon: const Icon(Icons.add),
        label: const Text('নতুন বিক্রি / New Sale'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 90),
          children: [
            const Text('স্বাগতম / Welcome', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('THINE ENTERPRISE • Bandar Bazar, Sylhet', style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 18),
            LayoutBuilder(builder: (context, constraints) {
              final wide = constraints.maxWidth > 520;
              final cards = [
                _stat('মোট বিক্রি / Total sales', _money.format(_totalSales), Icons.point_of_sale, Colors.blue),
                _stat('বকেয়া / Outstanding', _money.format(_totalOutstanding), Icons.account_balance_wallet, Colors.deepOrange),
                _stat('Overdue accounts', '$_overdue', Icons.warning_amber, Colors.red),
                _stat('মোট কাস্টমার / Customers', '${_customers.length}', Icons.people_alt, Colors.teal),
              ];
              return GridView.count(
                crossAxisCount: wide ? 2 : 1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: wide ? 3.5 : 3.2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 2,
                children: cards,
              );
            }),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('সাম্প্রতিক বিক্রি / Recent sales', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text('${_customers.length} records', style: const TextStyle(color: Colors.black54)),
              ],
            ),
            const SizedBox(height: 8),
            if (_customers.isEmpty)
              const Card(child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('এখনো কোনো বিক্রির তথ্য নেই / No sales yet')),
              ))
            else
              ..._customers.map((c) {
                final overdue = c.nextDue.isBefore(DateTime.now());
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE8EDF7),
                      child: const Icon(Icons.phone_android, color: Color(0xFF14233F)),
                    ),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text('${c.device}\n${c.phone}\nNext due: ${_date(c.nextDue)}'),
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(_money.format(c.balance), style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: overdue ? Colors.red.shade50 : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            overdue ? 'OVERDUE' : 'ACTIVE',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold,
                              color: overdue ? Colors.red.shade700 : Colors.green.shade700),
                          ),
                        ),
                      ],
                    ),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(c.name),
                        content: Text(
                          'Device: ${c.device}\nPhone: ${c.phone}\nSelling price: ${_money.format(c.price)}\nDown payment: ${_money.format(c.downPayment)}\nOutstanding: ${_money.format(c.balance)}\nMonthly installment: ${_money.format(c.monthly)}\nNext due: ${_date(c.nextDue)}\n\nDemo UI only — no payment or device lock action is connected.',
                        ),
                        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বন্ধ / Close'))],
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 12),
            const Text(
              'নোট: এটি V1 UI prototype। তথ্য আপাতত অ্যাপ চলাকালীন মেমোরিতে থাকে; Firebase, secure login, payment verification ও device enrollment এখনো যুক্ত করা হয়নি।',
              style: TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
