import 'package:archoera_cx/services/core/window/window.dart';
import 'package:archoera_cx/utils/window_resize.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const start = WindowRect(x: 100, y: 40, width: 900, height: 600);

  test('right and bottom edges grow without moving the origin', () {
    final rect = resizeWindowRect(
      edge: WindowResizeEdge.bottomRight,
      start: start,
      dx: 120,
      dy: 80,
    );
    expect(rect.x, 100);
    expect(rect.y, 40);
    expect(rect.width, 1020);
    expect(rect.height, 680);
  });

  test('left and top edges move the origin and keep the far edge fixed', () {
    final rect = resizeWindowRect(
      edge: WindowResizeEdge.topLeft,
      start: start,
      dx: -60,
      dy: -40,
    );
    expect(rect.x, 40);
    expect(rect.y, 0);
    expect(rect.width, 960);
    expect(rect.height, 640);
  });

  test('an edge only touches its own axis', () {
    final rect = resizeWindowRect(
      edge: WindowResizeEdge.right,
      start: start,
      dx: 50,
      dy: 500,
    );
    expect(rect.y, start.y);
    expect(rect.height, start.height);
    expect(rect.width, 950);
  });

  test('the minimum size pins the origin at the opposite edge', () {
    final rect = resizeWindowRect(
      edge: WindowResizeEdge.left,
      start: start,
      dx: 5000,
      dy: 0,
      minWidth: 640,
    );
    expect(rect.width, 640);
    expect(rect.x, start.x + start.width - 640);

    final top = resizeWindowRect(
      edge: WindowResizeEdge.top,
      start: start,
      dx: 0,
      dy: 5000,
      minHeight: 420,
    );
    expect(top.height, 420);
    expect(top.y, start.y + start.height - 420);
  });

  test('shrinking past the minimum keeps the far edge fixed', () {
    final rect = resizeWindowRect(
      edge: WindowResizeEdge.bottomRight,
      start: start,
      dx: -5000,
      dy: -5000,
      minWidth: 700,
      minHeight: 500,
    );
    expect(rect.x, start.x);
    expect(rect.y, start.y);
    expect(rect.width, 700);
    expect(rect.height, 500);
  });
}
