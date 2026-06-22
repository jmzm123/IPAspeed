// IPAService.m
#import "IPAService.h"

NSString *const IPAErrorDomain = @"com.ipaspeed.error";

@interface IPAService ()

@property (atomic, assign) BOOL cancellationRequested;

@end

@implementation IPAService

#pragma mark - Task Management

- (void)cancelCurrentTask {
    self.cancellationRequested = YES;

    NSTask *task = self.currentTask;
    if (task && [task isRunning]) {
        [task terminate];
    }
}

#pragma mark - Extract

- (NSURL *)extractIPA:(NSURL *)ipaURL toURL:(NSURL *)destURL error:(NSError **)error {
    if (![self validateIPAURL:ipaURL error:error]) {
        return nil;
    }

    if (![self ensureDirectoryAtURL:destURL emptyMessage:@"目标目录路径不能为空" error:error]) {
        return nil;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *extractDir = [self createUniqueExtractionDirectoryForIPA:ipaURL inDirectory:destURL error:error];
    if (!extractDir) {
        return nil;
    }

    BOOL success = [self runTaskAtPath:@"/usr/bin/unzip"
                             arguments:@[@"-q", ipaURL.path, @"-d", extractDir.path]
                   currentDirectoryURL:nil
                             errorCode:IPAErrorExtractFailed
                          defaultError:@"解压失败"
                                 error:error];
    if (!success) {
        [fm removeItemAtURL:extractDir error:nil];
        return nil;
    }

    NSURL *payloadURL = [extractDir URLByAppendingPathComponent:@"Payload"];
    BOOL isDir = NO;
    if (![fm fileExistsAtPath:payloadURL.path isDirectory:&isDir] || !isDir) {
        [fm removeItemAtURL:extractDir error:nil];
        if (error) {
            *error = [self errorWithCode:IPAErrorNotFoundApp
                                 message:@"IPA 文件格式错误：找不到 Payload 目录"
                                 details:nil];
        }
        return nil;
    }

    NSArray *contents = [fm contentsOfDirectoryAtURL:payloadURL
                          includingPropertiesForKeys:nil
                                             options:0
                                               error:error];
    if (!contents) {
        [fm removeItemAtURL:extractDir error:nil];
        return nil;
    }

    for (NSURL *url in contents) {
        if ([[url.pathExtension lowercaseString] isEqualToString:@"app"]) {
            return url;
        }
    }

    [fm removeItemAtURL:extractDir error:nil];
    if (error) {
        *error = [self errorWithCode:IPAErrorNotFoundApp
                             message:@"找不到 .app 目录"
                             details:nil];
    }
    return nil;
}

#pragma mark - Repack

- (BOOL)repackAsAppIPA:(NSURL *)appURL toDirectory:(NSURL *)destDir error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"app 路径不能为空"
                                 details:nil];
        }
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isAppDir = NO;
    if (![fm fileExistsAtPath:appURL.path isDirectory:&isAppDir] || !isAppDir) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"app 路径不存在或不是目录"
                                 details:appURL.path];
        }
        return NO;
    }

    if (![self ensureDirectoryAtURL:destDir emptyMessage:@"目标目录不能为空" error:error]) {
        return NO;
    }

    NSURL *payloadURL = [appURL URLByDeletingLastPathComponent];
    NSURL *tempDir = [payloadURL URLByDeletingLastPathComponent];

    NSURL *destURL = [destDir URLByAppendingPathComponent:@"app.ipa"];
    NSString *tempName = [NSString stringWithFormat:@".app-%@.ipa", [NSUUID UUID].UUIDString];
    NSURL *tempIPAURL = [destDir URLByAppendingPathComponent:tempName];

    BOOL success = [self runTaskAtPath:@"/usr/bin/zip"
                             arguments:@[@"-q", @"-r", tempIPAURL.path, @"Payload"]
                   currentDirectoryURL:tempDir
                             errorCode:IPAErrorRepackFailed
                          defaultError:@"打包失败"
                                 error:error];
    if (!success) {
        [fm removeItemAtURL:tempIPAURL error:nil];
        return NO;
    }

    if ([fm fileExistsAtPath:destURL.path] && ![fm removeItemAtURL:destURL error:error]) {
        [fm removeItemAtURL:tempIPAURL error:nil];
        return NO;
    }

    if (![fm moveItemAtURL:tempIPAURL toURL:destURL error:error]) {
        [fm removeItemAtURL:tempIPAURL error:nil];
        return NO;
    }

    return YES;
}

#pragma mark - Parse Info

- (NSDictionary *)parseIPAInfo:(NSURL *)appURL error:(NSError **)error {
    NSDictionary *plist = [self infoPlistForAppURL:appURL error:error];
    if (!plist) {
        return nil;
    }

    return [self appInfoFromPlist:plist];
}

- (NSDictionary *)previewIPAInfo:(NSURL *)ipaURL error:(NSError **)error {
    if (![self validateIPAURL:ipaURL error:error]) {
        return nil;
    }

    NSData *listData = nil;
    if (![self runTaskAtPath:@"/usr/bin/unzip"
                   arguments:@[@"-Z1", ipaURL.path]
         currentDirectoryURL:nil
                   errorCode:IPAErrorPlistParseFailed
                defaultError:@"读取 IPA 内容失败"
                  outputData:&listData
                       error:error]) {
        return nil;
    }

    NSString *fileList = [[NSString alloc] initWithData:listData encoding:NSUTF8StringEncoding];
    NSString *plistPath = [self firstInfoPlistPathInZipList:fileList];
    if (plistPath.length == 0) {
        if (error) {
            *error = [self errorWithCode:IPAErrorPlistParseFailed
                                 message:@"IPA 中未找到 Info.plist"
                                 details:nil];
        }
        return nil;
    }

    NSData *plistData = nil;
    if (![self runTaskAtPath:@"/usr/bin/unzip"
                   arguments:@[@"-p", ipaURL.path, plistPath]
         currentDirectoryURL:nil
                   errorCode:IPAErrorPlistParseFailed
                defaultError:@"读取 Info.plist 失败"
                  outputData:&plistData
                       error:error]) {
        return nil;
    }

    NSError *plistError = nil;
    id plistObject = [NSPropertyListSerialization propertyListWithData:plistData
                                                               options:NSPropertyListImmutable
                                                                format:nil
                                                                 error:&plistError];
    if (![plistObject isKindOfClass:[NSDictionary class]]) {
        if (error) {
            *error = [self errorWithCode:IPAErrorPlistParseFailed
                                 message:@"Info.plist 解析失败"
                                 details:plistError.localizedDescription];
        }
        return nil;
    }

    NSMutableDictionary *info = [[self appInfoFromPlist:(NSDictionary *)plistObject] mutableCopy];
    NSImage *previewIcon = [self previewIconForIPA:ipaURL
                                        plistPath:plistPath
                                         fileList:fileList
                                            plist:(NSDictionary *)plistObject];
    if (previewIcon) {
        info[@"iconImage"] = previewIcon;
    }

    return info;
}

- (NSDictionary *)appInfoFromPlist:(NSDictionary *)plist {
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    info[@"bundleID"] = plist[@"CFBundleIdentifier"] ?: @"";
    info[@"appName"] = plist[@"CFBundleDisplayName"] ?: plist[@"CFBundleName"] ?: @"";
    info[@"shortVersion"] = plist[@"CFBundleShortVersionString"] ?: @"";
    info[@"buildVersion"] = plist[@"CFBundleVersion"] ?: @"";
    info[@"minOSVersion"] = plist[@"MinimumOSVersion"] ?: @"";

    NSArray *iconFiles = [self iconFilesFromPlist:plist];
    if (iconFiles && iconFiles.count > 0) {
        info[@"iconFiles"] = iconFiles;
    }

    return info;
}

- (NSURL *)appURLInPayloadDirectory:(NSURL *)payloadURL error:(NSError **)error {
    if (!payloadURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"Payload 路径不能为空"
                                 details:nil];
        }
        return nil;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDirectory = NO;
    if (![fm fileExistsAtPath:payloadURL.path isDirectory:&isDirectory] || !isDirectory) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"请选择有效的 Payload 目录"
                                 details:payloadURL.path];
        }
        return nil;
    }

    if ([[payloadURL.pathExtension lowercaseString] isEqualToString:@"app"]) {
        return payloadURL;
    }

    NSURL *payloadDirectory = payloadURL;
    if (![payloadDirectory.lastPathComponent isEqualToString:@"Payload"]) {
        NSURL *nestedPayloadURL = [payloadURL URLByAppendingPathComponent:@"Payload" isDirectory:YES];
        BOOL hasNestedPayload = NO;
        if ([fm fileExistsAtPath:nestedPayloadURL.path isDirectory:&hasNestedPayload] && hasNestedPayload) {
            payloadDirectory = nestedPayloadURL;
        }
    }

    NSArray<NSURL *> *contents = [fm contentsOfDirectoryAtURL:payloadDirectory
                                   includingPropertiesForKeys:nil
                                                      options:NSDirectoryEnumerationSkipsHiddenFiles
                                                        error:error];
    if (!contents) {
        return nil;
    }

    for (NSURL *url in contents) {
        BOOL isAppDirectory = NO;
        if ([[url.pathExtension lowercaseString] isEqualToString:@"app"] &&
            [fm fileExistsAtPath:url.path isDirectory:&isAppDirectory] &&
            isAppDirectory) {
            return url;
        }
    }

    if (error) {
        *error = [self errorWithCode:IPAErrorNotFoundApp
                             message:@"Payload 中找不到 .app 目录"
                             details:payloadDirectory.path];
    }
    return nil;
}

- (NSString *)getBundleIDFromApp:(NSURL *)appURL error:(NSError **)error {
    NSDictionary *info = [self parseIPAInfo:appURL error:error];
    return info[@"bundleID"];
}

#pragma mark - Remove Embedded (Recursive)

- (NSArray<NSString *> *)removeAllEmbeddedProvisions:(NSURL *)appURL error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"app 路径不能为空"
                                 details:nil];
        }
        return @[];
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSMutableArray<NSString *> *deletedFiles = [NSMutableArray array];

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
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"app 路径不能为空"
                                 details:nil];
        }
        return NO;
    }

    NSURL *plistURL = [appURL URLByAppendingPathComponent:@"Info.plist"];

    if (![fm fileExistsAtPath:plistURL.path]) {
        if (error) {
            *error = [self errorWithCode:IPAErrorNotFoundApp
                                 message:@"Info.plist 不存在"
                                 details:nil];
        }
        return NO;
    }

    if (!destURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"目标路径不能为空"
                                 details:nil];
        }
        return NO;
    }

    if ([fm fileExistsAtPath:destURL.path]) {
        [fm removeItemAtURL:destURL error:nil];
    }

    return [fm copyItemAtURL:plistURL toURL:destURL error:error];
}

#pragma mark - Open Directory

- (void)openDirectory:(NSURL *)dirURL withAppBundleID:(nullable NSString *)bundleID {
    if (!dirURL) return;

    NSWorkspaceOpenConfiguration *config = [NSWorkspaceOpenConfiguration configuration];
    [[NSWorkspace sharedWorkspace] openURL:dirURL
                             configuration:config
                         completionHandler:nil];
}

- (void)openWithVSCode:(NSString *)path {
    if (!path) return;

    [self runTaskAtPath:@"/usr/bin/open"
              arguments:@[@"-b", @"com.microsoft.VSCode", path]
    currentDirectoryURL:nil
              errorCode:IPAErrorInvalidFormat
           defaultError:@"打开 VSCode 失败"
                  error:nil];
}

#pragma mark - Extract Icon

- (NSImage *)extractAppIcon:(NSURL *)appURL error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"app 路径不能为空"
                                 details:nil];
        }
        return nil;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *appPath = appURL.path;

    NSURL *appIconSetURL = [appURL URLByAppendingPathComponent:@"Assets.xcassets/AppIcon.appiconset"];
    if ([fm fileExistsAtPath:appIconSetURL.path]) {
        NSArray *contents = [fm contentsOfDirectoryAtPath:appIconSetURL.path error:nil];
        NSImage *largestIcon = nil;
        CGFloat largestSize = 0;

        for (NSString *filename in contents) {
            NSString *lowercaseName = filename.lowercaseString;
            if ([lowercaseName hasSuffix:@".png"] || [lowercaseName hasSuffix:@".jpg"] || [lowercaseName hasSuffix:@".jpeg"]) {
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

    NSURL *plistURL = [appURL URLByAppendingPathComponent:@"Info.plist"];
    if (![fm fileExistsAtPath:plistURL.path]) {
        return [NSImage imageWithSystemSymbolName:@"app" accessibilityDescription:@"App"];
    }

    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfURL:plistURL];
    NSArray *iconFiles = plist[@"CFBundleIconFiles"];
    if (!iconFiles) {
        iconFiles = plist[@"CFBundleIcons"][@"CFBundlePrimaryIcon"][@"CFBundleIconFiles"];
    }

    if (iconFiles && iconFiles.count > 0) {
        NSString *iconPath = iconFiles.firstObject;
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

    return [NSImage imageWithSystemSymbolName:@"app.fill" accessibilityDescription:@"App"];
}

#pragma mark - Check OMSDK Info.plist

- (NSDictionary *)checkOMSDKInfoPlist:(NSURL *)appURL error:(NSError **)error {
    NSDictionary *plist = [self infoPlistForAppURL:appURL error:error];
    if (!plist) {
        return nil;
    }

    NSMutableDictionary *result = [NSMutableDictionary dictionary];

    NSDictionary *gamekeyScheme = [self firstURLSchemeInPlist:plist matching:^BOOL(NSString *scheme) {
        return [scheme hasPrefix:@"OM"] && scheme.length > 5;
    }];
    result[@"URLSchemes"] = @{
        @"exists": gamekeyScheme[@"exists"],
        @"hasGamekey": gamekeyScheme[@"matched"],
        @"gamekey": gamekeyScheme[@"value"],
        @"status": [gamekeyScheme[@"matched"] boolValue] ? @"✅ 已配置" : @"❌ 未配置"
    };

    NSDictionary *ats = plist[@"NSAppTransportSecurity"];
    BOOL allowsArbitraryLoads = [ats[@"NSAllowsArbitraryLoads"] boolValue];
    result[@"ATS"] = @{
        @"exists": @(ats != nil),
        @"allowsArbitraryLoads": @(allowsArbitraryLoads),
        @"status": allowsArbitraryLoads ? @"✅ 已允许" : @"❌ 未允许"
    };

    result[@"Privacy"] = @{
        @"appleMusic": [self plistValueCheckResult:plist[@"NSAppleMusicUsageDescription"]],
        @"camera": [self plistValueCheckResult:plist[@"NSCameraUsageDescription"]],
        @"photoLibrary": [self plistValueCheckResult:plist[@"NSPhotoLibraryUsageDescription"]]
    };

    result[@"QuerySchemes"] = [self querySchemeResultForPlist:plist
                                              requiredSchemes:@[@"mqq", @"sso4399", @"gamehotspot", @"weixinULAPI", @"wechat", @"weixin"]];

    return result;
}

#pragma mark - Check 3387 SDK Info.plist

- (NSDictionary *)check3387SDKInfoPlist:(NSURL *)appURL error:(NSError **)error {
    NSDictionary *plist = [self infoPlistForAppURL:appURL error:error];
    if (!plist) {
        return nil;
    }

    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    result[@"Camera"] = [self plistValueCheckResult:plist[@"NSCameraUsageDescription"]];
    result[@"Microphone"] = [self plistValueCheckResult:plist[@"NSMicrophoneUsageDescription"]];
    result[@"QuerySchemes"] = [self querySchemeResultForPlist:plist
                                              requiredSchemes:@[@"ssbqgame", @"weixin"]];

    NSDictionary *ttesScheme = [self firstURLSchemeInPlist:plist matching:^BOOL(NSString *scheme) {
        return [scheme hasPrefix:@"TTES"];
    }];
    result[@"URLSchemes"] = @{
        @"exists": ttesScheme[@"exists"],
        @"hasTTES": ttesScheme[@"matched"],
        @"ttesValue": ttesScheme[@"value"],
        @"status": [ttesScheme[@"matched"] boolValue] ? @"✅ 已配置" : @"❌ 未配置"
    };

    return result;
}

#pragma mark - Private Helpers

- (BOOL)validateIPAURL:(NSURL *)ipaURL error:(NSError **)error {
    if (!ipaURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"IPA 文件路径不能为空"
                                 details:nil];
        }
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:ipaURL.path]) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"IPA 文件不存在"
                                 details:ipaURL.path];
        }
        return NO;
    }

    if (![[ipaURL.pathExtension lowercaseString] isEqualToString:@"ipa"]) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"文件必须是以 .ipa 为扩展名的 IPA 文件"
                                 details:ipaURL.path];
        }
        return NO;
    }

    return YES;
}

- (BOOL)ensureDirectoryAtURL:(NSURL *)directoryURL emptyMessage:(NSString *)emptyMessage error:(NSError **)error {
    if (!directoryURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:emptyMessage
                                 details:nil];
        }
        return NO;
    }

    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDir = NO;
    if ([fm fileExistsAtPath:directoryURL.path isDirectory:&isDir]) {
        if (!isDir) {
            if (error) {
                *error = [self errorWithCode:IPAErrorInvalidFormat
                                     message:@"目标路径不是目录"
                                     details:directoryURL.path];
            }
            return NO;
        }
        return YES;
    }

    return [fm createDirectoryAtURL:directoryURL withIntermediateDirectories:YES attributes:nil error:error];
}

- (NSURL *)createUniqueExtractionDirectoryForIPA:(NSURL *)ipaURL inDirectory:(NSURL *)baseURL error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"yyyyMMdd-HHmmss";

    NSString *ipaName = [[ipaURL lastPathComponent] stringByDeletingPathExtension];
    NSString *safeName = [self safeDirectoryName:ipaName];
    NSString *baseName = [NSString stringWithFormat:@"%@_%@", safeName, [formatter stringFromDate:[NSDate date]]];

    for (NSInteger index = 0; index < 100; index++) {
        NSString *folderName = index == 0 ? baseName : [NSString stringWithFormat:@"%@-%ld", baseName, (long)index + 1];
        NSURL *candidateURL = [baseURL URLByAppendingPathComponent:folderName isDirectory:YES];
        if (![fm fileExistsAtPath:candidateURL.path]) {
            if ([fm createDirectoryAtURL:candidateURL withIntermediateDirectories:YES attributes:nil error:error]) {
                return candidateURL;
            }
            return nil;
        }
    }

    if (error) {
        *error = [self errorWithCode:IPAErrorExtractFailed
                             message:@"无法创建唯一的解压目录"
                             details:baseURL.path];
    }
    return nil;
}

- (NSString *)safeDirectoryName:(NSString *)name {
    NSString *trimmedName = [name stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmedName.length == 0) {
        return @"IPA";
    }

    NSMutableString *safeName = [trimmedName mutableCopy];
    [safeName replaceOccurrencesOfString:@"/" withString:@"-" options:0 range:NSMakeRange(0, safeName.length)];
    [safeName replaceOccurrencesOfString:@":" withString:@"-" options:0 range:NSMakeRange(0, safeName.length)];
    return safeName.length > 0 ? safeName : @"IPA";
}

- (BOOL)runTaskAtPath:(NSString *)launchPath
            arguments:(NSArray<NSString *> *)arguments
  currentDirectoryURL:(NSURL *)currentDirectoryURL
            errorCode:(IPAError)errorCode
         defaultError:(NSString *)defaultError
                error:(NSError **)error {
    return [self runTaskAtPath:launchPath
                     arguments:arguments
           currentDirectoryURL:currentDirectoryURL
                     errorCode:errorCode
                  defaultError:defaultError
                    outputData:nil
                         error:error];
}

- (BOOL)runTaskAtPath:(NSString *)launchPath
            arguments:(NSArray<NSString *> *)arguments
  currentDirectoryURL:(NSURL *)currentDirectoryURL
            errorCode:(IPAError)errorCode
         defaultError:(NSString *)defaultError
           outputData:(NSData * _Nullable * _Nullable)outputData
                error:(NSError **)error {
    NSTask *task = [[NSTask alloc] init];
    task.executableURL = [NSURL fileURLWithPath:launchPath];
    task.arguments = arguments;
    if (currentDirectoryURL) {
        task.currentDirectoryURL = currentDirectoryURL;
    }

    NSPipe *outputPipe = [NSPipe pipe];
    NSPipe *errorPipe = [NSPipe pipe];
    task.standardOutput = outputPipe;
    task.standardError = errorPipe;

    self.cancellationRequested = NO;
    self.currentTask = task;

    NSError *launchError = nil;
    if (![task launchAndReturnError:&launchError]) {
        self.currentTask = nil;
        if (error) {
            *error = [self errorWithCode:errorCode
                                 message:defaultError
                                 details:launchError.localizedDescription];
        }
        return NO;
    }

    NSMutableData *stdoutData = [NSMutableData data];
    NSMutableData *errorData = [NSMutableData data];
    dispatch_group_t readGroup = dispatch_group_create();

    dispatch_group_enter(readGroup);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSData *data = [outputPipe.fileHandleForReading readDataToEndOfFile];
        @synchronized (stdoutData) {
            [stdoutData appendData:data];
        }
        dispatch_group_leave(readGroup);
    });

    dispatch_group_enter(readGroup);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        NSData *data = [errorPipe.fileHandleForReading readDataToEndOfFile];
        @synchronized (errorData) {
            [errorData appendData:data];
        }
        dispatch_group_leave(readGroup);
    });

    [task waitUntilExit];
    dispatch_group_wait(readGroup, DISPATCH_TIME_FOREVER);

    BOOL wasCancelled = self.cancellationRequested;
    self.currentTask = nil;
    self.cancellationRequested = NO;

    if (wasCancelled) {
        if (error) {
            *error = [self errorWithCode:IPAErrorCancelled
                                 message:@"操作已取消"
                                 details:nil];
        }
        return NO;
    }

    if (task.terminationStatus != 0) {
        if (error) {
            NSString *details = [self taskOutputDetailsWithOutputData:stdoutData errorData:errorData];
            *error = [self errorWithCode:errorCode
                                 message:defaultError
                                 details:details];
        }
        return NO;
    }

    if (outputData) {
        *outputData = [stdoutData copy];
    }

    return YES;
}

- (NSString *)firstInfoPlistPathInZipList:(NSString *)fileList {
    NSArray<NSString *> *paths = [fileList componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *path in paths) {
        if ([path hasPrefix:@"Payload/"] && [path containsString:@".app/Info.plist"]) {
            return path;
        }
    }
    return nil;
}

- (NSImage *)previewIconForIPA:(NSURL *)ipaURL
                     plistPath:(NSString *)plistPath
                      fileList:(NSString *)fileList
                         plist:(NSDictionary *)plist {
    NSArray<NSString *> *iconFiles = [self iconFilesFromPlist:plist];
    if (iconFiles.count == 0 || fileList.length == 0) {
        return nil;
    }

    NSString *appPrefix = [plistPath stringByDeletingLastPathComponent];
    NSArray<NSString *> *paths = [fileList componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSString *iconPath = [self bestIconPathForIconFiles:iconFiles appPrefix:appPrefix paths:paths];
    if (iconPath.length == 0) {
        return nil;
    }

    NSData *iconData = nil;
    BOOL success = [self runTaskAtPath:@"/usr/bin/unzip"
                             arguments:@[@"-p", ipaURL.path, iconPath]
                   currentDirectoryURL:nil
                             errorCode:IPAErrorPlistParseFailed
                          defaultError:@"读取 App 图标失败"
                            outputData:&iconData
                                 error:nil];
    if (!success || iconData.length == 0) {
        return nil;
    }

    return [[NSImage alloc] initWithData:iconData];
}

- (NSArray<NSString *> *)iconFilesFromPlist:(NSDictionary *)plist {
    NSArray *iconFiles = plist[@"CFBundleIcons"][@"CFBundlePrimaryIcon"][@"CFBundleIconFiles"];
    if (!iconFiles || iconFiles.count == 0) {
        iconFiles = plist[@"CFBundleIconFiles"];
    }

    if (![iconFiles isKindOfClass:[NSArray class]]) {
        return @[];
    }

    return iconFiles;
}

- (NSString *)bestIconPathForIconFiles:(NSArray<NSString *> *)iconFiles
                             appPrefix:(NSString *)appPrefix
                                 paths:(NSArray<NSString *> *)paths {
    NSMutableArray<NSString *> *candidates = [NSMutableArray array];

    for (NSString *iconFile in iconFiles.reverseObjectEnumerator) {
        if (![iconFile isKindOfClass:[NSString class]] || iconFile.length == 0) {
            continue;
        }

        NSString *baseName = [iconFile stringByDeletingPathExtension];
        NSArray<NSString *> *names = @[
            iconFile,
            [baseName stringByAppendingString:@"@3x.png"],
            [baseName stringByAppendingString:@"@2x.png"],
            [baseName stringByAppendingString:@".png"]
        ];

        for (NSString *name in names) {
            NSString *candidate = [appPrefix stringByAppendingPathComponent:name];
            if ([paths containsObject:candidate]) {
                [candidates addObject:candidate];
            }
        }

        for (NSString *path in paths) {
            NSString *lastComponent = path.lastPathComponent;
            BOOL isImage = [[path.pathExtension lowercaseString] isEqualToString:@"png"];
            if ([path hasPrefix:appPrefix] && isImage && [lastComponent hasPrefix:baseName]) {
                [candidates addObject:path];
            }
        }
    }

    return candidates.firstObject;
}

- (NSString *)taskOutputDetailsWithOutputData:(NSData *)outputData errorData:(NSData *)errorData {
    NSString *stdoutText = [[NSString alloc] initWithData:outputData encoding:NSUTF8StringEncoding] ?: @"";
    NSString *stderrText = [[NSString alloc] initWithData:errorData encoding:NSUTF8StringEncoding] ?: @"";

    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if (stderrText.length > 0) {
        [parts addObject:[stderrText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]];
    }
    if (stdoutText.length > 0) {
        [parts addObject:[stdoutText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]];
    }

    return [parts componentsJoinedByString:@"\n"];
}

- (NSDictionary *)infoPlistForAppURL:(NSURL *)appURL error:(NSError **)error {
    if (!appURL) {
        if (error) {
            *error = [self errorWithCode:IPAErrorInvalidFormat
                                 message:@"app 路径不能为空"
                                 details:nil];
        }
        return nil;
    }

    NSURL *plistURL = [appURL URLByAppendingPathComponent:@"Info.plist"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:plistURL.path]) {
        if (error) {
            *error = [self errorWithCode:IPAErrorPlistParseFailed
                                 message:@"Info.plist 不存在"
                                 details:plistURL.path];
        }
        return nil;
    }

    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfURL:plistURL];
    if (!plist) {
        if (error) {
            *error = [self errorWithCode:IPAErrorPlistParseFailed
                                 message:@"Info.plist 解析失败"
                                 details:plistURL.path];
        }
        return nil;
    }

    return plist;
}

- (NSDictionary *)plistValueCheckResult:(id)value {
    BOOL exists = [value isKindOfClass:[NSString class]] ? [(NSString *)value length] > 0 : value != nil;
    return @{
        @"exists": @(exists),
        @"value": exists ? value : @"",
        @"status": exists ? @"✅ 已配置" : @"❌ 未配置"
    };
}

- (NSDictionary *)querySchemeResultForPlist:(NSDictionary *)plist requiredSchemes:(NSArray<NSString *> *)requiredSchemes {
    NSArray *querySchemes = plist[@"LSApplicationQueriesSchemes"];
    NSMutableArray *missingSchemes = [NSMutableArray array];
    NSMutableArray *foundSchemes = [NSMutableArray array];

    for (NSString *requiredScheme in requiredSchemes) {
        if ([querySchemes containsObject:requiredScheme]) {
            [foundSchemes addObject:requiredScheme];
        } else {
            [missingSchemes addObject:requiredScheme];
        }
    }

    return @{
        @"exists": @(querySchemes != nil),
        @"foundSchemes": foundSchemes,
        @"missingSchemes": missingSchemes,
        @"totalCount": @(requiredSchemes.count),
        @"foundCount": @(foundSchemes.count),
        @"status": missingSchemes.count == 0 ? @"✅ 完整" : [NSString stringWithFormat:@"⚠️ 缺少 %lu 项", (unsigned long)missingSchemes.count]
    };
}

- (NSDictionary *)firstURLSchemeInPlist:(NSDictionary *)plist matching:(BOOL (^)(NSString *scheme))matcher {
    NSArray *urlTypes = plist[@"CFBundleURLTypes"];
    BOOL hasURLTypes = urlTypes && urlTypes.count > 0;

    if (hasURLTypes) {
        for (NSDictionary *urlType in urlTypes) {
            NSArray *schemes = urlType[@"CFBundleURLSchemes"];
            for (NSString *scheme in schemes) {
                if (matcher(scheme)) {
                    return @{
                        @"exists": @(YES),
                        @"matched": @(YES),
                        @"value": scheme ?: @""
                    };
                }
            }
        }
    }

    return @{
        @"exists": @(hasURLTypes),
        @"matched": @(NO),
        @"value": @""
    };
}

- (NSError *)errorWithCode:(IPAError)code message:(NSString *)message details:(NSString *)details {
    NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
    userInfo[NSLocalizedDescriptionKey] = message ?: @"操作失败";
    if (details.length > 0) {
        userInfo[NSLocalizedFailureReasonErrorKey] = details;
    }
    return [NSError errorWithDomain:IPAErrorDomain code:code userInfo:userInfo];
}

@end
