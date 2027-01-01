import 'package:flutter/material.dart';

/// Swipe left to keep the trash visible. Tap the trash, or finish a long
/// swipe, to delete. The row then shows the short "Excluído" state.
class TwoGoSwipeDelete extends StatefulWidget {
  const TwoGoSwipeDelete({
    super.key,
    required this.itemId,
    required this.onDelete,
    required this.child,
    this.keyPrefix = 'swipe',
  });

  final String itemId;
  final Future<void> Function() onDelete;
  final Widget child;
  final String keyPrefix;

  @override
  State<TwoGoSwipeDelete> createState() => _TwoGoSwipeDeleteState();
}

class _TwoGoSwipeDeleteState extends State<TwoGoSwipeDelete> {
  static const double _reveal = 76;
  static const double _deletedReveal = 132;
  static const double _commit = 148;

  double _dx = 0;
  var _deletedLabel = false;
  var _busy = false;

  Future<void> _delete() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _deletedLabel = true;
      _dx = -_deletedReveal;
    });
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    try {
      await widget.onDelete();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _deletedLabel = false;
          _dx = 0;
        });
      }
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_busy) return;
    setState(() {
      _dx = (_dx + details.delta.dx).clamp(-_commit - 24, 0.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_busy) return;
    final velocity = details.primaryVelocity ?? 0;
    if (_dx <= -_commit || velocity < -900) {
      _delete();
      return;
    }
    setState(() {
      _dx = _dx <= -36 ? -_reveal : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey('${widget.keyPrefix}-swipe-delete-${widget.itemId}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: _deletedLabel
                    ? const Color(0xFFFFA496)
                    : const Color(0xFFFFDCD6),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _deletedLabel
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'Excluído',
                            style: TextStyle(
                              color: Color(0xFF000000),
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : IconButton(
                          key: Key(
                            '${widget.keyPrefix}-swipe-trash-${widget.itemId}',
                          ),
                          tooltip: 'Excluir',
                          onPressed: _busy ? null : _delete,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFC62F1B),
                          ),
                        ),
                ),
              ),
            ),
            GestureDetector(
              onHorizontalDragUpdate: _onDragUpdate,
              onHorizontalDragEnd: _onDragEnd,
              child: Transform.translate(
                offset: Offset(_dx, 0),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
