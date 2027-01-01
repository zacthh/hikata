import 'package:flutter/material.dart';
import 'package:ppkd_b6/gen/strings.g.dart';
import 'package:ppkd_b6/tema/tema_aplikasi.dart';
import 'package:ppkd_b6/widget/pembelajaran/kanvas_gambar.dart';

class LayarLatihanMenulis extends StatefulWidget {
  final String hurufJepang;
  final String romaji;

  const LayarLatihanMenulis({
    super.key,
    required this.hurufJepang,
    required this.romaji,
  });

  @override
  State<LayarLatihanMenulis> createState() => _LayarLatihanMenulisState();
}

class _LayarLatihanMenulisState extends State<LayarLatihanMenulis> {
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _currentStroke = [details.localPosition];
      _strokes.add(_currentStroke);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _currentStroke.add(details.localPosition);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    // Selesai satu coretan
  }

  void _hapusKanvas() {
    setState(() {
      _strokes.clear();
      _currentStroke = [];
    });
  }

  void _hapusCoretanTerakhir() {
    if (_strokes.isNotEmpty) {
      setState(() {
        _strokes.removeLast();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.hiKata;

    return Scaffold(
      backgroundColor: colors.cardBackground,
      appBar: AppBar(
        backgroundColor: colors.cardBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.t.common.writingPractice,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.bold,
            color: colors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            // Header Info
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: colors.softMint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    context.t.common.howToWrite,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  Text(
                    widget.romaji,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.t.common.writingInstruction,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: colors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Kanvas Area
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.fieldFill,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.primaryGreen, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryGreen.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      // Huruf Panduan (Watermark)
                      Center(
                        child: Text(
                          widget.hurufJepang,
                          style: TextStyle(
                            fontSize: 200,
                            color: colors.textMuted.withValues(alpha: 0.15),
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),

                      // Grid panduan
                      CustomPaint(
                        size: Size.infinite,
                        painter: _GridPainter(colors.divider),
                      ),

                      // Area menggambar
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: _onPanStart,
                        onPanUpdate: _onPanUpdate,
                        onPanEnd: _onPanEnd,
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: DrawingPainter(
                            strokes: _strokes,
                            strokeColor: colors.textPrimary,
                            strokeWidth: 8.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  icon: Icons.undo_rounded,
                  label: context.t.common.undo,
                  onTap: _hapusCoretanTerakhir,
                  colors: colors,
                ),
                _buildActionButton(
                  icon: Icons.delete_outline_rounded,
                  label: context.t.common.clearAll,
                  onTap: _hapusKanvas,
                  colors: colors,
                  isDestructive: true,
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required HiKataColors colors,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? Colors.red : AppColors.primaryGreen;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Painter untuk membuat grid kotak (+) seperti buku belajar huruf
class _GridPainter extends CustomPainter {
  final Color lineColor;
  _GridPainter(this.lineColor);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Garis putus-putus vertikal
    _drawDashedLine(
      canvas,
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      paint,
    );

    // Garis putus-putus horizontal
    _drawDashedLine(
      canvas,
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const double dashWidth = 8;
    const double dashSpace = 8;
    double startX = p1.dx;
    double startY = p1.dy;

    if (p1.dx == p2.dx) {
      // Vertikal
      while (startY < p2.dy) {
        canvas.drawLine(
          Offset(startX, startY),
          Offset(startX, startY + dashWidth),
          paint,
        );
        startY += dashWidth + dashSpace;
      }
    } else {
      // Horizontal
      while (startX < p2.dx) {
        canvas.drawLine(
          Offset(startX, startY),
          Offset(startX + dashWidth, startY),
          paint,
        );
        startX += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
