//
//  MODeletedRecord+CoreDataProperties.m
//  Easy List
//
//  Created by olive on 17/08/18.
//
//

#import "MODeletedRecord+CoreDataProperties.h"

@implementation MODeletedRecord (CoreDataProperties)

+ (NSFetchRequest<MODeletedRecord *> *)fetchRequest {
	return [NSFetchRequest fetchRequestWithEntityName:@"DeletedRecord"];
}

@dynamic timestamp;
@dynamic uuid;
@dynamic shared;
@dynamic attribute;
@dynamic archivedRecord;

@end
