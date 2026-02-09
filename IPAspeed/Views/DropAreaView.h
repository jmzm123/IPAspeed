// DropAreaView.h
#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@class DropAreaView;

@protocol DropAreaViewDelegate <NSObject>
- (void)dropAreaView:(DropAreaView *)view didReceiveFile:(NSURL *)fileURL;
@end

@interface DropAreaView : NSView

@property (nonatomic, weak) id<DropAreaViewDelegate> delegate;
@property (nonatomic, strong, nullable) NSURL *currentFileURL;
@property (nonatomic, strong) NSButton *selectFileButton;

- (void)resetView;

@end

NS_ASSUME_NONNULL_END
