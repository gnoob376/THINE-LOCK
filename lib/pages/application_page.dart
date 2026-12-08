
import 'package:flutter/material.dart';
import '../models/customer.dart';
import '../services/firebase_service.dart';

class ApplicationPage extends StatefulWidget {
  const ApplicationPage({super.key});

  @override
  State<ApplicationPage> createState() => _ApplicationPageState();
}

class _ApplicationPageState extends State<ApplicationPage> {
  static const Color blue = Color(0xFF1565C0);
  static const Color red = Color(0xFFD32F2F);

  final _formKey = GlobalKey<FormState>();

  int currentStep = 0;
  int downPaymentPercent = 20;
  int duration = 3;

  bool isLoading = false;
  bool isSaving = false;

  String? selectedProductId;

  List<Map<String, String>> products = [];

  final name = TextEditingController();
  final phone = TextEditingController();
  final nid = TextEditingController();
  final birthDate = TextEditingController();
  final gender = TextEditingController();
  final father = TextEditingController();
  final mother = TextEditingController();

  final price = TextEditingController();
  final nextDue = TextEditingController();

  final currentAddress = TextEditingController();
  final permanentAddress = TextEditingController();
  final monthlyIncome = TextEditingController();

  final nomineeName = TextEditingController();
  final nomineePhone = TextEditingController();
  final nomineeNid = TextEditingController();
  final nomineeRelation = TextEditingController();
  final nomineeCurrentAddress = TextEditingController();
  final nomineePermanentAddress = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    nid.dispose();
    birthDate.dispose();
    gender.dispose();
    father.dispose();
    mother.dispose();
    price.dispose();
    nextDue.dispose();
    currentAddress.dispose();
    permanentAddress.dispose();
    monthlyIncome.dispose();
    nomineeName.dispose();
    nomineePhone.dispose();
    nomineeNid.dispose();
    nomineeRelation.dispose();
    nomineeCurrentAddress.dispose();
    nomineePermanentAddress.dispose();
    super.dispose();
  }

  Future<void> loadProducts() async {
    setState(() => isLoading = true);

    try {
      final result = await FirebaseService.getProducts();

      if (!mounted) return;

      setState(() {
        products = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product load failed: $e')),
      );
    }
  }

  Map<String, String>? get selectedProduct {
    for (final product in products) {
      if (product['id'] == selectedProductId) {
        return product;
      }
    }
    return null;
  }

  double get cashPrice {
    return double.tryParse(
          price.text.replaceAll(',', '').replaceAll('৳', '').trim(),
        ) ??
        0;
  }

  double get downPaymentAmount {
    return cashPrice * downPaymentPercent / 100;
  }

  double get loanAmount {
    return cashPrice - downPaymentAmount;
  }

  double get securityDeposit {
    return cashPrice * 0.05;
  }

  double get hirePurchaseFee {
    return loanAmount * (duration == 3 ? 0.20 : 0.35);
  }

  double get monthlyInstallment {
    if (duration == 0) return 0;
    return (loanAmount + hirePurchaseFee) / duration;
  }

  double get finalInstallment {
    return (monthlyInstallment - securityDeposit).clamp(
      0.0,
      double.infinity,
    );
  }

  String money(double amount) {
    return amount.toStringAsFixed(2);
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: blue,
        ),
      ),
    );
  }

  Widget inputField(
    String label,
    TextEditingController controller, {
    bool requiredField = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        validator: requiredField
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return '$label is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget dropdownField<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }

  Widget stepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Customer Information'),
        inputField('Customer Name', name, requiredField: true),
        inputField(
          'Mobile Number',
          phone,
          requiredField: true,
          keyboardType: TextInputType.phone,
        ),
        inputField('NID Number', nid),
        inputField('Date of Birth', birthDate),
        dropdownField<String>(
          label: 'Gender',
          value: gender.text.isEmpty ? null : gender.text,
          items: const [
            DropdownMenuItem(value: 'Male', child: Text('Male')),
            DropdownMenuItem(value: 'Female', child: Text('Female')),
            DropdownMenuItem(value: 'Other', child: Text('Other')),
          ],
          onChanged: (value) {
            setState(() => gender.text = value ?? '');
          },
        ),
        inputField('Father Name', father),
        inputField('Mother Name', mother),
      ],
    );
  }

  Widget stepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('HONOR Device & Installment'),

        if (isLoading)
          const Center(child: CircularProgressIndicator())
        else if (products.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'No HONOR products found. Add a product first.',
              style: TextStyle(color: red),
            ),
          )
        else
          dropdownField<String>(
            label: 'Select HONOR Model',
            value: selectedProductId,
            items: products.map((product) {
              return DropdownMenuItem<String>(
                value: product['id'],
                child: Text(
                  '${product['modelName']} '
                  '(${product['ram']}/${product['storage']})',
                ),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedProductId = value;
                price.text = selectedProduct?['cashPrice'] ?? '0';
              });
            },
          ),

        inputField('Cash Price (৳)', price, requiredField: true,
            keyboardType: TextInputType.number),

        dropdownField<int>(
          label: 'Down Payment',
          value: downPaymentPercent,
          items: const [
            DropdownMenuItem(value: 20, child: Text('20%')),
            DropdownMenuItem(value: 30, child: Text('30%')),
            DropdownMenuItem(value: 40, child: Text('40%')),
            DropdownMenuItem(value: 50, child: Text('50%')),
          ],
          onChanged: (value) {
            setState(() => downPaymentPercent = value ?? 20);
          },
        ),

        dropdownField<int>(
          label: 'Installment Duration',
          value: duration,
          items: const [
            DropdownMenuItem(value: 3, child: Text('3 Months')),
            DropdownMenuItem(value: 6, child: Text('6 Months')),
          ],
          onChanged: (value) {
            setState(() => duration = value ?? 3);
          },
        ),

        inputField(
          'Next Due Date (e.g. 10/01/2027)',
          nextDue,
          requiredField: true,
        ),

        const Divider(height: 25),
        sectionTitle('Installment Calculation'),

        calculationRow('Cash Price', cashPrice),
        calculationRow('Down Payment', downPaymentAmount),
        calculationRow('Loan Amount', loanAmount),
        calculationRow('Security Deposit (5%)', securityDeposit),
        calculationRow('Hire Purchase Fee', hirePurchaseFee),
        calculationRow('Monthly Installment', monthlyInstallment),
        calculationRow('Final Installment', finalInstallment,
            highlight: true),
      ],
    );
  }

  Widget calculationRow(
    String label,
    double amount, {
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight:
                    highlight ? FontWeight.bold : FontWeight.normal,
                color: highlight ? red : null,
              ),
            ),
          ),
          Text(
            '৳${money(amount)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: highlight ? red : blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget stepThree() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Address & Personal Information'),
        inputField(
          'Current Address',
          currentAddress,
          requiredField: true,
          maxLines: 3,
        ),
        inputField(
          'Permanent Address',
          permanentAddress,
          requiredField: true,
          maxLines: 3,
        ),
        inputField(
          'Monthly Income (৳)',
          monthlyIncome,
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }

  Widget stepFour() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Nominee Information'),
        inputField('Nominee Name', nomineeName, requiredField: true),
        inputField(
          'Nominee Phone',
          nomineePhone,
          requiredField: true,
          keyboardType: TextInputType.phone,
        ),
        inputField('Nominee NID', nomineeNid),
        inputField('Relationship', nomineeRelation),
        inputField(
          'Nominee Current Address',
          nomineeCurrentAddress,
          maxLines: 3,
        ),
        inputField(
          'Nominee Permanent Address',
          nomineePermanentAddress,
          maxLines: 3,
        ),
      ],
    );
  }

  Future<void> saveApplication() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedProduct == null || cashPrice <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a valid HONOR product.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      final customer = Customer(
        name: name.text.trim(),
        phone: phone.text.trim(),
        device: selectedProduct?['modelName'] ?? '',
        price: money(cashPrice),
        downPayment: money(downPaymentAmount),
        monthly: money(monthlyInstallment),
        installmentDuration: duration.toString(),
        securityDeposit: money(securityDeposit),
        hirePurchaseFee: money(hirePurchaseFee),
        finalInstallment: money(finalInstallment),
        nextDue: nextDue.text.trim(),
        nidNumber: nid.text.trim(),
        birthDate: birthDate.text.trim(),
        gender: gender.text,
        serviceType: 'Hire Purchase',
        fatherName: father.text.trim(),
        motherName: mother.text.trim(),
        currentAddress: currentAddress.text.trim(),
        permanentAddress: permanentAddress.text.trim(),
        monthlyIncome: monthlyIncome.text.trim(),
        nomineeName: nomineeName.text.trim(),
        nomineePhone: nomineePhone.text.trim(),
        nomineeNid: nomineeNid.text.trim(),
        nomineeRelation: nomineeRelation.text.trim(),
        nomineeCurrentAddress: nomineeCurrentAddress.text.trim(),
        nomineePermanentAddress: nomineePermanentAddress.text.trim(),
      );

      await FirebaseService.addCustomer(customer);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer application saved successfully!'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final stepWidgets = [
      stepOne(),
      stepTwo(),
      stepThree(),
      stepFour(),
    ];

    final stepTitles = [
      'Customer',
      'Device & Finance',
      'Address',
      'Nominee',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Application'),
        backgroundColor: blue,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: List.generate(4, (index) {
                  final active = index <= currentStep;

                  return Expanded(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: active ? blue : Colors.grey,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          stepTitles[index],
                          style: TextStyle(
                            fontSize: 11,
                            color: active ? blue : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: stepWidgets[currentStep],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (currentStep > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isSaving
                            ? null
                            : () {
                                setState(() => currentStep--);
                              },
                        child: const Text('Back'),
                      ),
                    ),
                  if (currentStep > 0) const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: currentStep == 3 ? red : blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: isSaving
                          ? null
                          : () {
                              if (currentStep < 3) {
                                if (!_formKey.currentState!.validate()) {
                                  return;
                                }

                                if (currentStep == 1 &&
                                    selectedProduct == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Select a HONOR product.'),
                                    ),
                                  );
                                  return;
                                }

                                setState(() => currentStep++);
                              } else {
                                saveApplication();
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              currentStep == 3 ? 'Save Application' : 'Continue',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

