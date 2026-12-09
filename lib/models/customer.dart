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
  final String bankBikash;

  final String nomineeName;
  final String nomineePhone;
  final String nomineeNid;
  final String nomineeRelation;
  final String nomineeCurrentAddress;
  final String nomineePermanentAddress;
  final String bankBikashPdfPath;
  final String nomineeNidFrontPhotoPath;
  final String nomineeNidBackPhotoPath;
  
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
    this.bankBikash = '',
    this.nomineeName = '',
    this.nomineePhone = '',
    this.nomineeNid = '',
    this.nomineeRelation = '',
    this.nomineeCurrentAddress = '',
    this.nomineePermanentAddress = '',
    this.bankBikashPdfPath = '',
    this.nomineeNidFrontPhotoPath = '',
    this.nomineeNidBackPhotoPath = '',
  });

  double get balance {
    final p = double.tryParse(price) ?? 0;
    final d = double.tryParse(downPayment) ?? 0;
    return p - d;
  }

  factory Customer.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return Customer(
      id: id,
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      device: map['device']?.toString() ?? '',
      price: map['price']?.toString() ?? '0',
      downPayment: map['downPayment']?.toString() ?? '0',
      monthly: map['monthly']?.toString() ?? '0',
      installmentDuration:
          map['installmentDuration']?.toString() ?? '3',
      securityDeposit:
          map['securityDeposit']?.toString() ?? '0',
      hirePurchaseFee:
          map['hirePurchaseFee']?.toString() ?? '0',
      finalInstallment:
          map['finalInstallment']?.toString() ?? '0',
      nextDue: map['nextDue']?.toString() ?? '',
      nidNumber: map['nidNumber']?.toString() ?? '',
      birthDate: map['birthDate']?.toString() ?? '',
      gender: map['gender']?.toString() ?? '',
      serviceType: map['serviceType']?.toString() ?? '',
      fatherName: map['fatherName']?.toString() ?? '',
      motherName: map['motherName']?.toString() ?? '',
      currentAddress:
          map['currentAddress']?.toString() ?? '',
      permanentAddress:
          map['permanentAddress']?.toString() ?? '',
      monthlyIncome: map['monthlyIncome']?.toString() ?? '',
      bankBikash: map['bankBikash']?.toString() ?? '',
      bankBikashPdfPath:
      map['bankBikashPdfPath']?.toString() ?? '',
      nomineeNidFrontPhotoPath:
      map['nomineeNidFrontPhotoPath']?.toString() ?? '',
      nomineeNidBackPhotoPath:
      map['nomineeNidBackPhotoPath']?.toString() ?? '',
      nomineeName: map['nomineeName']?.toString() ?? '',
      nomineePhone: map['nomineePhone']?.toString() ?? '',
      nomineeNid: map['nomineeNid']?.toString() ?? '',
      nomineeRelation:
          map['nomineeRelation']?.toString() ?? '',
      nomineeCurrentAddress:
          map['nomineeCurrentAddress']?.toString() ?? '',
      nomineePermanentAddress:
          map['nomineePermanentAddress']?.toString() ?? '',
    );
  }

  Map<String, String> toMap() {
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
      'bankBikash': bankBikash,
      'bankBikashPdfPath': bankBikashPdfPath,
      'nomineeNidFrontPhotoPath': nomineeNidFrontPhotoPath,
      'nomineeNidBackPhotoPath': nomineeNidBackPhotoPath,
      'nomineeName': nomineeName,
      'nomineePhone': nomineePhone,
      'nomineeNid': nomineeNid,
      'nomineeRelation': nomineeRelation,
      'nomineeCurrentAddress': nomineeCurrentAddress,
      'nomineePermanentAddress': nomineePermanentAddress,
    };
  }
}
