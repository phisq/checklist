//
//  MOItem+CoreDataProperties.m
//  List
//
//  Created by olive on 16/07/18.
//
//

#import "MOItem+CoreDataProperties.h"

@implementation MOItem (CoreDataProperties)

+ (NSFetchRequest<MOItem *> *)fetchRequest {
	return [NSFetchRequest fetchRequestWithEntityName:@"Item"];
}

@dynamic completed;
@dynamic dateText;
@dynamic name;
@dynamic orderIndex;
@dynamic reminderDate;
@dynamic listUUID;

@end
