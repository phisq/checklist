//
//  ShareController.h
//  Easy List
//
//  Created by olive on 02/08/18.
//

#import <Foundation/Foundation.h>

@class MOList;

FOUNDATION_EXPORT NSString *ShareControllerDidAcceptShareNotification;
FOUNDATION_EXPORT NSString *ShareControllerSharedRecordKey;

@interface ShareController : NSObject

+(ShareController*)sharedController;

- (void)presentSharingPaneForList:(MOList*)list inviewController:(UIViewController*)viewController sender:(UIBarButtonItem*)sender;
- (void)acceptShareWithMetaData:(CKShareMetadata*)metadata;
- (void)removeSharedList:(MOList*)list;

@end
