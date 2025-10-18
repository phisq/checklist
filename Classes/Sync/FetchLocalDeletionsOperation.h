//
//  FetchLocalDeletionsOperation.h
//  Easy List
//
//  Created by olive on 07/07/18.
//

#import "ConcurrentOperation.h"

@class MODeletedRecord, CKRecordID;

@interface FetchLocalDeletionsOperation : ConcurrentOperation

@property (readonly) NSArray<MODeletedRecord*>* deletions;
@property (readonly) NSArray<CKRecordID*>* deletedRecordIDs;
@property (readonly) NSError* error;

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context;

@end
