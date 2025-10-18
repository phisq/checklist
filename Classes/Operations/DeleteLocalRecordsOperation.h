//
//  DeleteLocalRecordsOperation.h
//  Easy List
//
//  Created by olive on 13/07/18.
//

#import "ConcurrentOperation.h"

@class CKRecordID;

@interface DeleteLocalRecordsOperation : ConcurrentOperation

@property (readonly) NSError *operationError;
@property (nonatomic, strong) NSArray<CKRecordID*> *recordIDsToDelete;

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context;

@end
