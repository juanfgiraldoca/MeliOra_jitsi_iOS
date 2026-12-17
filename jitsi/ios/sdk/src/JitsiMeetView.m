/*
 * Copyright @ 2018-present 8x8, Inc.
 * Copyright @ 2017-2018 Atlassian Pty Ltd
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#include <mach/mach_time.h>

#import <UIKit/UIKit.h>

#import "ExternalAPI.h"
#import "JitsiMeet+Private.h"
#import "JitsiMeetConferenceOptions+Private.h"
#import "JitsiMeetView+Private.h"
#import "ReactUtils.h"
#import <React/RCTBridge.h>
#import <React/RCTBridgeModule.h>
#import <React/RCTRootView.h>
#import <react-native-webrtc/WebRTCModule.h>


#pragma mark UIColor helpers

@interface UIColor (Hex)

+ (UIColor *)colorWithHex:(uint32_t)hex;
+ (UIColor *)colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha;

@end

@implementation UIColor (Hex)

+ (UIColor *)colorWithHex:(uint32_t)hex {
    return [self colorWithHex:hex alpha:1.0];
}

+ (UIColor *)colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha {
    CGFloat red   = ((hex >> 16) & 0xFF) / 255.0;
    CGFloat green = ((hex >> 8) & 0xFF) / 255.0;
    CGFloat blue  = (hex & 0xFF) / 255.0;

    return [UIColor colorWithRed:red green:green blue:blue alpha:alpha];
}

@end

#pragma mark UIColor helpers end

/**
 * Backwards compatibility: turn the boolean prop into a feature flag.
 */
static NSString *const PiPEnabledFeatureFlag = @"pip.enabled";
static NSString *const SyntheticVideoControlErrorDomain = @"org.jitsi.meet.synthetic-video-control";
static NSString *const BFLVideoControlErrorDomain = @"org.jitsi.meet.bfl-video-control";
NSNotificationName const JitsiMeetExperimentalBFLVideoDidFailNotification =
    @"JitsiMeetExperimentalBFLVideoDidFailNotification";

/**
 * Forward declarations.
 */
static NSString *recordingModeToString(RecordingMode mode);

// RCTHost's public header requires Objective-C++; only this Objective-C getter
// is needed to retrieve the modules owned by the host of this root view.
@protocol SyntheticVideoReactHost <NSObject>
@property (nonatomic, readonly) RCTModuleRegistry *moduleRegistry;
@end


@implementation JitsiMeetView {
    /**
     * React Native view where the entire content will be rendered.
     */
    RCTRootView *rootView;
    __weak id<SyntheticVideoReactHost> reactHost;
    NSString *meliOraCameraGeneration;
}

#pragma mark Initializers

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self doInitialize];
    }

    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self doInitialize];
    }

    return self;
}

/**
 * Internal initialization:
 *
 * - sets the background color
 * - registers necessary observers
 */
- (void)doInitialize {
    // Set a background color which matches the one used in JS.
    self.backgroundColor = [UIColor colorWithHex:0x040404 alpha:1];
    
    [self registerObservers];
}

- (void)dealloc {
    id<SyntheticVideoReactHost> currentHost = reactHost;
    ExternalAPI *externalAPI = [currentHost.moduleRegistry moduleForClass:[ExternalAPI class]];
    [externalAPI unbindMeliOraCameraView:self generation:meliOraCameraGeneration];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark API

- (void)join:(JitsiMeetConferenceOptions *)options {
    [self setProps:options == nil ? @{} : [options asProps]];
    meliOraCameraGeneration = [NSUUID UUID].UUIDString;
    id<SyntheticVideoReactHost> currentHost = reactHost;
    ExternalAPI *externalAPI = [currentHost.moduleRegistry moduleForClass:[ExternalAPI class]];
    [externalAPI bindMeliOraCameraView:self generation:meliOraCameraGeneration];
}

- (void)leave {
    id<SyntheticVideoReactHost> currentHost = reactHost;
    ExternalAPI *externalAPI = [currentHost.moduleRegistry moduleForClass:[ExternalAPI class]];
    [externalAPI unbindMeliOraCameraView:self generation:meliOraCameraGeneration];
    meliOraCameraGeneration = nil;
    [self setProps:@{}];
}

- (NSDictionary *)meliOraCameraSourceState {
    NSDictionary *state = nil;
    if (rootView != nil &&
        [self.delegate respondsToSelector:@selector(melioraCameraSourceState)]) {
        state = [self.delegate melioraCameraSourceState];
    }
    NSMutableDictionary *result = [state mutableCopy] ?: [@{ @"active": @"unknown", @"pending": @NO } mutableCopy];
    result[@"generation"] = meliOraCameraGeneration ?: @"";
    return result;
}

- (void)meliOraRequestBFLVideo:(BOOL)enabled
                   completion:(void (^)(NSDictionary *state, NSError *error))completion {
    if (rootView == nil || meliOraCameraGeneration == nil ||
        ![self.delegate respondsToSelector:@selector(melioraRequestBFLVideo:completion:)]) {
        completion(nil, [NSError errorWithDomain:BFLVideoControlErrorDomain code:3
                                       userInfo:@{NSLocalizedDescriptionKey : @"The active camera controller is unavailable."}]);
        return;
    }
    [self.delegate melioraRequestBFLVideo:enabled completion:completion];
}

- (void)meliOraCompletePhysicalCameraSelection:(BOOL)success
                                observedFacing:(NSString *)observedFacing
                                    completion:(void (^)(NSDictionary *state, NSError *error))completion {
    if (rootView == nil || meliOraCameraGeneration == nil ||
        ![self.delegate respondsToSelector:@selector(melioraCompletePhysicalCameraSelection:observedFacing:completion:)]) {
        completion(nil, [NSError errorWithDomain:BFLVideoControlErrorDomain code:4
                                       userInfo:@{NSLocalizedDescriptionKey : @"The camera selection session ended."}]);
        return;
    }
    [self.delegate melioraCompletePhysicalCameraSelection:success
                                           observedFacing:observedFacing completion:completion];
}

- (void)meliOraSendCameraSourceStatus:(NSDictionary *)status {
    if (rootView == nil || meliOraCameraGeneration == nil) {
        return;
    }
    id<SyntheticVideoReactHost> currentHost = reactHost;
    ExternalAPI *externalAPI = [currentHost.moduleRegistry moduleForClass:[ExternalAPI class]];
    [externalAPI sendMeliOraCameraStatus:status fromView:self];
}

- (void)hangUp {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI sendHangUp];
}

- (void)setAudioMuted:(BOOL)muted {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI sendSetAudioMuted:muted];
}

- (void)sendEndpointTextMessage:(NSString * _Nonnull)message :(NSString * _Nullable)to {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI sendEndpointTextMessage:message :to];
}

- (void)toggleScreenShare:(BOOL)enabled {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI toggleScreenShare:enabled];
}

- (void)retrieveParticipantsInfo:(void (^ _Nonnull)(NSArray * _Nullable))completionHandler {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI retrieveParticipantsInfo:completionHandler];
}

- (void)openChat:(NSString*)to  {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI openChat:to];
}

- (void)closeChat  {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI closeChat];
}

- (void)sendChatMessage:(NSString * _Nonnull)message :(NSString * _Nullable)to {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI sendChatMessage:message :to];
}

- (void)setVideoMuted:(BOOL)muted {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI sendSetVideoMuted:muted];
}

- (void)setSyntheticVideoEnabled:(BOOL)enabled
                      completion:(void (^ _Nonnull)(NSError * _Nullable error))completion {
    void (^completeOnMainQueue)(NSError *) = ^(NSError *error) {
        if ([NSThread isMainThread]) {
            completion(error);
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(error);
            });
        }
    };

    id<SyntheticVideoReactHost> currentHost = reactHost;
    if (rootView == nil || currentHost == nil) {
        NSError *error = [NSError errorWithDomain:SyntheticVideoControlErrorDomain
                                             code:1
                                         userInfo:@{
                                             NSLocalizedDescriptionKey :
                                                 @"The Jitsi React Native host is not available. Join a conference first."
                                         }];
        completeOnMainQueue(error);
        return;
    }

    WebRTCModule *webRTCModule = [currentHost.moduleRegistry moduleForClass:[WebRTCModule class]];
    if (webRTCModule == nil ||
        ![webRTCModule respondsToSelector:@selector(setExperimentalSyntheticVideoEnabled:completion:)]) {
        NSError *error = [NSError errorWithDomain:SyntheticVideoControlErrorDomain
                                             code:2
                                         userInfo:@{
                                             NSLocalizedDescriptionKey :
                                                 @"The WebRTC module is not available on the current Jitsi React Native host."
                                         }];
        completeOnMainQueue(error);
        return;
    }

    [webRTCModule setExperimentalSyntheticVideoEnabled:enabled completion:completion];
}

- (void)offerBFLImage:(UIImage *)image {
    // The lab adapter coalesces callbacks onto the main queue. Do not queue a
    // UIImage here, since a slow main queue must not build a frame backlog.
    if (![NSThread isMainThread] || image == nil || rootView == nil) {
        return;
    }
    id<SyntheticVideoReactHost> currentHost = reactHost;
    WebRTCModule *module = [currentHost.moduleRegistry moduleForClass:[WebRTCModule class]];
    [module offerExperimentalBFLImage:image];
}

- (void)setBFLVideoEnabled:(BOOL)enabled
               completion:(void (^ _Nonnull)(NSError * _Nullable error))completion {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self setBFLVideoEnabled:enabled completion:completion];
        });
        return;
    }
    id<SyntheticVideoReactHost> currentHost = reactHost;
    if (rootView == nil || currentHost == nil) {
        completion([NSError errorWithDomain:BFLVideoControlErrorDomain code:1
                                   userInfo:@{NSLocalizedDescriptionKey :
                                                  @"The active Jitsi React Native host is unavailable."}]);
        return;
    }
    WebRTCModule *module = [currentHost.moduleRegistry moduleForClass:[WebRTCModule class]];
    if (module == nil || ![module respondsToSelector:@selector(setExperimentalBFLVideoEnabled:completion:)]) {
        completion([NSError errorWithDomain:BFLVideoControlErrorDomain code:2
                                   userInfo:@{NSLocalizedDescriptionKey :
                                                  @"The WebRTC module is unavailable on the active Jitsi host."}]);
        return;
    }
    [module setExperimentalBFLVideoEnabled:enabled completion:completion];
}

- (void)setClosedCaptionsEnabled:(BOOL)enabled {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI sendSetClosedCaptionsEnabled:enabled];
}

- (void)toggleCamera {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI toggleCamera];
}

- (void)showNotification:(NSString *)appearance :(NSString *)description :(NSString *)timeout :(NSString *)title :(NSString *)uid {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI showNotification:appearance :description :timeout :title :uid];
}

-(void)hideNotification:(NSString *)uid {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI hideNotification:uid];
}

- (void)startRecording:(RecordingMode)mode :(NSString * _Nullable)dropboxToken :(BOOL)shouldShare :(NSString * _Nullable)rtmpStreamKey :(NSString * _Nullable)rtmpBroadcastID :(NSString * _Nullable)youtubeStreamKey :(NSString * _Nullable)youtubeBroadcastID :(NSDictionary * _Nullable)extraMetadata :(BOOL)transcription {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI startRecording:recordingModeToString(mode) :dropboxToken :shouldShare :rtmpStreamKey :rtmpBroadcastID :youtubeStreamKey :youtubeBroadcastID :extraMetadata :transcription];
}

- (void)stopRecording:(RecordingMode)mode :(BOOL)transcription {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI stopRecording:recordingModeToString(mode) :transcription];
}

- (void)overwriteConfig:(NSDictionary * _Nonnull)config {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI overwriteConfig:config];
}

- (void)sendCameraFacingModeMessage:(NSString * _Nonnull)to :(NSString * _Nullable)facingMode {
    ExternalAPI *externalAPI = [[JitsiMeet sharedInstance] getExternalAPI];
    [externalAPI sendCameraFacingModeMessage:to :facingMode];
}

#pragma mark Private methods

- (void)registerObservers {
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleUpdateViewPropsNotification:) name:updateViewPropsNotificationName object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSendEventNotification:) name:sendEventNotificationName object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleBFLVideoFailureNotification:)
                                                 name:MeliOraExperimentalBFLVideoDidFailNotification object:nil];
 }

- (void)handleBFLVideoFailureNotification:(NSNotification *)notification {
    id<SyntheticVideoReactHost> currentHost = reactHost;
    if (rootView == nil || currentHost == nil ||
        notification.object != [currentHost.moduleRegistry moduleForClass:[WebRTCModule class]]) {
        return;
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:JitsiMeetExperimentalBFLVideoDidFailNotification
                                                        object:self userInfo:notification.userInfo];
}

- (void)handleUpdateViewPropsNotification:(NSNotification *)notification {
    NSDictionary *props = [notification.userInfo objectForKey:@"props"];
    [self setProps:props];
}

- (void)handleSendEventNotification:(NSNotification *)notification {
    NSString *eventName = notification.userInfo[@"name"];
    NSString *eventData = notification.userInfo[@"data"];

    SEL sel = NSSelectorFromString([self methodNameFromEventName:eventName]);
    if (sel && [self.delegate respondsToSelector:sel]) {
        [self.delegate performSelector:sel withObject:eventData];
    }
}

/**
  * Converts a specific event name i.e. redux action type description to a
  * method name.
  *
  * @param eventName The event name to convert to a method name.
  * @return A method name constructed from the specified `eventName`.
  */
 - (NSString *)methodNameFromEventName:(NSString *)eventName {
    NSMutableString *methodName
        = [NSMutableString stringWithCapacity:eventName.length];

    for (NSString *c in [eventName componentsSeparatedByString:@"_"]) {
        if (c.length) {
            [methodName appendString:
                methodName.length ? c.capitalizedString : c.lowercaseString];
        }
    }
    [methodName appendString:@":"];

    return methodName;
 }

/**
 * Passes the given props to the React Native application. The props which we pass
 * are a combination of 3 different sources:
 *
 * - JitsiMeet.defaultConferenceOptions
 * - This function's parameters
 * - Some extras which are added by this function
 */
- (void)setProps:(NSDictionary *_Nonnull)newProps {
    NSMutableDictionary *props = mergeProps([[JitsiMeet sharedInstance] getDefaultProps], newProps);

    // Set the PiP flag if it wasn't manually set.
    NSMutableDictionary *featureFlags = props[@"flags"];
    if (featureFlags[PiPEnabledFeatureFlag] == nil) {
        featureFlags[PiPEnabledFeatureFlag]
            = [NSNumber numberWithBool:
               self.delegate && [self.delegate respondsToSelector:@selector(enterPictureInPicture:)]];
    }

    // This method is supposed to be imperative i.e. a second
    // invocation with one and the same URL is expected to join the respective
    // conference again if the first invocation was followed by leaving the
    // conference. However, React and, respectively,
    // appProperties/initialProperties are declarative expressions i.e. one and
    // the same URL will not trigger an automatic re-render in the JavaScript
    // source code. The workaround implemented below introduces imperativeness
    // in React Component props by defining a unique value per invocation.
    props[@"timestamp"] = @(mach_absolute_time());

    if (rootView) {
        // Update props with the new URL.
        rootView.appProperties = props;
    } else {
        // Get the factory and use its rootViewFactory to create the view.
        RCTReactNativeFactory *factory = [[JitsiMeet sharedInstance] getReactNativeFactory];        
        rootView = (RCTRootView *)[factory.rootViewFactory viewWithModuleName:@"App"
                                                            initialProperties:props];
        reactHost = (id<SyntheticVideoReactHost>)factory.rootViewFactory.reactHost;
        
        factory.bridge = rootView.bridge;
        
        rootView.backgroundColor = self.backgroundColor;

        // Add rootView as a subview which completely covers this one.
        [rootView setFrame:[self bounds]];
        rootView.autoresizingMask
            = UIViewAutoresizingFlexibleWidth
                | UIViewAutoresizingFlexibleHeight;
        [self addSubview:rootView];
    }
}

@end

static NSString *recordingModeToString(RecordingMode mode) {
    switch (mode) {
        case RecordingModeFile:
            return @"file";
        case RecordingModeStream:
            return @"stream";
        default:
            return nil;
    }
}
