// DropAreaView.h
#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@class DropAreaView;

@protocol DropAreaViewDelegate <NSObject>
- (void)dropAreaView:(DropAreaView *)view didReceiveFile:(NSURL *)fileURL;
- (void)dropAreaView:(DropAreaView *)view didReceivePayloadDirectory:(NSURL *)payloadURL;
@end

@interface DropAreaView : NSView

@property (nonatomic, weak) id<DropAreaViewDelegate> delegate;
@property (nonatomic, strong, nullable) NSURL *currentFileURL;
@property (nonatomic, strong) NSButton *selectFileButton;
@property (nonatomic, strong) NSButton *selectPayloadButton;
@property (nonatomic, assign, getter=isCollapsed) BOOL collapsed;

- (void)resetView;

@end

NS_ASSUME_NONNULL_END
