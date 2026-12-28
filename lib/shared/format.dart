String formatDuration(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

String formatPrice(int price) => price == 0 ? 'Free' : '৳$price';
