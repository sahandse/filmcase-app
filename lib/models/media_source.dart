class MediaVersion {
  final int id;
  final String quality; // '1080', 'HQ_1080', '720', '480', 'BLURAY'
  final String sizeLabel;
  final String accessMode;
  final String? streamUrl;
  final String? downloadUrl;
  final String? purchaseUrl;

  MediaVersion({
    required this.id,
    required this.quality,
    required this.sizeLabel,
    required this.accessMode,
    this.streamUrl,
    this.downloadUrl,
    this.purchaseUrl,
  });

  String get qualityDisplay {
    switch (quality.toUpperCase()) {
      case 'HQ_1080':
        return '۱۰۸۰p HQ';
      case '1080':
        return '۱۰۸۰p';
      case '720':
        return '۷۲۰p';
      case '480':
        return '۴۸۰p';
      case 'BLURAY':
        return 'Blu-Ray';
      default:
        return quality;
    }
  }

  factory MediaVersion.fromJson(Map<String, dynamic> json) {
    return MediaVersion(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      quality: json['quality']?.toString() ?? '720',
      sizeLabel: json['size_label']?.toString() ?? '',
      accessMode: json['access_mode']?.toString() ?? 'free',
      streamUrl: json['stream_url']?.toString(),
      downloadUrl: json['download_url']?.toString(),
      purchaseUrl: json['purchase_url']?.toString(),
    );
  }
}
