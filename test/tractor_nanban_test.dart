import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tractor_nanban/core/constants/app_constants.dart';
import 'package:tractor_nanban/core/utils/formatters.dart';
import 'package:tractor_nanban/providers/app_provider.dart';
import 'package:tractor_nanban/services/database_service.dart';
import 'package:tractor_nanban/services/pdf_service.dart';
import 'package:tractor_nanban/services/restore_service.dart';
import 'package:tractor_nanban/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<AppProvider> createIsolatedProvider() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = DatabaseService(
      customDbPath: inMemoryDatabasePath,
      customFactory: databaseFactoryFfi,
    );
    final settings = SettingsService(prefs);
    final provider = AppProvider(db: db, settings: settings);
    await provider.initialize();
    return provider;
  }

  group('Tractor Nanban Core Business & Financial Logic', () {
    test('Implement work calculation, price snapshot isolation, and trailer exclusion from hours', () async {
      final provider = await createIsolatedProvider();
      addTearDown(provider.db.close);

      await provider.addImplement(name: '5 Kalapai', hourlyRatePaise: 100000); // ₹1000/hr
      await provider.addParty(name: 'Ram', reference: 'CBE');

      final impl = provider.implementsList.first;
      final party = provider.parties.first;

      // 2 hours 30 minutes * ₹1000 = ₹2500 (250000 paise)
      await provider.addImplementWork(
        partyId: party.id,
        implement: impl,
        durationMinutes: 150,
        workDate: DateTime(2026, 12, 1),
      );

      // Trailer: 5 trips * ₹500 = ₹2500 (250000 paise)
      await provider.addTrailerWork(
        partyId: party.id,
        purpose: 'Sand Transport',
        tripCount: 5,
        pricePerTripPaise: 50000,
        workDate: DateTime(2026, 12, 2),
      );

      expect(provider.totalRunTimeMinutes, 150); // Trailer trips NOT included
      expect(Formatters.formatHoursDecimal(provider.totalRunTimeMinutes), '2.50');
      expect(provider.pendingAmountPaise, 500000); // Unbilled work shows in Pending Amount immediately

      final works = provider.worksForParty(party.id);
      expect(works.length, 2);
      expect(works.where((w) => w.isImplement).first.totalAmountPaise, 250000);
      expect(works.where((w) => w.isTrailer).first.totalAmountPaise, 250000);

      // Update implement price to ₹1500/hr -> existing work amount must NOT change
      await provider.updateImplement(impl, name: '5 Kalapai', hourlyRatePaise: 150000);
      final workAfterRateChange = provider.worksForParty(party.id).where((w) => w.isImplement).first;
      expect(workAfterRateChange.totalAmountPaise, 250000);
      expect(workAfterRateChange.rateSnapshotPaise, 100000);
    });

    test('Invoice generation prevents double billing and supports partial + Tally payments', () async {
      final provider = await createIsolatedProvider();
      addTearDown(provider.db.close);

      await provider.addImplement(name: 'Rotavator', hourlyRatePaise: 120000);
      await provider.addParty(name: 'Kumar', reference: 'Pollachi');

      final impl = provider.implementsList.first;
      final party = provider.parties.first;

      await provider.addImplementWork(
        partyId: party.id,
        implement: impl,
        durationMinutes: 120, // ₹2400
        workDate: DateTime(2026, 12, 5),
      );
      await provider.addTrailerWork(
        partyId: party.id,
        purpose: 'Cow Dung',
        tripCount: 3,
        pricePerTripPaise: 50000, // ₹1500
        workDate: DateTime(2026, 12, 6),
      );

      final unbilled = provider.unbilledWorksForParty(party.id);
      expect(unbilled.length, 2);

      final invoice = await provider.generateInvoice(party: party, selectedWorks: unbilled);
      expect(invoice.totalAmountPaise, 390000); // ₹3900
      expect(provider.unbilledWorksForParty(party.id), isEmpty);
      expect(provider.billedWorksForParty(party.id).length, 2);

      // Attempting to bill the same work again must fail
      expect(
        () => provider.generateInvoice(party: party, selectedWorks: unbilled),
        throwsA(isA<StateError>()),
      );

      // Partial payment ₹1500 via Cash
      await provider.recordPayment(
        invoice: invoice,
        amountPaise: 150000,
        paymentMethod: AppConstants.paymentMethodCash,
        paymentDate: DateTime(2026, 12, 7),
      );

      expect(provider.totalAmountEarnedPaise, 150000);
      expect(provider.pendingAmountPaise, 240000);

      // Tally payment with idempotency key: calling twice with same batchId must NOT duplicate
      final billed = provider.billedWorksForParty(party.id);
      const batchId = 'tally-batch-001';
      final firstRec = await provider.recordTallyPayment(
        party: party,
        selectedWorks: billed,
        paymentMethod: AppConstants.paymentMethodUpi,
        paymentDate: DateTime(2026, 12, 7),
        tallyBatchId: batchId,
      );
      final secondRec = await provider.recordTallyPayment(
        party: party,
        selectedWorks: billed,
        paymentMethod: AppConstants.paymentMethodUpi,
        paymentDate: DateTime(2026, 12, 7),
        tallyBatchId: batchId,
      );

      expect(firstRec, 240000); // Remaining balance paid
      expect(secondRec, 0); // Duplicate prevented
      expect(provider.totalAmountEarnedPaise, 390000);
      expect(provider.pendingAmountPaise, 0);

      // Verify PDF generation produces valid PDF bytes & {party name - date} filename
      final items = await provider.getInvoiceItems(invoice.id);
      final pdfBytes = await PdfService().buildInvoicePdf(invoice: invoice, items: items);
      expect(pdfBytes.length, greaterThan(500));
      final pdfName = PdfService.buildPdfFileName(invoice);
      expect(pdfName.startsWith('Kumar - '), isTrue);
      expect(pdfName, contains(invoice.invoiceNumber));
      expect(pdfName.endsWith('.pdf'), isTrue);
    });

    test('Invoice rupee discount reduces total and rejects discount exceeding subtotal', () async {
      final provider = await createIsolatedProvider();
      addTearDown(provider.db.close);

      await provider.addImplement(name: '5 Kalapai', hourlyRatePaise: 100000);
      await provider.addParty(name: 'Ram', reference: 'CBE');
      final impl = provider.implementsList.first;
      final party = provider.parties.first;

      await provider.addImplementWork(
        partyId: party.id,
        implement: impl,
        durationMinutes: 120, // ₹2000 subtotal
        workDate: DateTime(2026, 12, 8),
      );

      final unbilled = provider.unbilledWorksForParty(party.id);

      // Discount exceeding subtotal must fail
      expect(
        () => provider.generateInvoice(
          party: party,
          selectedWorks: unbilled,
          discountAmountPaise: 250000,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // ₹250 discount -> ₹1750 total
      final invoice = await provider.generateInvoice(
        party: party,
        selectedWorks: unbilled,
        discountAmountPaise: 25000,
      );
      expect(invoice.subtotalPaise, 200000);
      expect(invoice.discountAmountPaise, 25000);
      expect(invoice.totalAmountPaise, 175000);
      expect(provider.pendingAmountPaise, 175000);

      // Verify UPI settings + locked-amount QR URI + PDF generation
      await provider.setUpiSettings(upiId: 'tractor@okaxis', payeeName: 'Tractor Nanban');
      expect(provider.upiId, 'tractor@okaxis');

      final upiUri = PdfService.buildUpiPaymentUri(
        upiId: provider.upiId,
        payeeName: provider.upiPayeeName,
        amountPaise: invoice.totalAmountPaise,
        transactionRef: invoice.invoiceNumber,
        transactionNote: invoice.invoiceNumber,
      );
      expect(upiUri, contains('pa=tractor%40okaxis'));
      expect(upiUri, contains('am=1750.00'));
      expect(upiUri, isNot(contains('mam=')));
      expect(upiUri, contains('cu=INR'));
      expect(upiUri, contains('tr='));

      final httpsLink = PdfService.buildPdfHyperlinkUri(
        upiUri: upiUri,
        redirectUrl: 'https://divyasangameshc2025cse.github.io/payment_gateway/',
      );
      expect(
        httpsLink.startsWith('https://divyasangameshc2025cse.github.io/payment_gateway/?upi='),
        isTrue,
      );
      final decodedUpi = Uri.parse(httpsLink).queryParameters['upi'];
      expect(decodedUpi, upiUri);

      final items = await provider.getInvoiceItems(invoice.id);
      final pdfBytes = await PdfService().buildInvoicePdf(
        invoice: invoice,
        items: items,
        upiId: provider.upiId,
        upiPayeeName: provider.upiPayeeName,
      );
      expect(pdfBytes.length, greaterThan(500));

      // Verify language defaults to English and switches to Tamil cleanly
      expect(provider.languageCode, 'en');
      expect(provider.strings.receivedAmount, 'RECEIVED AMOUNT');
      await provider.setLanguageCode('ta');
      expect(provider.languageCode, 'ta');
      expect(provider.strings.receivedAmount, 'பெற்ற தொகை');
      final tamilPdfBytes = await PdfService().buildInvoicePdf(
        invoice: invoice,
        items: items,
        upiId: provider.upiId,
        upiPayeeName: provider.upiPayeeName,
        languageCode: 'ta',
      );
      expect(tamilPdfBytes.length, greaterThan(500));

      // Verify profile details & PDF toggles default to OFF and work when enabled
      expect(provider.showProfileNameInPdf, isFalse);
      expect(provider.showProfileCompanyInPdf, isFalse);
      expect(provider.showProfilePhotoInPdf, isFalse);

      await provider.setProfileDetails(
        name: 'Murugan',
        companyName: 'Sri Murugan Agro Works',
      );
      await provider.setShowProfileNameInPdf(true);
      await provider.setShowProfileCompanyInPdf(true);

      final profilePdfBytes = await PdfService().buildInvoicePdf(
        invoice: invoice,
        items: items,
        profileName: provider.profileName,
        profileCompanyName: provider.profileCompanyName,
        showProfileName: provider.showProfileNameInPdf,
        showProfileCompany: provider.showProfileCompanyInPdf,
        showProfilePhoto: provider.showProfilePhotoInPdf,
      );
      expect(profilePdfBytes.length, greaterThan(500));
    });
  });

  group('Device Migration Test: PHONE A -> PHONE B (.tnbackup)', () {
    test('Full Phone A export -> Phone B import & restore (unencrypted & encrypted)', () async {
      final phoneA = await createIsolatedProvider();
      addTearDown(phoneA.db.close);

      // 1. Add 5 implements on Phone A
      final implData = [
        ('5 Kalapai', 100000),
        ('9 Kalapai', 80000),
        ('Rotavator', 120000),
        ('Paathi Kalapai', 80000),
        ('Bet Kalapai', 100000),
      ];
      for (final (name, rate) in implData) {
        await phoneA.addImplement(name: name, hourlyRatePaise: rate);
      }

      // 2. Add 5 parties on Phone A
      final partyData = [
        ('Ram', 'CBE'),
        ('Kumar', 'Pollachi'),
        ('Murugan', 'Udumalpet'),
        ('Selvam', 'Coimbatore'),
        ('Ravi', 'UDT'),
      ];
      for (final (name, ref) in partyData) {
        await phoneA.addParty(name: name, reference: ref);
      }

      final impls = phoneA.implementsList;
      final parties = phoneA.parties;

      // 3. Add 15 work records (3 per party: 2 implement + 1 trailer)
      for (int pIdx = 0; pIdx < 5; pIdx++) {
        final party = parties[pIdx];
        await phoneA.addImplementWork(
          partyId: party.id,
          implement: impls[pIdx],
          durationMinutes: 120,
          workDate: DateTime(2026, 12, 1 + pIdx),
        );
        await phoneA.addImplementWork(
          partyId: party.id,
          implement: impls[(pIdx + 1) % 5],
          durationMinutes: 90,
          workDate: DateTime(2026, 12, 2 + pIdx),
        );
        await phoneA.addTrailerWork(
          partyId: party.id,
          purpose: 'Sand Transport',
          tripCount: 2,
          pricePerTripPaise: 50000,
          workDate: DateTime(2026, 12, 3 + pIdx),
        );
      }

      expect(phoneA.parties.length, 5);
      expect(phoneA.implementsList.length, 5);
      expect(phoneA.workEntries.length, 15);

      // 4. Generate 5 invoices (1 per party)
      for (final party in parties) {
        final unbilled = phoneA.unbilledWorksForParty(party.id);
        await phoneA.generateInvoice(party: party, selectedWorks: unbilled);
      }
      expect(phoneA.invoices.length, 5);

      // 5. Add payment records (pay first 3 invoices fully, 4th partially)
      for (int i = 0; i < 3; i++) {
        final inv = phoneA.invoices[i];
        await phoneA.recordPayment(
          invoice: inv,
          amountPaise: inv.totalAmountPaise,
          paymentMethod: i.isEven ? AppConstants.paymentMethodCash : AppConstants.paymentMethodUpi,
          paymentDate: DateTime(2026, 12, 7),
        );
      }
      await phoneA.recordPayment(
        invoice: phoneA.invoices[3],
        amountPaise: 100000,
        paymentMethod: AppConstants.paymentMethodCash,
        paymentDate: DateTime(2026, 12, 7),
      );

      final expectedEarned = phoneA.totalAmountEarnedPaise;
      final expectedPending = phoneA.pendingAmountPaise;
      final expectedRunMinutes = phoneA.totalRunTimeMinutes;
      final expectedPaymentsCount = phoneA.payments.length;

      // 6. Export encrypted .tnbackup from Phone A
      const password = 'tractor-secure-password';
      final backupResult = await phoneA.backupService.createBackupBytes(password: password);
      expect(backupResult.fileName.endsWith(AppConstants.backupExtension), isTrue);

      // 7. Restore onto fresh Phone B
      final phoneB = await createIsolatedProvider();
      addTearDown(phoneB.db.close);

      // Wrong password must fail
      expect(
        () => phoneB.restoreService.validateAndParseBackup(
          zipBytes: backupResult.bytes,
          fileName: backupResult.fileName,
          password: 'wrong-password',
        ),
        throwsA(isA<BackupValidationException>()),
      );

      // Corrupted bytes must fail
      final corrupted = Uint8List.fromList(backupResult.bytes);
      corrupted[corrupted.length ~/ 2] ^= 0xFF;
      expect(
        () => phoneB.restoreService.validateAndParseBackup(
          zipBytes: corrupted,
          fileName: backupResult.fileName,
          password: password,
        ),
        throwsA(isA<BackupValidationException>()),
      );

      // Valid restore (Replace mode, skip filesystem safety backup in in-memory unit test)
      final preview = await phoneB.restoreService.validateAndParseBackup(
        zipBytes: backupResult.bytes,
        fileName: backupResult.fileName,
        password: password,
      );
      await phoneB.restoreService.restoreReplace(preview, createSafetyBackup: false);
      await phoneB.refreshAll();

      // Verify exact parity between Phone A and Phone B
      expect(phoneB.parties.length, 5);
      expect(phoneB.implementsList.length, 5);
      expect(phoneB.workEntries.length, 15);
      expect(phoneB.invoices.length, 5);
      expect(phoneB.payments.length, expectedPaymentsCount);
      expect(phoneB.totalAmountEarnedPaise, expectedEarned);
      expect(phoneB.pendingAmountPaise, expectedPending);
      expect(phoneB.totalRunTimeMinutes, expectedRunMinutes);

      // Test Merge mode: merging the same backup again must skip all duplicates
      final mergeSummary = await phoneB.restoreService.restoreMerge(preview);
      expect(mergeSummary.insertedCounts['parties'], 0);
      expect(mergeSummary.insertedCounts['invoices'], 0);
      expect(mergeSummary.insertedCounts['payments'], 0);
      expect(mergeSummary.skippedDuplicates['parties'], 5);
      expect(mergeSummary.skippedDuplicates['invoices'], 5);
      expect(mergeSummary.skippedDuplicates['payments'], expectedPaymentsCount);
    });
  });

  group('Internal Fail-Safe Crash Recovery', () {
    test('Automatically recovers wiped SQLite DB from internal SHA-256 JSON snapshot', () async {
      final tempDir = await Directory.systemTemp.createTemp('tn_crash_rec_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      SharedPreferences.setMockInitialValues({});
      final prefs1 = await SharedPreferences.getInstance();
      final db1 = DatabaseService(
        customDbPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      final p1 = AppProvider(
        db: db1,
        settings: SettingsService(prefs1),
        customRecoveryDirPath: tempDir.path,
      );
      await p1.initialize();

      await p1.addImplement(name: '5 Kalapai', hourlyRatePaise: 100000);
      await p1.addParty(name: 'Ram', reference: 'CBE');
      await p1.addImplementWork(
        partyId: p1.parties.first.id,
        implement: p1.implementsList.first,
        durationMinutes: 120,
        workDate: DateTime(2026, 12, 9),
      );
      await p1.crashRecovery.writeSnapshotNow();
      await db1.close();

      // Simulate fresh/wiped DB after crash pointing to same internal recovery dir
      final prefs2 = await SharedPreferences.getInstance();
      final db2 = DatabaseService(
        customDbPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      final p2 = AppProvider(
        db: db2,
        settings: SettingsService(prefs2),
        customRecoveryDirPath: tempDir.path,
      );
      await p2.initialize();

      expect(p2.implementsList.length, 1);
      expect(p2.parties.length, 1);
      expect(p2.workEntries.length, 1);
      expect(p2.pendingAmountPaise, 200000);
      expect(p2.notifications.any((n) => n.title == 'Auto-Recovered Data'), isTrue);

      // Intentional clear must remove failsafe snapshots too
      await p2.clearAllAppData();
      await db2.close();

      final db3 = DatabaseService(
        customDbPath: inMemoryDatabasePath,
        customFactory: databaseFactoryFfi,
      );
      final p3 = AppProvider(
        db: db3,
        settings: SettingsService(prefs2),
        customRecoveryDirPath: tempDir.path,
      );
      await p3.initialize();
      expect(p3.parties, isEmpty);
      expect(p3.workEntries, isEmpty);
      await db3.close();
    });
  });
}

