// DropAreaView.m
#import "DropAreaView.h"

@interface DropAreaView ()
@property (nonatomic, assign) BOOL isDragging;
@end

@implementation DropAreaView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self registerForDraggedTypes:@[NSFilenamesPboardType]];
        self.wantsLayer = YES;
        self.layer.cornerRadius = 12;
    }
    return self;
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

    // 图标和文字
    NSString *iconText = @"📦";
    NSString *mainText = @"拖拽 IPA 文件到这里";
    NSString *subText = @"支持 .ipa 格式的 iOS 应用包";

    // 绘制图标
    NSDictionary *iconAttrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:48],
    };
    NSSize iconSize = [iconText sizeWithAttributes:iconAttrs];
    NSPoint iconPoint = NSMakePoint(
        (bounds.size.width - iconSize.width) / 2,
        (bounds.size.height + iconSize.height) / 2 - 10
    );
    [iconText drawAtPoint:iconPoint withAttributes:iconAttrs];

    // 绘制主文字
    NSDictionary *mainAttrs = @{
        NSFontAttributeName: [NSFont boldSystemFontOfSize:18],
        NSForegroundColorAttributeName: self.isDragging ? [NSColor systemBlueColor] : [NSColor labelColor]
    };
    NSSize mainSize = [mainText sizeWithAttributes:mainAttrs];
    NSPoint mainPoint = NSMakePoint(
        (bounds.size.width - mainSize.width) / 2,
        iconPoint.y - mainSize.height - 20
    );
    [mainText drawAtPoint:mainPoint withAttributes:mainAttrs];

    // 绘制副文字
    NSDictionary *subAttrs = @{
        NSFontAttributeName: [NSFont systemFontOfSize:12],
        NSForegroundColorAttributeName: [NSColor secondaryLabelColor]
    };
    NSSize subSize = [subText sizeWithAttributes:subAttrs];
    NSPoint subPoint = NSMakePoint(
        (bounds.size.width - subSize.width) / 2,
        mainPoint.y - subSize.height - 8
    );
    [subText drawAtPoint:subPoint withAttributes:subAttrs];
}

@end