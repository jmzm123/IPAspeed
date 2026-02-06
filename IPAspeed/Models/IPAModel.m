// IPAModel.m
#import "IPAModel.h"

@implementation IPAModel

- (instancetype)initWithFileURL:(NSURL *)fileURL {
    self = [super init];
    if (self) {
        _fileURL = fileURL;
        _appName = [fileURL.lastPathComponent stringByDeletingPathExtension];
        _isExtracted = NO;
    }
    return self;
}

- (BOOL)parseInfo:(NSError **)error {
    // 获取文件大小
    NSError *fileError = nil;
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:self.fileURL.path error:&fileError];
    if (fileError) {
        if (error) *error = fileError;
        return NO;
    }
    self.fileSize = [attrs fileSize];
    return YES;
}

@end
