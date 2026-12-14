#import <Cocoa/Cocoa.h>
#include <array>
#include <vector>
#include <cmath>
#include <algorithm>
#include <limits>

static constexpr int GRID_SIZE = 20;
static constexpr double GRID_START = 45.0;
static constexpr double GRID_SPACING = 32.0;
static constexpr double POINT_RADIUS = 3.5;

struct GridPoint {
    double x = 0.0;
    double y = 0.0;
    bool selected = false;
};

struct Circle {
    double x = 0.0;
    double y = 0.0;
    double radius = 0.0;
    bool valid = false;
};

// Solves a 3x3 linear system using Gaussian elimination with pivoting.
static bool solve3x3(double matrix[3][4], double result[3]) {
    for (int column = 0; column < 3; ++column) {
        int pivot = column;
        for (int row = column + 1; row < 3; ++row) {
            if (std::abs(matrix[row][column]) > std::abs(matrix[pivot][column]))
                pivot = row;
        }

        if (std::abs(matrix[pivot][column]) < 1e-10)
            return false;

        if (pivot != column) {
            for (int j = column; j < 4; ++j)
                std::swap(matrix[pivot][j], matrix[column][j]);
        }

        double divisor = matrix[column][column];
        for (int j = column; j < 4; ++j)
            matrix[column][j] /= divisor;

        for (int row = 0; row < 3; ++row) {
            if (row == column) continue;
            double factor = matrix[row][column];
            for (int j = column; j < 4; ++j)
                matrix[row][j] -= factor * matrix[column][j];
        }
    }

    for (int i = 0; i < 3; ++i)
        result[i] = matrix[i][3];
    return true;
}

@interface BestFitCircleView : NSView {
    std::array<GridPoint, GRID_SIZE * GRID_SIZE> points;
    Circle fittedCircle;
    NSString *statusMessage;
}
@end

@implementation BestFitCircleView

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        statusMessage = @"Click grid points to select them. Press G to fit a circle; C to clear.";
        [self resetGrid];
    }
    return self;
}

- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }

- (void)resetGrid {
    int index = 0;
    for (int row = 0; row < GRID_SIZE; ++row) {
        for (int col = 0; col < GRID_SIZE; ++col) {
            points[index++] = {
                GRID_START + col * GRID_SPACING,
                GRID_START + row * GRID_SPACING,
                false
            };
        }
    }
    fittedCircle.valid = false;
    statusMessage = @"Grid cleared. Select points, then press G to fit a circle.";
}

- (bool)calculateBestFitCircle {
    std::vector<GridPoint> selected;
    for (const auto &point : points) {
        if (point.selected) selected.push_back(point);
    }

    if (selected.size() < 3) {
        statusMessage = @"Select at least three non-collinear points.";
        return false;
    }

    // Fit x^2 + y^2 + D*x + E*y + F = 0 by least squares.
    // The normal equations are assembled as (A-transpose A)*q = A-transpose b.
    double sums[3][3] = {};
    double right[3] = {};

    for (const auto &point : selected) {
        double x = point.x;
        double y = point.y;
        double row[3] = {x, y, 1.0};
        double value = -(x * x + y * y);

        for (int i = 0; i < 3; ++i) {
            right[i] += row[i] * value;
            for (int j = 0; j < 3; ++j)
                sums[i][j] += row[i] * row[j];
        }
    }

    double augmented[3][4];
    for (int i = 0; i < 3; ++i) {
        for (int j = 0; j < 3; ++j)
            augmented[i][j] = sums[i][j];
        augmented[i][3] = right[i];
    }

    double coefficients[3];
    if (!solve3x3(augmented, coefficients)) {
        statusMessage = @"The selected points are degenerate or nearly collinear.";
        fittedCircle.valid = false;
        return false;
    }

    double D = coefficients[0];
    double E = coefficients[1];
    double F = coefficients[2];

    double centerX = -D / 2.0;
    double centerY = -E / 2.0;
    double radiusSquared = (D * D + E * E) / 4.0 - F;

    if (radiusSquared <= 0.0 || !std::isfinite(radiusSquared)) {
        statusMessage = @"The selected points did not produce a valid circle.";
        fittedCircle.valid = false;
        return false;
    }

    fittedCircle = {centerX, centerY, std::sqrt(radiusSquared), true};
    statusMessage = [NSString stringWithFormat:
        @"Fit complete: center (%.2f, %.2f), radius %.2f. Press C to clear.",
        centerX, centerY, fittedCircle.radius];
    return true;
}

- (void)drawRect:(NSRect)dirtyRect {
    [[NSColor whiteColor] setFill];
    NSRectFill(self.bounds);

    NSDictionary *titleAttrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName: [NSColor blackColor]
    };
    [@"Problem 2 - Best-Fit Circle" drawAtPoint:NSMakePoint(45, 12) withAttributes:titleAttrs];

    for (const auto &point : points) {
        NSColor *color = point.selected ? [NSColor systemBlueColor] : [NSColor colorWithWhite:0.72 alpha:1.0];
        [color setFill];
        NSBezierPath *dot = [NSBezierPath bezierPathWithOvalInRect:
            NSMakeRect(point.x - POINT_RADIUS, point.y - POINT_RADIUS,
                       POINT_RADIUS * 2.0, POINT_RADIUS * 2.0)];
        [dot fill];
    }

    if (fittedCircle.valid) {
        NSBezierPath *circle = [NSBezierPath bezierPathWithOvalInRect:
            NSMakeRect(fittedCircle.x - fittedCircle.radius,
                       fittedCircle.y - fittedCircle.radius,
                       fittedCircle.radius * 2.0,
                       fittedCircle.radius * 2.0)];
        [circle setLineWidth:3.0];
        [[NSColor systemRedColor] setStroke];
        [circle stroke];
    }

    NSDictionary *statusAttrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:11],
        NSForegroundColorAttributeName: [NSColor darkGrayColor]
    };
    [statusMessage drawAtPoint:NSMakePoint(45, self.bounds.size.height - 28)
                withAttributes:statusAttrs];
}

- (void)mouseDown:(NSEvent *)event {
    NSPoint location = [self convertPoint:event.locationInWindow fromView:nil];
    int nearestIndex = -1;
    double nearestDistance = std::numeric_limits<double>::max();

    for (int i = 0; i < static_cast<int>(points.size()); ++i) {
        double dx = points[i].x - location.x;
        double dy = points[i].y - location.y;
        double distance = std::sqrt(dx * dx + dy * dy);
        if (distance < nearestDistance) {
            nearestDistance = distance;
            nearestIndex = i;
        }
    }

    // Ignore clicks that are not close enough to a grid point.
    if (nearestIndex >= 0 && nearestDistance <= 13.0) {
        points[nearestIndex].selected = !points[nearestIndex].selected;
        fittedCircle.valid = false;
        statusMessage = @"Point selection changed. Press G to calculate the circle, or C to clear.";
        [self setNeedsDisplay:YES];
    }
}

- (void)keyDown:(NSEvent *)event {
    NSString *characters = event.charactersIgnoringModifiers.lowercaseString;
    if ([characters isEqualToString:@"g"]) {
        [self calculateBestFitCircle];
        [self setNeedsDisplay:YES];
    } else if ([characters isEqualToString:@"c"]) {
        [self resetGrid];
        [self setNeedsDisplay:YES];
    } else {
        [super keyDown:event];
    }
}

@end

int main() {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];

        NSRect frame = NSMakeRect(100, 100, 730, 730);
        NSWindow *window = [[NSWindow alloc]
            initWithContentRect:frame
                      styleMask:(NSWindowStyleMaskTitled |
                                 NSWindowStyleMaskClosable |
                                 NSWindowStyleMaskMiniaturizable)
                        backing:NSBackingStoreBuffered
                          defer:NO];
        [window setTitle:@"Problem 2 - Best-Fit Circle"];
        BestFitCircleView *view = [[BestFitCircleView alloc] initWithFrame:NSMakeRect(0, 0, 730, 730)];
        [window setContentView:view];
        [window makeKeyAndOrderFront:nil];
        [window makeFirstResponder:view];
        [NSApp activateIgnoringOtherApps:YES];
        [NSApp run];
    }
    return 0;
}
