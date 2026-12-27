import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('ar'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get isArabic => locale.languageCode == 'ar';

  static final Map<String, Map<String, String>> _localizedValues = {
    'ar': {
      // General & Currency
      'currency': 'DH',
      'appName': 'DOKANI | دكاني',
      'defaultShopName': 'متجري',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'confirm': 'تأكيد',
      'delete': 'حذف',
      'edit': 'تعديل',
      'clear': 'تفريغ',
      'required': 'هذا الحقل مطلوب',
      'success': 'تم بنجاح',
      'error': 'حدث خطأ',
      'maxCharsHint': 'الحد الأقصى 60 حرفاً',

      // Validation
      'priceRequired': 'يرجى إدخال السعر',
      'priceInvalid': 'يرجى إدخال رقم صحيح',
      'priceNegative': 'لا يمكن أن يكون السعر سالباً',
      'stockInvalid': 'يرجى إدخال كمية صحيحة (0 أو أكثر)',

      // Home & Billing
      'scannedItems': 'المنتجات الممسوحة',
      'itemsTotal': 'منتجات إجمالاً',
      'totalPrice': 'المجموع الإجمالي',
      'reviewOrder': 'مراجعة الطلب والفاتورة',
      'emptyCartTitle': 'السلة فارغة',
      'emptyCartSubtitle':
          'ستظهر المنتجات الممسوحة هنا فور توجيه الكاميرا إلى الباركود.',
      'cameraOffTitle': 'الكاميرا متوقفة',
      'cameraOffSubtitle': 'قم بتشغيل الكاميرا لمسح باركود المنتجات تلقائياً.',
      'turnOnCamera': 'تشغيل الكاميرا',
      'alignBarcode': 'وجّه الباركود داخل الإطار',
      'clearCartTitle': 'تفريغ السلة',
      'clearCartMessage': 'هل أنت متأكد من حذف جميع المنتجات من السلة؟',

      // Manual Barcode Input & Product Search
      'manualBarcodeInput': 'إدخال الباركود يدوياً',
      'enterBarcodeHint': 'أدخل رقم أو كود الباركود',
      'addToCart': 'إضافة إلى السلة',
      'barcodeNotFound': 'المنتج غير موجود بهذا الباركود',
      'barcodeEmptyError': 'يرجى كتابة رقم الباركود',
      'manualBarcodeSubtitle':
          'أدخل رقم الباركود مباشرة في حال تعذر استخدام الكاميرا',
      'searchProduct': 'البحث عن منتج بالاسم',
      'searchProductHint': 'ابحث باسم المنتج أو الباركود...',
      'productAddedToCart': 'تمت إضافة المنتج إلى السلة بنجاح',
      'close': 'إغلاق',

      // Checkout Page
      'checkout': 'إتمام الفاتورة',
      'productName': 'اسم المنتج',
      'price': 'السعر',
      'total': 'المجموع',
      'grandTotal': 'المبلغ الإجمالي',
      'printReceipt': 'طباعة الفاتورة',
      'confirmSaleOnly': 'تأكيد البيع فقط',
      'confirmAndPrint': 'تأكيد وطباعة الفاتورة',
      'saleSuccess': 'تم تأكيد البيع وخصم المخزون بنجاح!',
      'saleFailed': 'حدث خطأ أثناء حفظ عملية البيع',
      'printFailedStockSaved': 'تم حفظ البيع وخصم المخزون (تعذرت الطباعة)',
      'printedSuccess': 'تمت الطباعة بنجاح',
      'shopDetailsNotLoaded': 'بيانات المتجر غير محملة',
      'toggleFlash': 'إضاءة الفلاش',
      'flashOn': 'تشغيل الفلاش',
      'flashOff': 'إيقاف الفلاش',

      // Product Management
      'productManagement': 'إدارة المنتجات',
      'searchBarcodeHint': 'ابحث بالاسم أو الباركود...',
      'tapToScan': 'انقر على الأيقونة لفتح الكاميرا ومسح الباركود',
      'noProducts': 'لا توجد منتجات مسجلة. اضغط + لإضافة منتج جديد!',
      'noMatchSearch': 'لا توجد نتائج مطابقة لبحثك.',
      'addProduct': 'إضافة منتج جديد',
      'editProduct': 'تعديل المنتج',
      'barcodeLabel': 'رمز الباركود',
      'productNameLabel': 'اسم المنتج',
      'productNameHint': 'مثال: حليب ممتاز 1 لتر',
      'priceLabel': 'سعر البيع (DH)',
      'stockLabel': 'الكمية في المخزون',
      'stockHint': 'مثال: 50',
      'inStock': 'في المخزون',
      'outOfStock': 'نفد المخزون',
      'lowStock': 'مخزون منخفض',
      'stockWarning': 'تحذير: الكمية المتبقية أقل من المطلوب!',
      'outOfStockWarning': 'تنبيه: هذا المنتج نفد من المخزون!',
      'saveChanges': 'حفظ التعديلات',
      'deleteConfirmTitle': 'حذف المنتج',
      'deleteConfirmMessage': 'هل أنت متأكد من رغبتك في حذف هذا المنتج؟',
      'barcodeAlreadyExists': 'يوجد منتج مسجل مسبقاً بهذا الباركود!',
      'productAdded': 'تمت إضافة المنتج بنجاح',
      'productUpdated': 'تم تحديث المنتج بنجاح',
      'productDeleted': 'تم حذف المنتج بنجاح',

      // Settings Page
      'settings': 'الإعدادات',
      'profile': 'الملف الشخصي',
      'management': 'إدارة المتجر',
      'productsMenu': 'المنتجات والمخزون',
      'productsMenuSub': 'إدارة الأسعار والباركود للمنتجات',
      'shopDetailsMenu': 'بيانات المحل والفاتورة',
      'shopDetailsMenuSub': 'تعديل اسم المحل، العنوان، والهاتف',
      'preferences': 'التفضيلات والمظهر',
      'language': 'لغة التطبيق',
      'languageSub': 'اختر لغة واجهة التطبيق',
      'arabic': 'العربية',
      'french': 'الفرنسية (Français)',
      'themeColor': 'لون التطبيق الأساسي',
      'themeColorSub': 'تخصيص اللون الرئيسي لواجهة التطبيق',
      'hardware': 'الأجهزة والطابعات',
      'printerDevice': 'طابعة الفواتير (بلوتوث)',
      'noPrinterConnected': 'لا توجد طابعة متصلة',
      'printerConnected': 'الطابعة متصلة',
      'printerSavedOffline': 'محفوظة (غير متصلة حالياً)',
      'connected': 'متصل',
      'connecting': 'جارٍ الاتصال...',
      'selectPrinter': 'اختيار الطابعة',
      'pairedDevices': 'الأجهزة المقترنة بالبلوتوث',
      'noPairedDevices':
          'لا توجد أجهزة مقترنة. قم بالاقتران بالطابعة أولاً من إعدادات البلوتوث.',
      'bluetoothPermissionDenied':
          'تم رفض إذن البلوتوث. يرجى تفعيله من إعدادات الهاتف.',
      'printerConnectionFailed':
          'تعذر الاتصال بالطابعة. تأكد من تشغيلها وقربها.',
      'printerDisconnected': 'تم فصل الطابعة',
      'connect': 'اتصال',
      'disconnect': 'فصل',
      'testPrint': 'طباعة تجريبية',
      'testPrintSuccess': 'تم إرسال الطباعة التجريبية',
      'testPrintFailed': 'تعذرت الطباعة التجريبية. تأكد من اتصال الطابعة.',
      'paperWidth': 'مقاس ورق الطابعة',
      'paperWidthSub': 'اختر عرض ورق الطابعة الحرارية',
      'bluetoothHint':
          'لربط طابعة جديدة، اضغط على زر الترس للاقتران بها من إعدادات البلوتوث، ثم اضغط على الطابعة لاختيارها.',

      // Receipt Printing
      'receiptItem': 'المنتج',
      'receiptQty': 'الكمية',
      'receiptPrice': 'السعر',
      'receiptTotal': 'المجموع',
      'receiptGrandTotal': 'المجموع الإجمالي',
      'receiptTestTitle': 'اختبار الطابعة الحرارية',
      'receiptTestOk': 'الطابعة متصلة وجاهزة للعمل!',

      // Shop Details Page
      'shopDetails': 'بيانات المحل',
      'generalInfo': 'المعلومات العامة',
      'shopInfoSub': 'هذه البيانات ستظهر في أعلى وأسفل الفاتورة المطبوعة.',
      'shopNameLabel': 'اسم المحل / المتجر',
      'shopNameHint': 'مثال: متجر السلام للمواد الغذائية',
      'addressLine1Label': 'العنوان - السطر 1',
      'addressLine1Hint': 'مثال: شارع الحسن الثاني، رقم 45',
      'addressLine2Label': 'العنوان - السطر 2 (اختياري)',
      'addressLine2Hint': 'مثال: الدار البيضاء',
      'phoneLabel': 'رقم الهاتف',
      'phoneHint': '0612345678',
      'receiptFooterLabel': 'رسالة أسفل الفاتورة',
      'receiptFooterHint': 'شكراً لزيارتكم! نتشرف بخدمتكم دائماً.',
      'shopSavedSuccess': 'تم حفظ بيانات المحل بنجاح!',

      // Units, Weight & Quick Sales
      'unitTypeLabel': 'طريقة البيع (الوحدة)',
      'unitPiece': 'قطعة',
      'unitKg': 'كغ',
      'barcodeOptionalLabel': 'رمز الباركود (اختياري)',
      'barcodeOptionalHint': 'اتركه فارغاً للمنتجات بدون باركود (الطحين، الخبز...)',
      'pricePerKgLabel': 'سعر البيع للكيلو (DH/kg)',
      'costPriceLabel': 'سعر الشراء (اختياري لحساب الربح)',
      'costPricePerKgLabel': 'سعر الشراء للكيلو (اختياري)',
      'stockKgHint': 'مثال: 25.5',
      'pinToQuickBar': 'تثبيت في شريط البيع السريع',
      'pinToQuickBarSub': 'يظهر كزر سريع في الشاشة الرئيسية للبيع بلمسة واحدة',
      'weightOrMoneyHint': 'أدخل الوزن بالكيلو أو المبلغ بالدرهم وسيُحسب الآخر تلقائياً',
      'weightLabel': 'الوزن',
      'byAmountLabel': 'بالمبلغ',
      'quickWeights': 'أوزان سريعة',
      'quickAmounts': 'مبالغ سريعة',
      'quickSale': 'بيع سريع',
      'quickSaleAmount': 'المبلغ (DH)',
      'quickSaleNoteLabel': 'وصف قصير (اختياري)',
      'quickSaleNoteHint': 'مثال: خبز، خضر، منتج متنوع...',
      'quickSaleDefaultLabel': 'بيع سريع',

      // Change Calculator
      'changeCalculator': 'حاسبة الصرف (الباقي)',
      'amountReceived': 'المبلغ المستلم',
      'exactAmount': 'المبلغ بالضبط',
      'changeToReturn': 'الباقي للزبون',
      'remainingAmount': 'المتبقي على الزبون',

      // Sales & Reports
      'salesReports': 'المبيعات والأرباح',
      'salesReportsSub': 'سجل الفواتير، المبيعات اليومية، وصافي الربح',
      'periodToday': 'اليوم',
      'periodWeek': 'آخر 7 أيام',
      'periodMonth': 'هذا الشهر',
      'periodAll': 'الكل',
      'totalSales': 'إجمالي المبيعات',
      'netProfit': 'صافي الربح',
      'invoicesCount': 'عدد الفواتير',
      'averageTicket': 'متوسط الفاتورة',
      'topProducts': 'الأكثر مبيعاً',
      'recentInvoices': 'سجل الفواتير',
      'noSalesInPeriod': 'لا توجد مبيعات مسجلة في هذه الفترة.',
      'invoice': 'فاتورة',
      'cancelled': 'ملغاة',
      'cancelInvoice': 'إلغاء الفاتورة واسترجاع المخزون',
      'cancelInvoiceTitle': 'إلغاء الفاتورة',
      'cancelInvoiceMessage':
          'هل تريد إلغاء هذه الفاتورة وإرجاع الكميات المباعة إلى المخزون؟',
      'saleCancelledSuccess': 'تم إلغاء الفاتورة واسترجاع المخزون بنجاح',
      'saleNotFound': 'لم يتم العثور على الفاتورة',
      'profitMargin': 'الربح',
      'vsPrevious': 'مقارنة بالسابق',
      'totalCostLabel': 'التكلفة الإجمالية',
      'unitsSoldLabel': 'الوحدات المباعة',
      'highestLowestLabel': 'أعلى / أدنى فاتورة',
      'hourlySalesChart': 'مبيعات وأرباح الساعات',
      'salesTrendChart': 'منحنى المبيعات والأرباح',
      'salesChartSub': 'اضغط على أي عمود لعرض التفاصيل الدقيقة',
      'peakHoursTitle': 'ساعات الذروة والنشاط',
      'peakHoursSub': 'أفضل أوقات البيع وتوزيع اليوم',
      'peakHourLabel': 'ساعة الذروة',
      'quietHourLabel': 'أهدأ ساعة',
      'slotMorning': 'الصباح',
      'slotAfternoon': 'بعد الزوال',
      'slotEvening': 'المساء',
      'profitAndStockHealth': 'الهامش وصحة المخزون',
      'profitAndStockHealthSub': 'نسبة صافي الربح وقيمة البضاعة في المحل',
      'inventoryRetailValue': 'قيمة المخزون (سعر البيع)',
      'inventoryCostValue': 'رأس مال المخزون (الشراء)',
      'productPerformance': 'تحليل أداء المنتجات',
      'productPerformanceSub': 'الأكثر مبيعاً والأكثر ربحاً والسلع الراكدة',
      'mostProfitable': 'الأكثر ربحاً',
      'slowMovers': 'الأقل مبيعاً',
      'zeroSales': 'لم يُبع في هذه الفترة',
      'filterActive': 'ناجحة',
      'discount': 'تخفيض',
      'discountLabel': 'تخفيض (Remise)',
      'subtotal': 'المجموع الفرعي',
      'removeDiscount': 'إزالة التخفيض',
      'autoTopSellerHint': 'الأكثر مبيعاً',
    },
    'fr': {
      // General & Currency
      'currency': 'DH',
      'appName': 'DOKANI',
      'defaultShopName': 'Mon Magasin',
      'save': 'Enregistrer',
      'cancel': 'Annuler',
      'confirm': 'Confirmer',
      'delete': 'Supprimer',
      'edit': 'Modifier',
      'clear': 'Vider',
      'required': 'Ce champ est requis',
      'success': 'Succès',
      'error': 'Erreur',
      'maxCharsHint': 'Max 60 caractères',

      // Validation
      'priceRequired': 'Veuillez saisir un prix',
      'priceInvalid': 'Veuillez saisir un nombre valide',
      'priceNegative': 'Le prix ne peut pas être négatif',
      'stockInvalid': 'Veuillez saisir une quantité valide (0 ou plus)',

      // Home & Billing
      'scannedItems': 'Articles scannés',
      'itemsTotal': 'articles au total',
      'totalPrice': 'TOTAL',
      'reviewOrder': 'Finaliser la commande',
      'emptyCartTitle': 'Le panier est vide',
      'emptyCartSubtitle':
          'Les articles scannés apparaîtront ici dès que vous scannerez le code-barres.',
      'cameraOffTitle': 'Caméra désactivée',
      'cameraOffSubtitle':
          'Activez la caméra pour scanner automatiquement les articles.',
      'turnOnCamera': 'Activer la caméra',
      'alignBarcode': 'Alignez le code-barres dans le cadre',
      'clearCartTitle': 'Vider le panier',
      'clearCartMessage':
          'Voulez-vous vraiment supprimer tous les articles du panier ?',

      // Manual Barcode Input & Product Search
      'manualBarcodeInput': 'Saisie manuelle du code-barres',
      'enterBarcodeHint': 'Entrez le numéro du code-barres',
      'addToCart': 'Ajouter au panier',
      'barcodeNotFound': 'Produit introuvable pour ce code-barres',
      'barcodeEmptyError': 'Veuillez saisir le code-barres',
      'manualBarcodeSubtitle':
          'Saisissez le code-barres manuellement si la caméra ne fonctionne pas',
      'searchProduct': 'Rechercher un produit',
      'searchProductHint': 'Rechercher par nom ou code-barres...',
      'productAddedToCart': 'Produit ajouté au panier avec succès',
      'close': 'Fermer',

      // Checkout Page
      'checkout': 'Caisse & Facture',
      'productName': 'Nom du produit',
      'price': 'Prix',
      'total': 'Total',
      'grandTotal': 'TOTAL GÉNÉRAL',
      'printReceipt': 'Imprimer le ticket',
      'confirmSaleOnly': 'Confirmer la vente seule',
      'confirmAndPrint': 'Confirmer et imprimer',
      'saleSuccess': 'Vente confirmée et stock mis à jour !',
      'saleFailed': 'Erreur lors de l\'enregistrement de la vente',
      'printFailedStockSaved': 'Vente enregistrée (impression échouée)',
      'printedSuccess': 'Ticket imprimé avec succès',
      'shopDetailsNotLoaded': 'Détails du magasin non chargés',
      'toggleFlash': 'Lampe flash',
      'flashOn': 'Activer le flash',
      'flashOff': 'Désactiver le flash',

      // Product Management
      'productManagement': 'Gestion des produits',
      'searchBarcodeHint': 'Rechercher par nom ou code-barres...',
      'tapToScan': 'Appuyez pour ouvrir la caméra et scanner',
      'noProducts': 'Aucun produit enregistré. Appuyez sur + pour ajouter !',
      'noMatchSearch': 'Aucun produit ne correspond à votre recherche.',
      'addProduct': 'Ajouter un produit',
      'editProduct': 'Modifier le produit',
      'barcodeLabel': 'Code-barres',
      'productNameLabel': 'Nom du produit',
      'productNameHint': 'ex: Lait UHT 1L',
      'priceLabel': 'Prix de vente (DH)',
      'stockLabel': 'Quantité en stock',
      'stockHint': 'ex: 50',
      'inStock': 'En stock',
      'outOfStock': 'Rupture de stock',
      'lowStock': 'Stock faible',
      'stockWarning': 'Attention : quantité insuffisante en stock !',
      'outOfStockWarning': 'Attention : ce produit est en rupture de stock !',
      'saveChanges': 'Enregistrer les modifications',
      'deleteConfirmTitle': 'Supprimer le produit',
      'deleteConfirmMessage':
          'Êtes-vous sûr de vouloir supprimer ce produit ?',
      'barcodeAlreadyExists': 'Un produit avec ce code-barres existe déjà !',
      'productAdded': 'Produit ajouté avec succès',
      'productUpdated': 'Produit mis à jour avec succès',
      'productDeleted': 'Produit supprimé avec succès',

      // Settings Page
      'settings': 'Paramètres',
      'profile': 'Profil',
      'management': 'Gestion',
      'productsMenu': 'Produits & Stock',
      'productsMenuSub': 'Gérer les prix et les codes-barres',
      'shopDetailsMenu': 'Informations du magasin',
      'shopDetailsMenuSub': 'Modifier le nom, adresse et téléphone',
      'preferences': 'Préférences & Apparence',
      'language': 'Langue de l\'application',
      'languageSub': 'Sélectionnez la langue de l\'interface',
      'arabic': 'Arabe (العربية)',
      'french': 'Français',
      'themeColor': 'Couleur principale',
      'themeColorSub': 'Personnaliser la couleur du thème',
      'hardware': 'Matériel & Imprimante',
      'printerDevice': 'Imprimante thermique',
      'noPrinterConnected': 'Aucune imprimante connectée',
      'printerConnected': 'Imprimante connectée',
      'printerSavedOffline': 'Enregistrée (hors ligne)',
      'connected': 'CONNECTÉ',
      'connecting': 'Connexion en cours...',
      'selectPrinter': 'Sélectionner une imprimante',
      'pairedDevices': 'Appareils Bluetooth associés',
      'noPairedDevices':
          'Aucun appareil associé. Associez d\'abord l\'imprimante dans les paramètres Bluetooth.',
      'bluetoothPermissionDenied':
          'Permission Bluetooth refusée. Veuillez l\'activer dans les paramètres.',
      'printerConnectionFailed':
          'Impossible de se connecter à l\'imprimante. Vérifiez qu\'elle est allumée.',
      'printerDisconnected': 'Imprimante déconnectée',
      'connect': 'Connecter',
      'disconnect': 'Déconnecter',
      'testPrint': 'Test d\'impression',
      'testPrintSuccess': 'Test d\'impression envoyé',
      'testPrintFailed':
          'Échec du test d\'impression. Vérifiez la connexion.',
      'paperWidth': 'Largeur du papier',
      'paperWidthSub': 'Choisissez le format du rouleau thermique',
      'bluetoothHint':
          'Pour associer une imprimante, appuyez sur l\'icône engrenage (Bluetooth), puis appuyez ici pour la sélectionner.',

      // Receipt Printing
      'receiptItem': 'Article',
      'receiptQty': 'Qté',
      'receiptPrice': 'Prix',
      'receiptTotal': 'Total',
      'receiptGrandTotal': 'TOTAL GÉNÉRAL',
      'receiptTestTitle': 'TEST IMPRIMANTE THERMIQUE',
      'receiptTestOk': 'Imprimante connectée et prête !',

      // Shop Details Page
      'shopDetails': 'Détails du magasin',
      'generalInfo': 'Informations générales',
      'shopInfoSub':
          'Ces détails apparaîtront sur vos tickets imprimés.',
      'shopNameLabel': 'Nom du magasin',
      'shopNameHint': 'ex: Supérette Centrale',
      'addressLine1Label': 'Adresse - Ligne 1',
      'addressLine1Hint': 'ex: Boulevard Mohammed V',
      'addressLine2Label': 'Adresse - Ligne 2 (Optionnel)',
      'addressLine2Hint': 'ex: Casablanca',
      'phoneLabel': 'Numéro de téléphone',
      'phoneHint': '0612345678',
      'receiptFooterLabel': 'Message de bas de ticket',
      'receiptFooterHint': 'Merci de votre visite et à bientôt !',
      'shopSavedSuccess': 'Informations du magasin enregistrées !',

      // Units, Weight & Quick Sales
      'unitTypeLabel': 'Mode de vente (Unité)',
      'unitPiece': 'Pièce',
      'unitKg': 'kg',
      'barcodeOptionalLabel': 'Code-barres (optionnel)',
      'barcodeOptionalHint': 'Laissez vide pour les produits en vrac (farine, pain...)',
      'pricePerKgLabel': 'Prix de vente au kg (DH/kg)',
      'costPriceLabel': 'Prix d\'achat (optionnel pour bénéfice)',
      'costPricePerKgLabel': 'Prix d\'achat au kg (optionnel)',
      'stockKgHint': 'ex: 25.5',
      'pinToQuickBar': 'Épingler en vente rapide',
      'pinToQuickBarSub': 'Apparaît en raccourci sur l\'écran de caisse',
      'weightOrMoneyHint': 'Saisissez le poids en kg ou le montant en DH',
      'weightLabel': 'Poids',
      'byAmountLabel': 'Par montant',
      'quickWeights': 'Poids rapides',
      'quickAmounts': 'Montants rapides',
      'quickSale': 'Vente rapide',
      'quickSaleAmount': 'Montant (DH)',
      'quickSaleNoteLabel': 'Libellé (optionnel)',
      'quickSaleNoteHint': 'ex: Pain, divers...',
      'quickSaleDefaultLabel': 'Vente rapide',

      // Change Calculator
      'changeCalculator': 'Calculateur de monnaie',
      'amountReceived': 'Montant reçu',
      'exactAmount': 'Montant exact',
      'changeToReturn': 'Monnaie à rendre',
      'remainingAmount': 'Reste à payer',

      // Sales & Reports
      'salesReports': 'Ventes & Bénéfices',
      'salesReportsSub': 'Historique des tickets, chiffre d\'affaires et profit',
      'periodToday': 'Aujourd\'hui',
      'periodWeek': '7 jours',
      'periodMonth': 'Ce mois',
      'periodAll': 'Tout',
      'totalSales': 'Chiffre d\'affaires',
      'netProfit': 'Bénéfice net',
      'invoicesCount': 'Tickets',
      'averageTicket': 'Panier moyen',
      'topProducts': 'Meilleures ventes',
      'recentInvoices': 'Historique des tickets',
      'noSalesInPeriod': 'Aucune vente enregistrée sur cette période.',
      'invoice': 'Ticket',
      'cancelled': 'Annulé',
      'cancelInvoice': 'Annuler le ticket et restaurer le stock',
      'cancelInvoiceTitle': 'Annuler le ticket',
      'cancelInvoiceMessage':
          'Voulez-vous annuler ce ticket et remettre les quantités en stock ?',
      'saleCancelledSuccess': 'Ticket annulé et stock restauré avec succès',
      'saleNotFound': 'Ticket introuvable',
      'profitMargin': 'Marge',
      'vsPrevious': 'vs précédent',
      'totalCostLabel': 'Coût total',
      'unitsSoldLabel': 'Unités vendues',
      'highestLowestLabel': 'Max / Min ticket',
      'hourlySalesChart': 'Ventes par heure',
      'salesTrendChart': 'Courbe des ventes & profits',
      'salesChartSub': 'Appuyez sur une barre pour voir le détail',
      'peakHoursTitle': 'Heures de pointe & activité',
      'peakHoursSub': 'Meilleurs créneaux et répartition de la journée',
      'peakHourLabel': 'Heure de pointe',
      'quietHourLabel': 'Heure calme',
      'slotMorning': 'Matin',
      'slotAfternoon': 'Après-midi',
      'slotEvening': 'Soir',
      'profitAndStockHealth': 'Marge & Santé du stock',
      'profitAndStockHealthSub': 'Taux de bénéfice et valeur du stock',
      'inventoryRetailValue': 'Valeur stock (vente)',
      'inventoryCostValue': 'Capital stock (achat)',
      'productPerformance': 'Performance des produits',
      'productPerformanceSub': 'Top ventes, plus rentables et faibles rotations',
      'mostProfitable': 'Plus rentables',
      'slowMovers': 'Moins vendus',
      'zeroSales': 'Aucune vente',
      'filterActive': 'Valides',
      'discount': 'Remise',
      'discountLabel': 'Remise / Réduction',
      'subtotal': 'Sous-total',
      'removeDiscount': 'Supprimer la remise',
      'autoTopSellerHint': 'Top ventes',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['ar']?[key] ??
        key;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'fr'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get loc => AppLocalizations.of(this);
  String tr(String key) => AppLocalizations.of(this).translate(key);
}
