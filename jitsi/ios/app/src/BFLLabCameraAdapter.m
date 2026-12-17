#import "BFLLabCameraAdapter.h"

#import <BFL_SDK/Camera.h>

static BOOL BFLNativeStartRequested = NO;

@interface BFLLabCameraAdapter () <CameraDelegate> {
    __weak id<BFLLabCameraFrameDelegate> _frameDelegate;
}

- (instancetype)initPrivate;

@property (nonatomic, strong) Camera *camera;
@property (nonatomic, readwrite) BOOL hasRequestedStart;
@property (nonatomic) NSUInteger frameCount;
@property (nonatomic) NSUInteger frameWidth;
@property (nonatomic) NSUInteger frameHeight;
@property (nonatomic) NSTimeInterval lastFrameUptime;
@property (nonatomic, copy, nullable) NSString *lastError;
@property (nonatomic, strong) NSLock *frameLock;
@property (nonatomic, strong, nullable) UIImage *pendingFrame;
@property (nonatomic) BOOL frameDeliveryScheduled;
@property (nonatomic) NSUInteger frameDeliveryGeneration;

- (void)deliverPendingFrameForGeneration:(NSUInteger)generation;

@end

@implementation BFLLabCameraAdapter

+ (instancetype)sharedAdapter {
    static BFLLabCameraAdapter *adapter;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        adapter = [[BFLLabCameraAdapter alloc] initPrivate];
    });
    return adapter;
}

- (instancetype)initPrivate {
    self = [super init];
    if (self) {
        _frameLock = [[NSLock alloc] init];
    }
    return self;
}

- (id<BFLLabCameraFrameDelegate>)frameDelegate {
    [self.frameLock lock];
    id<BFLLabCameraFrameDelegate> delegate = _frameDelegate;
    [self.frameLock unlock];
    return delegate;
}

- (void)setFrameDelegate:(id<BFLLabCameraFrameDelegate>)frameDelegate {
    NSAssert(NSThread.isMainThread, @"BFL frame delivery must be configured on the main thread");
    [self.frameLock lock];
    _frameDelegate = frameDelegate;
    self.pendingFrame = nil;
    self.frameDeliveryScheduled = NO;
    self.frameDeliveryGeneration += 1;
    [self.frameLock unlock];
}

- (void)start {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self start]; });
        return;
    }
    if (BFLNativeStartRequested) {
        return;
    }

    BFLNativeStartRequested = YES;
    self.hasRequestedStart = YES;
    self.camera = [Camera sharedCamera];
    self.camera.delegate = self; // The vendor delegate is weak; this singleton retains it.
    NSLog(@"BFL lab: Camera.start requested once for this process");
    [self.camera start];
}

- (NSString *)diagnosticSnapshot {
    NSAssert(NSThread.isMainThread, @"BFL lab diagnostics must run on the main thread");

    [self.frameLock lock];
    NSUInteger frameCount = self.frameCount;
    NSUInteger frameWidth = self.frameWidth;
    NSUInteger frameHeight = self.frameHeight;
    NSTimeInterval lastFrameUptime = self.lastFrameUptime;
    [self.frameLock unlock];

    NSString *streamState;
    if (!self.hasRequestedStart) {
        streamState = @"Not started";
    } else if (frameCount == 0) {
        streamState = @"Waiting for first frame";
    } else {
        NSTimeInterval age = NSProcessInfo.processInfo.systemUptime - lastFrameUptime;
        streamState = [NSString stringWithFormat:@"Last frame: %.0fs ago (%@)",
                       age, age < 5.0 ? @"recent" : @"no recent frames"];
    }

    NSString *dimensions = frameCount > 0
        ? [NSString stringWithFormat:@"%lu×%lu", (unsigned long)frameWidth, (unsigned long)frameHeight]
        : @"—";
    NSString *error = self.lastError.length > 0
        ? [NSString stringWithFormat:@" | SDK error: %@", self.lastError]
        : @"";
    return [NSString stringWithFormat:@"BFL frames: %lu | Image: %@ | %@%@",
            (unsigned long)frameCount, dimensions, streamState, error];
}

#if DEBUG
- (NSDictionary<NSString *, NSNumber *> *)frameMetricsSnapshot {
    NSAssert(NSThread.isMainThread, @"BFL lab metrics must be read on the main thread");
    [self.frameLock lock];
    NSUInteger count = self.frameCount;
    NSUInteger width = self.frameWidth;
    NSUInteger height = self.frameHeight;
    NSTimeInterval lastUptime = self.lastFrameUptime;
    [self.frameLock unlock];

    NSTimeInterval age = count > 0 ? NSProcessInfo.processInfo.systemUptime - lastUptime : -1;
    return @{
        @"frames": @(count), @"width": @(width), @"height": @(height),
        @"ageSeconds": @(age), @"recent": @(age >= 0 && age < 5.0),
        @"errorPresent": @(self.lastError.length > 0)
    };
}
#endif

- (void)camera:(Camera *)server image:(UIImage *)image appendix:(NSString *)appendix {
    if (!image) {
        return;
    }

    CGImageRef cgImage = image.CGImage;
    NSUInteger width = cgImage ? CGImageGetWidth(cgImage) : (NSUInteger)(image.size.width * image.scale);
    NSUInteger height = cgImage ? CGImageGetHeight(cgImage) : (NSUInteger)(image.size.height * image.scale);
    BOOL scheduleDelivery = NO;
    NSUInteger generation = 0;
    [self.frameLock lock];
    self.frameCount += 1;
    self.frameWidth = width;
    self.frameHeight = height;
    self.lastFrameUptime = NSProcessInfo.processInfo.systemUptime;
    if (_frameDelegate != nil) {
        // At most one image and one main-queue delivery are pending. Newer
        // images replace older ones if the callback outruns the main queue.
        self.pendingFrame = image;
        if (!self.frameDeliveryScheduled) {
            self.frameDeliveryScheduled = YES;
            scheduleDelivery = YES;
            generation = self.frameDeliveryGeneration;
        }
    }
    [self.frameLock unlock];
    if (scheduleDelivery) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self deliverPendingFrameForGeneration:generation];
        });
    }
}

- (void)deliverPendingFrameForGeneration:(NSUInteger)generation {
    [self.frameLock lock];
    if (generation != self.frameDeliveryGeneration) {
        [self.frameLock unlock];
        return;
    }
    UIImage *image = self.pendingFrame;
    self.pendingFrame = nil;
    self.frameDeliveryScheduled = NO;
    id<BFLLabCameraFrameDelegate> delegate = _frameDelegate;
    [self.frameLock unlock];
    if (image != nil && delegate != nil) {
        [delegate cameraAdapter:self didReceiveImage:image];
    }
}

- (void)camera:(Camera *)server errorMessage:(NSString *)error {
    void (^recordError)(void) = ^{
        NSString *message = [error stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        self.lastError = message.length > 160 ? [message substringToIndex:160] : message;
        NSLog(@"BFL lab SDK error reported");
    };
    if (NSThread.isMainThread) {
        recordError();
    } else {
        dispatch_async(dispatch_get_main_queue(), recordError);
    }
}

- (void)camera:(Camera *)server bytesPerSec:(NSInteger)bps framePerSec:(NSInteger)fps {
    // Vendor FPS/BPS values are not reliable; only real images count.
}

- (void)camera:(Camera *)server Message:(int)message Electricity:(int)electricity Light:(int)light Control:(int)control {
}

@end
