import 'package:flutter/material.dart';
import '../core/theme.dart';

/// A simple FEN-based chess board renderer using Unicode piece symbols.
/// Works on all platforms including web.
class ChessBoardWidget extends StatelessWidget {
  final String fen;
  final double size;
  final List<String>? highlightSquares;
  final List<String>? arrowSquares;

  const ChessBoardWidget({
    super.key,
    required this.fen,
    this.size = 280,
    this.highlightSquares,
    this.arrowSquares,
  });

  static const Map<String, String> _pieceSymbols = {
    'K': '♔',
    'Q': '♕',
    'R': '♖',
    'B': '♗',
    'N': '♘',
    'P': '♙',
    'k': '♚',
    'q': '♛',
    'r': '♜',
    'b': '♝',
    'n': '♞',
    'p': '♟',
  };

  List<List<String?>> _parseFen(String fen) {
    final parts = fen.split(' ');
    final rows = parts[0].split('/');
    final board = <List<String?>>[];

    for (final row in rows) {
      final cells = <String?>[];
      for (final char in row.split('')) {
        if (RegExp(r'[1-8]').hasMatch(char)) {
          cells.addAll(List.filled(int.parse(char), null));
        } else {
          cells.add(char);
        }
      }
      board.add(cells);
    }
    return board;
  }

  Color _squareColor(int row, int col) {
    final isLight = (row + col) % 2 == 0;
    return isLight ? AppColors.boardLight : AppColors.boardDark;
  }

  Color? _highlightColor(String file, int rank) {
    final alg = '$file${8 - rank}';
    if (highlightSquares?.contains(alg) ?? false) {
      return AppColors.boardHighlight.withOpacity(0.6);
    }
    if (arrowSquares?.contains(alg) ?? false) {
      return AppColors.neonBlue.withOpacity(0.4);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final board = _parseFen(fen);
    final squareSize = size / 8;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: List.generate(8, (row) {
            return Row(
              children: List.generate(8, (col) {
                final piece = board[row][col];
                final file = String.fromCharCode('a'.codeUnitAt(0) + col);
                final rank = row;
                final highlight = _highlightColor(file, rank);

                return Container(
                  width: squareSize,
                  height: squareSize,
                  color: highlight ?? _squareColor(row, col),
                  child: piece != null
                      ? Center(
                          child: Text(
                            _pieceSymbols[piece] ?? '',
                            style: TextStyle(
                              fontSize: squareSize * 0.75,
                              color: piece == piece.toUpperCase()
                                  ? Colors.white
                                  : Colors.black87,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        )
                      : null,
                );
              }),
            );
          }),
        ),
      ),
    );
  }
}
