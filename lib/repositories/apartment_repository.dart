import 'dart:io';
import '../models/apartment.dart';
import 'apartment_api_repository.dart';

class ApartmentRepository {
  final ApartmentApiRepository _apiRepository = ApartmentApiRepository();

  Future<List<Apartment>> getApartments({
    String? searchQuery,
    String? governorate,
    String? city,
    double? minPrice,
    double? maxPrice,
    int? minRooms,
    int? maxRooms,
    double? minArea,
    double? maxArea,
    int? minBathrooms,
    int? maxBathrooms,
    List<String>? features,
    String? sortBy,
  }) async {
    return await _apiRepository.getApartments(
      searchQuery: searchQuery,
      governorate: governorate,
      city: city,
      minPrice: minPrice,
      maxPrice: maxPrice,
      minRooms: minRooms,
      maxRooms: maxRooms,
      minArea: minArea,
      maxArea: maxArea,
      minBathrooms: minBathrooms,
      maxBathrooms: maxBathrooms,
      features: features,
      sortBy: sortBy,
    );
  }

  Future<Apartment?> getApartmentById(String id) async {
    return await _apiRepository.getApartmentById(id);
  }

  Future<bool> isFavorite(String apartmentId) async {
    return await _apiRepository.isFavorite(apartmentId);
  }

  Future<void> toggleFavorite(String apartmentId) async {
    await _apiRepository.toggleFavorite(apartmentId);
  }

  Future<List<Apartment>> getFavorites() async {
    return await _apiRepository.getFavorites();
  }

  Future<List<Apartment>> getTopRatedApartments() async {
    return await _apiRepository.getTopRatedApartments();
  }

  // Owner methods
  Future<List<Apartment>> getMyProperties() async {
    return await _apiRepository.getMyProperties();
  }

  Future<Apartment> createApartment({
    required Apartment apartment,
    List<File>? images,
    String status = 'active',
    String? description,
  }) async {
    return await _apiRepository.createApartment(
      title: apartment.title,
      governorate: apartment.governorate,
      city: apartment.city,
      addressDetails: apartment.addressDetails,
      area: apartment.area,
      rooms: apartment.rooms,
      baths: apartment.baths,
      pricePerNight: apartment.pricePerNight,
      description: description,
      features: apartment.features,
      images: images,
      status: status,
    );
  }

  Future<Apartment> updateApartment({required Apartment apartment}) async {
    return await _apiRepository.updateApartment(
      apartmentId: apartment.id,
      title: apartment.title,
      governorate: apartment.governorate,
      city: apartment.city,
      addressDetails: apartment.addressDetails,
      area: apartment.area,
      rooms: apartment.rooms,
      baths: apartment.baths,
      pricePerNight: apartment.pricePerNight,
      description: null, // Not used in current implementation
      features: apartment.features,
      images: null, // Images wo uld need to be passed separately if needed
    );
  }

  Future<void> deleteApartment(String apartmentId) async {
    await _apiRepository.deleteApartment(apartmentId);
  }
}
