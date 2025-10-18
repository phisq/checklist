//
//  SyncRecordsOperation.m
//  Easy List
//
//  Created by olive on 12/07/18.
//

#import "SyncRecordsOperation.h"
#import <CloudKit/CloudKit.h>

@interface SyncRecordsOperation()

@property (nonatomic, strong) NSArray <CKRecord*> *recordsToSaveInCloud;
@property (nonatomic, strong) NSArray <CKRecord*> *recordsToSaveLocally;

//@property (nonatomic, strong) NSArray <CKRecordID*> *recordIDsToDeleteInCloud;
@property (nonatomic, strong) NSArray <CKRecordID*> *recordIDsToDeleteLocally;

@property (nonatomic, strong) NSArray <NSArray<CKRecord*>*> *conflicts;

@end
//-----------------------------------------------------------------

@implementation SyncRecordsOperation

- (void)main {
	NSMutableArray *temp_recordsToSaveInCloud = [NSMutableArray array];
	NSMutableArray *temp_recordsToSaveLocally = [NSMutableArray array];
	NSMutableArray<NSArray*> *temp_conflicts = [NSMutableArray array];

	//process local updates
	for(CKRecord *localRecord in self.localUpdates) {
		__block CKRecord *remotelyModifiedVersion = nil;
		[self.remoteUpdates enumerateObjectsUsingBlock:^(CKRecord * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
			if([obj.recordID isEqual:localRecord.recordID]) {
				remotelyModifiedVersion = obj;
				*stop = YES;
			}
		}];
		if(remotelyModifiedVersion) {
			[temp_recordsToSaveLocally addObject:remotelyModifiedVersion];
		} else {
			__block BOOL deletedInCloud = NO;
			[self.remoteDeletions enumerateObjectsUsingBlock:^(CKRecordID * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
				if([obj isEqual:localRecord.recordID]) {
					deletedInCloud = YES;
					*stop = YES;
				}
			}];
			if(!deletedInCloud) {
				[temp_recordsToSaveInCloud addObject:localRecord];
			}
		}
	}

	//remote updates
	for(CKRecord *remoteUpdate in self.remoteUpdates) {
		__block CKRecord *locallyModifiedVersion = nil;
		[self.localUpdates enumerateObjectsUsingBlock:^(CKRecord * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
			if([obj.recordID isEqual:remoteUpdate.recordID]) {
				locallyModifiedVersion = obj;
				*stop = YES;
			}
		}];
		if(locallyModifiedVersion) {
			//ignore this case, this is handled in processing the local updates in the previous "for" loop
		} else {
			__block BOOL deletedLocally = NO;
			[self.localDeletions enumerateObjectsUsingBlock:^(CKRecordID * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
				if([obj isEqual:remoteUpdate.recordID]) {
					deletedLocally = YES;
					*stop = YES;
				}
			}];
			if(!deletedLocally) {
				[temp_recordsToSaveLocally addObject:remoteUpdate];
			}
		}
	}

	self.recordsToSaveInCloud = [NSArray arrayWithArray:temp_recordsToSaveInCloud];
	self.recordsToSaveLocally = [NSArray arrayWithArray:temp_recordsToSaveLocally];

//	self.recordIDsToDeleteInCloud = [NSArray arrayWithArray:self.localDeletions];
	self.recordIDsToDeleteLocally = [NSArray arrayWithArray:self.remoteDeletions];

	self.conflicts = [NSArray arrayWithArray:temp_conflicts];

	[self finishOperation];
}


/**
 Resolves the conflict between the local and the remote versions of the same record.

 @param localRecord The local version of the record
 @param remoteRecord The remote version of the record
 @param completion This block will be called synchronously when the resolution is complete, and the resolved records to be updated in the local a remote stores are passed on to this block.
 */
- (void)resolveConflictBetweenLocalRecord:(CKRecord*)localRecord remoteRecord:(CKRecord*)remoteRecord
							   completion:(void(^)(CKRecord *resolvedLocalRecord, CKRecord *resolvedRemoteRecord))completion {
}


@end
