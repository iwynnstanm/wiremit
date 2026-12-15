import 'dart:convert';
import 'package:flutter/services.dart';
import '../domain/models.dart';

class DebugFlags {
  bool forceDashboardError = false;
  bool forceLivenessFailure = false;
  bool forceCardIneligible = false;
}

abstract class WiremitRepository {
  Future<DashboardSnapshot> loadDashboard({required bool simulateError});
}

class AssetSeedRepository implements WiremitRepository {
  final AssetBundle bundle;

  AssetSeedRepository({AssetBundle? bundle}) : bundle = bundle ?? rootBundle;

  @override
  Future<DashboardSnapshot> loadDashboard({required bool simulateError}) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (simulateError) {
      throw Exception('Unable to load Wiremit dashboard data.');
    }

    final raw = await bundle.loadString('assets/data/dashboard_seed.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;

    final custJson = json['customer'] as Map<String, dynamic>;
    final balJson = json['balance'] as Map<String, dynamic>;
    final cardJson = json['card'] as Map<String, dynamic>;
    final rawActs = (json['activities'] as List<dynamic>).cast<Map<String, dynamic>>();

    final activities = List<ActivityItem>.generate(1000, (i) {
      if (i < rawActs.length) {
        final a = rawActs[i];
        return ActivityItem(
          id: a['id'] as String,
          title: a['title'] as String,
          timestamp: a['timestamp'] as String,
          amount: (a['amount'] as num).toDouble(),
          currency: a['currency'] as String,
          status: a['status'] as String,
        );
      }
      final idx = i + 1;
      return ActivityItem(
        id: 'act_$idx',
        title: 'Merchant #$idx',
        timestamp: 'Dec ${((idx - 1) % 14) + 1}, 2026',
        amount: double.parse(((idx * 7.35) % 450 + 5).toStringAsFixed(2)),
        currency: 'USD',
        status: idx % 9 == 0
            ? 'pending'
            : (idx % 17 == 0 ? 'failed' : 'paid'),
      );
    });

    return DashboardSnapshot(
      customer: CustomerProfile(
        id: custJson['id'] as String,
        fullName: custJson['fullName'] as String,
        firstName: custJson['firstName'] as String,
        initials: custJson['initials'] as String,
        phoneMasked: custJson['phoneMasked'] as String,
        kycStatus: KycVerificationStatus.notStarted,
      ),
      currency: balJson['currency'] as String,
      balance: (balJson['amount'] as num).toDouble(),
      updatedLabel: balJson['updatedLabel'] as String,
      card: WiremitCardModel(
        id: cardJson['id'] as String,
        brand: cardJson['brand'] as String,
        last4: cardJson['last4'] as String,
        maskedPan: cardJson['maskedPan'] as String,
        fullPan: cardJson['fullPan'] as String,
        expiry: cardJson['expiry'] as String,
        cvv: cardJson['cvv'] as String,
        status: cardJson['status'] as String,
        inWallet: cardJson['inWallet'] as bool,
        walletLabel: cardJson['walletLabel'] as String?,
        contactlessEnabled: cardJson['contactlessEnabled'] as bool,
        onlinePaymentsEnabled: cardJson['onlinePaymentsEnabled'] as bool,
      ),
      activities: activities,
    );
  }
}
