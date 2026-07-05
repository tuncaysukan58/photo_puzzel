import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/puzzle_piece.dart';
import '../widgets/puzzle_board.dart';
import '../widgets/difficulty_selector.dart';
import 'completion_screen.dart';

class PuzzleScreen extends StatefulWidget {
  final File imageFile;

  const PuzzleScreen({super.key, required this.imageFile});

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen>
    with TickerProviderStateMixin {
  int _gridSize = 3; // 3x3 default
  List<PuzzlePiece> _pieces = [];
  bool _isInitialized = false;
  int _moves = 0;
  late Stopwatch _stopwatch;
  late AnimationController _timerController;
  bool _showHint = false;

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch()..start();
    _timerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
    _initPuzzle();
  }

  @override
  void dispose() {
    _timerController.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  void _initPuzzle() {
    setState(() {
      _isInitialized = false;
      _moves = 0;
      _stopwatch.reset();
      _stopwatch.start();
    });

    final total = _gridSize * _gridSize;
    final pieces = List.generate(
      total,
      (i) => PuzzlePiece(
        id: i,
        correctIndex: i,
        currentIndex: i,
        row: i ~/ _gridSize,
        col: i % _gridSize,
        gridSize: _gridSize,
      ),
    );

    // Shuffle - ensure solvable
    final shuffled = _shufflePieces(pieces);

    setState(() {
      _pieces = shuffled;
      _isInitialized = true;
    });
  }

  List<PuzzlePiece> _shufflePieces(List<PuzzlePiece> pieces) {
    final rng = Random();
    final shuffled = List<PuzzlePiece>.from(pieces);

    // Fisher-Yates shuffle
    for (int i = shuffled.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmpIdx = shuffled[i].currentIndex;
      shuffled[i] = shuffled[i].copyWith(currentIndex: shuffled[j].currentIndex);
      shuffled[j] = shuffled[j].copyWith(currentIndex: tmpIdx);
    }

    // Re-sort by currentIndex for display
    shuffled.sort((a, b) => a.currentIndex.compareTo(b.currentIndex));
    return shuffled;
  }

  void _onPieceSwap(int fromIndex, int toIndex) {
    if (fromIndex == toIndex) return;

    setState(() {
      _moves++;
      // Simply swap the two pieces in the list
      final tmp = _pieces[fromIndex];
      _pieces[fromIndex] = _pieces[toIndex];
      _pieces[toIndex] = tmp;
    });

    if (_checkWin()) {
      _stopwatch.stop();
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => CompletionScreen(
                imageFile: widget.imageFile,
                moves: _moves,
                elapsedSeconds: _stopwatch.elapsed.inSeconds,
                gridSize: _gridSize,
                onPlayAgain: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PuzzleScreen(imageFile: widget.imageFile),
                    ),
                  );
                },
                onNewPhoto: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
              ),
              transitionsBuilder: (_, anim, __, child) => FadeTransition(
                opacity: anim,
                child: child,
              ),
            ),
          );
        }
      });
    }
  }

  bool _checkWin() {
    for (int i = 0; i < _pieces.length; i++) {
      if (_pieces[i].correctIndex != i) return false;
    }
    return true;
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0C29),
              Color(0xFF302B63),
              Color(0xFF24243E),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              const SizedBox(height: 8),
              _buildStatsRow(),
              const SizedBox(height: 12),
              // Difficulty selector
              DifficultySelector(
                currentSize: _gridSize,
                onChanged: (size) {
                  setState(() => _gridSize = size);
                  _initPuzzle();
                },
              ),
              const SizedBox(height: 12),
              // Puzzle board
              Expanded(
                child: _isInitialized
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: PuzzleBoard(
                          imageFile: widget.imageFile,
                          pieces: _pieces,
                          gridSize: _gridSize,
                          showHint: _showHint,
                          onPieceSwap: _onPieceSwap,
                        ),
                      )
                    : const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF6C63FF),
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              _buildBottomActions(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _GlassButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const Spacer(),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFFFF6584)],
            ).createShader(bounds),
            child: const Text(
              '🧩 Puzzle',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const Spacer(),
          _GlassButton(
            icon: Icons.refresh_rounded,
            onTap: _initPuzzle,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: '👆',
              label: 'Hamle',
              value: '$_moves',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedBuilder(
              animation: _timerController,
              builder: (_, __) => _StatCard(
                icon: '⏱️',
                label: 'Süre',
                value: _formatTime(_stopwatch.elapsed.inSeconds),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              icon: '🔲',
              label: 'Grid',
              value: '${_gridSize}x$_gridSize',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              icon: _showHint ? Icons.visibility_off : Icons.visibility,
              label: _showHint ? 'Gizle' : 'İpucu',
              color: const Color(0xFFF093FB),
              onTap: () => setState(() => _showHint = !_showHint),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionButton(
              icon: Icons.shuffle_rounded,
              label: 'Karıştır',
              color: const Color(0xFF43E97B),
              onTap: _initPuzzle,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
