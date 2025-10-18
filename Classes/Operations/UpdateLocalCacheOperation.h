//
//  UpdateLocalCacheOperation.h
//  Easy List
//
//  Created by olive on 12/07/18.
//

#import "ConcurrentOperation.h"

@class CKRecord, NSManagedObjectContext;

@interface UpdateLocalCacheOperation : ConcurrentOperation

@property (readonly) NSError *operationError;
@property (nonatomic, strong) NSArray<CKRecord*> *recordsToSave;
@property (nonatomic, strong) NSArray<CKRecord*> *sharesToUpdate;

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context;

@end
