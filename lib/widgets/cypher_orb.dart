import 'package:flutter/material.dart';
import 'dart:math' as math;

class CypherOrb extends StatefulWidget {
  final bool isListening;
  final bool isProcessing;

  const CypherOrb({
    super.key,
    this.isListening = false,
    this.isProcessing = false,
  });

  @override
  State<CypherOrb> createState() => _CypherOrbState();
}

class _CypherOrbState extends State<CypherOrb> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Old Money Colors: Deep Navy, Silver, Forest Green
    final primaryColor = const Color(0xFFE0E1DD); // Silver
    final secondaryColor = const Color(0xFF1B263B); // Navy
    final activeColor = const Color(0xFF2D6A4F); // Forest Green for Listening

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: secondaryColor,
            border: Border.all(
              color: primaryColor.withOpacity(0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
              if (widget.isListening || widget.isProcessing)
                BoxShadow(
                  color: (widget.isListening ? activeColor : primaryColor).withOpacity(0.4),
                  blurRadius: 15 + (math.sin(_controller.value * 2 * math.pi) * 5),
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Rotating Elegant Ring
              RotationTransition(
                turns: _controller,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: primaryColor.withOpacity(0.15),
                      width: 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 20,
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: primaryColor.withOpacity(0.6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Inner Elegant Core
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      primaryColor.withOpacity(0.9),
                      primaryColor.withOpacity(0.4),
                    ],
                  ),
                ),
                child: Center(
                  child: Icon(
                    widget.isListening ? Icons.mic_rounded : Icons.auto_awesome_rounded,
                    color: secondaryColor,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
