
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:gal/gal.dart';
import 'package:intl/intl.dart';

import '../models/customer.dart';
import '../services/firebase_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

class ApplicationPage extends StatefulWidget {
  const ApplicationPage({super.key});

  @override
  State<ApplicationPage> createState() => _ApplicationPageState();
}

class _ApplicationPageState extends State<ApplicationPage> {
  static const Color blue = Color(0xFF1565C0);
  static const Color red = Color(0xFFD32F2F);

  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  int currentStep = 0;
  int downPaymentPercent = 20;
  int duration = 3;

  bool isLoading = false;
  bool isSaving = false;
  bool isTakingPhoto = false;

  String? selectedProductId;

  List<Map<String, String>> products = [];

  XFile? customerPhoto;
  XFile? nidFrontPhoto;
  XFile? nidBackPhoto;
  XFile? nomineeNidFrontPhoto;
  XFile? nomineeNidBackPhoto;

  String? bankBikashPdfPath;
  String? bankBikashPdfName;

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

  double get downPaymentAmount =>
      cashPrice * downPaymentPercent / 100;

  double get loanAmount => cashPrice - downPaymentAmount;

  double get securityDeposit => cashPrice * 0.05;

  double get initialPayment =>
      downPaymentAmount + securityDeposit;

  double get hirePurchaseFee =>
      loanAmount * (duration == 3 ? 0.20 : 0.35);

  double get monthlyInstallment {
    if (duration == 0) return 0;
    return (loanAmount + hirePurchaseFee) / duration;
  }

  double get finalInstallment {
    return max(0, monthlyInstallment - securityDeposit);
  }

  String money(double amount) => amount.toStringAsFixed(2);

  DateTime? get selectedDueDate {
    try {
      return DateFormat('dd/MM/yyyy').parseStrict(nextDue.text.trim());
    } catch (_) {
      return null;
    }
  }

  DateTime addMonths(DateTime date, int months) {
    final monthIndex = date.month - 1 + months;
    final year = date.year + monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final day = min(
      date.day,
      DateUtils.getDaysInMonth(year, month),
    );

    return DateTime(year, month, day);
  }
    Future<void> pickBankBikashPdf() async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result == null || result.files.single.path == null) {
      return;
    }

    final selectedFile = File(result.files.single.path!);
    final directory = await getApplicationDocumentsDirectory();

    final saveDirectory = Directory(
      '${directory.path}/bank_bikash_documents',
    );

    await saveDirectory.create(recursive: true);

    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${result.files.single.name}';

    final savedFile = await selectedFile.copy(
      '${saveDirectory.path}/$fileName',
    );

    if (!mounted) return;

    setState(() {
      bankBikashPdfPath = savedFile.path;
      bankBikashPdfName = result.files.single.name;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bank/Bkash PDF saved on this phone.'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('PDF upload failed: $e')),
    );
  }
}
  Future<String> savePhotoPermanently(
  XFile? photo,
  String fileName,
) async {
  if (photo == null) return '';

  final directory = await getApplicationDocumentsDirectory();

  final photoDirectory = Directory(
    '${directory.path}/customer_photos',
  );

  await photoDirectory.create(recursive: true);

  final savedFile = await File(photo.path).copy(
    '${photoDirectory.path}/${DateTime.now().millisecondsSinceEpoch}_$fileName',
  );

  return savedFile.path;
}
  Future<void> loadPhoto(String type) async {
    if (isTakingPhoto) return;

    setState(() => isTakingPhoto = true);

    try {
      final hasAccess = await Gal.hasAccess(toAlbum: true);

      if (!hasAccess) {
        final granted = await Gal.requestAccess(toAlbum: true);

        if (!granted) {
          throw Exception('Gallery permission is required.');
        }
      }

      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (file == null) return;

      await Gal.putImage(
        file.path,
        album: 'THINE LOCK',
      );

      if (!mounted) return;

      setState(() {
        if (type == 'customer') {
  customerPhoto = file;
} else if (type == 'front') {
  nidFrontPhoto = file;
} else if (type == 'back') {
  nidBackPhoto = file;
} else if (type == 'nomineeFront') {
  nomineeNidFrontPhoto = file;
} else if (type == 'nomineeBack') {
  nomineeNidBackPhoto = file;
}
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo saved to THINE LOCK album.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isTakingPhoto = false);
      }
    }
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
    ValueChanged<String>? onChanged,
    String? Function(String?)? customValidator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        validator: customValidator ??
            (requiredField
                ? (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '$label is required';
                    }
                    return null;
                  }
                : null),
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

  Widget photoTile(
    String title,
    XFile? photo,
    VoidCallback onTap,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          if (photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(photo.path),
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              height: 90,
              width: double.infinity,
              alignment: Alignment.center,
              color: Colors.grey.shade100,
              child: const Icon(
                Icons.camera_alt,
                size: 35,
                color: Colors.grey,
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isTakingPhoto ? null : onTap,
              icon: const Icon(Icons.camera_alt),
              label: Text(
                photo == null ? 'Take Photo' : 'Retake Photo',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // STEP 1: DEVICE & FINANCE

  Widget stepOne() {
    final dueDate = selectedDueDate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('HONOR Device & Finance'),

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
                price.text =
                    selectedProduct?['cashPrice'] ?? '0';
              });
            },
          ),

        if (selectedProduct != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: blue.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${selectedProduct!['modelName']}  |  '
              '${selectedProduct!['ram']} RAM  |  '
              '${selectedProduct!['storage']} Storage',
              style: const TextStyle(
                color: blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

        inputField(
          'Cash Price (৳)',
          price,
          requiredField: true,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
        ),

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
          onChanged: (_) => setState(() {}),
          customValidator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Next Due Date is required';
            }
            if (selectedDueDate == null) {
              return 'Use date format DD/MM/YYYY';
            }
            return null;
          },
        ),

        const Divider(height: 25),
        sectionTitle('Installment Calculation'),

        calculationRow('Cash Price', cashPrice),
        calculationRow('Down Payment', downPaymentAmount),
        calculationRow('Loan Amount', loanAmount),
        calculationRow('Security Deposit (5%)', securityDeposit),

        calculationRow(
          'Initial Payment',
          initialPayment,
          highlight: true,
        ),

        calculationRow('Hire Purchase Fee', hirePurchaseFee),
        calculationRow('Monthly Installment', monthlyInstallment),
        calculationRow(
          'Final Installment',
          finalInstallment,
          highlight: true,
        ),

        const Divider(height: 30),

        sectionTitle('Hire Purchase Payment Schedule'),

        if (dueDate == null)
          const Text(
            'Enter a valid Next Due Date to see the payment schedule.',
            style: TextStyle(color: Colors.grey),
          )
        else if (cashPrice <= 0)
          const Text(
            'Enter Cash Price to calculate the schedule.',
            style: TextStyle(color: Colors.grey),
          )
        else
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: blue.withValues(alpha: 0.08),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Payment Schedule',
                    style: TextStyle(
                      color: blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: Text(
                          '#',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Payment Date',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Amount',
                          textAlign: TextAlign.end,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ...List.generate(duration, (index) {
                  final date = addMonths(dueDate, index);
                  final amount = index == duration - 1
                      ? finalInstallment
                      : monthlyInstallment;

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(child: Text('${index + 1}')),
                            Expanded(
                              flex: 3,
                              child: Text(
                                DateFormat('dd-MM-yyyy').format(date),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '৳${money(amount)}',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: blue,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (index != duration - 1)
                        const Divider(height: 1),
                    ],
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  // STEP 2: CUSTOMER INFORMATION

  Widget stepTwo() {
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

        const Divider(height: 30),

        sectionTitle('Customer & NID Photos'),

        const Text(
          'Take clear photos of the customer and both sides of the NID.',
          style: TextStyle(color: Colors.grey),
        ),

        const SizedBox(height: 12),

        photoTile(
          '1. Customer Photo',
          customerPhoto,
          () => loadPhoto('customer'),
        ),

        photoTile(
          '2. NID Card - Front Side',
          nidFrontPhoto,
          () => loadPhoto('front'),
        ),

        photoTile(
          '3. NID Card - Back Side',
          nidBackPhoto,
          () => loadPhoto('back'),
        ),

        const Text(
          'Photos are saved in the phone gallery under THINE LOCK album. '
          'They are not uploaded to Firebase.',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  // STEP 3: ADDRESS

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
        const SizedBox(height: 10),

sectionTitle('Bank/Bkash (Optional)'),

Container(
  width: double.infinity,
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    border: Border.all(color: Colors.grey.shade400),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Upload Bank/Bkash PDF (Optional)',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      if (bankBikashPdfName != null)
        Row(
          children: [
            const Icon(Icons.picture_as_pdf, color: red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                bankBikashPdfName!,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  bankBikashPdfPath = null;
                  bankBikashPdfName = null;
                });
              },
              icon: const Icon(Icons.delete, color: red),
            ),
          ],
        )
      else
        const Text(
          'No PDF selected',
          style: TextStyle(color: Colors.grey),
        ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: pickBankBikashPdf,
          icon: const Icon(Icons.upload_file),
          label: Text(
            bankBikashPdfName == null
                ? 'Choose PDF'
                : 'Change PDF',
          ),
        ),
      ),
    ],
  ),
),
      ],
    );
  }

  // STEP 4: NOMINEE

  Widget stepFour() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Nominee Information'),

        inputField(
          'Nominee Name',
          nomineeName,
          requiredField: true,
        ),

        inputField(
          'Nominee Phone',
          nomineePhone,
          requiredField: true,
          keyboardType: TextInputType.phone,
        ),

        inputField('Nominee NID', nomineeNid),
        const SizedBox(height: 8),

sectionTitle('Nominee NID Photos'),

photoTile(
  '1. Nominee NID - Front Side',
  nomineeNidFrontPhoto,
  () => loadPhoto('nomineeFront'),
),

photoTile(
  '2. Nominee NID - Back Side',
  nomineeNidBackPhoto,
  () => loadPhoto('nomineeBack'),
),

        dropdownField<String>(
  label: 'Relationship',
  value: nomineeRelation.text.isEmpty
      ? null
      : nomineeRelation.text,
  items: const [
    DropdownMenuItem(value: 'Father', child: Text('Father')),
    DropdownMenuItem(value: 'Mother', child: Text('Mother')),
    DropdownMenuItem(value: 'Sister', child: Text('Sister')),
    DropdownMenuItem(value: 'Brother', child: Text('Brother')),
    DropdownMenuItem(value: 'Son', child: Text('Son')),
    DropdownMenuItem(value: 'Daughter', child: Text('Daughter')),
    DropdownMenuItem(value: 'Husband', child: Text('Husband')),
    DropdownMenuItem(value: 'Wife', child: Text('Wife')),
    DropdownMenuItem(value: 'Cousin', child: Text('Cousin')),
    DropdownMenuItem(value: 'Uncle', child: Text('Uncle')),
    DropdownMenuItem(value: 'Relatives', child: Text('Relatives')),
    DropdownMenuItem(value: 'Friend', child: Text('Friend')),
    DropdownMenuItem(value: 'Colleague', child: Text('Colleague')),
  ],
  onChanged: (value) {
    setState(() => nomineeRelation.text = value ?? '');
  },
),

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

    if (customerPhoto == null ||
        nidFrontPhoto == null ||
        nidBackPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please take all three customer and NID photos.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
  final savedNomineeFront = await savePhotoPermanently(
    nomineeNidFrontPhoto,
    'nominee_nid_front.jpg',
  );

  final savedNomineeBack = await savePhotoPermanently(
    nomineeNidBackPhoto,
    'nominee_nid_back.jpg',
  );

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
        bankBikashPdfPath: bankBikashPdfPath ?? '',
        nomineeNidFrontPhotoPath: savedNomineeFront,
        nomineeNidBackPhotoPath: savedNomineeBack,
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
      'Device & Finance',
      'Customer',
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
                          backgroundColor:
                              active ? blue : Colors.grey,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          stepTitles[index],
                          textAlign: TextAlign.center,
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

                  if (currentStep > 0)
                    const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            currentStep == 3 ? red : blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                      onPressed: isSaving
                          ? null
                          : () {
                              if (!_formKey.currentState!.validate()) {
                                return;
                              }

                              if (currentStep == 0) {
                                if (selectedProduct == null ||
                                    cashPrice <= 0) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Select a HONOR product and valid price.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                              }

                              if (currentStep == 1) {
                                if (customerPhoto == null ||
                                    nidFrontPhoto == null ||
                                    nidBackPhoto == null) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please take all three photos.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                              }

                              if (currentStep < 3) {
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
                              currentStep == 3
                                  ? 'Save Application'
                                  : 'Continue',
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
