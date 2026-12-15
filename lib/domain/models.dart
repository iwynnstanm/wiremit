enum KycVerificationStatus { notStarted, inReview, verified }

enum IdentityDocType { passport, nationalId, licence }

class CustomerProfile {
  final String id;
  final String fullName;
  final String firstName;
  final String initials;
  final String phoneMasked;
  final KycVerificationStatus kycStatus;

  const CustomerProfile({
    required this.id,
    required this.fullName,
    required this.firstName,
    required this.initials,
    required this.phoneMasked,
    required this.kycStatus,
  });

  CustomerProfile copyWith({KycVerificationStatus? kycStatus}) => CustomerProfile(
    id: id,
    fullName: fullName,
    firstName: firstName,
    initials: initials,
    phoneMasked: phoneMasked,
    kycStatus: kycStatus ?? this.kycStatus,
  );
}

class WiremitCardModel {
  final String id;
  final String brand;
  final String last4;
  final String maskedPan;
  final String fullPan;
  final String expiry;
  final String cvv;
  final String status;
  final bool inWallet;
  final String? walletLabel;
  final bool frozen;
  final bool contactlessEnabled;
  final bool onlinePaymentsEnabled;

  const WiremitCardModel({
    required this.id,
    required this.brand,
    required this.last4,
    required this.maskedPan,
    required this.fullPan,
    required this.expiry,
    required this.cvv,
    required this.status,
    required this.inWallet,
    this.walletLabel,
    this.frozen = false,
    required this.contactlessEnabled,
    required this.onlinePaymentsEnabled,
  });

  WiremitCardModel copyWith({
    bool? inWallet,
    String? walletLabel,
    bool? frozen,
    bool? contactlessEnabled,
    bool? onlinePaymentsEnabled,
  }) =>
      WiremitCardModel(
        id: id,
        brand: brand,
        last4: last4,
        maskedPan: maskedPan,
        fullPan: fullPan,
        expiry: expiry,
        cvv: cvv,
        status: (frozen ?? this.frozen) ? 'Frozen' : status,
        inWallet: inWallet ?? this.inWallet,
        walletLabel: walletLabel ?? this.walletLabel,
        frozen: frozen ?? this.frozen,
        contactlessEnabled: contactlessEnabled ?? this.contactlessEnabled,
        onlinePaymentsEnabled: onlinePaymentsEnabled ?? this.onlinePaymentsEnabled,
      );
}

class ActivityItem {
  final String id;
  final String title;
  final String timestamp;
  final double amount;
  final String currency;
  final String status;

  const ActivityItem({
    required this.id,
    required this.title,
    required this.timestamp,
    required this.amount,
    required this.currency,
    required this.status,
  });
}

class DashboardSnapshot {
  final CustomerProfile customer;
  final String currency;
  final double balance;
  final String updatedLabel;
  final WiremitCardModel card;
  final List<ActivityItem> activities;

  const DashboardSnapshot({
    required this.customer,
    required this.currency,
    required this.balance,
    required this.updatedLabel,
    required this.card,
    required this.activities,
  });
}
