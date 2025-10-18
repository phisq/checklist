//
//  UserNotificationsManager.h
//  QuickChecklist
//
//  Created by olive on 19/06/18.
//

#import <Foundation/Foundation.h>
#import <UserNotifications/UserNotifications.h>

FOUNDATION_EXPORT NSString *ReminderCategoryIdentifier;
FOUNDATION_EXPORT NSString *Snooze30MinActionIdentifier;
FOUNDATION_EXPORT NSString *Snooze60MinActionIdentifier;
FOUNDATION_EXPORT NSString *MarkCompletedActionIdentifier;

@class UNNotificationRequest;

@interface UserNotificationsManager : NSObject <UNUserNotificationCenterDelegate>

+(UserNotificationsManager*)sharedManager;

- (void)performInitialSetup;
- (void)addNotificationRequestWithIdentifier:(NSString*)identifier body:(NSString*)body date:(NSDate*)date;
- (void)removeNotificationRequestWithIdentifier:(NSString*)identifier;

@end
