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
  String get upiId => t('UPI ID', 'UPI ஐடி');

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
  String get pdfScanToPay => t('SCAN QR TO PAY VIA UPI', 'UPI மூலம் பணம் செலுத்த ஸ்கேன் செய்யவும்');

  // Additional UI Sections (English default, Tamil when selected)
  String get close => t('Close', 'மூடு');
  String get cancel => t('Cancel', 'ரத்து');
  String get remove => t('Remove', 'நீக்கு');
  String get clear => t('Clear', 'அழி');
  String get markRead => t('Mark read', 'படித்ததாக குறி');

  // More & Profile
  String get profileTitle => t('Profile', 'சுயவிவரம்');
  String get profileSub => t('Name, company & photo for invoices', 'பில்களுக்கான பெயர், நிறுவனம் & படம்');
  String get changePhoto => t('Change Photo', 'படத்தை மாற்று');
  String get choosePhoto => t('Choose Photo', 'படம் தேர்ந்தெடு');
  String get yourNameOptional => t('Your Name (Optional)', 'உங்கள் பெயர் (விருப்பம்)');
  String get companyNameOptional => t('Company / Business Name (Optional)', 'நிறுவனம் / வணிகப் பெயர் (விருப்பம்)');
  String get saveProfile => t('Save Profile', 'சுயவிவரம் சேமி');
  String get invoicePdfHeaderOptions => t('Invoice PDF Header Options', 'பில் PDF தலைப்பு விருப்பங்கள்');
  String get showNameInPdf => t('Show Name in Invoice PDF', 'பில் PDF-இல் பெயரைக் காட்டு');
  String get showCompanyInPdf => t('Show Company Name in Invoice PDF', 'பில் PDF-இல் நிறுவனப் பெயரைக் காட்டு');
  String get showPhotoInPdf => t('Show Profile Photo in Invoice PDF', 'பில் PDF-இல் படத்தைக் காட்டு');
  String get noNotifications => t(
        'No notifications yet.\nActivity like invoices, payments & backups appear here.',
        'அறிவிப்புகள் இன்னும் இல்லை.\nபில்கள், பணம் & காப்பு தகவல்கள் இங்கே தோன்றும்.',
      );
  String get allParties => t('All Parties', 'அனைத்து வாடிக்கையாளர்கள்');
  String get selectParty => t('Select Party', 'வாடிக்கையாளரை தேர்ந்தெடு');
  String get noPartiesFound => t('No parties found.', 'வாடிக்கையாளர்கள் இல்லை.');
  String get aboutDescription => t(
        'Tractor Nanban is a complete offline-first agricultural work, billing, and financial management application designed for tractor owners.\n\n'
        '• Manage implements and hourly rates\n'
        '• Track customer (party) implement hours & trailer trips\n'
        '• Generate, print, download, and share PDF invoices\n'
        '• Reconcile billed work via Tally & manual Cash/UPI payments\n'
        '• Export & restore encrypted .tnbackup files across phones without internet',
        'டிராக்டர் நண்பன் என்பது டிராக்டர் உரிமையாளர்களுக்காக உருவாக்கப்பட்ட முழுமையான ஆஃப்லைன் விவசாய வேலை, பில்லிங் மற்றும் கணக்கு மேலாண்மை செயலியாகும்.\n\n'
        '• கருவிகள் மற்றும் மணி நேர கட்டணங்களை நிர்வகிக்கவும்\n'
        '• வாடிக்கையாளர் கருவி நேரம் & டிரெய்லர் நடைகளை பதிவு செய்யவும்\n'
        '• PDF பில்களை உருவாக்க, அச்சிட, பதிவிறக்க மற்றும் பகிரவும்\n'
        '• டேலி & ரொக்கம்/UPI பணம் மூலம் கணக்குகளை சரிசெய்யவும்\n'
        '• இணையம் இல்லாமல் .tnbackup கோப்புகளை சேமித்து மீட்டெடுக்கவும்',
      );

  // Settings
  String get preferences => t('Preferences', 'விருப்பங்கள்');
  String get currency => t('Currency', 'நாணயம்');
  String get dateFormatLabel => t('Date Format', 'தேதி வடிவம்');
  String get time24Hour => t('24-Hour Time Format', '24-மணி நேர வடிவம்');
  String get tapToSetUpi => t('Tap to set UPI ID for invoice QR', 'பில் QR-க்கு UPI ஐடி அமைக்க தட்டவும்');
  String get pdfRedirectUrl => t('PDF Link Redirect URL', 'PDF இணைப்பு URL');
  String get tapToSetRedirectUrl =>
      t('Tap to set redirect URL for PDF payment links', 'PDF பண இணைப்பிற்கான URL அமைக்க தட்டவும்');
  String get dataAndDatabase => t('Data & Database', 'தரவு & தரவுத்தளம்');
  String get backupRestoreShortSub => t('Export or import .tnbackup file', '.tnbackup கோப்பை சேமி அல்லது மீட்டெடு');
  String get databaseSummary => t('Database Summary', 'தரவுத்தள சுருக்கம்');
  String get applicationInfo => t('Application Info', 'செயலி தகவல்');
  String get clearAppData => t('Clear Application Data', 'செயலி தரவை அழி');
  String get resetAllData => t('Reset All Data', 'அனைத்து தரவையும் அழி');

  // Party Work & Invoices
  String get workHistory => t('Work History', 'வேலை வரலாறு');
  String get noWorkRecorded => t('No work recorded for this party yet.', 'இந்த வாடிக்கையாளருக்கு இன்னும் வேலை பதிவு இல்லை.');
  String get billed => t('Billed', 'பில் ஆனது');
  String get allParty => t('All Party', 'அனைத்து வாடிக்கையாளர்');
  String get invoiceReport => t('Invoice Report', 'பில் அறிக்கை');
  String get workReport => t('Work Report', 'வேலை அறிக்கை');
  String get selectDateRange => t('Select Date Range', 'தேதி வரம்பை தேர்ந்தெடு');
  String get noInvoicesFound => t('No invoices found for the selected period.', 'தேர்ந்தெடுத்த தேதியில் பில்கள் இல்லை.');
  String get noWorkEntriesFound => t('No work entries found for the selected period.', 'தேர்ந்தெடுத்த தேதியில் வேலைகள் இல்லை.');
  String get tallySelectPartySub => t(
        'Select a party to review billed works & confirm payments',
        'பில் செய்த வேலைகளை பார்வையிட & பணம் உறுதிசெய்ய வாடிக்கையாளரை தேர்ந்தெடு',
      );
  String get noPartiesAvailable => t('No parties available.', 'வாடிக்கையாளர்கள் இல்லை.');
  String get allTallied => t('All tallied', 'முழுவதும் சரி');
  String get billsDue => t('bills due', 'பில் நிலுவை');
  String get billDue => t('bill due', 'பில் நிலுவை');
  String get totalBilled => t('Total Billed', 'மொத்த பில்');
  String get balance => t('Balance', 'நிலுவை');
  String get recordPayment => t('Record Payment', 'பணம் பதிவு செய்');
}

