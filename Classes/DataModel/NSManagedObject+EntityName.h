//
//  NSManagedObject+EntityName.h
//  Aquarium Logs
//
//  Created by olive on 25/07/16.
//  Copyright © 2016 Parabolic Apps. All rights reserved.
//

#import <CoreData/CoreData.h>

@interface NSManagedObject (EntityName)

+ (NSString*)entityName;

@end

