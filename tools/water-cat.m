#import <AppKit/AppKit.h>

@interface WaterCat : NSObject <NSApplicationDelegate>
@property (strong) NSStatusItem *item;
@property (strong) NSPopover *reminder;
@property (strong) NSTimer *timer;
@end

@implementation WaterCat

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    NSRect frame = NSMakeRect(0, 0, 150, 52);
    NSViewController *controller = [NSViewController new];
    controller.view = [[NSView alloc] initWithFrame:frame];
    NSTextField *label = [NSTextField labelWithString:@"水を飲もう"];
    label.font = [NSFont systemFontOfSize:16 weight:NSFontWeightSemibold];
    label.alignment = NSTextAlignmentCenter;
    label.frame = NSMakeRect(0, 15, frame.size.width, 22);
    [controller.view addSubview:label];

    self.reminder = [NSPopover new];
    self.reminder.contentViewController = controller;
    self.reminder.behavior = NSPopoverBehaviorApplicationDefined;

    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    NSStatusBarButton *button = self.item.button;
    button.target = self;
    button.action = @selector(click:);
    [button sendActionOn:NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp];
    [self restartTimer];
}

- (void)click:(NSStatusBarButton *)button {
    NSEvent *event = NSApp.currentEvent;
    if (event && event.type == NSEventTypeRightMouseUp) {
        NSMenu *menu = [NSMenu new];
        NSMenuItem *quit = [menu addItemWithTitle:@"終了" action:@selector(terminate:) keyEquivalent:@""];
        quit.target = NSApp;
        [NSMenu popUpContextMenu:menu withEvent:event forView:button];
        return;
    }
    [self restartTimer];
}

- (void)restartTimer {
    [self.reminder performClose:nil];
    self.item.button.title = @"🐱";
    self.item.button.toolTip = @"押すと1時間を数え直す。右クリックで終了。";
    [self.timer invalidate];
    self.timer = [NSTimer timerWithTimeInterval:3600 target:self
                                       selector:@selector(showReminder:) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
}

- (void)showReminder:(NSTimer *)timer {
    NSStatusBarButton *button = self.item.button;
    button.title = @"🐱💧";
    button.toolTip = @"水を飲もう";
    if (button.window && !self.reminder.shown) {
        [self.reminder showRelativeToRect:button.bounds ofView:button preferredEdge:NSRectEdgeMinY];
    }
    NSBeep();
}

@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        WaterCat *cat = [WaterCat new];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        app.delegate = cat;
        [app run];
    }
    return 0;
}
