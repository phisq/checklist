//
//  UserNotificationsManagerSetupOperation.h
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "ConcurrentOperation.h"
#import <UserNotifications/UserNotifications.h>

@class UserNotificationsManager;

@interface UserNotificationsSetupOperation : ConcurrentOperation

@property (readonly) UserNotificationsManager *userNotificationsManager;
@property (readonly) BOOL authorized;

@end
