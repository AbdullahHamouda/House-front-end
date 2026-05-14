import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static final Map<String, Map<String, String>> _localizedValues = {
    'ar': {
      'appTitle': 'دلني',
      'home': 'الرئيسية',
      'favorites': 'المفضلة',
      'chats': 'المحادثات',
      'profile': 'الملف الشخصي',
      'notifications': 'الإشعارات',
      'search': 'بحث',
      'filter': 'فلتر',
      'addProperty': 'إضافة عقار',
      'location': 'الموقع',
      'area': 'المساحة',
      'pricePerNight': 'السعر/ليلة',
      'rating': 'التقييم',
      'noFavorites': 'لا توجد مفضلات',
      'noChats': 'لا توجد محادثات',
      'noNotifications': 'لا توجد إشعارات',
      'settings': 'الإعدادات',
      'theme': 'المظهر',
      'language': 'اللغة',
      'light': 'فاتح',
      'dark': 'داكن',
      'arabic': 'العربية',
      'english': 'English',
      // Edit Profile
      'editProfile': 'تعديل الملف الشخصي',
      'firstName': 'الاسم الأول',
      'lastName': 'اسم العائلة',
      'firstNameRequired': 'الاسم الأول مطلوب',
      'lastNameRequired': 'اسم العائلة مطلوب',
      'birthDate': 'تاريخ الميلاد',
      'selectDate': 'اختر التاريخ',
      'birthDateMustBeBeforeToday': 'يجب أن يكون تاريخ الميلاد قبل اليوم',
      'phone': 'رقم الهاتف',
      'phoneCannotBeEdited': 'لا يمكن تعديل رقم الهاتف بعد الموافقة',
      'idImage': 'صورة الهوية',
      'idImageCannotBeEdited': 'لا يمكن تعديل صورة الهوية بعد الموافقة',
      'changePassword': 'تغيير كلمة المرور',
      'changePasswordHint': 'اترك الحقول فارغة إذا كنت لا تريد تغيير كلمة المرور',
      'currentPassword': 'كلمة المرور الحالية',
      'currentPasswordRequired': 'كلمة المرور الحالية مطلوبة',
      'newPassword': 'كلمة المرور الجديدة',
      'newPasswordRequired': 'كلمة المرور الجديدة مطلوبة',
      'confirmPassword': 'تأكيد كلمة المرور',
      'confirmPasswordRequired': 'تأكيد كلمة المرور مطلوب',
      'passwordMinLength': 'كلمة المرور يجب أن تكون 8 أحرف على الأقل',
      'passwordsDoNotMatch': 'كلمات المرور غير متطابقة',
      'wrongCurrentPassword': 'كلمة المرور الحالية غير صحيحة',
      'save': 'حفظ',
      'profileUpdatedSuccess': 'تم تحديث الملف الشخصي بنجاح',
      'demoModeNotAvailable': 'وضع التجربة: تحديث الملف الشخصي غير متاح',
      'noChangesDetected': 'لم يتم اكتشاف أي تغييرات',
      // Apartment Details
      'features': 'المميزات',
      'owner': 'مالك العقار',
      'bookNow': 'احجز الآن',
      'rooms': 'غرف',
      'baths': 'حمام',
      'nights': 'ليلة',
      'nightsPlural': 'ليالي',
      // Booking Status
      'active': 'نشط',
      'cancelled': 'ملغي',
      'completed': 'مكتمل',
      'pending': 'قيد الانتظار',
      // Filter
      'governorate': 'المحافظة',
      'city': 'المدينة',
      'price': 'السعر (SYP)',
      'areaFilter': 'المساحة (م²)',
      'bathrooms': 'الحمامات',
      'min': 'الحد الأدنى',
      'max': 'الحد الأقصى',
      'apply': 'تطبيق',
      'reset': 'إعادة تعيين',
      // Buttons
      'cancel': 'إلغاء',
      'edit': 'تعديل',
      'refresh': 'تحديث',
      'logout': 'تسجيل الخروج',
      // My Bookings
      'currentBookings': 'الحجوزات الحالية',
      'pastBookings': 'الحجوزات السابقة',
      'noCurrentBookings': 'لا توجد حجوزات حالية',
      'noPastBookings': 'لا توجد حجوزات سابقة',
      'cancelBooking': 'إلغاء الحجز',
      'modifyBooking': 'تعديل الحجز',
      'cancelReason': 'سبب الإلغاء',
      'enterCancelReason': 'أدخل سبب الإلغاء',
      'pleaseProvideReason': 'يرجى تقديم سبب للإلغاء',
      'confirm': 'تأكيد',
      'rate': 'تقييم',
      'selectNewDates': 'اختر التواريخ الجديدة:',
      'apartmentBookings': 'حجوزات العقارات',
      'noBookingsFound': 'لا توجد حجوزات لهذا العقار',
    },
    'en': {
      'appTitle': 'Dellni',
      'home': 'Home',
      'favorites': 'Favorites',
      'chats': 'Chats',
      'profile': 'Profile',
      'notifications': 'Notifications',
      'search': 'Search',
      'filter': 'Filter',
      'addProperty': 'Add Property',
      'location': 'Location',
      'area': 'Area',
      'pricePerNight': 'Price/Night',
      'rating': 'Rating',
      'noFavorites': 'No favorites',
      'noChats': 'No chats',
      'noNotifications': 'No notifications',
      'settings': 'Settings',
      'theme': 'Theme',
      'language': 'Language',
      'light': 'Light',
      'dark': 'Dark',
      'arabic': 'العربية',
      'english': 'English',
      // Edit Profile
      'editProfile': 'Edit Profile',
      'firstName': 'First Name',
      'lastName': 'Last Name',
      'firstNameRequired': 'First name is required',
      'lastNameRequired': 'Last name is required',
      'birthDate': 'Birth Date',
      'selectDate': 'Select Date',
      'birthDateMustBeBeforeToday': 'Birth date must be before today',
      'phone': 'Phone',
      'phoneCannotBeEdited': 'Phone cannot be edited after approval',
      'idImage': 'ID Image',
      'idImageCannotBeEdited': 'ID image cannot be edited after approval',
      'changePassword': 'Change Password',
      'changePasswordHint': 'Leave fields empty if you do not want to change password',
      'currentPassword': 'Current Password',
      'currentPasswordRequired': 'Current password is required',
      'newPassword': 'New Password',
      'newPasswordRequired': 'New password is required',
      'confirmPassword': 'Confirm Password',
      'confirmPasswordRequired': 'Password confirmation is required',
      'passwordMinLength': 'Password must be at least 8 characters',
      'passwordsDoNotMatch': 'Passwords do not match',
      'wrongCurrentPassword': 'Wrong current password',
      'save': 'Save',
      'profileUpdatedSuccess': 'Profile updated successfully',
      'demoModeNotAvailable': 'Demo mode: Profile update not available',
      'noChangesDetected': 'No changes detected',
      // Apartment Details
      'features': 'Features',
      'owner': 'Property Owner',
      'bookNow': 'Book Now',
      'rooms': 'Rooms',
      'baths': 'Baths',
      'nights': 'Night',
      'nightsPlural': 'Nights',
      // Booking Status
      'active': 'Active',
      'cancelled': 'Cancelled',
      'completed': 'Completed',
      'pending': 'Pending',
      // Filter
      'governorate': 'Governorate',
      'city': 'City',
      'price': 'Price (SYP)',
      'areaFilter': 'Area (m²)',
      'bathrooms': 'Bathrooms',
      'min': 'Min',
      'max': 'Max',
      'apply': 'Apply',
      'reset': 'Reset',
      // Buttons
      'cancel': 'Cancel',
      'edit': 'Edit',
      'refresh': 'Refresh',
      'logout': 'Logout',
      // My Bookings
      'currentBookings': 'Current Bookings',
      'pastBookings': 'Past Bookings',
      'noCurrentBookings': 'No current bookings',
      'noPastBookings': 'No past bookings',
      'cancelBooking': 'Cancel Booking',
      'modifyBooking': 'Modify Booking',
      'cancelReason': 'Reason',
      'enterCancelReason': 'Enter cancellation reason',
      'pleaseProvideReason': 'Please provide a reason for cancellation:',
      'confirm': 'Confirm',
      'rate': 'Rate',
      'selectNewDates': 'Select new dates:',
      'apartmentBookings': 'Apartment Bookings',
      'noBookingsFound': 'No bookings found for this apartment',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }


  String get appTitle => translate('appTitle');
  String get home => translate('home');
  String get favorites => translate('favorites');
  String get chats => translate('chats');
  String get profile => translate('profile');
  String get notifications => translate('notifications');
  String get search => translate('search');
  String get filter => translate('filter');
  String get addProperty => translate('addProperty');
  String get location => translate('location');
  String get area => translate('area');
  String get pricePerNight => translate('pricePerNight');
  String get rating => translate('rating');
  String get noFavorites => translate('noFavorites');
  String get noChats => translate('noChats');
  String get noNotifications => translate('noNotifications');
  String get settings => translate('settings');
  String get theme => translate('theme');
  String get language => translate('language');
  String get light => translate('light');
  String get dark => translate('dark');
  String get arabic => translate('arabic');
  String get english => translate('english');
  
  // تعديل البروفايل
  String get editProfile => translate('editProfile');
  String get firstName => translate('firstName');
  String get lastName => translate('lastName');
  String get firstNameRequired => translate('firstNameRequired');
  String get lastNameRequired => translate('lastNameRequired');
  String get birthDate => translate('birthDate');
  String get selectDate => translate('selectDate');
  String get birthDateMustBeBeforeToday => translate('birthDateMustBeBeforeToday');
  String get phone => translate('phone');
  String get phoneCannotBeEdited => translate('phoneCannotBeEdited');
  String get idImage => translate('idImage');
  String get idImageCannotBeEdited => translate('idImageCannotBeEdited');
  String get changePassword => translate('changePassword');
  String get changePasswordHint => translate('changePasswordHint');
  String get currentPassword => translate('currentPassword');
  String get currentPasswordRequired => translate('currentPasswordRequired');
  String get newPassword => translate('newPassword');
  String get newPasswordRequired => translate('newPasswordRequired');
  String get confirmPassword => translate('confirmPassword');
  String get confirmPasswordRequired => translate('confirmPasswordRequired');
  String get passwordMinLength => translate('passwordMinLength');
  String get passwordsDoNotMatch => translate('passwordsDoNotMatch');
  String get passwordMismatch => translate('passwordsDoNotMatch'); // Alias
  String get wrongCurrentPassword => translate('wrongCurrentPassword');
  String get save => translate('save');
  String get profileUpdatedSuccess => translate('profileUpdatedSuccess');
  String get demoModeNotAvailable => translate('demoModeNotAvailable');
  String get noChangesDetected => translate('noChangesDetected');
  
  // aparments معلومات
  String get features => translate('features');
  String get owner => translate('owner');
  String get bookNow => translate('bookNow');
  String get rooms => translate('rooms');
  String get baths => translate('baths');
  String get nights => translate('nights');
  String get nightsPlural => translate('nightsPlural');
  
  // Booking Status
  String get active => translate('active');
  String get cancelled => translate('cancelled');
  String get completed => translate('completed');
  String get pending => translate('pending');
  
  // Filter
  String get governorate => translate('governorate');
  String get city => translate('city');
  String get price => translate('price');
  String get areaFilter => translate('areaFilter');
  String get bathrooms => translate('bathrooms');
  String get min => translate('min');
  String get max => translate('max');
  String get apply => translate('apply');
  String get reset => translate('reset');
  
  // Buttons
  String get cancel => translate('cancel');
  String get edit => translate('edit');
  String get refresh => translate('refresh');
  String get logout => translate('logout');
  
  // My Bookings
  String get currentBookings => translate('currentBookings');
  String get pastBookings => translate('pastBookings');
  String get noCurrentBookings => translate('noCurrentBookings');
  String get noPastBookings => translate('noPastBookings');
  String get cancelBooking => translate('cancelBooking');
  String get modifyBooking => translate('modifyBooking');
  String get cancelReason => translate('cancelReason');
  String get enterCancelReason => translate('enterCancelReason');
  String get pleaseProvideReason => translate('pleaseProvideReason');
  String get confirm => translate('confirm');
  String get rate => translate('rate');
  String get selectNewDates => translate('selectNewDates');
  String get apartmentBookings => translate('apartmentBookings');
  String get noBookingsFound => translate('noBookingsFound');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

