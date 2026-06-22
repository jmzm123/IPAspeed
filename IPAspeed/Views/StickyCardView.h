#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface StickyCardView : NSView

@property (nonatomic, strong) NSColor *fillColor;
@property (nonatomic, strong) NSColor *borderColor;
@property (nonatomic, assign) CGFloat borderWidth;

- (instancetype)initWithFillColor:(NSColor *)fillColor;

@end

NS_ASSUME_NONNULL_END
