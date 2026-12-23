/// The bottom bar's height on a screen [width] wide: 61 on the design's
/// 390-wide phone. Every page inside the shell uses it to stay clear of the
/// bar, which `HomeShell` owns.
double homeBarHeight(double width) => (width * 0.1564).clamp(56.0, 72.0);

/// The space left at each side of the bar: 16 on the design's phone.
double homeBarGutter(double width) => (width * 0.041).clamp(14.0, 24.0);
