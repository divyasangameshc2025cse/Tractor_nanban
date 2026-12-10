import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../core/constants/app_constants.dart';
import '../core/l10n/app_strings.dart';
import '../core/utils/formatters.dart';
import '../models/invoice_item_model.dart';
import '../models/invoice_model.dart';
import '../models/payment_model.dart';

class PdfService {
  static const MethodChannel _upiChannel = MethodChannel('tractor_nanban/upi');
  static final RegExp _nonAlphaNum = RegExp(r'[^A-Za-z0-9]');
  static final RegExp _unsafeFileChars = RegExp(r'[\\/:*?"<>|]');
  static const PdfColor _primaryGreen = PdfColor.fromInt(0xFF267333);
  static const PdfColor _lightGreen = PdfColor.fromInt(0xFFDFF0D2);
  static const PdfColor _darkText = PdfColor.fromInt(0xFF171717);
  static const PdfColor _mutedText = PdfColor.fromInt(0xFF757575);

  static String buildPdfFileName(InvoiceModel invoice, {String dateFormat = 'dd/MM/yyyy'}) {
    final invDate = DateTime.tryParse(invoice.invoiceDate) ?? DateTime.now();
    final safeDateFormat = dateFormat.replaceAll('/', '-');
    final dateStr = Formatters.formatDate(invDate, pattern: safeDateFormat);
    final safeParty = invoice.partyNameSnapshot
        .trim()
        .replaceAll(_unsafeFileChars, '_');
    final safeInvId = invoice.invoiceNumber
        .trim()
        .replaceAll(_unsafeFileChars, '_');
    return '$safeParty - $dateStr - $safeInvId.pdf';
  }

  static Uint8List? _cachedLatinFontBytes;
  static Uint8List? _cachedTamilFontBytes;
  static Uint8List? _cachedLogoBytes;

  static Future<Uint8List?> _loadAssetBytesOnce(
    String path,
    Uint8List? current,
    void Function(Uint8List) store,
  ) async {
    if (current != null) return current;
    try {
      final data = await rootBundle.load(path);
      final bytes = data.buffer.asUint8List();
      store(bytes);
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// Opens installed UPI apps directly with the locked-amount UPI intent.
  static Future<void> launchUpiPayment({
    required String upiId,
    required String payeeName,
    required int amountPaise,
    required String transactionRef,
    required String transactionNote,
  }) async {
    final uri = buildUpiPaymentUri(
      upiId: upiId,
      payeeName: payeeName,
      amountPaise: amountPaise,
      transactionRef: transactionRef,
      transactionNote: transactionNote,
    );
    await _upiChannel.invokeMethod('launchUpi', {'uri': uri});
  }

  /// Builds a universal NPCI-compliant UPI payment URI (`pa`, `pn`, `tr`, `am`, `cu`, `tn`).
  /// Omits `mam` so UPI apps treat `am` as a fixed bill amount (note: personal P2P UPI IDs
  /// may still allow amount editing per NPCI/app policy; merchant UPI IDs lock `am`).
  static String buildUpiPaymentUri({
    required String upiId,
    required String payeeName,
    required int amountPaise,
    String? transactionRef,
    required String transactionNote,
  }) {
    final amountStr = (amountPaise / 100.0).toStringAsFixed(2);
    final cleanRef = transactionRef?.replaceAll(_nonAlphaNum, '') ?? '';
    final params = <String, String>{
      'pa': upiId.trim(),
      'pn': payeeName.trim().isEmpty ? 'Tractor Nanban' : payeeName.trim(),
      if (cleanRef.isNotEmpty) 'tr': cleanRef,
      'tn': transactionNote,
      'am': amountStr,
      'cu': 'INR',
    };
    final query = params.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    return 'upi://pay?$query';
  }

  /// Builds the HTTPS GitHub Pages redirect URL containing the encoded UPI URI
  /// in the `upi` query parameter: `https://.../payment_gateway/?upi=ENCODED_UPI_URI`.
  static String buildPdfHyperlinkUri({
    required String upiUri,
    String? redirectUrl,
  }) {
    final rawBase = (redirectUrl != null && redirectUrl.trim().isNotEmpty)
        ? redirectUrl.trim()
        : AppConstants.defaultUpiRedirectUrl;
    final parsed = Uri.tryParse(rawBase);
    if (parsed != null && (parsed.scheme == 'https' || parsed.scheme == 'http')) {
      final mergedParams = Map<String, String>.from(parsed.queryParameters);
      mergedParams['upi'] = upiUri;
      return parsed.replace(queryParameters: mergedParams).toString();
    }
    return upiUri;
  }

  Future<Uint8List> buildInvoicePdf({
    required InvoiceModel invoice,
    required List<InvoiceItemModel> items,
    List<PaymentModel> payments = const [],
    String dateFormat = 'dd/MM/yyyy',
    String? upiId,
    String? upiPayeeName,
    String? upiRedirectUrl,
    String languageCode = 'en',
    String? profileName,
    String? profileCompanyName,
    String? profileImagePath,
    bool showProfileName = false,
    bool showProfileCompany = false,
    bool showProfilePhoto = false,
  }) async {
    final s = AppStrings(languageCode);

    final latinBytes = await _loadAssetBytesOnce(
      'assets/fonts/NotoSans.ttf',
      _cachedLatinFontBytes,
      (b) => _cachedLatinFontBytes = b,
    );
    final tamilBytes = await _loadAssetBytesOnce(
      'assets/fonts/NotoSansTamil.ttf',
      _cachedTamilFontBytes,
      (b) => _cachedTamilFontBytes = b,
    );
    final logoBytes = await _loadAssetBytesOnce(
      'assets/images/logo.jpg',
      _cachedLogoBytes,
      (b) => _cachedLogoBytes = b,
    );

    final pw.Font? latinFont = latinBytes != null ? pw.Font.ttf(ByteData.sublistView(latinBytes)) : null;
    final pw.Font? tamilFont = tamilBytes != null ? pw.Font.ttf(ByteData.sublistView(tamilBytes)) : null;

    final doc = pw.Document(
      theme: (latinFont != null && tamilFont != null)
          ? pw.ThemeData.withFont(
              base: latinFont,
              bold: latinFont,
              fontFallback: [tamilFont],
            )
          : (tamilFont != null
              ? pw.ThemeData.withFont(base: tamilFont, bold: tamilFont)
              : null),
    );
    final invDate = DateTime.tryParse(invoice.invoiceDate) ?? DateTime.now();
    final paidPaise = payments.fold<int>(0, (sum, p) => sum + p.amountPaise);
    final balancePaise = (invoice.totalAmountPaise - paidPaise).clamp(0, invoice.totalAmountPaise);
    final payablePaise = balancePaise > 0 ? balancePaise : invoice.totalAmountPaise;
    final cleanUpi = upiId?.trim() ?? '';
    final upiUri = (cleanUpi.isNotEmpty && payablePaise > 0)
        ? buildUpiPaymentUri(
            upiId: cleanUpi,
            payeeName: upiPayeeName ?? 'Tractor Nanban',
            amountPaise: payablePaise,
            transactionRef: invoice.invoiceNumber,
            transactionNote: 'Bill ${invoice.invoiceNumber} - ${invoice.partyNameSnapshot}',
          )
        : null;
    final pdfLinkUri = upiUri != null
        ? buildPdfHyperlinkUri(upiUri: upiUri, redirectUrl: upiRedirectUrl)
        : null;

    final pw.MemoryImage? logoImage = logoBytes != null ? pw.MemoryImage(logoBytes) : null;

    pw.MemoryImage? profilePhotoImage;
    if (showProfilePhoto && profileImagePath != null && profileImagePath.trim().isNotEmpty) {
      try {
        final photoFile = File(profileImagePath.trim());
        if (await photoFile.exists()) {
          profilePhotoImage = pw.MemoryImage(await photoFile.readAsBytes());
        }
      } catch (_) {
        // Ignore unreadable photo
      }
    }

    final displayProfileName =
        (showProfileName && profileName != null && profileName.trim().isNotEmpty)
            ? profileName.trim()
            : null;
    final displayProfileCompany =
        (showProfileCompany && profileCompanyName != null && profileCompanyName.trim().isNotEmpty)
            ? profileCompanyName.trim()
            : null;
    final headerImage = profilePhotoImage ?? logoImage;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Header banner
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: _primaryGreen,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Row(
                  children: [
                    if (headerImage != null) ...[
                      pw.Container(
                        width: 44,
                        height: 44,
                        decoration: pw.BoxDecoration(
                          color: PdfColors.white,
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        padding: const pw.EdgeInsets.all(2),
                        child: pw.Image(headerImage, fit: pw.BoxFit.cover),
                      ),
                      pw.SizedBox(width: 10),
                    ],
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          displayProfileCompany ?? s.pdfInvoiceHeader,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 19,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        if (displayProfileCompany != null)
                          pw.Text(
                            s.pdfInvoiceHeader,
                            style: const pw.TextStyle(color: PdfColors.white, fontSize: 10),
                          ),
                        if (displayProfileName != null)
                          pw.Text(
                            displayProfileName,
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          s.pdfInvoiceSub,
                          style: const pw.TextStyle(color: PdfColors.white, fontSize: 10.5),
                        ),
                      ],
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      s.pdfInvoiceBadge,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      invoice.invoiceNumber,
                      style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // Party & Date Info
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: _lightGreen,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      s.pdfBillTo,
                      style: pw.TextStyle(
                        color: _primaryGreen,
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      invoice.partyNameSnapshot,
                      style: pw.TextStyle(
                        color: _darkText,
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (invoice.partyReferenceSnapshot.trim().isNotEmpty)
                      pw.Text(
                        invoice.partyReferenceSnapshot,
                        style: const pw.TextStyle(color: _mutedText, fontSize: 11),
                      ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      s.pdfInvoiceDate,
                      style: pw.TextStyle(
                        color: _primaryGreen,
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      Formatters.formatDate(invDate, pattern: dateFormat),
                      style: pw.TextStyle(
                        color: _darkText,
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // Line Items Table
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            headerDecoration: const pw.BoxDecoration(color: _primaryGreen),
            cellStyle: const pw.TextStyle(color: _darkText, fontSize: 10),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            rowDecoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
            ),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.center,
              2: pw.Alignment.center,
              3: pw.Alignment.centerRight,
              4: pw.Alignment.centerRight,
            },
            headers: [s.pdfWorkName, s.pdfDate, s.pdfTimeTrips, s.pdfUnitRate, s.pdfAmount],
            data: items.map((item) {
              final rateStr =
                  'Rs. ${Formatters.formatPaise(item.unitRateSnapshotPaise, showSymbol: false)}';
              final amtStr =
                  'Rs. ${Formatters.formatPaise(item.amountPaise, showSymbol: false)}';
              return [
                item.workNameSnapshot,
                Formatters.formatIsoDate(item.workDate, pattern: dateFormat),
                item.displayQuantityOrDuration,
                rateStr,
                amtStr,
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),

          // Totals Box
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Container(
                width: 230,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: _lightGreen,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  children: [
                    if (invoice.discountAmountPaise > 0) ...[
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('${s.subtotal}:', style: const pw.TextStyle(fontSize: 11)),
                          pw.Text(
                            'Rs. ${Formatters.formatPaise(invoice.subtotalPaise, showSymbol: false)}',
                            style: const pw.TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('${s.discount}:', style: const pw.TextStyle(fontSize: 11)),
                          pw.Text(
                            '- Rs. ${Formatters.formatPaise(invoice.discountAmountPaise, showSymbol: false)}',
                            style: const pw.TextStyle(fontSize: 11, color: PdfColors.red700),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                    ],
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          '${s.grandTotal}:',
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                            color: _darkText,
                          ),
                        ),
                        pw.Text(
                          'Rs. ${Formatters.formatPaise(invoice.totalAmountPaise, showSymbol: false)}',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: _primaryGreen,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('${s.pdfPaid}:', style: const pw.TextStyle(fontSize: 11)),
                        pw.Text(
                          'Rs. ${Formatters.formatPaise(paidPaise, showSymbol: false)}',
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          '${s.pdfBalanceDue}:',
                          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Text(
                          'Rs. ${Formatters.formatPaise(balancePaise, showSymbol: false)}',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: balancePaise > 0 ? PdfColors.red700 : _primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (payments.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: _lightGreen,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    s.isTamil ? 'பணம் செலுத்திய விவரம்' : 'PAYMENT DETAILS',
                    style: pw.TextStyle(
                      color: _primaryGreen,
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  ...payments.map((pay) {
                    final dt = DateTime.tryParse(pay.paymentDate) ?? DateTime.now();
                    return pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          '${pay.paymentMethod} - ${Formatters.formatDate(dt, pattern: dateFormat)}',
                          style: const pw.TextStyle(fontSize: 10, color: _darkText),
                        ),
                        pw.Text(
                          'Rs. ${Formatters.formatPaise(pay.amountPaise, showSymbol: false)}',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: _primaryGreen,
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ],
          if (upiUri != null) ...[
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _primaryGreen, width: 1),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: upiUri,
                    width: 82,
                    height: 82,
                  ),
                  pw.SizedBox(width: 14),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          s.pdfScanToPay,
                          style: pw.TextStyle(
                            color: _primaryGreen,
                            fontSize: 11.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'UPI ID: $cleanUpi',
                          style: const pw.TextStyle(color: _darkText, fontSize: 10.5),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '${s.pdfAmount}: Rs. ${Formatters.formatPaise(payablePaise, showSymbol: false)}',
                          style: pw.TextStyle(
                            color: _darkText,
                            fontSize: 11.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.UrlLink(
                          destination: pdfLinkUri ?? upiUri,
                          child: pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            decoration: pw.BoxDecoration(
                              color: _primaryGreen,
                              borderRadius: pw.BorderRadius.circular(6),
                            ),
                            child: pw.Text(
                              s.isTamil
                                  ? 'பணம் செலுத்த இங்கே தட்டவும் (Rs. ${Formatters.formatPaise(payablePaise, showSymbol: false)})'
                                  : 'Click Here to Pay Now (Rs. ${Formatters.formatPaise(payablePaise, showSymbol: false)})',
                              style: pw.TextStyle(
                                color: PdfColors.white,
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          s.isTamil
                              ? 'மேலே உள்ள பொத்தானை அழுத்தவும் அல்லது QR குறியீட்டை ஸ்கேன் செய்யவும்'
                              : 'Tap the button above or scan the QR code to pay',
                          style: const pw.TextStyle(color: _mutedText, fontSize: 8.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else if (payablePaise > 0) ...[
            pw.SizedBox(height: 16),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    s.isTamil ? 'பணம் செலுத்தும் விவரம்' : 'PAYMENT INFORMATION',
                    style: pw.TextStyle(
                      color: _primaryGreen,
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    s.isTamil
                        ? 'செலுத்த வேண்டிய தொகை: Rs. ${Formatters.formatPaise(payablePaise, showSymbol: false)} (ரொக்கம் / UPI). QR & Pay Now இணைப்பிற்கு Settings -> UPI ID அமைக்கவும்.'
                        : 'Amount Payable: Rs. ${Formatters.formatPaise(payablePaise, showSymbol: false)} (Cash / UPI). Set UPI ID in Settings to include QR & Pay Now button.',
                    style: const pw.TextStyle(color: _mutedText, fontSize: 9.5),
                  ),
                ],
              ),
            ),
          ],
          pw.SizedBox(height: 20),
          pw.Center(
            child: pw.Text(
              'Generated by Tractor Nanban (Offline Agricultural Billing)',
              style: const pw.TextStyle(color: _mutedText, fontSize: 9),
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  Future<void> printInvoice({
    required InvoiceModel invoice,
    required List<InvoiceItemModel> items,
    List<PaymentModel> payments = const [],
    String dateFormat = 'dd/MM/yyyy',
    String? upiId,
    String? upiPayeeName,
    String? upiRedirectUrl,
    String languageCode = 'en',
    String? profileName,
    String? profileCompanyName,
    String? profileImagePath,
    bool showProfileName = false,
    bool showProfileCompany = false,
    bool showProfilePhoto = false,
  }) async {
    final bytes = await buildInvoicePdf(
      invoice: invoice,
      items: items,
      payments: payments,
      dateFormat: dateFormat,
      upiId: upiId,
      upiPayeeName: upiPayeeName,
      upiRedirectUrl: upiRedirectUrl,
      languageCode: languageCode,
      profileName: profileName,
      profileCompanyName: profileCompanyName,
      profileImagePath: profileImagePath,
      showProfileName: showProfileName,
      showProfileCompany: showProfileCompany,
      showProfilePhoto: showProfilePhoto,
    );
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: buildPdfFileName(invoice, dateFormat: dateFormat),
    );
  }

  Future<void> shareInvoicePdf({
    required InvoiceModel invoice,
    required List<InvoiceItemModel> items,
    List<PaymentModel> payments = const [],
    String dateFormat = 'dd/MM/yyyy',
    String? upiId,
    String? upiPayeeName,
    String? upiRedirectUrl,
    String languageCode = 'en',
    String? profileName,
    String? profileCompanyName,
    String? profileImagePath,
    bool showProfileName = false,
    bool showProfileCompany = false,
    bool showProfilePhoto = false,
  }) async {
    final bytes = await buildInvoicePdf(
      invoice: invoice,
      items: items,
      payments: payments,
      dateFormat: dateFormat,
      upiId: upiId,
      upiPayeeName: upiPayeeName,
      upiRedirectUrl: upiRedirectUrl,
      languageCode: languageCode,
      profileName: profileName,
      profileCompanyName: profileCompanyName,
      profileImagePath: profileImagePath,
      showProfileName: showProfileName,
      showProfileCompany: showProfileCompany,
      showProfilePhoto: showProfilePhoto,
    );
    final tempDir = await getTemporaryDirectory();
    final pdfName = buildPdfFileName(invoice, dateFormat: dateFormat);
    final file = File(p.join(tempDir.path, pdfName));
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        text: 'Invoice ${invoice.invoiceNumber} for ${invoice.partyNameSnapshot}',
      ),
    );
  }
}

