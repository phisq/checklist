//
//  Constants.h
//  List
//
//  Created by olive on 23/06/18.
//

#import <Foundation/Foundation.h>
#import <CoreGraphics/CGBase.h>

#define NUM_LIST_ICONS 18
#define FOLDER_NAME_MAX_LENGTH 30
#define ITEM_NAME_MAX_LENGTH 60
#define FOLDER_NAME_MIN_LENGTH 3

#define SYNC_TIME_INTERVAL_SECONDS 240

typedef enum : NSUInteger {
	LocalChangeTypeCreated = 0,
	LocalChangeTypeModified,
	LocalChangeTypeDeleted,
} LocalChangeType;


typedef enum : NSUInteger {
	ErrCodeListNotFound = 0,
	ErrCodeListSyncError,
} ErrorCodes;

extern const CGFloat kSyncViewHeight;

FOUNDATION_EXPORT NSString *CloudkitOperationWillStartNotification;
FOUNDATION_EXPORT NSString *CloudkitOperationDidEndNotification;

@interface Constants:NSObject

@end
