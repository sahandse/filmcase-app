import 'package:filmcase/core/models/filmcase_models.dart';

/// قرارداد بارگذاری تیزرها.
abstract class ReelsRepository {
  Future<List<MediaTitle>> load();
}
