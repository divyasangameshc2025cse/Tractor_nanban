class AppStrings {
  final String lang;

  const AppStrings(this.lang);

  bool get isTamil => lang == 'ta';

  String t(String en, String ta) => isTamil ? ta : en;

  // App & Navigation
  String get appName => t('Tractor Nanban', 'டிராக்டர் நண்பன்');
  String get navHome => t('Home', 'முகப்பு');
  String get navImplement => t('Implement', 'கருவி');
  String get navParty => t('Party', 'வாடிக்கையாளர்');
  String get navInvoice => t('Invoice', 'பில்');
  String get navMore => t('More', 'மேலும்');

  // Home Dashboard
  String get receivedAmount => t('RECEIVED AMOUNT', 'பெற்ற தொகை');
  String get pendingAmount => t('PENDING AMOUNT', 'நிலுவை தொகை');
  String get totalRunTime => t('TOTAL RUN TIME', 'மொத்த ஓடிய நேரம்');
  String get hrs => t('Hrs', 'மணி');
  String get filterDay => t('Day', 'நாள்');
  String get filterWeek => t('Week', 'வாரம்');
  String get filterMonth => t('Month', 'மாதம்');
  String get dailyChartTitle => t('DAILY RUN TIME & EARNINGS', 'தினசரி நேரம் & வருமானம்');
  String get weeklyChartTitle => t('WEEKLY RUN TIME & EARNINGS', 'வாராந்திர நேரம் & வருமானம்');
  String get monthlyChartTitle => t('MONTHLY RUN TIME & EARNINGS', 'மாதாந்திர நேரம் & வருமானம்');
  String get chartRunTimeLegend => t('Run Time (hrs)', 'ஓடிய நேரம் (மணி)');
  String get chartAmountLegend => t('Amount (₹)', 'தொகை (₹)');

  // Implements
  String get implementsTitle => t('Implements', 'கருவிகள்');
  String get addImplement => t('+ Add Implement', '+ கருவி சேர்');
  String get implementName => t('Implement Name', 'கருவி பெயர்');
  String get pricePerHour => t('Price Per Hour', 'மணி நேர கட்டணம்');
  String get save => t('Save', 'சேமி');
  String get edit => t('Edit', 'திருத்து');

  // Party & Add Work
  String get partyTitle => t('Party', 'வாடிக்கையாளர்');
  String get addParty => t('+ Add Party', '+ வாடிக்கையாளர் சேர்');
  String get partyName => t('Party Name', 'வாடிக்கையாளர் பெயர்');
  String get partyReference => t('Party Reference', 'ஊர் / குறிப்பு');
  String addWorkTo(String name) => t('Add Work to $name', '$name - வேலை சேர்');
  String get addWorkBtn => t('+ Add Work', '+ வேலை சேர்');
  String get trailer => t('Trailer', 'டிரெய்லர்');
  String get selectWork => t('Select Work', 'வேலையை தேர்ந்தெடு');
  String get selectTimings => t('Select Timings', 'நேரம்');
  String get selectDate => t('Select Date', 'தேதி');
  String get purpose => t('Purpose', 'பயன்பாடு');
  String get noOfTrips => t('No. of Trips', 'நடை எண்ணிக்கை');
  String get pricePerTrip => t('Price per Trip', 'ஒரு நடை கட்டணம்');

  // Invoice, History, Tally
  String get invoiceTitle => t('Invoice', 'பில்');
  String get partyBill => t('Party Bill', 'வாடிக்கையாளர் பில்');
  String get partyBillSub => t('Generate bill for a party', 'வாடிக்கையாளருக்கு பில் உருவாக்கு');
  String get historyReport => t('History Report', 'பில் வரலாறு');
  String get historyReportSub => t('View past bills', 'பழைய பில்களை பார்');
  String get tallyTitle => t('Tally', 'டேலி (கணக்கு)');
  String get tallySub =>
      t('Select billed works & record payment', 'பில் செய்த கணக்குகளை சரிசெய்');
  String get selectWorkTitle => t('Select Work', 'வேலைகளை தேர்ந்தெடு');
  String get allWork => t('All Work', 'அனைத்து வேலை');
  String get customSelect => t('Custom Select', 'தேர்ந்தெடுத்து');
  String get generateBill => t('Generate Bill', 'பில் உருவாக்கு');
  String get discountAmount => t('Discount Amount (₹)', 'தள்ளுபடி (₹)');
  String get subtotal => t('Subtotal', 'கூட்டுத்தொகை');
  String get discount => t('Discount', 'தள்ளுபடி');
  String get grandTotal => t('Grand Total', 'மொத்த தொகை');
  String get print => t('Print', 'அச்சிடு');
  String get downloadPdf => t('Download PDF', 'PDF பதிவிறக்கு');
  String get sharePdf => t('Share PDF', 'PDF பகிர்');
  String get confirm => t('Confirm', 'உறுதிசெய்');

  // More & Settings
  String get moreTitle => t('More', 'மேலும்');
  String get paymentStatus => t('Payment Status', 'பணம் செலுத்திய நிலை');
  String get paymentStatusSub => t('Mark payment status for bills', 'பில்களின் பண நிலையை குறி');
  String get notifications => t('Notifications', 'அறிவிப்புகள்');
  String get notificationsSub => t('View latest updates', 'சமீபத்திய தகவல்கள்');
  String get aboutUs => t('About Us', 'எங்களை பற்றி');
  String get aboutUsSub => t('About Tractor Nanban', 'டிராக்டர் நண்பன் பற்றி');
  String get settingsTitle => t('Settings', 'அமைப்புகள்');
  String get settingsSub => t('App preferences', 'செயலி விருப்பங்கள்');
  String get backupRestore => t('Backup & Restore', 'காப்பு & மீட்டெடுப்பு');
  String get backupRestoreSub =>
      t('Export & import all data (.tnbackup)', 'தரவுகளை சேமி & மீட்டெடு (.tnbackup)');
  String get language => t('Language', 'மொழி');
  String get gpayUpiId => t('GPay / UPI ID', 'GPay / UPI ஐடி');

  // PDF Invoice Labels
  String get pdfInvoiceHeader => t('TRACTOR NANBAN', 'டிராக்டர் நண்பன்');
  String get pdfInvoiceSub =>
      t('Agricultural Work & Rental Invoice', 'விவசாய வேலை & வாடகை பில்');
  String get pdfInvoiceBadge => t('INVOICE', 'பில்');
  String get pdfBillTo => t('BILL TO', 'வாடிக்கையாளர்');
  String get pdfInvoiceDate => t('INVOICE DATE', 'பில் தேதி');
  String get pdfWorkName => t('Work Name', 'வேலை பெயர்');
  String get pdfDate => t('Date', 'தேதி');
  String get pdfTimeTrips => t('Time / Trips', 'நேரம் / நடை');
  String get pdfUnitRate => t('Unit Rate', 'கட்டணம்');
  String get pdfAmount => t('Amount', 'தொகை');
  String get pdfPaid => t('Paid', 'செலுத்தியது');
  String get pdfBalanceDue => t('Balance Due', 'நிலுவை');
  String get pdfScanToPay => t('SCAN QR TO PAY VIA GPAY / UPI', 'GPAY / UPI மூலம் பணம் செலுத்த ஸ்கேன் செய்யவும்');
}

