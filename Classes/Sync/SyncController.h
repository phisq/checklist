//
//  SyncController.h
//  Easy List
//
//  Created by olive on 06/07/18.
//

#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString *SyncWillStartNotification;
FOUNDATION_EXPORT NSString *SyncDidCompleteNotification;
FOUNDATION_EXPORT NSString *SyncDidFailNotification;
FOUNDATION_EXPORT NSString *SyncErrorOccurredNotification;
FOUNDATION_EXPORT NSString *SyncErrorKey;

@class CoreDataManager, CloudManager;

@interface SyncController : NSObject

- (instancetype)initWithCloudManager:(CloudManager*)cloudManager coreDataManager:(CoreDataManager*)coreDataManager;
- (void)performSync;
- (void)cancelFutureSync;
- (void)performSyncAfterDelay:(NSTimeInterval)delay;

@end
