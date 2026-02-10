// IPAService.m
#import "IPAService.h"

NSString *const IPAErrorDomain = @"com.ipaspeed.error";

@implementation IPAService

#pragma mark - Task Management

- (void)cancelCurrentTask {
    if (self.currentTask && [self.currentTask isRunning]) {
        [self.currentTask terminate];
        self.currentTask = nil;
    }
}

#pragma mark - Extract
// 解压核心逻辑
- (NSURL *)extractIPA:(NSURL *)ipaURL toURL:(NSURL *)destURL error:(NSError **)error {
    if (!ipaURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                         code:IPAErrorInvalidFormat
                                     userInfo:@{NSLocalizedDescriptionKey: @"IPA 文件路径不能为空"}];
        }
        return nil;
    }
//创建管理类
    NSFileManager *fm = [NSFileManager defaultManager];

    if (![fm fileExistsAtPath:ipaURL.path]) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                         code:IPAErrorInvalidFormat
                                     userInfo:@{NSLocalizedDescriptionKey: @"IPA 文件不存在"}];
        }
        return nil;
    }

    if (![[ipaURL.pathExtension lowercaseString] isEqualToString:@"ipa"]) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                         code:IPAErrorInvalidFormat
                                     userInfo:@{NSLocalizedDescriptionKey: @"文件必须是以 .ipa 为扩展名的 IPA 文件"}];
        }
        return nil;
    }

    if (!destURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                         code:IPAErrorInvalidFormat
                                     userInfo:@{NSLocalizedDescriptionKey: @"目标目录路径不能为空"}];
        }
        return nil;
    }

    BOOL isDir = NO;
    if (![fm fileExistsAtPath:destURL.path isDirectory:&isDir]) {
        if (![fm createDirectoryAtURL:destURL withIntermediateDirectories:YES attributes:nil error:error]) {
            return nil;
        }
    }

    NSTask *task = [[NSTask alloc] init];
    self.currentTask = task;
    //最核心
    [task setLaunchPath:@"/usr/bin/unzip"];
    [task setArguments:@[@"-q", ipaURL.path, @"-d", destURL.path]];

    NSPipe *pipe = [NSPipe pipe];
    [task setStandardOutput:pipe];
    [task setStandardError:pipe];

    [task launch];
    [task waitUntilExit];

    if ([task terminationStatus] != 0) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                         code:IPAErrorExtractFailed
                                     userInfo:@{NSLocalizedDescriptionKey: @"解压失败"}];
        }
        return nil;
    }

    NSURL *payloadURL = [destURL URLByAppendingPathComponent:@"Payload"];

    if (![fm fileExistsAtPath:payloadURL.path]) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                         code:IPAErrorNotFoundApp
                                     userInfo:@{NSLocalizedDescriptionKey: @"IPA 文件格式错误：找不到 Payload 目录"}];
        }
        return nil;
    }

    NSArray *contents = [fm contentsOfDirectoryAtURL:payloadURL
                          includingPropertiesForKeys:nil
                                             options:0
                                               error:error];
    if (error && *error) return nil;

    for (NSURL *url in contents) {
        if ([url.pathExtension isEqualToString:@"app"]) {
            return url;
        }
    }

    if (error) {
        *error = [NSError errorWithDomain:IPAErrorDomain
                                      code:IPAErrorNotFoundApp
                                  userInfo:@{NSLocalizedDescriptionKey: @"找不到 .app 目录"}];
    }
    return nil;
}

#pragma mark - Repack

- (BOOL)repackAsAppIPA:(NSURL *)appURL toDirectory:(NSURL *)destDir error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"app 路径不能为空"}];
        }
        return NO;
    }

    if (!destDir) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"目标目录不能为空"}];
        }
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDir = NO;
    if (![fm fileExistsAtPath:destDir.path isDirectory:&isDir]) {
        if (![fm createDirectoryAtURL:destDir withIntermediateDirectories:YES attributes:nil error:error]) {
            return NO;
        }
    }

    NSURL *payloadURL = [appURL URLByDeletingLastPathComponent];
    NSURL *tempDir = [payloadURL URLByDeletingLastPathComponent];

    // 固定命名为 app.ipa
    NSURL *destURL = [destDir URLByAppendingPathComponent:@"app.ipa"];

    NSTask *task = [[NSTask alloc] init];
    self.currentTask = task;
    [task setLaunchPath:@"/usr/bin/zip"];
    [task setArguments:@[@"-q", @"-r", destURL.path, @"Payload"]];
    [task setCurrentDirectoryPath:tempDir.path];

    [task launch];
    [task waitUntilExit];

    if ([task terminationStatus] != 0) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorRepackFailed
                                      userInfo:@{NSLocalizedDescriptionKey: @"打包失败"}];
        }
        return NO;
    }

    return YES;
}

#pragma mark - Parse Info

- (NSDictionary *)parseIPAInfo:(NSURL *)appURL error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"app 路径不能为空"}];
        }
        return nil;
    }

    NSURL *plistURL = [appURL URLByAppendingPathComponent:@"Info.plist"];

    if (![[NSFileManager defaultManager] fileExistsAtPath:plistURL.path]) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorPlistParseFailed
                                      userInfo:@{NSLocalizedDescriptionKey: @"Info.plist 不存在"}];
        }
        return nil;
    }

    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfURL:plistURL];
    if (!plist) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorPlistParseFailed
                                      userInfo:@{NSLocalizedDescriptionKey: @"Info.plist 解析失败"}];
        }
        return nil;
    }

    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    info[@"bundleID"] = plist[@"CFBundleIdentifier"] ?: @"";
    info[@"appName"] = plist[@"CFBundleDisplayName"] ?: plist[@"CFBundleName"] ?: @"";
    info[@"shortVersion"] = plist[@"CFBundleShortVersionString"] ?: @"";
    info[@"buildVersion"] = plist[@"CFBundleVersion"] ?: @"";
    info[@"minOSVersion"] = plist[@"MinimumOSVersion"] ?: @"";

    // 尝试提取图标
    NSArray *iconFiles = plist[@"CFBundleIcons"][@"CFBundlePrimaryIcon"][@"CFBundleIconFiles"];
    if (!iconFiles || iconFiles.count == 0) {
        iconFiles = plist[@"CFBundleIconFiles"];
    }
    if (iconFiles && iconFiles.count > 0) {
        info[@"iconFiles"] = iconFiles;
    }

    return info;
}

- (NSString *)getBundleIDFromApp:(NSURL *)appURL error:(NSError **)error {
    NSDictionary *info = [self parseIPAInfo:appURL error:error];
    return info[@"bundleID"];
}

#pragma mark - Remove Embedded (Recursive)

- (NSArray<NSString *> *)removeAllEmbeddedProvisions:(NSURL *)appURL error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"app 路径不能为空"}];
        }
        return @[];
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSMutableArray<NSString *> *deletedFiles = [NSMutableArray array];

    // 递归枚举器
    NSDirectoryEnumerator *enumerator = [fm enumeratorAtURL:appURL
                                 includingPropertiesForKeys:nil
                                                    options:NSDirectoryEnumerationSkipsHiddenFiles
                                               errorHandler:^BOOL(NSURL *url, NSError *enumError) {
                                                   return YES;
                                               }];

    for (NSURL *fileURL in enumerator) {
        if ([fileURL.lastPathComponent isEqualToString:@"embedded.mobileprovision"]) {
            NSError *deleteError = nil;
            if ([fm removeItemAtURL:fileURL error:&deleteError]) {
                [deletedFiles addObject:fileURL.path];
            } else if (error && !*error) {
                *error = deleteError;
            }
        }
    }

    return deletedFiles;
}

- (BOOL)removeEmbeddedProvision:(NSURL *)appURL error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *embeddedURL = [appURL URLByAppendingPathComponent:@"embedded.mobileprovision"];

    if ([fm fileExistsAtPath:embeddedURL.path]) {
        return [fm removeItemAtURL:embeddedURL error:error];
    }

    return YES;
}

#pragma mark - Export

- (BOOL)exportInfoPlist:(NSURL *)appURL toURL:(NSURL *)destURL error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];

    if (!appURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"app 路径不能为空"}];
        }
        return NO;
    }

    NSURL *plistURL = [appURL URLByAppendingPathComponent:@"Info.plist"];

    if (![fm fileExistsAtPath:plistURL.path]) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorNotFoundApp
                                      userInfo:@{NSLocalizedDescriptionKey: @"Info.plist 不存在"}];
        }
        return NO;
    }

    if (!destURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"目标路径不能为空"}];
        }
        return NO;
    }

    return [fm copyItemAtURL:plistURL toURL:destURL error:error];
}

#pragma mark - Open Directory

- (void)openDirectory:(NSURL *)dirURL withAppBundleID:(nullable NSString *)bundleID {
    if (!dirURL) return;

    if (bundleID) {
        // 用指定应用打开
        NSWorkspaceOpenConfiguration *config = [NSWorkspaceOpenConfiguration configuration];
        [[NSWorkspace sharedWorkspace] openURL:dirURL
                               configuration:config
                             completionHandler:nil];
    } else {
        // 用访达打开
        [[NSWorkspace sharedWorkspace] openURL:dirURL];
    }
}

- (void)openWithVSCode:(NSString *)path {
    if (!path) return;

    NSTask *task = [[NSTask alloc] init];
    [task setLaunchPath:@"/usr/bin/open"];
    [task setArguments:@[@"-b", @"com.microsoft.VSCode", path]];
    [task launch];
}

#pragma mark - Extract Icon

- (NSImage *)extractAppIcon:(NSURL *)appURL error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"app 路径不能为空"}];
        }
        return nil;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *appPath = appURL.path;

    // 首先尝试从 Assets.xcassets/AppIcon.appiconset/ 查找（现代 iOS 应用）
    NSURL *appIconSetURL = [appURL URLByAppendingPathComponent:@"Assets.xcassets/AppIcon.appiconset"];
    if ([fm fileExistsAtPath:appIconSetURL.path]) {
        NSArray *contents = [fm contentsOfDirectoryAtPath:appIconSetURL.path error:nil];
        // 查找最大的图标文件
        NSImage *largestIcon = nil;
        CGFloat largestSize = 0;

        for (NSString *filename in contents) {
            if ([filename hasSuffix:@".png"] || [filename hasSuffix:@".jpg"] || [filename hasSuffix:@".jpeg"]) {
                NSString *iconPath = [appIconSetURL.path stringByAppendingPathComponent:filename];
                NSImage *image = [[NSImage alloc] initWithContentsOfFile:iconPath];
                if (image) {
                    CGFloat size = image.size.width * image.size.height;
                    if (size > largestSize) {
                        largestSize = size;
                        largestIcon = image;
                    }
                }
            }
        }

        if (largestIcon) {
            return largestIcon;
        }
    }

    // 尝试从 Info.plist 获取图标文件名（旧版方式）
    NSURL *plistURL = [appURL URLByAppendingPathComponent:@"Info.plist"];
    if (![fm fileExistsAtPath:plistURL.path]) {
        return [NSImage imageWithSystemSymbolName:@"app" accessibilityDescription:@"App"];
    }

    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfURL:plistURL];
    NSArray *iconFiles = plist[@"CFBundleIconFiles"];
    if (!iconFiles) {
        // 尝试旧的键名
        iconFiles = plist[@"CFBundleIcons"][@"CFBundlePrimaryIcon"][@"CFBundleIconFiles"];
    }

    if (iconFiles && iconFiles.count > 0) {
        NSString *iconPath = iconFiles.firstObject;

        // 可能的路径列表
        NSArray *possiblePaths = @[
            [appPath stringByAppendingPathComponent:iconPath],
            [appPath stringByAppendingPathComponent:[iconPath stringByAppendingString:@"@2x"]],
            [appPath stringByAppendingPathComponent:[iconPath stringByAppendingString:@"@3x"]],
            [[appPath stringByAppendingPathComponent:@"Assets"] stringByAppendingPathComponent:iconPath],
            [[appPath stringByAppendingPathComponent:@"Assets"] stringByAppendingPathComponent:[iconPath stringByAppendingString:@"@2x"]]
        ];

        for (NSString *path in possiblePaths) {
            if ([fm fileExistsAtPath:path]) {
                NSImage *image = [[NSImage alloc] initWithContentsOfFile:path];
                if (image) {
                    return image;
                }
            }
        }
    }

    // 如果没有找到图标，返回系统图标
    return [NSImage imageWithSystemSymbolName:@"app.fill" accessibilityDescription:@"App"];
}

#pragma mark - Check OMSDK Info.plist

- (NSDictionary *)checkOMSDKInfoPlist:(NSURL *)appURL error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorInvalidFormat
                                      userInfo:@{NSLocalizedDescriptionKey: @"app 路径不能为空"}];
        }
        return nil;
    }

    NSURL *plistURL = [appURL URLByAppendingPathComponent:@"Info.plist"];

    if (![[NSFileManager defaultManager] fileExistsAtPath:plistURL.path]) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorPlistParseFailed
                                      userInfo:@{NSLocalizedDescriptionKey: @"Info.plist 不存在"}];
        }
        return nil;
    }

    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfURL:plistURL];
    if (!plist) {
        if (error) {
            *error = [NSError errorWithDomain:IPAErrorDomain
                                          code:IPAErrorPlistParseFailed
                                      userInfo:@{NSLocalizedDescriptionKey: @"Info.plist 解析失败"}];
        }
        return nil;
    }

    NSMutableDictionary *result = [NSMutableDictionary dictionary];

    // 1. 检查 CFBundleURLTypes (URL Schemes)
    NSArray *urlTypes = plist[@"CFBundleURLTypes"];
    BOOL hasURLTypes = urlTypes && urlTypes.count > 0;
    BOOL hasGamekeyScheme = NO;
    NSString *gamekeyValue = nil;

    if (hasURLTypes) {
        for (NSDictionary *urlType in urlTypes) {
            NSArray *schemes = urlType[@"CFBundleURLSchemes"];
            if (schemes && schemes.count > 0) {
                // 检查是否有类似 Gamekey 的 scheme（以 OM 开头且较长）
                for (NSString *scheme in schemes) {
                    if ([scheme hasPrefix:@"OM"] && scheme.length > 5) {
                        hasGamekeyScheme = YES;
                        gamekeyValue = scheme;
                        break;
                    }
                }
            }
            if (hasGamekeyScheme) break;
        }
    }

    result[@"URLSchemes"] = @{
        @"exists": @(hasURLTypes),
        @"hasGamekey": @(hasGamekeyScheme),
        @"gamekey": gamekeyValue ?: @"",
        @"status": hasGamekeyScheme ? @"✅ 已配置" : @"❌ 未配置"
    };

    // 2. 检查 NSAppTransportSecurity (ATS)
    NSDictionary *ats = plist[@"NSAppTransportSecurity"];
    BOOL allowsArbitraryLoads = [ats[@"NSAllowsArbitraryLoads"] boolValue];

    result[@"ATS"] = @{
        @"exists": @(ats != nil),
        @"allowsArbitraryLoads": @(allowsArbitraryLoads),
        @"status": allowsArbitraryLoads ? @"✅ 已允许" : @"❌ 未允许"
    };

    // 3. 检查隐私权限说明
    NSString *musicDesc = plist[@"NSAppleMusicUsageDescription"];
    NSString *cameraDesc = plist[@"NSCameraUsageDescription"];
    NSString *photoDesc = plist[@"NSPhotoLibraryUsageDescription"];

    result[@"Privacy"] = @{
        @"appleMusic": @{
            @"exists": @(musicDesc != nil),
            @"value": musicDesc ?: @"",
            @"status": musicDesc ? @"✅ 已配置" : @"❌ 未配置"
        },
        @"camera": @{
            @"exists": @(cameraDesc != nil),
            @"value": cameraDesc ?: @"",
            @"status": cameraDesc ? @"✅ 已配置" : @"❌ 未配置"
        },
        @"photoLibrary": @{
            @"exists": @(photoDesc != nil),
            @"value": photoDesc ?: @"",
            @"status": photoDesc ? @"✅ 已配置" : @"❌ 未配置"
        }
    };

    // 4. 检查 LSApplicationQueriesSchemes (Schemes 白名单)
    NSArray *querySchemes = plist[@"LSApplicationQueriesSchemes"];
    NSArray *requiredSchemes = @[@"mqq", @"sso4399", @"gamehotspot", @"weixinULAPI", @"wechat", @"weixin"];
    NSMutableArray *missingSchemes = [NSMutableArray array];
    NSMutableArray *foundSchemes = [NSMutableArray array];

    if (querySchemes && querySchemes.count > 0) {
        for (NSString *requiredScheme in requiredSchemes) {
            if ([querySchemes containsObject:requiredScheme]) {
                [foundSchemes addObject:requiredScheme];
            } else {
                [missingSchemes addObject:requiredScheme];
            }
        }
    } else {
        [missingSchemes addObjectsFromArray:requiredSchemes];
    }

    result[@"QuerySchemes"] = @{
        @"exists": @(querySchemes != nil),
        @"foundSchemes": foundSchemes,
        @"missingSchemes": missingSchemes,
        @"totalCount": @(requiredSchemes.count),
        @"foundCount": @(foundSchemes.count),
        @"status": missingSchemes.count == 0 ? @"✅ 完整" : [NSString stringWithFormat:@"⚠️ 缺少 %lu 项", (unsigned long)missingSchemes.count]
    };

    return result;
}

@end
