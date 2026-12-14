#import <Cocoa/Cocoa.h>
#include <array>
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

@interface CircleRasterView : NSView {
    std::array<GridPoint, GRID_SIZE * GRID_SIZE> points;
    Circle originalCircle;
    Circle innerCircle;
    Circle outerCircle;
    bool isDrawing;
    NSPoint center;
    double currentRadius;
}
@end

@implementation CircleRasterView

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        isDrawing = false;
        currentRadius = 0.0;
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
    originalCircle.valid = false;
    innerCircle.valid = false;
    outerCircle.valid = false;
    isDrawing = false;
    currentRadius = 0.0;
}

- (void)selectNearestGridPoints {
    double minimumDistance = std::numeric_limits<double>::max();
    for (const auto &point : points) {
        double dx = point.x - center.x;
        double dy = point.y - center.y;
        double radialError = std::abs(std::sqrt(dx * dx + dy * dy) - currentRadius);
        minimumDistance = std::min(minimumDistance, radialError);
    }

    // Select grid points close to the ideal circumference.
    // The tolerance is half the grid spacing. If none qualify,
    // select the point(s) with the smallest radial error.
    const double tolerance = GRID_SPACING * 0.5;
    double minimumSelectedRadius = std::numeric_limits<double>::max();
    double maximumSelectedRadius = 0.0;
    bool anySelected = false;

    for (auto &point : points) {
        double dx = point.x - center.x;
        double dy = point.y - center.y;
        double distance = std::sqrt(dx * dx + dy * dy);
        double error = std::abs(distance - currentRadius);
        point.selected = (error <= tolerance);
        if (point.selected) {
            anySelected = true;
            minimumSelectedRadius = std::min(minimumSelectedRadius, distance);
            maximumSelectedRadius = std::max(maximumSelectedRadius, distance);
        }
    }

    if (!anySelected) {
        for (auto &point : points) {
            double dx = point.x - center.x;
            double dy = point.y - center.y;
            double error = std::abs(std::sqrt(dx * dx + dy * dy) - currentRadius);
            point.selected = (std::abs(error - minimumDistance) < 1e-9);
            if (point.selected) {
                double distance = std::sqrt(dx * dx + dy * dy);
                minimumSelectedRadius = std::min(minimumSelectedRadius, distance);
                maximumSelectedRadius = std::max(maximumSelectedRadius, distance);
            }
        }
    }

    originalCircle = {center.x, center.y, currentRadius, true};
    innerCircle = {center.x, center.y, minimumSelectedRadius, true};
    outerCircle = {center.x, center.y, maximumSelectedRadius, true};
}

- (void)drawCircle:(Circle)circle color:(NSColor *)color width:(CGFloat)width {
    if (!circle.valid || circle.radius < 0.0) return;
    NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:
        NSMakeRect(circle.x - circle.radius, circle.y - circle.radius,
                   circle.radius * 2.0, circle.radius * 2.0)];
    [path setLineWidth:width];
    [color setStroke];
    [path stroke];
}

- (void)drawRect:(NSRect)dirtyRect {
    [[NSColor whiteColor] setFill];
    NSRectFill(self.bounds);

    NSDictionary *attrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:15 weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName: [NSColor blackColor]
    };
    [@"Problem 1 - Circle Rasterization" drawAtPoint:NSMakePoint(45, 12) withAttributes:attrs];

    for (const auto &point : points) {
        NSColor *color = point.selected ? [NSColor systemBlueColor] : [NSColor colorWithWhite:0.72 alpha:1.0];
        [color setFill];
        NSBezierPath *dot = [NSBezierPath bezierPathWithOvalInRect:
            NSMakeRect(point.x - POINT_RADIUS, point.y - POINT_RADIUS,
                       POINT_RADIUS * 2.0, POINT_RADIUS * 2.0)];
        [dot fill];
    }

    if (isDrawing) {
        [self drawCircle:{center.x, center.y, currentRadius, true}
                   color:[NSColor systemBlueColor] width:4.0];
    } else {
        [self drawCircle:innerCircle color:[NSColor systemRedColor] width:1.5];
        [self drawCircle:outerCircle color:[NSColor systemRedColor] width:1.5];
        [self drawCircle:originalCircle color:[NSColor systemBlueColor] width:4.0];
    }

    NSDictionary *hintAttrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:12],
        NSForegroundColorAttributeName: [NSColor darkGrayColor]
    };
    [@"Click and drag to draw a circle. Drag again to start over."
        drawAtPoint:NSMakePoint(45, self.bounds.size.height - 28) withAttributes:hintAttrs];
}

- (void)mouseDown:(NSEvent *)event {
    [self resetGrid];
    center = [self convertPoint:event.locationInWindow fromView:nil];
    currentRadius = 0.0;
    isDrawing = true;
    [self setNeedsDisplay:YES];
}

- (void)mouseDragged:(NSEvent *)event {
    if (!isDrawing) return;
    NSPoint location = [self convertPoint:event.locationInWindow fromView:nil];
    double dx = location.x - center.x;
    double dy = location.y - center.y;
    currentRadius = std::sqrt(dx * dx + dy * dy);
    [self setNeedsDisplay:YES];
}

- (void)mouseUp:(NSEvent *)event {
    if (!isDrawing) return;
    NSPoint location = [self convertPoint:event.locationInWindow fromView:nil];
    double dx = location.x - center.x;
    double dy = location.y - center.y;
    currentRadius = std::sqrt(dx * dx + dy * dy);
    isDrawing = false;
    [self selectNearestGridPoints];
    [self setNeedsDisplay:YES];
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
        [window setTitle:@"Problem 1 - Circle Rasterization"];
        CircleRasterView *view = [[CircleRasterView alloc] initWithFrame:NSMakeRect(0, 0, 730, 730)];
        [window setContentView:view];
        [window makeKeyAndOrderFront:nil];
        [window makeFirstResponder:view];
        [NSApp activateIgnoringOtherApps:YES];
        [NSApp run];
    }
    return 0;
}
