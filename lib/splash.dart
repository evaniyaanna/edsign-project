import 'package:edsign/selection.dart';
import 'package:flutter/material.dart';


class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  final Color _darkBlue = const Color(0xFF333366);

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: _darkBlue,
      body: InkWell(
        onTap: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const SelectionPage()),
          );
        },
        child: Column(
          children: [
            SizedBox(height: screenHeight * 0.35),

            // --- White Section with a Smooth Circular Curve ---
            Expanded(
              child: ClipPath(
                clipper: TopCircularClipper(),
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset("assets/images/logo.jpg", width: 250),
                      const SizedBox(height: 20),
                      const Text(
                        "edsign",
                        style: TextStyle(
                          fontSize: 50,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333366),
                          fontFamily: 'Pacifico',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom Clipper for a perfect semicircular top
class TopCircularClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    double curveHeight = 90; // Adjust depth of curve

    // Start from bottom left (0,0)
    path.moveTo(0, curveHeight);

    // Draw the semicircle using a quadratic bezier curve
    path.quadraticBezierTo(
      size.width / 2, // Control point X (center)
      -curveHeight, // Control point Y (height of arc)
      size.width, // End point X
      curveHeight, // End point Y
    );

    // Continue path down to bottom
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
