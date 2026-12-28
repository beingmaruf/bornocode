/// 0:30, 12:05 or 1:30:00.
String formatDuration(int seconds) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = seconds ~/ 3600;
  final minutes = seconds ~/ 60 % 60;
  final rest = two(seconds % 60);
  return hours > 0 ? '$hours:${two(minutes)}:$rest' : '$minutes:$rest';
}

String formatPrice(int price) => price == 0 ? 'Free' : '৳$price';

String formatBytes(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).ceil()} KB'
    : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
