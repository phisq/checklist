//
//  ListNavigator.h
//  QuickChecklist
//
//  Created by olive on 21/06/18.
//

#import <Foundation/Foundation.h>

typedef void(^ListActionCompletionBlock)(BOOL success, NSError* error, id obj);

@class NSManagedObjectID, NSManagedObjectContext, MOList, MOItem;

@interface ListManager : NSObject

//share instance
+(ListManager*)sharedManager;

//fetch lists
- (NSArray<NSManagedObjectID*>*)fetchAllLists:(NSError**)error;
- (void)findListsWithName:(NSString*)name exactMatch:(BOOL)flag completion:(ListActionCompletionBlock)completion;

//fetch items
- (NSManagedObjectID*)fetchItemWithIdentifier:(NSString*)identifier;
- (void)fetchItemsWithName:(NSString*)name exactMatch:(BOOL)flag
				completion:(ListActionCompletionBlock)completion;

//create list
- (void)createListWithName:(NSString*)name iconIndex:(NSInteger)index items:(NSArray<NSString*>*)itemNames completion:(ListActionCompletionBlock)completion;

//add items
- (void)addItems:(NSArray*)itemNames toListWithUUIDString:(NSString*)uuidString reminderDate:(NSDate*)date completion:(ListActionCompletionBlock)completion;

//update items
- (void)markItemAsCompleted:(NSString*)itemId;
- (void)updateItemWithUUIDString:(NSString*)uuidText name:(NSString*)name reminder:(NSDate*)date
				completionStatus:(BOOL)flag completion:(ListActionCompletionBlock)completion;

//name validations
- (void)validateNameForNewList:(NSString *)name completion:(void(^)(BOOL valid, NSString *message))completion;
- (BOOL)isValidNameForItem:(NSString *)name;


@end
