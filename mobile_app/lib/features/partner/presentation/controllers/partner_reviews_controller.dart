import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/feedback/domain/entities/review.dart';
import 'package:skardu_travel/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';

/// Something travelers review: a hotel (host), a tour (guide) or the driver themself.
class ReviewTarget {
  final String type; // hotel | tour | driver
  final int id;
  final String name;
  final double? rating;
  const ReviewTarget(this.type, this.id, this.name, {this.rating});

  String get key => '$type:$id';
}

/// Hosts, guides and drivers: reviews on their listings and their replies.
class PartnerReviewsController extends GetxController {
  PartnerReviewsController(
    this._feedback, {
    required this.role,
    required this.userId,
    HotelsRepository? hotels,
    ToursRepository? tours,
  })  : _hotels = hotels,
        _tours = tours;

  final FeedbackRepository _feedback;
  final HotelsRepository? _hotels;
  final ToursRepository? _tours;
  final String role;
  final int userId;

  final targets = <ReviewTarget>[].obs;
  final selected = Rxn<ReviewTarget>();
  final reviews = <Review>[].obs;
  final loadingTargets = false.obs;
  final loadingReviews = false.obs;
  final error = RxnString();

  int get unanswered => reviews.where((r) => r.reply == null || r.reply!.isEmpty).length;

  @override
  void onInit() {
    super.onInit();
    loadTargets();
  }

  Future<void> loadTargets() async {
    loadingTargets.value = true;
    error.value = null;
    final list = <ReviewTarget>[];
    String? failure;
    if (role == 'host' && _hotels != null) {
      (await _hotels.myHotels()).fold((f) => failure = f.message,
          (hs) => list.addAll(hs.map((h) => ReviewTarget('hotel', h.id, h.name, rating: h.ratingAvg))));
    } else if (role == 'guide' && _tours != null) {
      (await _tours.myTours()).fold((f) => failure = f.message,
          (ts) => list.addAll(ts.map((t) => ReviewTarget('tour', t.id, t.title, rating: t.ratingAvg))));
    } else if (role == 'driver') {
      list.add(ReviewTarget('driver', userId, 'My rides'));
    }
    loadingTargets.value = false;
    error.value = failure;
    targets.assignAll(list);
    final keep = selected.value == null ? null : list.firstWhereOrNull((t) => t.key == selected.value!.key);
    if (list.isNotEmpty) await select(keep ?? list.first);
  }

  Future<void> select(ReviewTarget t) async {
    selected.value = t;
    await loadReviews();
  }

  Future<void> loadReviews() async {
    final t = selected.value;
    if (t == null) return;
    loadingReviews.value = true;
    final Result<List<Review>> r = await _feedback.reviews(t.type, t.id);
    loadingReviews.value = false;
    if (selected.value?.key != t.key) return;
    r.fold((f) => error.value = f.message, (l) {
      error.value = null;
      reviews.assignAll(l);
    });
  }

  /// Returns true when the reply was saved.
  Future<bool> reply(Review review, String text) async {
    final body = text.trim();
    if (body.isEmpty) {
      Snack.error('Write a reply first');
      return false;
    }
    final r = await _feedback.reply(review.id, body);
    final f = r.failureOrNull;
    if (f != null) {
      Snack.error(f.message);
      return false;
    }
    final i = reviews.indexWhere((x) => x.id == review.id);
    if (i >= 0) {
      reviews[i] = Review(
        id: review.id,
        rating: review.rating,
        comment: review.comment,
        reply: body,
        userName: review.userName,
        createdAt: review.createdAt,
      );
    }
    Snack.ok('Reply posted');
    return true;
  }
}
