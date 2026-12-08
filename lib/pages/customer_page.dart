
import 'package:flutter/material.dart';
import '../models/customer.dart';
import '../services/firebase_service.dart';

class CustomerPage extends StatefulWidget {
  const CustomerPage({super.key});

  @override
  State<CustomerPage> createState() => _CustomerPageState();
}

class _CustomerPageState extends State<CustomerPage> {
  List<Customer> customers = [];
  bool isLoading = true;
  String searchQuery = '';

  static const Color blue = Color(0xFF1565C0);
  static const Color red = Color(0xFFD32F2F);

  @override
  void initState() {
    super.initState();
    loadCustomers();
  }

  Future<void> loadCustomers() async {
    setState(() => isLoading = true);

    try {
      final result = await FirebaseService.getCustomers();

      if (!mounted) return;

      setState(() {
        customers = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Customer load failed: $e')),
      );
    }
  }

  List<Customer> get filteredCustomers {
    final query = searchQuery.toLowerCase().trim();

    if (query.isEmpty) return customers;

    return customers.where((customer) {
      return customer.name.toLowerCase().contains(query) ||
          customer.phone.toLowerCase().contains(query) ||
          customer.device.toLowerCase().contains(query);
    }).toList();
  }

  void showCustomerDetails(Customer c) {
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
                children: [
                  detail('Name', c.name),
                  detail('Phone', c.phone),
                  detail('Device', c.device),
                  detail('Cash Price', '৳${c.price}'),
                  detail('Down Payment', '৳${c.downPayment}'),
                  detail('Monthly Installment', '৳${c.monthly}'),
                  detail('Installment Duration', c.installmentDuration),
                  detail('Security Deposit', '৳${c.securityDeposit}'),
                  detail('Hire Purchase Fee', '৳${c.hirePurchaseFee}'),
                  detail('Final Installment', '৳${c.finalInstallment}'),
                  detail('Next Due Date', c.nextDue),
                  const Divider(),
                  detail('NID Number', c.nidNumber),
                  detail('Date of Birth', c.birthDate),
                  detail('Gender', c.gender),
                  detail('Service Type', c.serviceType),
                  detail('Father Name', c.fatherName),
                  detail('Mother Name', c.motherName),
                  detail('Current Address', c.currentAddress),
                  detail('Permanent Address', c.permanentAddress),
                  detail('Monthly Income', c.monthlyIncome),
                  const Divider(),
                  detail('Nominee Name', c.nomineeName),
                  detail('Nominee Phone', c.nomineePhone),
                  detail('Nominee NID', c.nomineeNid),
                  detail('Nominee Relation', c.nomineeRelation),
                  detail(
                    'Nominee Current Address',
                    c.nomineeCurrentAddress,
                  ),
                  detail(
                    'Nominee Permanent Address',
                    c.nomineePermanentAddress,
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
          ],
        );
      },
    );
  }

  Widget detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          Text(
            value.isEmpty ? 'Not provided' : value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> deleteCustomer(Customer customer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Customer?'),
        content: Text(
          'Are you sure you want to delete ${customer.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseService.deleteCustomer(customer.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer deleted successfully')),
      );

      await loadCustomers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = filteredCustomers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        backgroundColor: blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadCustomers,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) {
                setState(() => searchQuery = value);
              },
              decoration: InputDecoration(
                hintText: 'Search name, phone or device',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? const Center(
                        child: Text(
                          'No Customers Found',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: loadCustomers,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final customer = list[index];

                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: ListTile(
                                onTap: () =>
                                    showCustomerDetails(customer),
                                leading: CircleAvatar(
                                  backgroundColor:
                                      blue.withValues(alpha: 0.12),
                                  child: const Icon(
                                    Icons.person,
                                    color: blue,
                                  ),
                                ),
                                title: Text(
                                  customer.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(customer.phone),
                                    Text(
                                      customer.device,
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      'Balance: ৳${customer.balance}',
                                      style: const TextStyle(
                                        color: red,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'details') {
                                      showCustomerDetails(customer);
                                    } else if (value == 'delete') {
                                      deleteCustomer(customer);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'details',
                                      child: Text('View Details'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text(
                                        'Delete',
                                        style: TextStyle(color: red),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

