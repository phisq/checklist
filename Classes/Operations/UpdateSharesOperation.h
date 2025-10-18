//
//  UpdateSharesOperation.h
//  Easy List
//
//  Created by olive on 06/Sep/18.
//

#import "ConcurrentOperation.h"

@class CKShare, NSManagedObjectContext;

@interface UpdateSharesOperation : ConcurrentOperation

@property (readonly) NSError *operationError;
@property (nonatomic, strong) NSArray<CKShare*> *sharesToUpdate;

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context;

@end
