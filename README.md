# C++ Circle Assignment — macOS + VS Code

These are standalone macOS graphical implementations of the two mandatory tasks in the supplied assignment.

## Requirements

- macOS
- Xcode Command Line Tools (includes Apple Clang)
- Visual Studio Code (editor; not the compiler)

Install the compiler tools in Terminal:

```bash
xcode-select --install
```

Verify:

```bash
clang++ --version
```

## Open in VS Code

Open this folder in VS Code:

```bash
cd ~/Desktop/Cpp_Circle_Assignment_Mac
code .
```

If `code` is not available, use VS Code → File → Open Folder.

## Build and run Problem 1

```bash
cd Problem1_CircleRasterization
clang++ -std=c++17 -fobjc-arc Problem1.mm -framework Cocoa -o Problem1
./Problem1
```

Controls:
- Left-click and drag to draw the circle.
- Release the mouse to select grid points and show the original, inner and outer circles.
- Start another drag to reset and draw a new circle.

## Build and run Problem 2

Open another VS Code terminal:

```bash
cd Problem2_BestFitCircle
clang++ -std=c++17 -fobjc-arc Problem2.mm -framework Cocoa -o Problem2
./Problem2
```

Controls:
- Click gray grid points to select them (blue).
- Click selected points again to deselect them (gray).
- Press `G` while the application window is active to calculate and display the least-squares circle.
- Press `C` to clear the selection and fitted circle.

## Algorithm notes

### Problem 1

The circle center is stored at the actual mouse-down location; it is not snapped to a grid point. The radius is the Euclidean distance from that center to the current mouse location. On mouse-up, each grid point is compared with the ideal circumference using `abs(distance(center, point) - radius)`. Points within half a grid spacing are selected. If no points fall within that tolerance, all points tied for the smallest radial error are selected. The inner and outer circles use the minimum and maximum center-to-selected-point distances.

This is an explicit, documented interpretation of “points that nearest represent the circle”; the assignment does not prescribe a unique threshold or nearest-neighbor rule.

### Problem 2

The program fits the algebraic circle equation:

`x*x + y*y + D*x + E*y + F = 0`

It assembles the least-squares normal equations and solves the 3-by-3 system using Gaussian elimination with partial pivoting. The center is `(-D/2, -E/2)` and the radius is `sqrt((D*D + E*E)/4 - F)`. At least three non-collinear points are needed for a stable circle.

This algebraic least-squares fit is a practical implementation of a best-fit circle, but it is not identical to a geometric least-squares fit that minimizes squared radial distances.

## Important compatibility note

The supplied assignment says its original skeleton is a Visual Studio 2013 Windows project. These files are independent macOS implementations using Cocoa for the native window and event handling. They are not a direct port of the unseen skeleton project. If the employer expects the supplied Windows project to be modified, obtain that project and verify its framework/API requirements before submitting this alternative.

The extra-credit best-fit ellipse is not included in these two mandatory programs.
