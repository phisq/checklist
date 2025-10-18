//
//  MOList+CoreDataProperties.m
//  Easy List
//
//  Created by olive on 06/09/18.
//
//

#import "MOList+CoreDataProperties.h"

@implementation MOList (CoreDataProperties)

+ (NSFetchRequest<MOList *> *)fetchRequest {
	return [NSFetchRequest fetchRequestWithEntityName:@"List"];
}

@dynamic iconIndex;
@dynamic name;
@dynamic orderIndex;
@dynamic shareOwnerName;
@dynamic sharePermission;

@end
