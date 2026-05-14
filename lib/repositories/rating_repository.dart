import '../models/rating.dart';
import 'rating_api_repository.dart';

class RatingRepository {
  final RatingApiRepository _apiRepository = RatingApiRepository();

  Future<List<Rating>> getRatingsForApartment(String apartmentId) async {
    return await _apiRepository.getRatingsForApartment(apartmentId);
  }

  Future<Rating?> getRatingForBooking(String bookingId) async {
    return await _apiRepository.getRatingForBooking(bookingId);
  }

  Future<bool> hasRatedBooking(String bookingId) async {
    return await _apiRepository.hasRatedBooking(bookingId);
  }

  Future<Rating> createRating({
    required String apartmentId,
    required int rating,
    String? comment,
  }) async {
    // Backend POST /api/review/create requires: apartment_id, rating, comment (optional)
    return await _apiRepository.createRating(
      apartmentId: apartmentId,
      rating: rating,
      comment: comment,
    );
  }

  Future<double> getAverageRating(String apartmentId) async {
    return await _apiRepository.getAverageRating(apartmentId);
  }
}

