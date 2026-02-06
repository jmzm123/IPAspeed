// IPAModel.h
#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface IPAModel : NSObject

@property (nonatomic, strong) NSURL *fileURL;
@property (nonatomic, copy) NSString *bundleID;
@property (nonatomic, copy) NSString *appName;
@property (nonatomic, copy) NSString *shortVersion;
@property (nonatomic, copy) NSString *buildVersion;
@property (nonatomic, copy) NSString *minOSVersion;
@property (nonatomic, assign) NSUInteger fileSize;
@property (nonatomic, strong, nullable) NSImage *appIcon;

@property (nonatomic, strong, nullable) NSURL *extractedPath;
@property (nonatomic, assign) BOOL isExtracted;

- (instancetype)initWithFileURL:(NSURL *)fileURL;
- (BOOL)parseInfo:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
