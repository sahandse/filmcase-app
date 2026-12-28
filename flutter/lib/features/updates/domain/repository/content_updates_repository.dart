import 'package:filmcase/core/models/filmcase_models.dart';

/// قرارداد دریافت عناوین بروزرسانی‌شده کاتالوگ.
abstract class ContentUpdatesRepository {
  Future<List<MediaTitle>> loadUpdates({int limit = 100});
}
