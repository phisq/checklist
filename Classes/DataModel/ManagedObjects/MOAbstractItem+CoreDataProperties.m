//
//  MOAbstractItem+CoreDataProperties.m
//  Easy List
//
//  Created by olive on 17/08/18.
//
//

#import "MOAbstractItem+CoreDataProperties.h"

@implementation MOAbstractItem (CoreDataProperties)

+ (NSFetchRequest<MOAbstractItem *> *)fetchRequest {
	return [NSFetchRequest fetchRequestWithEntityName:@"AbstractItem"];
}

@dynamic addedLocally;
@dynamic modifiedLocally;
@dynamic timestamp;
@dynamic uuid;
@dynamic shared;
@dynamic archivedRecord;

@end
