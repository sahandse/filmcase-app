class PersianUtils {
  static const Map<String, String> _enToFaDigits = {
    '0': '۰',
    '1': '۱',
    '2': '۲',
    '3': '۳',
    '4': '۴',
    '5': '۵',
    '6': '۶',
    '7': '۷',
    '8': '۸',
    '9': '۹',
  };

  static String toPersianDigits(dynamic input) {
    if (input == null) return '';
    final str = input.toString();
    var result = str;
    _enToFaDigits.forEach((en, fa) {
      result = result.replaceAll(en, fa);
    });
    return result;
  }

  static String formatDuration(int seconds) {
    final mins = seconds ~/ 60;
    final remainingSecs = seconds % 60;
    final minsStr = mins.toString().padLeft(2, '0');
    final secsStr = remainingSecs.toString().padLeft(2, '0');
    return toPersianDigits('$minsStr:$secsStr');
  }
}
