// IPAService.h
#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, IPAError) {
    IPAErrorInvalidFormat = 1001,
    IPAErrorExtractFailed = 1002,
    IPAErrorRepackFailed = 1003,
    IPAErrorNotFoundApp = 1004,
    IPAErrorPlistParseFailed = 1005,
    IPAErrorCancelled = 1006
};

extern NSString *const IPAErrorDomain;

@interface IPAService : NSObject

// 当前正在运行的任务（可用于取消操作）
@property (nonatomic, strong, nullable) NSTask *currentTask;

// 取消当前操作
- (void)cancelCurrentTask;

// 解压 IPA 到指定目录
- (NSURL * _Nullable)extractIPA:(NSURL *)ipaURL
                         toURL:(NSURL *)destURL
                         error:(NSError **)error;

// 重新打包成 IPA（固定命名为 app.ipa）
- (BOOL)repackAsAppIPA:(NSURL *)appURL
           toDirectory:(NSURL *)destDir
                 error:(NSError **)error;

// 获取 Bundle ID
- (NSString * _Nullable)getBundleIDFromApp:(NSURL *)appURL
                                     error:(NSError **)error;

// 解析完整的 IPA 信息（返回字典包含所有信息）
- (NSDictionary * _Nullable)parseIPAInfo:(NSURL *)appURL
                                   error:(NSError **)error;

// 预览 IPA 信息（不完整解压，直接读取包内 Info.plist）
- (NSDictionary * _Nullable)previewIPAInfo:(NSURL *)ipaURL
                                     error:(NSError **)error;

// 从已解压的 Payload 目录中定位 .app
- (NSURL * _Nullable)appURLInPayloadDirectory:(NSURL *)payloadURL
                                        error:(NSError **)error;

// 递归删除所有 embedded.mobileprovision
// 返回删除的文件路径列表
- (NSArray<NSString *> *)removeAllEmbeddedProvisions:(NSURL *)appURL
                                               error:(NSError **)error;

// 导出 Info.plist
- (BOOL)exportInfoPlist:(NSURL *)appURL
                  toURL:(NSURL *)destURL
                  error:(NSError **)error;

// 用指定应用打开目录（bundleID 为 nil 时使用 Finder）
- (void)openDirectory:(NSURL *)dirURL
          withAppBundleID:(nullable NSString *)bundleID;

// 用 VSCode 打开路径
- (void)openWithVSCode:(NSString *)path;

// 提取 App 图标
- (NSImage * _Nullable)extractAppIcon:(NSURL *)appURL error:(NSError **)error;

// 检查 OMSDK Info.plist 配置
// 返回检查结果字典，包含每个配置项的检查状态
- (NSDictionary * _Nullable)checkOMSDKInfoPlist:(NSURL *)appURL error:(NSError **)error;

// 检查 3387 SDK Info.plist 配置
// 返回检查结果字典，包含每个配置项的检查状态
- (NSDictionary * _Nullable)check3387SDKInfoPlist:(NSURL *)appURL error:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
