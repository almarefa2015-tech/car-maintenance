class Gold3DAppLogo extends StatelessWidget {
  final String title;
  const Gold3DAppLogo({super.key, this.title = 'صيانة السيارة'});

  @override
  Widget build(BuildContext context) {
    const double size = 23.0;
    const FontWeight weight = FontWeight.w900;

    TextStyle baseStyle({Paint? foreground, Color? color, List<Shadow>? shadows}) {
      return TextStyle(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0.4,
        foreground: foreground,
        color: color,
        shadows: shadows,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 1. طبقة العمق السفلي ثلاثي الأبعاد (3D Extrusion)
        Transform.translate(
          offset: const Offset(0, 3.2),
          child: Text(
            title,
            style: baseStyle(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 6.8
                ..strokeJoin = StrokeJoin.round
                ..color = const Color(0xFF4A3006),
              shadows: const [
                Shadow(color: Color(0xCC000000), offset: Offset(0, 4), blurRadius: 8),
              ],
            ),
          ),
        ),
        // 2. طبقة الحافة الذهبية السميكة اللامعة (Gold Bevel Rim)
        Text(
          title,
          style: baseStyle(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6.0
              ..strokeJoin = StrokeJoin.round
              ..shader = const LinearGradient(
                colors: [
                  Color(0xFFFFF6C3),
                  Color(0xFFE5B842),
                  Color(0xFF9A6814),
                  Color(0xFFFFDF73),
                ],
                stops: [0.0, 0.45, 0.75, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ).createShader(const Rect.fromLTWH(0, 0, 240, 45)),
          ),
        ),
        // 3. طبقة التعبئة المعدنية الداكنة بالداخل (Glossy Dark Core)
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Color(0xFF2B3548),
              Color(0xFF0F141F),
              Color(0xFF1A2233),
            ],
            stops: [0.0, 0.55, 1.0],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(bounds),
          child: Text(
            title,
            style: baseStyle(color: Colors.white),
          ),
        ),
        // 4. لمعة زجاجية خفيفة في النصف العلوي من الحروف
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: [
              Colors.white.withOpacity(0.32),
              Colors.white.withOpacity(0.0),
            ],
            stops: const [0.0, 0.48],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(bounds),
          child: Text(
            title,
            style: baseStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
