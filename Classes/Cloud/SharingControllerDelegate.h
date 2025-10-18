//
//  SharingControllerDelegate.h
//  Easy List
//
//  Created by olive on 31/08/18.
//

#import <Foundation/Foundation.h>
#import <CloudKit/CloudKit.h>

FOUNDATION_EXPORT NSString *ShareNotificationShareObjectKey;
FOUNDATION_EXPORT NSString *ShareAttemptFailedNotification;
FOUNDATION_EXPORT NSString *SharingDidStopSharingNotification;

@class MOList;

@interface SharingControllerDelegate : NSObject<UICloudSharingControllerDelegate>

- (instancetype)initWithList:(MOList*)list cloudkitRecord:(CKRecord*)record;

@end
