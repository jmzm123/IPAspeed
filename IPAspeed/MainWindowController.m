// MainWindowController.m
#import "MainWindowController.h"
#import "Views/DropAreaView.h"
#import "Models/IPAModel.h"
#import "Services/IPAService.h"

@interface MainWindowController () <DropAreaViewDelegate>

@property (nonatomic, strong) NSView *contentView;
@property (nonatomic, strong) DropAreaView *dropAreaView;
@property (nonatomic, strong) NSImageView *iconImageView;
@property (nonatomic, strong) NSTextField *appNameLabel;
@property (nonatomic, strong) NSTextField *bundleLabel;
@property (nonatomic, strong) NSTextField *versionLabel;
@property (nonatomic, strong) NSTextField *iosVersionLabel;
@property (nonatomic, strong) NSTextField *sizeLabel;
@property (nonatomic, strong) NSTextField *pathTextField;
@property (nonatomic, strong) NSButton *browseButton;
@property (nonatomic, strong) NSButton *extractButton;
@property (nonatomic, strong) NSButton *removeEmbeddedButton;
@property (nonatomic, strong) NSButton *repackButton;
@property (nonatomic, strong) NSButton *openInFinderButton;
@property (nonatomic, strong) NSButton *openInVSCodeButton;
@property (nonatomic, strong) NSProgressIndicator *progressIndicator;
@property (nonatomic, strong) NSBox *infoBox;
@property (nonatomic, strong) NSBox *actionBox;

@property (nonatomic, strong) IPAModel *currentModel;
@property (nonatomic, strong) IPAService *ipaService;
@property (nonatomic, strong) NSURL *selectedOutputPath;

@end

@implementation MainWindowController

- (instancetype)init {
    self = [super init];
    if (self) {
        NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 680, 520)
                                                        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable
                                                          backing:NSBackingStoreBuffered
                                                            defer:NO];
        [window center];
        [window setTitle:@"IPAspeed"];
        [window setMinSize:NSMakeSize(600, 480)];
        self.window = window;

        self.ipaService = [[IPAService alloc] init];

        NSView *contentView = window.contentView;
        self.contentView = contentView;
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    NSView *contentView = self.contentView;

    // === 拖拽区域 ===
    self.dropAreaView = [[DropAreaView alloc] initWithFrame:NSZeroRect];
    self.dropAreaView.delegate = self;
    self.dropAreaView.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:self.dropAreaView];

    // === IPA 信息卡片 ===
    self.infoBox = [[NSBox alloc] init];
    self.infoBox.title = @"IPA 信息";
    self.infoBox.boxType = NSBoxPrimary;
    self.infoBox.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:self.infoBox];

    // 图标
    self.iconImageView = [[NSImageView alloc] initWithFrame:NSZeroRect];
    self.iconImageView.image = [NSImage imageNamed:NSImageNameApplicationIcon];
    self.iconImageView.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.iconImageView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.infoBox addSubview:self.iconImageView];

    // 应用名称
    self.appNameLabel = [self createInfoLabel:@"应用名称：-"];
    [self.infoBox addSubview:self.appNameLabel];

    // Bundle ID
    self.bundleLabel = [self createInfoLabel:@"Bundle ID：-"];
    [self.infoBox addSubview:self.bundleLabel];

    // 版本
    self.versionLabel = [self createInfoLabel:@"版本：-"];
    [self.infoBox addSubview:self.versionLabel];

    // 最低 iOS
    self.iosVersionLabel = [self createInfoLabel:@"最低 iOS：-"];
    [self.infoBox addSubview:self.iosVersionLabel];

    // 文件大小
    self.sizeLabel = [self createInfoLabel:@"文件大小：-"];
    [self.infoBox addSubview:self.sizeLabel];

    // === 输出设置卡片 ===
    NSBox *outputBox = [[NSBox alloc] init];
    outputBox.title = @"输出设置";
    outputBox.boxType = NSBoxPrimary;
    outputBox.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:outputBox];

    // 路径标签
    NSTextField *pathLabel = [NSTextField labelWithString:@"解压路径："];
    pathLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [outputBox addSubview:pathLabel];

    // 路径输入框
    self.pathTextField = [[NSTextField alloc] initWithFrame:NSZeroRect];
    self.pathTextField.placeholderString = @"请选择输出目录";
    self.pathTextField.translatesAutoresizingMaskIntoConstraints = NO;
    [outputBox addSubview:self.pathTextField];

    // 浏览按钮
    self.browseButton = [NSButton buttonWithTitle:@"选择…" target:self action:@selector(browsePath:)];
    self.browseButton.bezelStyle = NSBezelStyleRounded;
    self.browseButton.translatesAutoresizingMaskIntoConstraints = NO;
    [outputBox addSubview:self.browseButton];

    // === 操作卡片 ===
    self.actionBox = [[NSBox alloc] init];
    self.actionBox.title = @"操作";
    self.actionBox.boxType = NSBoxPrimary;
    self.actionBox.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:self.actionBox];

    // 解压按钮
    self.extractButton = [NSButton buttonWithTitle:@"解压 IPA" target:self action:@selector(extractIPA:)];
    self.extractButton.bezelStyle = NSBezelStyleRounded;
    self.extractButton.keyEquivalent = @"\r";
    self.extractButton.enabled = NO;
    self.extractButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionBox addSubview:self.extractButton];

    // 删除 embedded 按钮
    self.removeEmbeddedButton = [NSButton buttonWithTitle:@"删除所有 embedded" target:self action:@selector(removeEmbedded:)];
    self.removeEmbeddedButton.bezelStyle = NSBezelStyleRounded;
    self.removeEmbeddedButton.enabled = NO;
    self.removeEmbeddedButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionBox addSubview:self.removeEmbeddedButton];

    // 打包按钮
    self.repackButton = [NSButton buttonWithTitle:@"打包为 app.ipa" target:self action:@selector(repackIPA:)];
    self.repackButton.bezelStyle = NSBezelStyleRounded;
    self.repackButton.enabled = NO;
    self.repackButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionBox addSubview:self.repackButton];

    // 打开方式按钮 - 在访达中打开
    self.openInFinderButton = [NSButton buttonWithTitle:@"在访达中打开" target:self action:@selector(openInFinder:)];
    self.openInFinderButton.bezelStyle = NSBezelStyleRounded;
    self.openInFinderButton.enabled = NO;
    self.openInFinderButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionBox addSubview:self.openInFinderButton];

    // 打开方式按钮 - 用 VSCode 打开
    self.openInVSCodeButton = [NSButton buttonWithTitle:@"用 VSCode 打开" target:self action:@selector(openInVSCode:)];
    self.openInVSCodeButton.bezelStyle = NSBezelStyleRounded;
    self.openInVSCodeButton.enabled = NO;
    self.openInVSCodeButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionBox addSubview:self.openInVSCodeButton];

    // 进度指示器
    self.progressIndicator = [[NSProgressIndicator alloc] initWithFrame:NSZeroRect];
    self.progressIndicator.style = NSProgressIndicatorStyleSpinning;
    self.progressIndicator.controlSize = NSControlSizeSmall;
    self.progressIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    self.progressIndicator.hidden = YES;
    [contentView addSubview:self.progressIndicator];

    // === 约束 ===
    [NSLayoutConstraint activateConstraints:@[
        // 拖拽区域
        [self.dropAreaView.topAnchor constraintEqualToAnchor:contentView.topAnchor constant:16],
        [self.dropAreaView.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:16],
        [self.dropAreaView.trailingAnchor constraintEqualToAnchor:contentView.trailingAnchor constant:-16],
        [self.dropAreaView.heightAnchor constraintEqualToConstant:140],

        // IPA 信息卡片
        [self.infoBox.topAnchor constraintEqualToAnchor:self.dropAreaView.bottomAnchor constant:16],
        [self.infoBox.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:16],
        [self.infoBox.trailingAnchor constraintEqualToAnchor:contentView.trailingAnchor constant:-16],

        // 图标
        [self.iconImageView.topAnchor constraintEqualToAnchor:self.infoBox.topAnchor constant:32],
        [self.iconImageView.leadingAnchor constraintEqualToAnchor:self.infoBox.leadingAnchor constant:16],
        [self.iconImageView.widthAnchor constraintEqualToConstant:64],
        [self.iconImageView.heightAnchor constraintEqualToConstant:64],
        [self.iconImageView.bottomAnchor constraintLessThanOrEqualToAnchor:self.infoBox.bottomAnchor constant:-16],

        // 信息标签（右侧列）
        [self.appNameLabel.topAnchor constraintEqualToAnchor:self.iconImageView.topAnchor],
        [self.appNameLabel.leadingAnchor constraintEqualToAnchor:self.iconImageView.trailingAnchor constant:16],
        [self.appNameLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.infoBox.trailingAnchor constant:-16],

        [self.bundleLabel.topAnchor constraintEqualToAnchor:self.appNameLabel.bottomAnchor constant:8],
        [self.bundleLabel.leadingAnchor constraintEqualToAnchor:self.appNameLabel.leadingAnchor],
        [self.bundleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.infoBox.trailingAnchor constant:-16],

        [self.versionLabel.topAnchor constraintEqualToAnchor:self.bundleLabel.bottomAnchor constant:8],
        [self.versionLabel.leadingAnchor constraintEqualToAnchor:self.appNameLabel.leadingAnchor],
        [self.versionLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.infoBox.trailingAnchor constant:-16],

        [self.iosVersionLabel.topAnchor constraintEqualToAnchor:self.versionLabel.bottomAnchor constant:8],
        [self.iosVersionLabel.leadingAnchor constraintEqualToAnchor:self.appNameLabel.leadingAnchor],
        [self.iosVersionLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.infoBox.trailingAnchor constant:-16],

        [self.sizeLabel.topAnchor constraintEqualToAnchor:self.iosVersionLabel.bottomAnchor constant:8],
        [self.sizeLabel.leadingAnchor constraintEqualToAnchor:self.appNameLabel.leadingAnchor],
        [self.sizeLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.infoBox.trailingAnchor constant:-16],
        [self.sizeLabel.bottomAnchor constraintLessThanOrEqualToAnchor:self.infoBox.bottomAnchor constant:-16],

        // 输出设置卡片
        [outputBox.topAnchor constraintEqualToAnchor:self.infoBox.bottomAnchor constant:16],
        [outputBox.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:16],
        [outputBox.trailingAnchor constraintEqualToAnchor:contentView.trailingAnchor constant:-16],

        [pathLabel.topAnchor constraintEqualToAnchor:outputBox.topAnchor constant:32],
        [pathLabel.leadingAnchor constraintEqualToAnchor:outputBox.leadingAnchor constant:16],
        [pathLabel.widthAnchor constraintEqualToConstant:70],

        [self.pathTextField.centerYAnchor constraintEqualToAnchor:pathLabel.centerYAnchor],
        [self.pathTextField.leadingAnchor constraintEqualToAnchor:pathLabel.trailingAnchor constant:8],
        [self.pathTextField.trailingAnchor constraintEqualToAnchor:self.browseButton.leadingAnchor constant:-8],

        [self.browseButton.centerYAnchor constraintEqualToAnchor:pathLabel.centerYAnchor],
        [self.browseButton.trailingAnchor constraintEqualToAnchor:outputBox.trailingAnchor constant:-16],
        [self.browseButton.widthAnchor constraintEqualToConstant:80],
        [self.browseButton.bottomAnchor constraintLessThanOrEqualToAnchor:outputBox.bottomAnchor constant:-16],

        // 操作卡片
        [self.actionBox.topAnchor constraintEqualToAnchor:outputBox.bottomAnchor constant:16],
        [self.actionBox.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:16],
        [self.actionBox.trailingAnchor constraintEqualToAnchor:contentView.trailingAnchor constant:-16],

        [self.extractButton.topAnchor constraintEqualToAnchor:self.actionBox.topAnchor constant:32],
        [self.extractButton.leadingAnchor constraintEqualToAnchor:self.actionBox.leadingAnchor constant:16],
        [self.extractButton.widthAnchor constraintEqualToConstant:120],

        [self.removeEmbeddedButton.centerYAnchor constraintEqualToAnchor:self.extractButton.centerYAnchor],
        [self.removeEmbeddedButton.centerXAnchor constraintEqualToAnchor:self.actionBox.centerXAnchor],

        [self.repackButton.centerYAnchor constraintEqualToAnchor:self.extractButton.centerYAnchor],
        [self.repackButton.trailingAnchor constraintEqualToAnchor:self.actionBox.trailingAnchor constant:-16],
        [self.repackButton.widthAnchor constraintEqualToConstant:130],

        // 打开方式按钮（第二行）
        [self.openInFinderButton.topAnchor constraintEqualToAnchor:self.extractButton.bottomAnchor constant:12],
        [self.openInFinderButton.leadingAnchor constraintEqualToAnchor:self.actionBox.leadingAnchor constant:16],
        [self.openInFinderButton.widthAnchor constraintEqualToConstant:140],
        [self.openInFinderButton.bottomAnchor constraintLessThanOrEqualToAnchor:self.actionBox.bottomAnchor constant:-16],

        [self.openInVSCodeButton.centerYAnchor constraintEqualToAnchor:self.openInFinderButton.centerYAnchor],
        [self.openInVSCodeButton.leadingAnchor constraintEqualToAnchor:self.openInFinderButton.trailingAnchor constant:12],
        [self.openInVSCodeButton.widthAnchor constraintEqualToConstant:140],

        // 进度指示器
        [self.progressIndicator.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.progressIndicator.topAnchor constraintEqualToAnchor:self.actionBox.bottomAnchor constant:12],
        [self.progressIndicator.bottomAnchor constraintLessThanOrEqualToAnchor:contentView.bottomAnchor constant:-12],
    ]];
}

- (NSTextField *)createInfoLabel:(NSString *)text {
    NSTextField *label = [[NSTextField alloc] initWithFrame:NSZeroRect];
    label.stringValue = text;
    label.editable = NO;
    label.selectable = YES;
    label.bezeled = NO;
    label.drawsBackground = NO;
    label.font = [NSFont systemFontOfSize:13];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

#pragma mark - Actions

- (void)browsePath:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = NO;
    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"选择";

    if ([panel runModal] == NSModalResponseOK) {
        self.selectedOutputPath = panel.URL;
        self.pathTextField.stringValue = panel.URL.path;
        self.extractButton.enabled = (self.currentModel != nil);
    }
}

- (void)extractIPA:(id)sender {
    if (!self.currentModel || !self.selectedOutputPath) {
        [self showAlert:@"错误" message:@"请先拖拽 IPA 文件并选择输出路径"];
        return;
    }

    self.progressIndicator.hidden = NO;
    [self.progressIndicator startAnimation:nil];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSURL *appURL = [self.ipaService extractIPA:self.currentModel.fileURL
                                              toURL:self.selectedOutputPath
                                              error:&error];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self.progressIndicator stopAnimation:nil];
            self.progressIndicator.hidden = YES;

            if (appURL) {
                self.currentModel.extractedPath = appURL;
                self.currentModel.isExtracted = YES;

                // 解析详细信息
                [self parseAndDisplayIPAInfo:appURL];

                // 启用操作按钮
                self.removeEmbeddedButton.enabled = YES;
                self.repackButton.enabled = YES;
                self.openInFinderButton.enabled = YES;
                self.openInVSCodeButton.enabled = YES;

                // 显示成功提示
                [self showAlert:@"解压成功" message:@"IPA 已解压，可以使用下方按钮打开"];
            } else {
                [self showAlert:@"解压失败" message:error.localizedDescription ?: @"未知错误"];
            }
        });
    });
}

- (void)parseAndDisplayIPAInfo:(NSURL *)appURL {
    NSError *error = nil;
    NSDictionary *info = [self.ipaService parseIPAInfo:appURL error:&error];

    if (info) {
        self.currentModel.bundleID = info[@"bundleID"];
        self.currentModel.appName = info[@"appName"];
        self.currentModel.shortVersion = info[@"shortVersion"];
        self.currentModel.buildVersion = info[@"buildVersion"];
        self.currentModel.minOSVersion = info[@"minOSVersion"];

        self.appNameLabel.stringValue = [NSString stringWithFormat:@"应用名称：%@", self.currentModel.appName];
        self.bundleLabel.stringValue = [NSString stringWithFormat:@"Bundle ID：%@", self.currentModel.bundleID];
        self.versionLabel.stringValue = [NSString stringWithFormat:@"版本：%@ (%@)", self.currentModel.shortVersion, self.currentModel.buildVersion];
        self.iosVersionLabel.stringValue = [NSString stringWithFormat:@"最低 iOS：%@", self.currentModel.minOSVersion];
    }
}

- (void)removeEmbedded:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA"];
        return;
    }

    self.progressIndicator.hidden = NO;
    [self.progressIndicator startAnimation:nil];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSArray *deletedFiles = [self.ipaService removeAllEmbeddedProvisions:self.currentModel.extractedPath
                                                                        error:&error];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self.progressIndicator stopAnimation:nil];
            self.progressIndicator.hidden = YES;

            if (deletedFiles.count > 0) {
                NSString *fileList = [deletedFiles componentsJoinedByString:@"\n"];
                [self showAlert:@"删除成功"
                        message:[NSString stringWithFormat:@"已删除 %lu 个 embedded.mobileprovision 文件:\n\n%@",
                                (unsigned long)deletedFiles.count, fileList]];
            } else if (error) {
                [self showAlert:@"删除失败" message:error.localizedDescription];
            } else {
                [self showAlert:@"提示" message:@"未找到任何 embedded.mobileprovision 文件"];
            }
        });
    });
}

- (void)repackIPA:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA"];
        return;
    }

    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = NO;
    panel.canChooseDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"保存";
    panel.message = @"选择保存 app.ipa 的位置";

    if ([panel runModal] == NSModalResponseOK) {
        self.progressIndicator.hidden = NO;
        [self.progressIndicator startAnimation:nil];

        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            NSError *error = nil;
            BOOL success = [self.ipaService repackAsAppIPA:self.currentModel.extractedPath
                                               toDirectory:panel.URL
                                                     error:&error];

            dispatch_async(dispatch_get_main_queue(), ^{
                [self.progressIndicator stopAnimation:nil];
                self.progressIndicator.hidden = YES;

                if (success) {
                    NSURL *outputFile = [panel.URL URLByAppendingPathComponent:@"app.ipa"];
                    [self showAlert:@"打包成功"
                            message:[NSString stringWithFormat:@"已保存到: %@", outputFile.path]];
                } else {
                    [self showAlert:@"打包失败" message:error.localizedDescription];
                }
            });
        });
    }
}

- (void)openInFinder:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA"];
        return;
    }
    // 打开 .app 目录
    [[NSWorkspace sharedWorkspace] openURL:self.currentModel.extractedPath];
}

- (void)openInVSCode:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA"];
        return;
    }
    // 用 VSCode 打开 .app 目录
    [self.ipaService openWithVSCode:self.currentModel.extractedPath.path];
}

#pragma mark - DropAreaViewDelegate

- (void)dropAreaView:(DropAreaView *)view didReceiveFile:(NSURL *)fileURL {
    self.currentModel = [[IPAModel alloc] initWithFileURL:fileURL];
    [self.currentModel parseInfo:nil];

    // 更新界面显示文件名
    NSString *fileName = fileURL.lastPathComponent;
    NSString *sizeStr = [NSByteCountFormatter stringFromByteCount:self.currentModel.fileSize
                                                       countStyle:NSByteCountFormatterCountStyleFile];

    self.sizeLabel.stringValue = [NSString stringWithFormat:@"文件大小：%@", sizeStr];

    // 如果有已选择的输出路径，启用解压按钮
    self.extractButton.enabled = (self.selectedOutputPath != nil);
}

#pragma mark - Helper

- (void)showAlert:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message;
    [alert runModal];
}

@end
