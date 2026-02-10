// ActionPanelView.h
#import <Cocoa/Cocoa.h>
#import "IPAModel.h"

NS_ASSUME_NONNULL_BEGIN

@class ActionPanelView;

@protocol ActionPanelViewDelegate <NSObject>
- (void)actionPanelDidClickExtract:(IPAModel *)model;
- (void)actionPanelDidClickExtractAndOpen:(IPAModel *)model;
- (void)actionPanelDidClickRemoveEmbedded:(IPAModel *)model;
- (void)actionPanelDidClickCopyBundleID:(IPAModel *)model;
- (void)actionPanelDidClickRepack:(IPAModel *)model;
- (void)actionPanelDidClickExportPlist:(IPAModel *)model;
- (void)actionPanelDidClickCheckOMSDKPlist:(IPAModel *)model;
@end

@interface ActionPanelView : NSView

@property (nonatomic, weak) id<ActionPanelViewDelegate> delegate;
@property (nonatomic, strong) IPAModel *model;

- (void)updateWithModel:(IPAModel *)model;

@end

NS_ASSUME_NONNULL_END
