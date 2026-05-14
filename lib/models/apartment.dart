class Apartment {
  final String id;
  final String title;
  final String location;
  final String governorate;
  final String city;
  final String? addressDetails;
  final double area;
  final int rooms;
  final int baths;
  final double pricePerNight;
  final double rating;
  final int reviewCount;
  final String imageUrl;
  final List<String> images;
  final List<String> features;
  final String ownerId;
  final String ownerName;
  final String? ownerImageUrl; // Owner profile image URL (if available from backend)
  final bool isFavorite;

  List<String> get imageUrls {
    // images list already contains all apartment images in order (houseimage, firstroomimage, etc.)
    // imageUrl is the primary image (houseimage) which is already in images list
    // Return only unique non-empty URLs from images list to avoid duplication
    final Set<String> uniqueUrls = {};
    for (final url in images) {
      if (url.isNotEmpty) {
        uniqueUrls.add(url);
      }
    }
    // If images list is empty but imageUrl exists, use it as fallback
    if (uniqueUrls.isEmpty && imageUrl.isNotEmpty) {
      uniqueUrls.add(imageUrl);
    }
    return uniqueUrls.toList();
  }

  Apartment({
    required this.id,
    required this.title,
    required this.location,
    this.governorate = '',
    this.city = '',
    this.addressDetails,
    required this.area,
    this.rooms = 1,
    this.baths = 1,
    required this.pricePerNight,
    required this.rating,
    required this.reviewCount,
    required this.imageUrl,
    this.images = const [],
    this.features = const [],
    this.ownerId = 'owner1',
    this.ownerName = 'Owner Name',
    this.ownerImageUrl,
    this.isFavorite = false,
  });

  // معلومات وهمية
  static List<Apartment> getMockApartments() {
    return [
      Apartment(
        id: '1',
        title: 'شقة فاخرة في دمشق',
        location: 'دمشق، المزة',
        governorate: 'دمشق',
        city: 'المزة',
        addressDetails: 'شارع الرئيسي، بناية رقم 5',
        area: 120.0,
        rooms: 3,
        baths: 2,
        pricePerNight: 25000.0,
        rating: 4.5,
        reviewCount: 23,
        imageUrl: '',
        images: ['', '', ''],
        features: ['wifi', 'parking', 'ac', 'heating'],
        ownerId: 'owner1',
        ownerName: 'أحمد محمد',
      ),
      Apartment(
        id: '2',
        title: 'استوديو حديث',
        location: 'حلب، الشهباء',
        governorate: 'حلب',
        city: 'الشهباء',
        area: 45.0,
        rooms: 1,
        baths: 1,
        pricePerNight: 15000.0,
        rating: 4.2,
        reviewCount: 15,
        imageUrl: '',
        images: ['', ''],
        features: ['wifi', 'ac'],
        ownerId: 'owner2',
        ownerName: 'فاطمة علي',
      ),
      Apartment(
        id: '3',
        title: 'شقة عائلية واسعة',
        location: 'اللاذقية، الكورنيش',
        governorate: 'اللاذقية',
        city: 'الكورنيش',
        addressDetails: 'على البحر مباشرة',
        area: 180.0,
        rooms: 4,
        baths: 3,
        pricePerNight: 35000.0,
        rating: 4.8,
        reviewCount: 42,
        imageUrl: '',
        images: ['', '', '', ''],
        features: ['wifi', 'parking', 'ac', 'heating', 'balcony'],
        ownerId: 'owner3',
        ownerName: 'خالد حسن',
      ),
      Apartment(
        id: '4',
        title: 'شقة مريحة',
        location: 'طرطوس، وسط المدينة',
        governorate: 'طرطوس',
        city: 'وسط المدينة',
        area: 90.0,
        rooms: 2,
        baths: 1,
        pricePerNight: 18000.0,
        rating: 4.0,
        reviewCount: 8,
        imageUrl: '',
        images: ['', ''],
        features: ['wifi', 'parking'],
        ownerId: 'owner4',
        ownerName: 'سارة أحمد',
      ),
      Apartment(
        id: '5',
        title: 'استوديو أنيق',
        location: 'حمص، باب السباع',
        governorate: 'حمص',
        city: 'باب السباع',
        area: 50.0,
        rooms: 1,
        baths: 1,
        pricePerNight: 12000.0,
        rating: 4.3,
        reviewCount: 19,
        imageUrl: '',
        images: ['', ''],
        features: ['wifi', 'ac'],
        ownerId: 'owner5',
        ownerName: 'محمد خالد',
      ),
      Apartment(
        id: '6',
        title: 'شقة بحديقة',
        location: 'دمشق، كفرسوسة',
        governorate: 'دمشق',
        city: 'كفرسوسة',
        addressDetails: 'طابق أرضي مع حديقة',
        area: 150.0,
        rooms: 3,
        baths: 2,
        pricePerNight: 30000.0,
        rating: 4.7,
        reviewCount: 31,
        imageUrl: '',
        images: ['', '', ''],
        features: ['wifi', 'parking', 'ac', 'garden'],
        ownerId: 'owner6',
        ownerName: 'ليلى محمود',
      ),
    ];
  }
}

