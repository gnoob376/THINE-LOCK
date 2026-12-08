
class Customer {
  final String id;
  final String name;
  final String phone;
  final String device;
  final String price;
  final String downPayment;
  final String monthly;
  final String installmentDuration;
  final String securityDeposit;
  final String hirePurchaseFee;
  final String finalInstallment;
  final String nextDue;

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

  const Customer({
    this.id = '',
    this.name = '',
    this.phone = '',
    this.device = '',
    this.price = '0',
    this.downPayment = '0',
    this.monthly = '0',
    this.installmentDuration = '3',
    this.securityDeposit = '0',
    this.hirePurchaseFee = '0',
    this.finalInstallment = '0',
    this.nextDue = '',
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

  double get balance {
    final p = double.tryParse(price.replaceAll(',', '')) ?? 0;
    final d = double.tryParse(downPayment.replaceAll(',', '')) ?? 0;
    return p - d;
  }

  factory Customer.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    String read(String key, [String fallback = '']) {
      return (map[key] ?? fallback).toString();
    }

    return Customer(
      id: id,
      name: read('name'),
      phone: read('phone'),
      device: read('device'),
      price: read('price', '0'),
      downPayment: read('downPayment', '0'),
      monthly: read('monthly', '0'),
      installmentDuration: read('installmentDuration', '3'),
      securityDeposit: read('securityDeposit', '0'),
      hirePurchaseFee: read('hirePurchaseFee', '0'),
      finalInstallment: read('finalInstallment', '0'),
      nextDue: read('nextDue'),
      nidNumber: read('nidNumber'),
      birthDate: read('birthDate'),
      gender: read('gender'),
      serviceType: read('serviceType'),
      fatherName: read('fatherName'),
      motherName: read('motherName'),
      currentAddress: read('currentAddress'),
      permanentAddress: read('permanentAddress'),
      monthlyIncome: read('monthlyIncome'),
      nomineeName: read('nomineeName'),
      nomineePhone: read('nomineePhone'),
      nomineeNid: read('nomineeNid'),
      nomineeRelation: read('nomineeRelation'),
      nomineeCurrentAddress: read('nomineeCurrentAddress'),
      nomineePermanentAddress: read('nomineePermanentAddress'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'device': device,
      'price': price,
      'downPayment': downPayment,
      'monthly': monthly,
      'installmentDuration': installmentDuration,
      'securityDeposit': securityDeposit,
      'hirePurchaseFee': hirePurchaseFee,
      'finalInstallment': finalInstallment,
      'nextDue': nextDue,
      'nidNumber': nidNumber,
      'birthDate': birthDate,
      'gender': gender,
      'serviceType': serviceType,
      'fatherName': fatherName,
      'motherName': motherName,
      'currentAddress': currentAddress,
      'permanentAddress': permanentAddress,
      'monthlyIncome': monthlyIncome,
      'nomineeName': nomineeName,
      'nomineePhone': nomineePhone,
      'nomineeNid': nomineeNid,
      'nomineeRelation': nomineeRelation,
      'nomineeCurrentAddress': nomineeCurrentAddress,
      'nomineePermanentAddress': nomineePermanentAddress,
    };
  }
}
