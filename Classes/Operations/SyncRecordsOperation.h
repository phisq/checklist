//
//  SyncRecordsOperation.h
//  Easy List
//
//  Created by olive on 12/07/18.
//

#import "ConcurrentOperation.h"

@class CKRecord, CKRecordID;

@interface SyncRecordsOperation : ConcurrentOperation

@property (nonatomic, copy) NSArray <CKRecord*> *localUpdates;
@property (nonatomic, copy) NSArray <CKRecord*> *remoteUpdates;

@property (nonatomic, copy) NSArray <CKRecordID*> *localDeletions;
@property (nonatomic, copy) NSArray <CKRecordID*> *remoteDeletions;

@property (readonly) NSArray <NSArray<CKRecord*>*> *conflicts;

@property (readonly) NSArray <CKRecord*> *recordsToSaveInCloud;
@property (readonly) NSArray <CKRecord*> *recordsToSaveLocally;

//@property (readonly) NSArray <CKRecordID*> *recordIDsToDeleteInCloud;
@property (readonly) NSArray <CKRecordID*> *recordIDsToDeleteLocally;

@end
