//
//  SyncManager.m
//  Easy List
//
//  Created by olive on 01/07/18.
//

#import "SyncManager.h"
#import <CloudKit/CloudKit.h>
#import "RecordZoneManager.h"
#import "DataStoreController.h"
#import "Constants.h"

@interface SyncManager()

@property (nonatomic, strong) RecordZoneManager* listZoneManager;
@property (nonatomic, strong) NSMutableArray<RecordZoneManager*> *sharedZoneManagers;

@end
//-----------------------------------------------------------------

@implementation SyncManager

- (void)performInitialSync {
	CKDatabase *privateCloudDatabase = [[CKContainer defaultContainer] privateCloudDatabase];
	[self fetchChangesInDatabase:privateCloudDatabase];

	CKDatabase *sharedCloudDatabase = [[CKContainer defaultContainer] sharedCloudDatabase];
	[self fetchChangesInDatabase:sharedCloudDatabase];
}


#pragma mark - Database
- (void)fetchChangesInDatabase:(CKDatabase*)database {
	CKFetchDatabaseChangesOperation *fetchDBChangesOperation = [[CKFetchDatabaseChangesOperation alloc]
																initWithPreviousServerChangeToken:nil];

	[fetchDBChangesOperation setRecordZoneWithIDChangedBlock:^(CKRecordZoneID * _Nonnull zoneID) {
		
	}];

	[fetchDBChangesOperation setRecordZoneWithIDWasDeletedBlock:^(CKRecordZoneID * _Nonnull zoneID) {
		
	}];

	[fetchDBChangesOperation setRecordZoneWithIDWasPurgedBlock:^(CKRecordZoneID * _Nonnull zoneID) {
		
	}];

	[fetchDBChangesOperation setChangeTokenUpdatedBlock:^(CKServerChangeToken * _Nonnull serverChangeToken) {
		
	}];

	[fetchDBChangesOperation setFetchDatabaseChangesCompletionBlock:
	 ^(CKServerChangeToken * _Nullable serverChangeToken, BOOL moreComing, NSError * _Nullable operationError) {
		 
	}];
	[database addOperation:fetchDBChangesOperation];
}


#pragma mark - Record Zone

- (void)fetchListZoneUpdates {
}


@end

