//
//  NSManagedObject+EntityName.m
//  Aquarium Logs
//
//  Created by olive on 25/07/16.
//  Copyright © 2016 Parabolic Apps. All rights reserved.
//

#import "NSManagedObject+EntityName.h"

@implementation NSManagedObject (EntityName)
+ (NSString*)entityName {
	//All managed object classes have the prefix MO (MOList), so just remove that prefix to get the name (List)
	NSMutableString *className = [[NSMutableString alloc] initWithString:NSStringFromClass(self)];
	NSRange range;
	range.location = 0;
	range.length = 2;
	[className deleteCharactersInRange:range];
	return className;
}

@end

