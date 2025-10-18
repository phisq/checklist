//
//  ExtensionUtil.h
//  Quick List
//
//  Created by olive on 25/06/18.
//

#import <Foundation/Foundation.h>

@class INTaskList, INTask, NSManagedObjectID;

@interface ExtensionUtil : NSObject

+ (INTask*)intentTaskForItem:(NSManagedObjectID*)objId;
+ (INTaskList*)intentTaskListForListWithObjId:(NSManagedObjectID*)objId;

@end
