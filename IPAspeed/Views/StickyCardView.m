#import "StickyCardView.h"

@implementation StickyCardView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithFillColor:(NSColor *)fillColor {
    self = [super initWithFrame:NSZeroRect];
    if (self) {
        [self commonInit];
        _fillColor = fillColor;
    }
    return self;
}

- (void)commonInit {
    self.wantsLayer = YES;
    _fillColor = [NSColor colorWithCalibratedRed:0.95 green:0.88 blue:0.66 alpha:1.0];
    _borderColor = [NSColor colorWithCalibratedRed:0.14 green:0.12 blue:0.08 alpha:1.0];
    _borderWidth = 1.6;
}

- (BOOL)isFlipped {
    return YES;
}

- (void)setFillColor:(NSColor *)fillColor {
    _fillColor = fillColor;
    [self setNeedsDisplay:YES];
}

- (void)setBorderColor:(NSColor *)borderColor {
    _borderColor = borderColor;
    [self setNeedsDisplay:YES];
}

- (void)setBorderWidth:(CGFloat)borderWidth {
    _borderWidth = borderWidth;
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect {
    NSRect rect = NSInsetRect(self.bounds, self.borderWidth / 2.0, self.borderWidth / 2.0);
    NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:rect xRadius:6.0 yRadius:6.0];

    [self.fillColor setFill];
    [path fill];

    [self.borderColor setStroke];
    path.lineWidth = self.borderWidth;
    [path stroke];
}

@end
