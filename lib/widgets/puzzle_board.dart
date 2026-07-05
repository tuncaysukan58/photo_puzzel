import 'dart:io';
import 'package:flutter/material.dart';
import '../models/puzzle_piece.dart';

class PuzzleBoard extends StatefulWidget {
  final File imageFile;
  final List<PuzzlePiece> pieces;
  final int gridSize;
  final bool showHint;
  final Function(int fromIndex, int toIndex) onPieceSwap;

  const PuzzleBoard({
    super.key,
    required this.imageFile,
    required this.pieces,
    required this.gridSize,
    required this.showHint,
    required this.onPieceSwap,
  });

  @override
  State<PuzzleBoard> createState() => _PuzzleBoardState();
}

class _PuzzleBoardState extends State<PuzzleBoard> {
  int? _draggingIndex;
  int? _hoverIndex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth < constraints.maxHeight
            ? constraints.maxWidth
            : constraints.maxHeight;

        final pieceSize = size / widget.gridSize;

        return Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  // Hint: show full image in background
                  if (widget.showHint)
                    Opacity(
                      opacity: 0.25,
                      child: Image.file(
                        widget.imageFile,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                      ),
                    ),
                  // Puzzle grid
                  GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: widget.gridSize,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    itemCount: widget.pieces.length,
                    itemBuilder: (context, index) {
                      final piece = widget.pieces[index];
                      return _buildPuzzlePiece(
                        piece: piece,
                        index: index,
                        pieceSize: pieceSize,
                        totalSize: size,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPuzzlePiece({
    required PuzzlePiece piece,
    required int index,
    required double pieceSize,
    required double totalSize,
  }) {
    final isCorrect = piece.isCorrect;
    final isDragging = _draggingIndex == index;
    final isHovered = _hoverIndex == index;

    // Calculate which part of the image to show for this piece
    final srcRow = piece.id ~/ widget.gridSize;
    final srcCol = piece.id % widget.gridSize;

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) {
        setState(() => _hoverIndex = index);
        return details.data != index;
      },
      onLeave: (_) => setState(() => _hoverIndex = null),
      onAcceptWithDetails: (details) {
        setState(() => _hoverIndex = null);
        widget.onPieceSwap(details.data, index);
      },
      builder: (context, candidateData, rejectedData) {
        return Draggable<int>(
          data: index,
          onDragStarted: () => setState(() => _draggingIndex = index),
          onDragEnd: (_) => setState(() => _draggingIndex = null),
          feedback: _PieceFeedback(
            imageFile: widget.imageFile,
            srcRow: srcRow,
            srcCol: srcCol,
            gridSize: widget.gridSize,
            pieceSize: pieceSize,
          ),
          childWhenDragging: Container(
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                width: 1.5,
              ),
            ),
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: EdgeInsets.all(isHovered ? 0 : 1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(isHovered ? 8 : 4),
              border: isCorrect
                  ? Border.all(color: const Color(0xFF43E97B), width: 2)
                  : isHovered
                      ? Border.all(
                          color: const Color(0xFF6C63FF), width: 2.5)
                      : null,
              boxShadow: isDragging
                  ? [
                      BoxShadow(
                        color: const Color(0xFF6C63FF).withValues(alpha: 0.5),
                        blurRadius: 10,
                      )
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(isHovered ? 8 : 4),
              child: _PieceImageView(
                imageFile: widget.imageFile,
                srcRow: srcRow,
                srcCol: srcCol,
                gridSize: widget.gridSize,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PieceImageView extends StatelessWidget {
  final File imageFile;
  final int srcRow;
  final int srcCol;
  final int gridSize;

  const _PieceImageView({
    required this.imageFile,
    required this.srcRow,
    required this.srcCol,
    required this.gridSize,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileSize = constraints.maxWidth;
        final imageSize = tileSize * gridSize;

        return ClipRect(
          child: OverflowBox(
            maxWidth: imageSize,
            maxHeight: imageSize,
            alignment: Alignment.topLeft,
            child: Transform.translate(
              offset: Offset(
                -srcCol * tileSize,
                -srcRow * tileSize,
              ),
              child: Image.file(
                  imageFile,
                  width: imageSize,
                  height: imageSize,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
            ),
          ),
        );
      },
    );
  }
}

class _PieceFeedback extends StatelessWidget {
  final File imageFile;
  final int srcRow;
  final int srcCol;
  final int gridSize;
  final double pieceSize;

  const _PieceFeedback({
    required this.imageFile,
    required this.srcRow,
    required this.srcCol,
    required this.gridSize,
    required this.pieceSize,
  });

  @override
  Widget build(BuildContext context) {
    final imageSize = pieceSize * gridSize;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: pieceSize,
        height: pieceSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6C63FF).withValues(alpha: 0.6),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ClipRect(
            child: OverflowBox(
              maxWidth: imageSize,
              maxHeight: imageSize,
              alignment: Alignment.topLeft,
              child: Transform.translate(
                offset: Offset(
                  -srcCol * pieceSize,
                  -srcRow * pieceSize,
                ),
                child: Image.file(
                  imageFile,
                  width: imageSize,
                  height: imageSize,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
