class PuzzlePiece {
  final int id;
  final int correctIndex;
  final int currentIndex;
  final int row;
  final int col;
  final int gridSize;

  const PuzzlePiece({
    required this.id,
    required this.correctIndex,
    required this.currentIndex,
    required this.row,
    required this.col,
    required this.gridSize,
  });

  bool get isCorrect => correctIndex == currentIndex;

  PuzzlePiece copyWith({
    int? id,
    int? correctIndex,
    int? currentIndex,
    int? row,
    int? col,
    int? gridSize,
  }) {
    return PuzzlePiece(
      id: id ?? this.id,
      correctIndex: correctIndex ?? this.correctIndex,
      currentIndex: currentIndex ?? this.currentIndex,
      row: row ?? this.row,
      col: col ?? this.col,
      gridSize: gridSize ?? this.gridSize,
    );
  }
}
