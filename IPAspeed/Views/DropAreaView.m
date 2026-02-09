// DropAreaView.m
#import "DropAreaView.h"
#import <Masonry/Masonry.h>

@interface DropAreaView ()
@property (nonatomic, assign) BOOL isDragging;
@property (nonatomic, strong) NSTextField *mainTextLabel;
@property (nonatomic, strong) NSTextField *subTextLabel;
@end

@implementation DropAreaView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self registerForDraggedTypes:@[NSFilenamesPboardType]];
        self.wantsLayer = YES;
        self.layer.cornerRadius = 12;
        [self setupSubviews];
    }
    return self;
}

- (void)setupSubviews {
    // 主文字标签
    self.mainTextLabel = [[NSTextField alloc] initWithFrame:NSZeroRect];
    self.mainTextLabel.editable = NO;
    self.mainTextLabel.bezeled = NO;
    self.mainTextLabel.drawsBackground = NO;
    self.mainTextLabel.alignment = NSTextAlignmentCenter;
    self.mainTextLabel.font = [NSFont boldSystemFontOfSize:18];
    self.mainTextLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.mainTextLabel];

    // 副文字标签
    self.subTextLabel = [[NSTextField alloc] initWithFrame:NSZeroRect];
    self.subTextLabel.editable = NO;
    self.subTextLabel.bezeled = NO;
    self.subTextLabel.drawsBackground = NO;
    self.subTextLabel.alignment = NSTextAlignmentCenter;
    self.subTextLabel.font = [NSFont systemFontOfSize:12];
    self.subTextLabel.textColor = [NSColor secondaryLabelColor];
    self.subTextLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.subTextLabel];

    // 选择文件按钮
    self.selectFileButton = [NSButton buttonWithTitle:@"选择 IPA 文件" target:self action:@selector(selectFile:)];
    self.selectFileButton.bezelStyle = NSBezelStyleRounded;
    self.selectFileButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:self.selectFileButton];

    // 设置约束
    [self.mainTextLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.centerY.equalTo(self).offset(-20);
    }];

    [self.subTextLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.top.equalTo(self.mainTextLabel.mas_bottom).offset(8);
    }];

    [self.selectFileButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.top.equalTo(self.subTextLabel.mas_bottom).offset(20);
        make.width.mas_equalTo(140);
    }];

    // 初始化文字
    [self updateText];
}

- (void)updateText {
    if (self.currentFileURL) {
        self.mainTextLabel.stringValue = self.currentFileURL.lastPathComponent;
        self.subTextLabel.stringValue = @"已加载，请选择输出路径后解压";
        self.mainTextLabel.textColor = [NSColor labelColor];
        self.selectFileButton.hidden = YES;
    } else {
        self.mainTextLabel.stringValue = @"拖拽 IPA 文件到这里";
        self.subTextLabel.stringValue = @"支持 .ipa 格式的 iOS 应用包";
        self.mainTextLabel.textColor = [NSColor labelColor];
        self.selectFileButton.hidden = NO;
    }
}

- (void)selectFile:(id)sender {
    NSOpenPanel *panel = [NSOpenPanel openPanel];
    panel.canChooseFiles = YES;
    panel.canChooseDirectories = NO;
    panel.allowsMultipleSelection = NO;
    panel.prompt = @"选择";
    panel.message = @"选择 IPA 文件";
    panel.allowedFileTypes = @[@"ipa"];

    if ([panel runModal] == NSModalResponseOK) {
        NSURL *fileURL = panel.URL;
        if (fileURL) {
            [self.delegate dropAreaView:self didReceiveFile:fileURL];
        }
    }
}

- (void)resetView {
    self.currentFileURL = nil;
    [self updateText];
    [self setNeedsDisplay:YES];
}

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender {
    NSPasteboard *pboard = [sender draggingPasteboard];
    NSArray *files = [pboard propertyListForType:NSFilenamesPboardType];
    if (files.count > 0) {
        NSString *path = files[0];
        if ([path.pathExtension isEqualToString:@"ipa"]) {
            self.isDragging = YES;
            [self setNeedsDisplay:YES];
            return NSDragOperationCopy;
        }
    }
    return NSDragOperationNone;
}

- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)sender {
    NSPasteboard *pboard = [sender draggingPasteboard];
    NSArray *files = [pboard propertyListForType:NSFilenamesPboardType];
    if (files.count > 0) {
        NSString *path = files[0];
        if ([path.pathExtension isEqualToString:@"ipa"]) {
            return NSDragOperationCopy;
        }
    }
    return NSDragOperationNone;
}

- (void)draggingExited:(id<NSDraggingInfo>)sender {
    self.isDragging = NO;
    [self setNeedsDisplay:YES];
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender {
    self.isDragging = NO;
    [self setNeedsDisplay:YES];

    NSPasteboard *pboard = [sender draggingPasteboard];
    NSArray *files = [pboard propertyListForType:NSFilenamesPboardType];

    if (files.count > 0) {
        NSString *path = files[0];
        if ([path.pathExtension isEqualToString:@"ipa"]) {
            NSURL *fileURL = [NSURL fileURLWithPath:path];
            [self.delegate dropAreaView:self didReceiveFile:fileURL];
            return YES;
        }
    }

    return NO;
}

- (void)drawRect:(NSRect)dirtyRect {
    NSRect bounds = self.bounds;

    // 背景色 - 根据拖拽状态变化
    NSColor *backgroundColor;
    NSColor *borderColor;
    CGFloat borderWidth;

    if (self.isDragging) {
        backgroundColor = [NSColor colorWithCalibratedRed:0.85 green:0.95 blue:1.0 alpha:1.0];
        borderColor = [NSColor systemBlueColor];
        borderWidth = 3.0;
    } else {
        backgroundColor = [NSColor colorWithCalibratedRed:0.96 green:0.96 blue:0.96 alpha:1.0];
        borderColor = [NSColor colorWithCalibratedWhite:0.7 alpha:1.0];
        borderWidth = 2.0;
    }

    [backgroundColor setFill];
    NSBezierPath *backgroundPath = [NSBezierPath bezierPathWithRoundedRect:bounds xRadius:12 yRadius:12];
    [backgroundPath fill];

    // 虚线边框
    [borderColor setStroke];
    NSBezierPath *borderPath = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(bounds, borderWidth/2, borderWidth/2) xRadius:12 yRadius:12];
    CGFloat dashPattern[] = {8.0, 4.0};
    [borderPath setLineDash:dashPattern count:2 phase:0];
    [borderPath setLineWidth:borderWidth];
    [borderPath stroke];
}

@end
