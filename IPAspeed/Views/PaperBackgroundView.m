#import "PaperBackgroundView.h"

@implementation PaperBackgroundView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        self.wantsLayer = YES;
    }
    return self;
}

- (BOOL)isFlipped {
    return YES;
}

- (void)drawRect:(NSRect)dirtyRect {
    NSRect bounds = self.bounds;
    [[NSColor colorWithCalibratedRed:0.95 green:0.89 blue:0.72 alpha:1.0] setFill];
    NSRectFill(bounds);

    CGFloat grid = 24.0;
    NSColor *gridColor = [NSColor colorWithCalibratedRed:0.48 green:0.39 blue:0.22 alpha:0.11];
    [gridColor setStroke];

    NSBezierPath *path = [NSBezierPath bezierPath];
    path.lineWidth = 1.0;

    for (CGFloat x = 0; x <= NSWidth(bounds); x += grid) {
        [path moveToPoint:NSMakePoint(x, 0)];
        [path lineToPoint:NSMakePoint(x, NSHeight(bounds))];
    }

    for (CGFloat y = 0; y <= NSHeight(bounds); y += grid) {
        [path moveToPoint:NSMakePoint(0, y)];
        [path lineToPoint:NSMakePoint(NSWidth(bounds), y)];
    }

    [path stroke];

    [[NSColor colorWithCalibratedWhite:0.0 alpha:0.035] setStroke];
    NSBezierPath *edge = [NSBezierPath bezierPathWithRect:NSInsetRect(bounds, 0.5, 0.5)];
    edge.lineWidth = 1.0;
    [edge stroke];
}

@end
