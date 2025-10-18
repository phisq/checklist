//
//  SyncManager.h
//  Easy List
//
//  Created by olive on 28/06/18.
//

#import <Foundation/Foundation.h>

typedef void(^InitialSetupCompletionHandler)(BOOL success, NSError *error);

typedef enum : NSUInteger {
	InitialSetupPending = 0,
	InitialInSetupInProgress,
	InitialInSetupCompleted,
	InitialSetupFailed,
} CloudManagerState;


@class CKDatabase, CKRecordZoneID, CKRecordID;

@interface CloudManager : NSObject

@property (readonly) NSArray <CKRecordZoneID*> *sharedZoneIDs;
@property (readonly) CKRecordZoneID *listZoneID;
@property (readonly) CKRecordID *userRecordID;
@property (readonly) CloudManagerState setupState;

+(CloudManager*)sharedManager;

- (void)performInitialSetup:(InitialSetupCompletionHandler)completion;
- (CKDatabase*)privateDatabase;

@end
