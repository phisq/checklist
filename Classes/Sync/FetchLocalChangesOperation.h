//
//  FetchLocalChangesOperation.h
//  Easy List
//
//  Created by olive on 06/07/18.
//

#import "ConcurrentOperation.h"

@class MOAbstractItem;

@interface FetchLocalChangesOperation : ConcurrentOperation

@property (readonly) NSArray<MOAbstractItem*>* changedEntities;
@property (readonly) NSError* error;

- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context;

@end
