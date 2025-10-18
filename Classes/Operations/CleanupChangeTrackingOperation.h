//
//  RemovedUploadedChangesOperation.h
//  Easy List
//
//  Created by olive on 08/07/18.
//

#import "ConcurrentOperation.h"

@class CKRecord, NSManagedObjectContext;

@interface CleanupChangeTrackingOperation : ConcurrentOperation

@property (readonly) NSError *operationError;

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context;
- (void)addRecordsSaved:(NSArray*)records;

@end
