
//
//  SyncController.m
//  Easy List
//
//  Created by olive on 06/07/18.
//

#import "SyncController.h"
#import "CoreDataManager.h"
#import "CloudManager.h"
#import <CloudKit/CloudKit.h>
#import "FetchLocalChangesOperation.h"
#import "FetchLocalDeletionsOperation.h"
#import "DataModelImports.h"
#import "CloudConstants.h"
#import "CleanupChangeTrackingOperation.h"
#import "CleanupDeletionTrackingOperation.h"
#import "Constants.h"
#import "SyncRecordsOperation.h"
#import "UpdateLocalCacheOperation.h"
#import "UpdateSharesOperation.h"
#import "DeleteLocalRecordsOperation.h"
#import "HandleSyncFailureOperation.h"

NSString *SyncWillStartNotification = @"DataSyncWillStartNotification";
NSString *SyncDidCompleteNotification = @"DataSyncDidCompleteNotification";
NSString *SyncDidFailNotification = @"DataSyncDidFailNotification";
NSString *SyncErrorOccurredNotification = @"SyncErrorOccurredNotification";
NSString *SyncErrorKey = @"SyncErrorKey";

@interface SyncController()

@property BOOL disableSync;
@property BOOL syncInProgress;
@property (nonatomic, strong) CloudManager *cloudManager;
@property (nonatomic, strong) CoreDataManager *coreDataManager;

@end
//-------------------------------------------------------------------------------------------


@implementation SyncController

- (instancetype)initWithCloudManager:(CloudManager*)cloudManager coreDataManager:(CoreDataManager*)coreDataManager {
	self = [super init];
	if (self) {
		self.cloudManager = cloudManager;
		self.coreDataManager = coreDataManager;
	}
	return self;
}


- (void)cancelFutureSync {
	dispatch_async(dispatch_get_main_queue(), ^{
		[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(performSync) object:nil];
	});
}


- (void)performSync {
	if(!self.syncInProgress) {
		[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(performSync) object:nil];
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			[[NSNotificationCenter defaultCenter] postNotificationName:SyncWillStartNotification object:nil];
			[self _runSync];
		});
	}
}


- (void)_runSync {
	NSLog(@"sync_start_timestamp: %@", [NSDate date]);
	self.syncInProgress = YES;
	__weak SyncController *weakSelf = self;
	NSManagedObjectContext *context = [self.coreDataManager backgroundContext];
	
	//------------------------ operation queue and operations ------------------------
	NSOperationQueue *operationQueue = [[NSOperationQueue alloc] init];

	CloudManager *cloudManager = [CloudManager sharedManager];
	NSMutableArray<CKShare*> *sharesUpdated = [NSMutableArray array];
	NSMutableArray<CKRecord*> *recordsUpdatedInCloud = [NSMutableArray array];
	NSMutableArray<CKRecordID*> *recordIDsDeletedInCloud = [NSMutableArray array];

	CKFetchRecordZoneChangesOptions *options = [[CKFetchRecordZoneChangesOptions alloc] init];
	options.previousServerChangeToken = [SyncController serverChangeTokenForZoneID:cloudManager.listZoneID];
	CKFetchRecordZoneChangesOperation *fetchChangesInPrivateDBZone = [[CKFetchRecordZoneChangesOperation alloc] initWithRecordZoneIDs:@[cloudManager.listZoneID] optionsByRecordZoneID:@{cloudManager.listZoneID:options}];

	FetchLocalChangesOperation *fetchLocalChanges = [[FetchLocalChangesOperation alloc] initWithManagedObjectContext:context];
	FetchLocalDeletionsOperation *fetchLocalDeletions = [[FetchLocalDeletionsOperation alloc] initWithManagedObjectContext:context];
	SyncRecordsOperation *syncRecords = [[SyncRecordsOperation alloc] init];
	NSBlockOperation *transferResults = nil;
	CKModifyRecordsOperation *updateRecordsInPrivateDB = [[CKModifyRecordsOperation alloc] init];
	CKModifyRecordsOperation *updateRecordsInSharedDB = [[CKModifyRecordsOperation alloc] init];
	UpdateSharesOperation *updateShares = [[UpdateSharesOperation alloc] initWithManagedObjectContext:context];
	UpdateLocalCacheOperation *updateLocalCache = [[UpdateLocalCacheOperation alloc] initWithManagedObjectContext:context];
	DeleteLocalRecordsOperation *deleteRecordsInLocalCache = [[DeleteLocalRecordsOperation alloc] initWithManagedObjectContext:context];
	CleanupChangeTrackingOperation *cleanupChangeTracking = [[CleanupChangeTrackingOperation alloc] initWithManagedObjectContext:context];
	CleanupDeletionTrackingOperation *cleanupDeletionTracking = [[CleanupDeletionTrackingOperation alloc]
																 initWithManagedObjectContext:context];

	//------------------------ Fetch remote changes ----------------------------------------
	fetchChangesInPrivateDBZone.qualityOfService = NSQualityOfServiceUserInitiated;
	fetchChangesInPrivateDBZone.database = [CKContainer defaultContainer].privateCloudDatabase;
	[fetchChangesInPrivateDBZone setRecordChangedBlock:^(CKRecord * _Nonnull record) {
		if([record isKindOfClass:[CKShare class]]) {
			//IMPORTANT NOTE: In current implementation, shares are fetched only from the shared database, which means all shares instances are shared by other owners, not the current user. Hence, setting list.shared to YES in this [MOList updateWithValuesFromShare] without considering the share's owner.
			//If shares for this private db is stored locally, then we need to differentiate shares from other owners and shares owned by current user.
		} else {
			//exclude share instances
			[recordsUpdatedInCloud addObject:record];
		}
	}];

	[fetchChangesInPrivateDBZone setRecordWithIDWasDeletedBlock:
	 ^(CKRecordID * _Nonnull recordID, NSString * _Nonnull recordType) {
		 [recordIDsDeletedInCloud addObject:recordID];
	 }];

	__block CKServerChangeToken *token = nil;
	[fetchChangesInPrivateDBZone setRecordZoneFetchCompletionBlock:^(CKRecordZoneID * _Nonnull recordZoneID, CKServerChangeToken * _Nullable serverChangeToken, NSData * _Nullable clientChangeTokenData, BOOL moreComing, NSError * _Nullable recordZoneError) {
		if(recordZoneError) {
			NSLog(@"fetchRemoteChanges recordZoneError = %@", recordZoneError);
			if(recordZoneError.code == CKErrorChangeTokenExpired) {
				[SyncController resetServerChangeTokenForZoneID:recordZoneID];
			}
			[operationQueue cancelAllOperations];
			weakSelf.syncInProgress = NO;
			HandleSyncFailureOperation *handleError = [[HandleSyncFailureOperation alloc] initWithSyncController:weakSelf error:recordZoneError];
			[operationQueue addOperation:handleError];
		} else {
			token = serverChangeToken;
		}
	}];
	[fetchChangesInPrivateDBZone setFetchRecordZoneChangesCompletionBlock:^(NSError * _Nullable operationError) {
		if(operationError) {
			NSLog(@"fetchRemoteChanges operationError = %@", operationError);
			if(operationError.code == CKErrorChangeTokenExpired) {
				[SyncController resetServerChangeTokenForZoneID:weakSelf.cloudManager.listZoneID];
			}
			[operationQueue cancelAllOperations];
			weakSelf.syncInProgress = NO;
			HandleSyncFailureOperation *handleError = [[HandleSyncFailureOperation alloc] initWithSyncController:weakSelf error:operationError];
			[operationQueue addOperation:handleError];
		}
	}];

	//------------------------ Fetch shared zone changes ----------------------------------------
	CKFetchRecordZoneChangesOperation *fetchChangesInSharedZones = nil;
	NSMutableDictionary *changeTokensByZoneID = [NSMutableDictionary dictionary];
	if(cloudManager.sharedZoneIDs.count > 0) {
		NSDictionary *info = [self optionsByRecordZoneID];
		fetchChangesInSharedZones = [[CKFetchRecordZoneChangesOperation alloc] initWithRecordZoneIDs:info.allKeys optionsByRecordZoneID:info];
		fetchChangesInSharedZones.qualityOfService = NSQualityOfServiceUserInitiated;
		fetchChangesInSharedZones.database = [CKContainer defaultContainer].sharedCloudDatabase;
		[fetchChangesInSharedZones setRecordChangedBlock:^(CKRecord * _Nonnull record) {
			if([record isKindOfClass:[CKShare class]]) {
				[sharesUpdated addObject:(CKShare*)record];
			} else {
				//exclude share instances
				[recordsUpdatedInCloud addObject:record];
			}
		}];
		
		[fetchChangesInSharedZones setRecordWithIDWasDeletedBlock:
		 ^(CKRecordID * _Nonnull recordID, NSString * _Nonnull recordType) {
			 [recordIDsDeletedInCloud addObject:recordID];
		 }];

		[fetchChangesInSharedZones setRecordZoneFetchCompletionBlock:^(CKRecordZoneID * _Nonnull recordZoneID, CKServerChangeToken * _Nullable serverChangeToken, NSData * _Nullable clientChangeTokenData, BOOL moreComing, NSError * _Nullable recordZoneError) {
			if(recordZoneError) {
				NSLog(@"fetchRemoteChanges recordZoneError = %@", recordZoneError);
				if(recordZoneError.code == CKErrorChangeTokenExpired) {
					[SyncController resetServerChangeTokenForZoneID:recordZoneID];
				}
				[operationQueue cancelAllOperations];
				weakSelf.syncInProgress = NO;
				HandleSyncFailureOperation *handleError = [[HandleSyncFailureOperation alloc] initWithSyncController:weakSelf error:recordZoneError];
				[operationQueue addOperation:handleError];
			} else {
				[changeTokensByZoneID setObject:serverChangeToken forKey:recordZoneID];
			}
		}];
		[fetchChangesInSharedZones setFetchRecordZoneChangesCompletionBlock:^(NSError * _Nullable operationError) {
			if(operationError) {
				NSLog(@"fetchRemoteChanges operationError = %@", operationError);
				[operationQueue cancelAllOperations];
				weakSelf.syncInProgress = NO;
				HandleSyncFailureOperation *handleError = [[HandleSyncFailureOperation alloc] initWithSyncController:weakSelf error:operationError];
				[operationQueue addOperation:handleError];
			}
		}];
	}
	//------------------------ pass local changes/deletions and remote changes/deletions to sync process ------------------------
	__block FetchLocalChangesOperation *temp_fetchChanges = fetchLocalChanges;
	__block FetchLocalDeletionsOperation *temp_fetchDeletions = fetchLocalDeletions;
	__block CKFetchRecordZoneChangesOperation *temp_fetchRemoteChanges = fetchChangesInPrivateDBZone;
	__block SyncRecordsOperation *temp_syncProcess = syncRecords;

	NSBlockOperation *transferChanges = [NSBlockOperation blockOperationWithBlock:^{
		if(temp_fetchChanges.error) {
			NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:temp_fetchChanges.error}];
			[[NSNotificationCenter defaultCenter] postNotification:notification];
		}
		if(temp_fetchDeletions.error) {
			NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:temp_fetchDeletions.error}];
			[[NSNotificationCenter defaultCenter] postNotification:notification];
		}

		if(sharesUpdated.count == 0) {
			[updateShares cancel];
		} else {
			[updateShares setSharesToUpdate:sharesUpdated];
		}

		if(temp_fetchChanges.changedEntities.count==0 && temp_fetchDeletions.deletions.count==0&&
		   recordsUpdatedInCloud.count==0 && recordIDsDeletedInCloud.count==0) {
			//no local/remote updates & deletions
			[syncRecords cancel];
			[transferResults cancel];
			[updateLocalCache cancel];
			[deleteRecordsInLocalCache cancel];
			[updateRecordsInPrivateDB cancel];
			[updateRecordsInSharedDB cancel];
			[cleanupChangeTracking cancel];
			[cleanupDeletionTracking cancel];

			temp_fetchChanges = nil;
			temp_fetchDeletions = nil;
			temp_fetchRemoteChanges = nil;
			temp_syncProcess = nil;
		} else {
			if(temp_fetchChanges.changedEntities.count>0) {
				//create CKRecord instances
				NSMutableArray *records = [NSMutableArray array];
				CKRecord *record = nil;
				for(MOAbstractItem *abstractItem in temp_fetchChanges.changedEntities) {
					if([abstractItem isKindOfClass:[MOList class]]) {
						record = [(MOList *)abstractItem cloudkitRecord];
					} else if([abstractItem isKindOfClass:[MOItem class]]) {
						record = [(MOItem *)abstractItem cloudkitRecord];
					}
					[records addObject:record];
				}
				[temp_syncProcess setLocalUpdates:[NSArray arrayWithArray:records]];
			}
			if(temp_fetchDeletions.deletedRecordIDs.count>0) {
				[temp_syncProcess setLocalDeletions:[NSArray arrayWithArray:temp_fetchDeletions.deletedRecordIDs]];
			}
			if(recordsUpdatedInCloud.count>0) {
				[temp_syncProcess setRemoteUpdates:recordsUpdatedInCloud];
			}
			if(recordIDsDeletedInCloud.count>0) {
				[temp_syncProcess setRemoteDeletions:recordIDsDeletedInCloud];
			}
			temp_fetchChanges = nil;
			temp_fetchDeletions = nil;
			temp_fetchRemoteChanges = nil;
			temp_syncProcess = nil;
		}
	}];
	[transferChanges addDependency:fetchLocalChanges];
	[transferChanges addDependency:fetchLocalDeletions];
	[transferChanges addDependency:fetchChangesInPrivateDBZone];
	if(fetchChangesInSharedZones) {
		[transferChanges addDependency:fetchChangesInSharedZones];
	}
	
	//------------------------ sync ------------------------
	[syncRecords addDependency:transferChanges];
	
	//------------------------ pass results from sync process to modifyRecords ------------------------
	__block SyncRecordsOperation *post_syncProcess = syncRecords;
	__block CKModifyRecordsOperation *temp_updateRecordsInPrivateDB = updateRecordsInPrivateDB;
	__block CKModifyRecordsOperation *temp_updateRecordsInSharedDB = updateRecordsInSharedDB;
	__block UpdateLocalCacheOperation *temp_updateLocalCache = updateLocalCache;
	__block DeleteLocalRecordsOperation *temp_deleteRecordsInLocalCache = deleteRecordsInLocalCache;
	__block FetchLocalDeletionsOperation *temp_fetchLocalDeletions = fetchLocalDeletions;

	transferResults = [NSBlockOperation blockOperationWithBlock:^{
		if(post_syncProcess.recordsToSaveInCloud.count==0 && temp_fetchLocalDeletions.deletions.count==0) {
			//no changes & deletions required on iCloud
			[temp_updateRecordsInPrivateDB cancel];
			[temp_updateRecordsInSharedDB cancel];
			//to do: handle all errors in fetching local/remote changes/deletions
		} else {
			if(post_syncProcess.recordsToSaveInCloud.count>0) {
				NSMutableArray *sharedDbRecords = [NSMutableArray array];
				NSMutableArray *privateDbRecords = [NSMutableArray array];
				for(CKRecord *record in post_syncProcess.recordsToSaveInCloud) {
					NSNumber *number = [record valueForKey:@"sharedDB"];
					if(number.boolValue) {
						[sharedDbRecords addObject:record];
					} else {
						[privateDbRecords addObject:record];
					}
				}
				[temp_updateRecordsInPrivateDB setRecordsToSave:[NSArray arrayWithArray:privateDbRecords]];
				[temp_updateRecordsInSharedDB setRecordsToSave:[NSArray arrayWithArray:sharedDbRecords]];
			}
			if(temp_fetchLocalDeletions.deletions.count>0) {
				NSMutableArray *sharedDbRecordIDs = [NSMutableArray array];
				NSMutableArray *privateDbRecordIDs = [NSMutableArray array];

				CKRecordID *recordID = nil;
				for(MODeletedRecord *deletion in temp_fetchLocalDeletions.deletions) {
					recordID = [deletion cloudkitRecordID];
					//for a list/item that was created locally and deleted before syncing with cloud, the recordID shall be nil and also this "purely" local deletion need not be passed to the cloud
					if(recordID) {
						if(deletion.shared) {
							[sharedDbRecordIDs addObject:recordID];
						} else {
							[privateDbRecordIDs addObject:recordID];
						}
					}
				}
				[temp_updateRecordsInPrivateDB setRecordIDsToDelete:[NSArray arrayWithArray:privateDbRecordIDs]];
				[temp_updateRecordsInSharedDB setRecordIDsToDelete:[NSArray arrayWithArray:sharedDbRecordIDs]];
			}
		}

		if((post_syncProcess.recordsToSaveLocally.count>0) || (sharesUpdated.count>0)) {
			[temp_updateLocalCache setRecordsToSave:post_syncProcess.recordsToSaveLocally];
			[temp_updateLocalCache setSharesToUpdate:sharesUpdated];
		} else {
			[temp_updateLocalCache cancel];
		}

		if(post_syncProcess.recordIDsToDeleteLocally.count>0) {
			[temp_deleteRecordsInLocalCache setRecordIDsToDelete:post_syncProcess.recordIDsToDeleteLocally];
		} else {
			[temp_deleteRecordsInLocalCache cancel];
		}

		temp_updateLocalCache = nil;
		temp_deleteRecordsInLocalCache = nil;
		temp_updateRecordsInPrivateDB = nil;
		temp_updateRecordsInSharedDB = nil;
		post_syncProcess = nil;
	}];
	[transferResults addDependency:syncRecords];
	
	//------------------------ update shares ------------------------
	[updateShares addDependency:updateLocalCache];

	//------------------------ update local cache & delete local records ------------------------
	[updateLocalCache addDependency:transferResults];
	[deleteRecordsInLocalCache addDependency:transferResults];

	//------------------------ update remote records ------------------------
	[updateRecordsInPrivateDB setSavePolicy:CKRecordSaveAllKeys];
	updateRecordsInPrivateDB.qualityOfService = NSQualityOfServiceUserInitiated;
	[updateRecordsInPrivateDB addDependency:transferResults];

	[updateRecordsInPrivateDB setPerRecordCompletionBlock:^(CKRecord * _Nonnull record, NSError * _Nullable error) {
		//handle error, if any
	}];

	__block CleanupChangeTrackingOperation *temp_cleanupChangeTracking = cleanupChangeTracking;
	__block CleanupDeletionTrackingOperation *temp_cleanupDeletionTracking = cleanupDeletionTracking;

	updateRecordsInPrivateDB.database = [CKContainer defaultContainer].privateCloudDatabase;
	[updateRecordsInPrivateDB setModifyRecordsCompletionBlock:^(NSArray<CKRecord *> * _Nullable savedRecords, NSArray<CKRecordID *> * _Nullable deletedRecordIDs, NSError * _Nullable operationError) {
		if(operationError) {
//			[temp_cleanupChangeTracking cancel];
//			[temp_cleanupDeletionTracking cancel];
			if(operationError.code!=CKErrorOperationCancelled) { //operation might have been cancelled if the fetchRemoteChanges operation had failed
				NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:operationError}];
				[[NSNotificationCenter defaultCenter] postNotification:notification];
			}
		} else {
			if(savedRecords.count>0) {
				[temp_cleanupChangeTracking addRecordsSaved:savedRecords];
			}
			if(deletedRecordIDs.count>0) {
				[temp_cleanupDeletionTracking addDeletedRecordIDs:deletedRecordIDs];
			}
		}
		temp_cleanupChangeTracking = nil;
		temp_cleanupDeletionTracking = nil;
	}];

	//------------------------ update remote records (shared DB) ------------------------
	[updateRecordsInSharedDB setSavePolicy:CKRecordSaveAllKeys];
	updateRecordsInSharedDB.qualityOfService = NSQualityOfServiceUserInitiated;
	[updateRecordsInSharedDB addDependency:transferResults];

	[updateRecordsInSharedDB setPerRecordCompletionBlock:^(CKRecord * _Nonnull record, NSError * _Nullable error) {
		//handle error, if any
	}];

	__block CleanupChangeTrackingOperation *temp_cleanupChangeTracking_1 = cleanupChangeTracking;
	__block CleanupDeletionTrackingOperation *temp_cleanupDeletionTracking_1 = cleanupDeletionTracking;

	updateRecordsInSharedDB.database = [CKContainer defaultContainer].sharedCloudDatabase;
	[updateRecordsInSharedDB setModifyRecordsCompletionBlock:^(NSArray<CKRecord *> * _Nullable savedRecords, NSArray<CKRecordID *> * _Nullable deletedRecordIDs, NSError * _Nullable operationError) {
		if(operationError) {
//			[temp_cleanupChangeTracking_1 cancel];
//			[temp_cleanupDeletionTracking_1 cancel];
			if(operationError.code!=CKErrorOperationCancelled) { //operation might have been cancelled if the fetchRemoteChanges operation had failed
				NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:operationError}];
				[[NSNotificationCenter defaultCenter] postNotification:notification];
			}
		} else {
			if(savedRecords.count>0) {
				[temp_cleanupChangeTracking_1 addRecordsSaved:savedRecords];
			}
			if(deletedRecordIDs.count>0) {
				[temp_cleanupDeletionTracking_1 addDeletedRecordIDs:deletedRecordIDs];
			}
		}
		temp_cleanupChangeTracking_1 = nil;
		temp_cleanupDeletionTracking_1 = nil;
	}];

	//------------------------ cleanupChangeTracking & cleanupDeletionTracking ------------------------
	[cleanupChangeTracking addDependency:updateRecordsInPrivateDB];
	[cleanupDeletionTracking addDependency:updateRecordsInPrivateDB];
	[cleanupChangeTracking addDependency:updateRecordsInSharedDB];
	[cleanupDeletionTracking addDependency:updateRecordsInSharedDB];

	//------------------------ finalOperation ------------------------
	__block UpdateLocalCacheOperation *temp1 = updateLocalCache;
	__block DeleteLocalRecordsOperation *temp2 = deleteRecordsInLocalCache;
	__block CleanupChangeTrackingOperation *temp3 = cleanupChangeTracking;
	__block CleanupDeletionTrackingOperation *temp4 = cleanupDeletionTracking;
	__block UpdateSharesOperation *temp_updateShares = updateShares;

	NSBlockOperation *finalOperation = [NSBlockOperation blockOperationWithBlock:^{
		if(!temp1.operationError&&!temp2.operationError&&!temp_updateShares.operationError) {
			[SyncController updateServerChangeToken:token forZoneID:self.cloudManager.listZoneID];
			[changeTokensByZoneID enumerateKeysAndObjectsUsingBlock:^(id  _Nonnull key, id  _Nonnull obj, BOOL * _Nonnull stop) {
				CKRecordZoneID *zoneID = key;
				[SyncController updateServerChangeToken:obj forZoneID:zoneID];
			}];
		} else {
			if(temp1.operationError) {
				NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:temp1.operationError}];
				[[NSNotificationCenter defaultCenter] postNotification:notification];
			}
			if(temp2.operationError) {
				NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:temp2.operationError}];
				[[NSNotificationCenter defaultCenter] postNotification:notification];
			}
			if(temp_updateShares.operationError) {
				NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:temp_updateShares.operationError}];
				[[NSNotificationCenter defaultCenter] postNotification:notification];
			}
		}

		if(temp3.operationError) {
			NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:temp3.operationError}];
			[[NSNotificationCenter defaultCenter] postNotification:notification];
		}
		if(temp4.operationError) {
			NSNotification *notification = [NSNotification notificationWithName:SyncErrorOccurredNotification object:self userInfo:@{SyncErrorKey:temp4.operationError}];
			[[NSNotificationCenter defaultCenter] postNotification:notification];
		}

		temp1 = nil;
		temp2 = nil;
		temp3 = nil;
		temp4 = nil;

		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			[[NSNotificationCenter defaultCenter] postNotificationName:SyncDidCompleteNotification object:nil];
		});
		weakSelf.syncInProgress = NO;
		[weakSelf performSyncAfterDelay:SYNC_TIME_INTERVAL_SECONDS];
		NSLog(@"sync_end_timestamp: %@", [NSDate date]);
	}];

	[finalOperation addDependency:cleanupChangeTracking];
	[finalOperation addDependency:cleanupDeletionTracking];
	[finalOperation addDependency:updateLocalCache];
	[finalOperation addDependency:deleteRecordsInLocalCache];
	[finalOperation addDependency:updateShares];

	//------------------------ add operations to queue ------------------------
	[operationQueue addOperations:@[fetchChangesInPrivateDBZone, fetchLocalChanges, fetchLocalDeletions, transferChanges, syncRecords, transferResults, updateRecordsInPrivateDB, updateRecordsInSharedDB, cleanupChangeTracking, cleanupDeletionTracking, updateShares, updateLocalCache, deleteRecordsInLocalCache, finalOperation] waitUntilFinished:NO];
	if(fetchChangesInSharedZones) {
		[operationQueue addOperation:fetchChangesInSharedZones];
	}
}


+ (CKServerChangeToken*)serverChangeTokenForZoneID:(CKRecordZoneID*)zoneID {
	CKServerChangeToken *token = nil;
	NSData *data = [[NSUserDefaults standardUserDefaults] objectForKey:[self tokenStorageKeyForZoneID:zoneID]];
	if(data) {
		token = [NSKeyedUnarchiver unarchiveObjectWithData:data];
	}
	return token;
}


+ (void)updateServerChangeToken:(CKServerChangeToken*)token forZoneID:(CKRecordZoneID*)zoneID {
	NSData *data = [NSKeyedArchiver archivedDataWithRootObject:token];
	if(data) {
		[[NSUserDefaults standardUserDefaults] setObject:data forKey:[self tokenStorageKeyForZoneID:zoneID]];
	}
}


+ (void)resetServerChangeTokenForZoneID:(CKRecordZoneID*)zoneID {
	[[NSUserDefaults standardUserDefaults] removeObjectForKey:[self tokenStorageKeyForZoneID:zoneID]];
}


+ (NSString*)tokenStorageKeyForZoneID:(CKRecordZoneID*)zoneID {
	return [NSString stringWithFormat:@"%@-%@", zoneID.ownerName, zoneID.zoneName];
}


- (void)performSyncAfterDelay:(NSTimeInterval)delay {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self performSelector:@selector(performSync) withObject:nil afterDelay:delay];
	});
}


- (NSDictionary *)optionsByRecordZoneID {
	CloudManager *cloudManager = [CloudManager sharedManager];
	NSMutableDictionary *info = [NSMutableDictionary dictionary];
	for(CKRecordZoneID *zoneID in cloudManager.sharedZoneIDs) {
		CKFetchRecordZoneChangesOptions *options = [[CKFetchRecordZoneChangesOptions alloc] init];
		options.previousServerChangeToken = [SyncController serverChangeTokenForZoneID:zoneID];
		[info setObject:options forKey:zoneID];
	}

	return [NSDictionary dictionaryWithDictionary:info];
}

@end
