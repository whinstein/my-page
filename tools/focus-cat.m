#import <AppKit/AppKit.h>
#import <math.h>

static const NSTimeInterval WorkDuration = 25 * 60;
static const NSTimeInterval RestDuration = 5 * 60;

@interface StretchingCat : NSView
@property CGFloat stretch;
@end

@implementation StretchingCat

- (void)drawRect:(NSRect)dirtyRect {
    [super drawRect:dirtyRect];
    CGFloat stretch = self.stretch;
    CGFloat headY = 35 - 16 * stretch;
    CGFloat headX = 160 + 16 * stretch;
    CGFloat pawX = headX + 9 + 19 * stretch;
    NSColor *fur = [NSColor colorWithSRGBRed:0.91 green:0.59 blue:0.32 alpha:1];

    NSBezierPath *tail = [NSBezierPath bezierPath];
    [tail moveToPoint:NSMakePoint(92, 30)];
    [tail curveToPoint:NSMakePoint(65, 64 + 5 * stretch)
         controlPoint1:NSMakePoint(57, 25) controlPoint2:NSMakePoint(51, 58)];
    tail.lineWidth = 7;
    tail.lineCapStyle = NSLineCapStyleRound;
    [fur setStroke];
    [tail stroke];

    NSBezierPath *legs = [NSBezierPath bezierPath];
    [legs moveToPoint:NSMakePoint(98, 31)];
    [legs lineToPoint:NSMakePoint(93, 10)];
    [legs lineToPoint:NSMakePoint(104, 10)];
    [legs moveToPoint:NSMakePoint(headX - 6, headY)];
    [legs lineToPoint:NSMakePoint(pawX, 10)];
    [legs lineToPoint:NSMakePoint(pawX + 10, 10)];
    legs.lineWidth = 7;
    legs.lineCapStyle = NSLineCapStyleRound;
    legs.lineJoinStyle = NSLineJoinStyleRound;
    [legs stroke];

    [fur setFill];
    [[NSBezierPath bezierPathWithOvalInRect:
        NSMakeRect(82, 18 - 5 * stretch, headX - 75, 29 + 3 * stretch)] fill];
    [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(headX - 16, headY - 13, 32, 28)] fill];
    for (NSInteger side = -1; side <= 1; side += 2) {
        NSBezierPath *ear = [NSBezierPath bezierPath];
        [ear moveToPoint:NSMakePoint(headX + side * 4, headY + 9)];
        [ear lineToPoint:NSMakePoint(headX + side * 13, headY + 23)];
        [ear lineToPoint:NSMakePoint(headX + side * 15, headY + 6)];
        [ear closePath];
        [ear fill];
    }

    [[NSColor colorWithSRGBRed:0.30 green:0.17 blue:0.12 alpha:1] setStroke];
    NSBezierPath *eyes = [NSBezierPath bezierPath];
    for (NSInteger side = -1; side <= 1; side += 2) {
        CGFloat x = headX + side * 7;
        [eyes moveToPoint:NSMakePoint(x - 3, headY + 1)];
        [eyes curveToPoint:NSMakePoint(x + 3, headY + 1)
             controlPoint1:NSMakePoint(x - 2, headY + 4)
             controlPoint2:NSMakePoint(x + 2, headY + 4)];
    }
    eyes.lineWidth = 1.5;
    eyes.lineCapStyle = NSLineCapStyleRound;
    [eyes stroke];
}

@end

@interface FocusCat : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property (strong) NSPanel *panel;
@property (strong) NSTextField *clockLabel;
@property (strong) NSButton *foldButton;
@property (strong) NSButton *startButton;
@property (strong) NSButton *resetButton;
@property (strong) StretchingCat *cat;
@property (strong) NSDate *deadline;
@property (strong) NSDate *stretchStart;
@property NSTimeInterval remaining;
@property BOOL resting;
@property BOOL folded;
@end

@implementation FocusCat

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.remaining = WorkDuration;
    self.panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 260, 160)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskUtilityWindow
        backing:NSBackingStoreBuffered defer:NO];
    self.panel.title = @"作業と休み";
    self.panel.delegate = self;
    self.panel.level = NSFloatingWindowLevel;
    self.panel.hidesOnDeactivate = NO;
    self.panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                                    NSWindowCollectionBehaviorFullScreenAuxiliary;
    NSView *content = self.panel.contentView;

    self.clockLabel = [NSTextField labelWithString:@""];
    self.clockLabel.font = [NSFont monospacedDigitSystemFontOfSize:19 weight:NSFontWeightSemibold];
    [content addSubview:self.clockLabel];

    self.foldButton = [NSButton buttonWithTitle:@"畳む" target:self action:@selector(toggleFold:)];
    [content addSubview:self.foldButton];

    self.startButton = [NSButton buttonWithTitle:@"開始" target:self action:@selector(toggleTimer:)];
    self.startButton.frame = NSMakeRect(42, 8, 82, 28);
    [content addSubview:self.startButton];

    self.resetButton = [NSButton buttonWithTitle:@"リセット" target:self action:@selector(reset:)];
    self.resetButton.frame = NSMakeRect(136, 8, 82, 28);
    [content addSubview:self.resetButton];

    self.cat = [[StretchingCat alloc] initWithFrame:NSMakeRect(0, 36, 260, 76)];
    [self.cat setAccessibilityLabel:@"伸びをする猫"];
    [content addSubview:self.cat];

    [self layoutPanel];
    [self refresh:nil];
    NSTimer *timer = [NSTimer timerWithTimeInterval:1.0 / 30 target:self
                                          selector:@selector(refresh:) userInfo:nil repeats:YES];
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
    [self.panel center];
    [self.panel orderFrontRegardless];
}

- (void)windowWillClose:(NSNotification *)notification {
    [NSApp terminate:nil];
}

- (void)layoutPanel {
    CGFloat height = self.folded ? 44 : 160;
    NSRect oldFrame = self.panel.frame;
    NSRect frame = [self.panel frameRectForContentRect:NSMakeRect(0, 0, 260, height)];
    frame.origin = NSMakePoint(oldFrame.origin.x, NSMaxY(oldFrame) - frame.size.height);
    [self.panel setFrame:frame display:YES];
    self.clockLabel.frame = NSMakeRect(16, height - 34, 151, 25);
    self.foldButton.frame = NSMakeRect(174, height - 36, 73, 28);
    self.foldButton.title = self.folded ? @"開く" : @"畳む";
    self.startButton.hidden = self.folded;
    self.resetButton.hidden = self.folded;
    self.cat.frame = self.folded ? NSMakeRect(119, 8, 55, 27) : NSMakeRect(0, 36, 260, 76);
    self.cat.bounds = self.folded ? NSMakeRect(56, 0, 166, 76) : NSMakeRect(0, 0, 260, 76);
}

- (void)toggleFold:(id)sender {
    self.folded = !self.folded;
    [self layoutPanel];
    [self refresh:nil];
}

- (void)toggleTimer:(id)sender {
    [self refresh:nil];
    if (self.deadline) {
        self.deadline = nil;
    } else {
        self.deadline = [NSDate dateWithTimeIntervalSinceNow:self.remaining];
    }
    [self refresh:nil];
}

- (void)reset:(id)sender {
    self.deadline = nil;
    self.stretchStart = nil;
    self.resting = NO;
    self.remaining = WorkDuration;
    [self refresh:nil];
}

- (void)refresh:(NSTimer *)timer {
    NSDate *now = [NSDate date];
    while (self.deadline && [self.deadline compare:now] != NSOrderedDescending) {
        self.resting = !self.resting;
        self.stretchStart = self.resting ? now : nil;
        self.deadline = [self.deadline dateByAddingTimeInterval:self.resting ? RestDuration : WorkDuration];
    }
    if (self.deadline) {
        self.remaining = [self.deadline timeIntervalSinceDate:now];
    }

    NSInteger seconds = (NSInteger)ceil(self.remaining);
    NSString *label = [NSString stringWithFormat:@"%@  %02ld:%02ld",
        self.resting ? @"休み" : @"作業", (long)(seconds / 60), (long)(seconds % 60)];
    if (![self.clockLabel.stringValue isEqualToString:label]) {
        self.clockLabel.stringValue = label;
    }
    NSString *startTitle = self.deadline ? @"一時停止" : @"開始";
    if (![self.startButton.title isEqualToString:startTitle]) {
        self.startButton.title = startTitle;
    }
    self.cat.hidden = !self.resting;
    if (self.stretchStart && !self.cat.hidden) {
        NSTimeInterval progress = MIN(1, [now timeIntervalSinceDate:self.stretchStart] / 2.4);
        self.cat.stretch = sin(M_PI * progress);
        self.cat.needsDisplay = YES;
        if (progress >= 1) self.stretchStart = nil;
    }
}

@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        __attribute__((objc_precise_lifetime)) FocusCat *focus = [FocusCat new];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        app.delegate = focus;
        [app run];
    }
    return 0;
}
