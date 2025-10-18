//
//  ListNavigator.h
//  QuickChecklist
//
//  Created by olive on 21/06/18.
//

#import <Foundation/Foundation.h>

typedef void(^ListActionCompletionBlock)(BOOL success, NSError* error, id obj);

@class NSManagedObjectID, NSManagedObjectContext, MOList;

@interface ListManager : NSObject

@property (readonly) NSManagedObjectID *rootListManagedObjectId;

+(ListManager*)sharedController;

- (BOOL)canCreateListWithNameInRootList:(NSString *)name validationMessage:(NSString**)message;
- (BOOL)canCreateListWithName:(NSString *)name inParentList:(MOList*)parentList validationMessage:(NSString**)message;

- (NSManagedObjectID*)fetchRootList:(NSError**)error;
- (void)createRootList:(ListActionCompletionBlock)completion;

- (void)createListWithName:(NSString*)name iconIndex:(NSInteger)index inContext:(NSManagedObjectContext*)context completion:(ListActionCompletionBlock)completion;
- (void)createListWithName:(NSString*)name iconIndex:(NSInteger)index underList:(NSManagedObjectID*)parentListObjId inContext:(NSManagedObjectContext*)context completion:(ListActionCompletionBlock)completion;

- (void)markItemAsCompleted:(NSString*)itemId;

@end
