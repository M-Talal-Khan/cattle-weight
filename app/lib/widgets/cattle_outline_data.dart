import 'dart:ui';

/// Real cattle side silhouette traced from a dataset photo
/// (sample_images/103_s_169_F.jpg) with our trained YOLOv8s-seg mask,
/// Gaussian-smoothed and simplified with Douglas-Peucker. Head faces left.
/// Points are normalised to 0..1000 inside the silhouette's bounding box.
class CattleOutline {
  CattleOutline._();

  static const double aspect = 1.5646;
  static const List<int> points = [0, 330, 12, 369, 46, 393, 147, 381, 183, 395, 264, 515, 360, 588, 374, 811, 360, 893, 323, 978, 329, 1000, 364, 993, 395, 925, 439, 585, 449, 595, 480, 724, 488, 791, 483, 861, 462, 903, 489, 915, 507, 898, 522, 847, 504, 621, 509, 594, 643, 602, 747, 520, 755, 532, 761, 760, 725, 874, 688, 939, 716, 952, 758, 915, 838, 653, 855, 793, 838, 901, 801, 980, 818, 995, 850, 991, 879, 920, 914, 670, 896, 531, 924, 361, 937, 655, 951, 779, 975, 844, 1000, 844, 950, 590, 942, 185, 891, 87, 805, 34, 535, 95, 364, 58, 305, 128, 208, 100, 172, 51, 112, 0, 118, 71, 73, 138, 62, 202];

  /// Builds the silhouette path fitted (aspect-preserved, centred) inside [box].
  static Path pathIn(Rect box) {
    var w = box.width;
    var h = w / aspect;
    if (h > box.height) {
      h = box.height;
      w = h * aspect;
    }
    final x0 = box.left + (box.width - w) / 2;
    final y0 = box.top + (box.height - h) / 2;
    final p = Path();
    for (var i = 0; i < points.length; i += 2) {
      final x = x0 + points[i] / 1000.0 * w;
      final y = y0 + points[i + 1] / 1000.0 * h;
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    return p..close();
  }
}
