// MainWindowController.m
#import "MainWindowController.h"
#import "Views/DropAreaView.h"
#import "Models/IPAModel.h"
#import "Services/IPAService.h"
#import <Masonry/Masonry.h>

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
@property (nonatomic, strong) NSButton *stopButton;
@property (nonatomic, strong) NSButton *removeEmbeddedButton;
@property (nonatomic, strong) NSButton *repackButton;
@property (nonatomic, strong) NSButton *openInFinderButton;
@property (nonatomic, strong) NSButton *openInVSCodeButton;
@property (nonatomic, strong) NSProgressIndicator *progressIndicator;
@property (nonatomic, strong) NSBox *infoBox;
@property (nonatomic, strong) NSBox *actionBox;
@property (nonatomic, strong) NSTextField *usageTipLabel;
@property (nonatomic, strong) NSButton *exportPlistButton;
@property (nonatomic, strong) NSButton *checkOMSDKPlistButton;
@property (nonatomic, strong) NSScrollView *logScrollView;
@property (nonatomic, strong) NSTextView *logTextView;

@property (nonatomic, strong) IPAModel *currentModel;
@property (nonatomic, strong) IPAService *ipaService;
@property (nonatomic, strong) NSURL *selectedOutputPath;
@property (nonatomic, assign) BOOL isOperationRunning;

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

- (void)windowDidLoad {
    [super windowDidLoad];
    
    // 延迟初始化日志，确保视图已完全设置
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self log:@"IPAspeed 已启动"];
        [self log:@"拖入 IPA 文件开始操作"];
    });
}

- (void)setupUI {
    NSView *contentView = self.contentView;

    // === 顶部提示栏 ===
    NSView *tipBar = [[NSView alloc] init];
    tipBar.translatesAutoresizingMaskIntoConstraints = NO;
    tipBar.wantsLayer = YES;
    tipBar.layer.backgroundColor = [[NSColor colorWithCalibratedRed:0.95 green:0.97 blue:1.0 alpha:1.0] CGColor];
    tipBar.layer.cornerRadius = 8;
    [contentView addSubview:tipBar];

    // 使用方法提示 - 使用系统图标
    NSImageView *tipIcon = [[NSImageView alloc] initWithFrame:NSZeroRect];
    tipIcon.image = [NSImage imageWithSystemSymbolName:@"info.circle" accessibilityDescription:nil];
    tipIcon.contentTintColor = [NSColor systemBlueColor];
    tipIcon.translatesAutoresizingMaskIntoConstraints = NO;
    [tipBar addSubview:tipIcon];

    self.usageTipLabel = [[NSTextField alloc] initWithFrame:NSZeroRect];
    self.usageTipLabel.stringValue = @"拖拽 IPA 文件 → 选择输出路径 → 点击解压";
    self.usageTipLabel.editable = NO;
    self.usageTipLabel.bezeled = NO;
    self.usageTipLabel.drawsBackground = NO;
    self.usageTipLabel.font = [NSFont systemFontOfSize:13];
    self.usageTipLabel.textColor = [NSColor secondaryLabelColor];
    self.usageTipLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [tipBar addSubview:self.usageTipLabel];

    // 提示栏约束
    [NSLayoutConstraint activateConstraints:@[
        [tipBar.topAnchor constraintEqualToAnchor:contentView.topAnchor constant:12],
        [tipBar.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:16],
        [tipBar.trailingAnchor constraintEqualToAnchor:contentView.trailingAnchor constant:-16],
        [tipBar.heightAnchor constraintEqualToConstant:36],

        [tipIcon.centerYAnchor constraintEqualToAnchor:tipBar.centerYAnchor],
        [tipIcon.leadingAnchor constraintEqualToAnchor:tipBar.leadingAnchor constant:12],
        [tipIcon.widthAnchor constraintEqualToConstant:18],
        [tipIcon.heightAnchor constraintEqualToConstant:18],

        [self.usageTipLabel.centerYAnchor constraintEqualToAnchor:tipBar.centerYAnchor],
        [self.usageTipLabel.leadingAnchor constraintEqualToAnchor:tipIcon.trailingAnchor constant:8],
        [self.usageTipLabel.trailingAnchor constraintLessThanOrEqualToAnchor:tipBar.trailingAnchor constant:-12],
    ]];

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

    // 导出 Info.plist 按钮
    self.exportPlistButton = [NSButton buttonWithTitle:@"导出 Info.plist" target:self action:@selector(exportInfoPlist:)];
    self.exportPlistButton.bezelStyle = NSBezelStyleRounded;
    self.exportPlistButton.enabled = NO;
    self.exportPlistButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionBox addSubview:self.exportPlistButton];

    // 检查 OMSDK Info.plist 按钮
    self.checkOMSDKPlistButton = [NSButton buttonWithTitle:@"检查 OMSDK Info.plist" target:self action:@selector(checkOMSDKPlist:)];
    self.checkOMSDKPlistButton.bezelStyle = NSBezelStyleRounded;
    self.checkOMSDKPlistButton.enabled = NO;
    self.checkOMSDKPlistButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.actionBox addSubview:self.checkOMSDKPlistButton];

    // 进度指示器
    self.progressIndicator = [[NSProgressIndicator alloc] initWithFrame:NSZeroRect];
    self.progressIndicator.style = NSProgressIndicatorStyleSpinning;
    self.progressIndicator.controlSize = NSControlSizeSmall;
    self.progressIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    self.progressIndicator.hidden = YES;
    [contentView addSubview:self.progressIndicator];

    // 停止按钮
    self.stopButton = [NSButton buttonWithTitle:@"停止" target:self action:@selector(stopOperation:)];
    self.stopButton.bezelStyle = NSBezelStyleRounded;
    self.stopButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.stopButton.hidden = YES;
    [contentView addSubview:self.stopButton];

    // === 日志区域 ===
    self.logScrollView = [[NSScrollView alloc] init];
    self.logScrollView.hasVerticalScroller = YES;
    self.logScrollView.hasHorizontalScroller = NO;
    self.logScrollView.borderType = NSBezelBorder;
    self.logScrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.logScrollView.drawsBackground = YES;
    self.logScrollView.backgroundColor = [NSColor whiteColor];
    [contentView addSubview:self.logScrollView];

    self.logTextView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    self.logTextView.editable = NO;
    self.logTextView.selectable = YES;
    self.logTextView.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
    self.logTextView.backgroundColor = [NSColor whiteColor];
    self.logTextView.textColor = [NSColor blackColor];
    self.logTextView.textContainerInset = NSMakeSize(8, 8);
    self.logTextView.maxSize = NSMakeSize(FLT_MAX, FLT_MAX);
    self.logTextView.verticallyResizable = YES;
    self.logTextView.textContainer.heightTracksTextView = NO;
    self.logTextView.autoresizingMask = NSViewWidthSizable;
    self.logScrollView.documentView = self.logTextView;

    // 版本信息标签
    NSTextField *versionLabel = [[NSTextField alloc] initWithFrame:NSZeroRect];
    versionLabel.stringValue = @"IPAspeed v2.0";
    versionLabel.editable = NO;
    versionLabel.bezeled = NO;
    versionLabel.drawsBackground = NO;
    versionLabel.font = [NSFont systemFontOfSize:11];
    versionLabel.textColor = [NSColor tertiaryLabelColor];
    versionLabel.alignment = NSTextAlignmentCenter;
    versionLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [contentView addSubview:versionLabel];

    // === 约束 ===
    // 顶部提示栏
    [tipBar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(16);
        make.left.equalTo(contentView).offset(16);
        make.right.equalTo(contentView).offset(-16);
        make.height.greaterThanOrEqualTo(@40);
    }];

    // 拖拽区域
    [self.dropAreaView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(tipBar.mas_bottom).offset(12);
        make.left.equalTo(contentView).offset(16);
        make.right.equalTo(contentView).offset(-16);
        make.height.equalTo(@140);
    }];

    // IPA 信息卡片
    [self.infoBox mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.dropAreaView.mas_bottom).offset(16);
        make.left.equalTo(contentView).offset(16);
        make.right.equalTo(contentView).offset(-16);
    }];

    // 图标
    [self.iconImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.infoBox).offset(32);
        make.left.equalTo(self.infoBox).offset(16);
        make.size.mas_equalTo(CGSizeMake(64, 64));
        make.bottom.lessThanOrEqualTo(self.infoBox).offset(-16);
    }];

    // 信息标签
    [self.appNameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.iconImageView);
        make.left.equalTo(self.iconImageView.mas_right).offset(16);
        make.right.lessThanOrEqualTo(self.infoBox).offset(-16);
    }];

    [self.bundleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.appNameLabel.mas_bottom).offset(8);
        make.left.right.equalTo(self.appNameLabel);
    }];

    [self.versionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.bundleLabel.mas_bottom).offset(8);
        make.left.right.equalTo(self.appNameLabel);
    }];

    [self.iosVersionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.versionLabel.mas_bottom).offset(8);
        make.left.right.equalTo(self.appNameLabel);
    }];

    [self.sizeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.iosVersionLabel.mas_bottom).offset(8);
        make.left.right.equalTo(self.appNameLabel);
        make.bottom.lessThanOrEqualTo(self.infoBox).offset(-16);
    }];

    // 输出设置卡片
    [outputBox mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.infoBox.mas_bottom).offset(16);
        make.left.equalTo(contentView).offset(16);
        make.right.equalTo(contentView).offset(-16);
    }];

    [pathLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(outputBox).offset(32);
        make.left.equalTo(outputBox).offset(16);
        make.width.mas_equalTo(70);
    }];

    [self.pathTextField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(pathLabel);
        make.left.equalTo(pathLabel.mas_right).offset(8);
        make.right.equalTo(self.browseButton.mas_left).offset(-8);
    }];

    [self.browseButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(pathLabel);
        make.right.equalTo(outputBox).offset(-16);
        make.width.mas_equalTo(80);
        make.bottom.lessThanOrEqualTo(outputBox).offset(-16);
    }];

    // 操作卡片
    [self.actionBox mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(outputBox.mas_bottom).offset(16);
        make.left.equalTo(contentView).offset(16);
        make.right.equalTo(contentView).offset(-16);
    }];

    // 第一行按钮
    [self.extractButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.actionBox).offset(32);
        make.left.equalTo(self.actionBox).offset(16);
        make.width.mas_equalTo(140);
    }];

    [self.removeEmbeddedButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.extractButton);
        make.centerX.equalTo(self.actionBox);
        make.width.mas_equalTo(140);
    }];

    [self.repackButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.extractButton);
        make.right.equalTo(self.actionBox).offset(-16);
        make.width.mas_equalTo(140);
    }];

    // 第二行按钮
    [self.openInFinderButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.extractButton.mas_bottom).offset(12);
        make.left.equalTo(self.actionBox).offset(16);
        make.width.mas_equalTo(140);
    }];

    [self.openInVSCodeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.openInFinderButton);
        make.centerX.equalTo(self.actionBox);
        make.width.mas_equalTo(140);
    }];

    [self.exportPlistButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.openInFinderButton);
        make.right.equalTo(self.actionBox).offset(-16);
        make.width.mas_equalTo(140);
    }];

    // 第三行按钮
    [self.checkOMSDKPlistButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.exportPlistButton.mas_bottom).offset(12);
        make.centerX.equalTo(self.actionBox);
        make.width.mas_equalTo(200);
        make.bottom.lessThanOrEqualTo(self.actionBox).offset(-16);
    }];

    // 进度指示器和停止按钮
    [self.progressIndicator mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.actionBox.mas_bottom).offset(12);
        make.centerX.equalTo(contentView).offset(-40);
    }];

    [self.stopButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.progressIndicator.mas_right).offset(12);
        make.centerY.equalTo(self.progressIndicator);
        make.width.mas_equalTo(60);
    }];

    // 日志区域
    [self.logScrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.progressIndicator.mas_bottom).offset(8);
        make.left.equalTo(contentView).offset(16);
        make.right.equalTo(contentView).offset(-16);
        make.height.mas_equalTo(140);
    }];

    // 版本信息
    [versionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(contentView);
        make.bottom.equalTo(contentView).offset(-8);
        make.top.greaterThanOrEqualTo(self.logScrollView.mas_bottom).offset(8);
    }];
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

- (void)stopOperation:(id)sender {
    if (self.isOperationRunning) {
        [self log:@"正在停止操作..."];
        [self.ipaService cancelCurrentTask];
        self.isOperationRunning = NO;

        dispatch_async(dispatch_get_main_queue(), ^{
            [self.progressIndicator stopAnimation:nil];
            self.progressIndicator.hidden = YES;
            self.stopButton.hidden = YES;
            [self log:@"操作已停止"];
        });
    }
}

- (void)browsePath:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = NO;
    panel.canChooseDirectories = YES;
    panel.canCreateDirectories = YES;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"选择";
    panel.message = @"选择 IPA 文件的解压输出路径";

    if ([panel runModal] == NSModalResponseOK) {
        NSURL *selectedPath = panel.URL;

        // 检查是否已存在 Payload 文件夹
        NSFileManager *fm = [NSFileManager defaultManager];
        NSURL *payloadURL = [selectedPath URLByAppendingPathComponent:@"Payload"];

        if ([fm fileExistsAtPath:payloadURL.path]) {
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = @"路径已包含 Payload 文件夹";
            alert.informativeText = @"该目录下已经存在 Payload 文件夹，可能是之前解压的 IPA 文件。请选择一个空目录或重新选择路径。";
            [alert addButtonWithTitle:@"重新选择"];
            [alert addButtonWithTitle:@"继续使用此路径"];

            NSModalResponse response = [alert runModal];
            if (response == NSAlertFirstButtonReturn) {
                // 用户选择重新选择
                [self browsePath:sender];
                return;
            }
        }

        self.selectedOutputPath = selectedPath;
        self.pathTextField.stringValue = selectedPath.path;
        self.extractButton.enabled = (self.currentModel != nil);
    }
}

- (void)extractIPA:(id)sender {
    if (!self.currentModel || !self.selectedOutputPath) {
        [self showAlert:@"错误" message:@"请先导入 IPA 文件并选择输出路径"];
        return;
    }

    // 检查是否已经解压过这个文件
    if (self.currentModel.isExtracted && [self.currentModel.extractedPath.path containsString:self.selectedOutputPath.path]) {
        [self showAlert:@"提示" message:@"当前 IPA 已经解压到此目录，可以使用下方按钮进行其他操作"];
        return;
    }

    [self clearLog];
    [self log:@"========================================"];
    [self log:@"开始解压 IPA..."];
    [self log:[NSString stringWithFormat:@"文件: %@", self.currentModel.fileURL.path]];
    [self log:[NSString stringWithFormat:@"目标: %@", self.selectedOutputPath.path]];
    [self log:@"========================================"];

    self.isOperationRunning = YES;
    self.progressIndicator.hidden = NO;
    [self.progressIndicator startAnimation:nil];
    self.stopButton.hidden = NO;

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSURL *appURL = [self.ipaService extractIPA:self.currentModel.fileURL
                                              toURL:self.selectedOutputPath
                                              error:&error];

        dispatch_async(dispatch_get_main_queue(), ^{
            [self.progressIndicator stopAnimation:nil];
            self.progressIndicator.hidden = YES;
            self.stopButton.hidden = YES;
            self.isOperationRunning = NO;

            if (appURL) {
                self.currentModel.extractedPath = appURL;
                self.currentModel.isExtracted = YES;

                [self log:@"========================================"];
                [self log:@"✓ 解压成功!"];
                [self log:[NSString stringWithFormat:@"App 路径: %@", appURL.path]];
                [self log:@"========================================"];

                // 解析详细信息
                [self parseAndDisplayIPAInfo:appURL];

                // 启用操作按钮
                self.removeEmbeddedButton.enabled = YES;
                self.repackButton.enabled = YES;
                self.openInFinderButton.enabled = YES;
                self.openInVSCodeButton.enabled = YES;
                self.exportPlistButton.enabled = YES;
                self.checkOMSDKPlistButton.enabled = YES;

                // 显示成功提示
                [self showAlert:@"解压成功" message:@"IPA 已解压，可以使用下方按钮打开"];
            } else {
                [self log:@"========================================"];
                [self log:[NSString stringWithFormat:@"✗ 解压失败: %@", error.localizedDescription ?: @"未知错误"]];
                [self log:@"========================================"];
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

    // 提取并显示 app 图标
    NSImage *appIcon = [self.ipaService extractAppIcon:appURL error:&error];
    if (appIcon) {
        self.iconImageView.image = appIcon;
    }
}

- (void)removeEmbedded:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA"];
        return;
    }

    [self log:@"========================================"];
    [self log:@"开始递归删除 embedded.mobileprovision 文件..."];
    [self log:@"========================================"];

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
                [self log:[NSString stringWithFormat:@"✓ 成功删除 %lu 个 embedded.mobileprovision 文件", (unsigned long)deletedFiles.count]];
                for (NSString *file in deletedFiles) {
                    [self log:[NSString stringWithFormat:@"  - %@", file]];
                }
                [self log:@"========================================"];
                NSString *fileList = [deletedFiles componentsJoinedByString:@"\n"];
                [self showAlert:@"删除成功"
                        message:[NSString stringWithFormat:@"已删除 %lu 个 embedded.mobileprovision 文件:\n\n%@",
                                (unsigned long)deletedFiles.count, fileList]];
            } else if (error) {
                [self log:[NSString stringWithFormat:@"✗ 删除失败: %@", error.localizedDescription]];
                [self log:@"========================================"];
                [self showAlert:@"删除失败" message:error.localizedDescription];
            } else {
                [self log:@"未找到任何 embedded.mobileprovision 文件"];
                [self log:@"========================================"];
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
        NSURL *destDir = panel.URL;
        [self log:@"========================================"];
        [self log:@"开始重新打包为 app.ipa..."];
        [self log:[NSString stringWithFormat:@"源目录: %@", self.currentModel.extractedPath.path]];
        [self log:[NSString stringWithFormat:@"目标目录: %@", destDir.path]];
        [self log:@"========================================"];

        self.isOperationRunning = YES;
        self.progressIndicator.hidden = NO;
        [self.progressIndicator startAnimation:nil];
        self.stopButton.hidden = NO;

        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            NSError *error = nil;
            BOOL success = [self.ipaService repackAsAppIPA:self.currentModel.extractedPath
                                               toDirectory:destDir
                                                     error:&error];

            dispatch_async(dispatch_get_main_queue(), ^{
                [self.progressIndicator stopAnimation:nil];
                self.progressIndicator.hidden = YES;
                self.stopButton.hidden = YES;
                self.isOperationRunning = NO;

                if (success) {
                    NSURL *outputFile = [destDir URLByAppendingPathComponent:@"app.ipa"];
                    [self log:@"========================================"];
                    [self log:[NSString stringWithFormat:@"✓ 打包成功!"]];
                    [self log:[NSString stringWithFormat:@"输出文件: %@", outputFile.path]];
                    [self log:@"========================================"];
                    [self showAlert:@"打包成功"
                            message:[NSString stringWithFormat:@"已保存到: %@", outputFile.path]];
                } else {
                    [self log:@"========================================"];
                    [self log:[NSString stringWithFormat:@"✗ 打包失败: %@", error.localizedDescription]];
                    [self log:@"========================================"];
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

- (void)exportInfoPlist:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA"];
        return;
    }

    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.nameFieldStringValue = @"Info.plist";
    panel.prompt = @"导出";

    if ([panel runModal] == NSModalResponseOK) {
        NSError *error = nil;
        if ([self.ipaService exportInfoPlist:self.currentModel.extractedPath toURL:panel.URL error:&error]) {
            [self showAlert:@"导出成功" message:[NSString stringWithFormat:@"已保存到: %@", panel.URL.path]];
        } else {
            [self showAlert:@"导出失败" message:error.localizedDescription];
        }
    }
}

- (void)checkOMSDKPlist:(id)sender {
    if (!self.currentModel.extractedPath) {
        [self showAlert:@"错误" message:@"请先解压 IPA"];
        return;
    }

    [self log:@"========================================"];
    [self log:@"开始检查 OMSDK Info.plist 配置..."];
    [self log:@"========================================"];

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSDictionary *result = [self.ipaService checkOMSDKInfoPlist:self.currentModel.extractedPath error:&error];

        dispatch_async(dispatch_get_main_queue(), ^{
            if (result) {
                [self logOMSDKCheckResult:result];
                [self log:@"========================================"];
                [self log:@"检查完成"];
                [self log:@"========================================"];
            } else {
                [self log:@"检查失败"];
                [self log:[NSString stringWithFormat:@"错误: %@", error.localizedDescription ?: @"未知错误"]];
                [self showAlert:@"检查失败" message:error.localizedDescription ?: @"未知错误"];
            }
        });
    });
}

- (void)logOMSDKCheckResult:(NSDictionary *)result {
    // URL Schemes 检查结果
    NSDictionary *urlSchemes = result[@"URLSchemes"];
    [self log:@"【URL Schemes】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", urlSchemes[@"status"]]];
    if ([urlSchemes[@"hasGamekey"] boolValue]) {
        [self log:[NSString stringWithFormat:@"  Gamekey: %@", urlSchemes[@"gamekey"]]];
    } else {
        [self log:@"  未找到 Gamekey 配置"];
    }
    [self log:@""];

    // ATS 检查结果
    NSDictionary *ats = result[@"ATS"];
    [self log:@"【ATS (允许任意加载)】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", ats[@"status"]]];
    [self log:@""];

    // 隐私权限检查结果
    [self log:@"【隐私权限说明】"];
    NSDictionary *privacy = result[@"Privacy"];
    [self log:[NSString stringWithFormat:@"  媒体库访问: %@", privacy[@"appleMusic"][@"status"]]];
    [self log:[NSString stringWithFormat:@"  相机访问: %@", privacy[@"camera"][@"status"]]];
    [self log:[NSString stringWithFormat:@"  相册访问: %@", privacy[@"photoLibrary"][@"status"]]];
    [self log:@""];

    // Query Schemes 检查结果
    NSDictionary *querySchemes = result[@"QuerySchemes"];
    [self log:@"【LSApplicationQueriesSchemes】"];
    [self log:[NSString stringWithFormat:@"  状态: %@", querySchemes[@"status"]]];
    [self log:[NSString stringWithFormat:@"  已配置: %@/%@ 项", querySchemes[@"foundCount"], querySchemes[@"totalCount"]]];

    NSArray *missingSchemes = querySchemes[@"missingSchemes"];
    if (missingSchemes.count > 0) {
        [self log:[NSString stringWithFormat:@"  缺少: %@", [missingSchemes componentsJoinedByString:@", "]]];
    } else {
        [self log:@"  配置完整 ✓"];
    }
}

- (void)clearOutputDirectory:(id)sender {
    if (!self.selectedOutputPath) {
        [self showAlert:@"提示" message:@"请先选择输出目录"];
        return;
    }

    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"确认清空";
    alert.informativeText = @"确定要清空输出目录吗？此操作不可恢复。";
    [alert addButtonWithTitle:@"清空"];
    [alert addButtonWithTitle:@"取消"];
    alert.alertStyle = NSAlertStyleWarning;

    if ([alert runModal] == NSAlertFirstButtonReturn) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSError *error = nil;
        NSArray *contents = [fm contentsOfDirectoryAtURL:self.selectedOutputPath
                              includingPropertiesForKeys:nil
                                                 options:0
                                                   error:&error];
        if (contents) {
            NSInteger deletedCount = 0;
            for (NSURL *url in contents) {
                [fm removeItemAtURL:url error:nil];
                deletedCount++;
            }
            [self showAlert:@"完成" message:[NSString stringWithFormat:@"已删除 %ld 个项目", (long)deletedCount]];
        }
    }
}

- (void)showAbout:(id)sender {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"IPAspeed";
    alert.informativeText = @"版本 2.0\n\n一款简洁的 IPA 文件管理工具\n\n功能：\n• 解压 IPA 文件\n• 递归删除 embedded.mobileprovision\n• 重新打包为 app.ipa\n• 支持访达和 VSCode 打开";
    [alert runModal];
}

#pragma mark - DropAreaViewDelegate

- (void)dropAreaView:(DropAreaView *)view didReceiveFile:(NSURL *)fileURL {
    [self clearLog];
    [self log:@"已拖入 IPA 文件"];
    [self log:[NSString stringWithFormat:@"文件: %@", fileURL.lastPathComponent]];

    self.currentModel = [[IPAModel alloc] initWithFileURL:fileURL];
    [self.currentModel parseInfo:nil];

    // 更新 DropAreaView 显示文件名
    self.dropAreaView.currentFileURL = fileURL;
    [self.dropAreaView setNeedsDisplay:YES];

    // 更新界面显示文件大小
    NSString *sizeStr = [NSByteCountFormatter stringFromByteCount:self.currentModel.fileSize
                                                       countStyle:NSByteCountFormatterCountStyleFile];

    self.sizeLabel.stringValue = [NSString stringWithFormat:@"文件大小：%@", sizeStr];

    // 如果没有已选择的输出路径，自动弹出路径选择对话框
    if (!self.selectedOutputPath) {
        [self log:@"请选择解压输出路径"];
        [self browsePath:nil];
    } else {
        self.extractButton.enabled = YES;
        [self log:[NSString stringWithFormat:@"输出路径: %@", self.selectedOutputPath.path]];
    }
}

#pragma mark - Helper

- (void)log:(NSString *)message {
    if (!message) return;

    // 获取当前时间
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    [formatter setDateFormat:@"HH:mm:ss"];
    NSString *timeStr = [formatter stringFromDate:[NSDate date]];

    // 构造日志文本
    NSString *logMessage = [NSString stringWithFormat:@"[%@] %@\n", timeStr, message];

    // 确保在主线程更新
    if ([NSThread isMainThread]) {
        [self appendLog:logMessage];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self appendLog:logMessage];
        });
    }
}

- (void)appendLog:(NSString *)logMessage {
    if (!self.logTextView) {
        return;
    }

    NSString *currentText = [self.logTextView string] ?: @"";
    NSString *newText = [currentText stringByAppendingString:logMessage];
    [self.logTextView setString:newText];
    [self.logTextView scrollRangeToVisible:NSMakeRange([[self.logTextView string] length], 0)];
}

- (void)clearLog {
    if (!self.logTextView) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.logTextView setString:@""];
    });
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = title;
    alert.informativeText = message;
    [alert runModal];
}

@end
