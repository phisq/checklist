//
//  RemoveDeletedRecordsOperation.h
//  Easy List
//
//  Created by olive on 08/07/18.
//

#import "ConcurrentOperation.h"

@class CKRecordID;

@interface CleanupDeletionTrackingOperation : ConcurrentOperation

@property (readonly) NSError *operationError;

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context;
- (void)addDeletedRecordIDs:(NSArray<CKRecordID*>*)recordIDs;

@end
