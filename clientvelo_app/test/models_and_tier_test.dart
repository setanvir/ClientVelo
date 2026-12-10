import 'package:clientvelo_app/data/models/campaign_model.dart';
import 'package:clientvelo_app/data/models/lead_model.dart';
import 'package:clientvelo_app/data/models/user_model.dart';
import 'package:clientvelo_app/data/services/export_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Lead model & JSON serialization', () {
    test('roundtrips Lead JSON and maps workflowStatus accurately', () {
      final lead = Lead(
        id: 'ld_101',
        businessName: 'Aruba Royal Car Rental',
        category: 'Car Rental',
        city: 'Oranjestad',
        email: 'contact@arubaroyal.com',
        phone: '+297 582 1234',
        website: 'https://arubaroyal.com',
        status: LeadStatus.needsReview,
        createdAt: DateTime.utc(2026, 12, 11, 10, 0),
        qualificationScore: 88,
      );

      final json = lead.toJson();
      expect(json['workflowStatus'], 'needs_review');

      final parsed = Lead.fromJson(json);
      expect(parsed.id, lead.id);
      expect(parsed.businessName, lead.businessName);
      expect(parsed.status, LeadStatus.needsReview);
      expect(parsed.qualificationScore, 88);
    });
  });

  group('Campaign model & metrics', () {
    test('handles zero sentCount safely and computes rates accurately', () {
      final emptyCampaign = Campaign(
        id: 'c1',
        name: 'Empty',
        totalLeads: 10,
        startedAt: DateTime.now(),
      );
      expect(emptyCampaign.replyRate, 0.0);
      expect(emptyCampaign.bounceRate, 0.0);
      expect(emptyCampaign.progress, 0.0);

      final activeCampaign = Campaign(
        id: 'c2',
        name: 'Active',
        totalLeads: 20,
        sentCount: 10,
        repliedCount: 3,
        bouncedCount: 1,
        startedAt: DateTime.now(),
      );
      expect(activeCampaign.progress, 0.5);
      expect(activeCampaign.replyRate, 30.0);
      expect(activeCampaign.bounceRate, 10.0);
    });
  });

  group('Subscription tier limits & CSV export', () {
    test('Free vs Pro tier limits enforce expected caps', () {
      expect(TierLimits.free.maxDiscoverPerRun, 10);
      expect(TierLimits.free.maxActiveCampaigns, 2);
      expect(TierLimits.free.allowAdvancedFilters, isFalse);

      expect(TierLimits.pro.maxDiscoverPerRun, 50);
      expect(TierLimits.pro.maxActiveCampaigns, greaterThan(100));
      expect(TierLimits.pro.allowAdvancedFilters, isTrue);
    });

    test('ExportHelper escapes quotes and generates CSV rows', () {
      final csv = ExportHelper.toCsv([
        Lead(
          id: '1',
          businessName: 'Jay\'s "Best" Rentals',
          category: 'Car Rental',
          city: 'Aruba',
          email: 'jay@rentals.aw',
          createdAt: DateTime.now(),
          qualificationScore: 92,
        ),
      ]);
      expect(csv, contains('businessName,category,city,email'));
      expect(csv, contains('"Jay\'s ""Best"" Rentals"'));
      expect(csv, contains('"92"'));
    });
  });
}
