import 'package:flutter/material.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key, required this.onOpenMenu});

  final VoidCallback onOpenMenu;

  // Membangun header halaman berisi tombol menu dan judul dashboard.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: IconButton(
              onPressed: onOpenMenu,
              icon: const Icon(
                Icons.menu_rounded,
                size: 28,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'Dashboard',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Arial',
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
