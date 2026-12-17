#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class BFLLabCameraAdapter;

@protocol BFLLabCameraFrameDelegate <NSObject>

/** Called on the main thread; no image conversion is performed by the adapter. */
- (void)cameraAdapter:(BFLLabCameraAdapter *)adapter didReceiveImage:(UIImage *)image
    NS_SWIFT_NAME(cameraAdapter(_:didReceive:));

@end

// Experimental, receive-only wrapper. Camera.start is intentionally process-once.
@interface BFLLabCameraAdapter : NSObject

+ (instancetype)sharedAdapter;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@property (nonatomic, readonly) BOOL hasRequestedStart;
@property (nonatomic, weak, nullable) id<BFLLabCameraFrameDelegate> frameDelegate;

- (void)start;
- (NSString *)diagnosticSnapshot;
/** Read-only, privacy-safe counters for temporary network correlation. */
#if DEBUG
- (NSDictionary<NSString *, NSNumber *> *)frameMetricsSnapshot;
#endif

@end

NS_ASSUME_NONNULL_END
