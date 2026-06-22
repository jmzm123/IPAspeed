#import "StickyCardView.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString *const SDKResultItemTitleKey;
extern NSString *const SDKResultItemStatusKey;
extern NSString *const SDKResultItemDetailKey;
extern NSString *const SDKResultItemStateKey;

@interface SDKResultListView : StickyCardView

- (void)setTitle:(NSString *)title summary:(NSString *)summary items:(NSArray<NSDictionary *> *)items;
- (void)clearResultsWithMessage:(NSString *)message;

@end

NS_ASSUME_NONNULL_END
