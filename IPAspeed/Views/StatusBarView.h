#import "StickyCardView.h"

NS_ASSUME_NONNULL_BEGIN

@interface StatusBarView : StickyCardView

- (void)setStatusText:(NSString *)status detail:(nullable NSString *)detail;
- (void)setStatusColor:(NSColor *)color;

@end

NS_ASSUME_NONNULL_END
