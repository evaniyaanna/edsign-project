import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SelectionPage extends StatefulWidget {
  final String username;

  const SelectionPage({super.key, this.username = "User"});

  @override
  State<SelectionPage> createState() => _SelectionPageState();
}

class _SelectionPageState extends State<SelectionPage>
    with TickerProviderStateMixin {
  late AnimationController _floatController;

  @override
  void initState() {
    super.initState();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
      lowerBound: -10,
      upperBound: 10,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 🌈 BACKGROUND
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF333366),
                  Color(0xFF4B3F72),
                  Color(0xFF6A5ACD),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),

                // 🔥 TITLE
                const Text(
                  "Choose your role",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  "Welcome, ${widget.username}",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),

                const SizedBox(height: 10),

                // 🖼 BIG AVATARS
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: buildAvatar(
                          context,
                          image: "assets/images/student_avatar.png",
                          label: "Student",
                          onTap: () {
                            HapticFeedback.lightImpact();
                            Navigator.pushNamed(
                              context,
                              '/login',
                              arguments: "Student",
                            );
                          },
                        ),
                      ),
                      Expanded(
                        child: buildAvatar(
                          context,
                          image: "assets/images/teacher_avatar.png",
                          label: "Teacher",
                          onTap: () {
                            HapticFeedback.lightImpact();
                            Navigator.pushNamed(
                              context,
                              '/login',
                              arguments: "Teacher",
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 💎 FINAL AVATAR WIDGET (PERFECT SIZE)
  Widget buildAvatar(
    BuildContext context, {
    required String image,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: _floatController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _floatController.value),
            child: child,
          );
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // 🔥 PERFECT SIZE CONTROL
            Expanded(
              child: Transform.scale(
                scale: 1.1, // ⭐ adjust 1.2 - 1.35 if needed
                child: Image.asset(
                  image,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            const SizedBox(height: 10),

            // LABEL
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
