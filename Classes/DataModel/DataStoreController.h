//
//  DataStoreController.h
//  QuickChecklist
//
//  Created by olive on 30/06/18.
//

#import <Foundation/Foundation.h>

@class NSManagedObjectContext, MOList, MOItem, NSManagedObject;

@interface DataStoreController : NSObject

@property (readonly) NSManagedObjectContext *context;

/**
 Return an instance of DataStoreController initlaized with the providede managed object context. For usage with view controllers, pass on the view context (from persistent container) to this data store controller.

 @param context Managed object context with which to initialize the data store controller.
 @return Returns an instance of data store controller initlaized with the providede managed object context
 */
+(instancetype)dataStoreControllerWithManagedObjectContext:(NSManagedObjectContext*)context;


/**
 Fetch all lists.

 @param completion Pass a completion handler to which the fetched lists, or the error in case of failure to fetch results, shall be passed.
 */
- (void)fetchAllLists:(void(^)(NSArray<MOList*> *lists, NSError* error))completion;


/**
 Refresh all objects in the managed context of this data store controller.

 @param completion Compeltion handler that will be called after refreshing the managed object context.
 */
- (void)refreshContext:(void(^)(void))completion;

/**
 Create a new list with the provided attribute values.

 @param name Name of the new list to be created
 @param iconIndex Icon index of the list to be created
 @param orderIndex Order index of the list to be created
 @param completion Compeltion block to which the new list, or an error in case of failure, shall be passed on to.
 */
- (void)createListWithName:(NSString*)name iconIndex:(NSUInteger)iconIndex orderIndex:(NSInteger)orderIndex
				completion:(void(^)(MOList* list, NSError *error))completion;

/**
 Update the name and/or iconindex of a list.

 @param list List to be updated.
 @param name New name for the list. Pass in the old name, if there are no updates to the name.
 @param iconIndex Updated value for the icon index. Pass in the old value, if there are no udpates to this value.
 @param completion The completion block to be called after updating. If any error occurs during the update, the error shall be passed on to the block.
 */
- (void)updateList:(MOList*)list withName:(NSString*)name iconIndex:(NSUInteger)iconIndex
		completion:(void(^)(BOOL updated, NSError *error))completion;

/**
 Reorder all lists starting from the give index in decreasing order.

 @param lists Array of lists to be reordered.
 @param startIndex Start index of the ordering (descending order).
 @param completion The completion block to which the success or error of the reordering process will be passed to.
 */
- (void)reorderLists:(NSArray<MOList*>*)lists fromIndex:(NSInteger)startIndex
		  completion:(void(^)(BOOL success, NSError *error))completion;

/**
 Retrieve the attribute value for a key in the given managed object.

 @param key The key of the attribute.
 @param managedObject The managed object must belong to the context of this data store controller.
 @return Returns the value of the attribute identified by the key.
 */
- (id)attributeValueForkey:(NSString*)key inManagedObject:(NSManagedObject*)managedObject;

/**
 Fetch all items belonging to a list.

 @param list The list whose items need to be fetched.
 @param completion Compeltiong block which will be invoked after the fetch process. The fetched items (or the error, in case of failure) shall be passed on to the block.
 */
- (void)fetchItemsFromList:(MOList*)list compeltion:(void(^)(NSArray<MOItem*>*items, NSError*error))completion;

/**
 Send deleteObject message to the managed object context, passing in the item object.

 @param item Item to be deleted.
 @param completion Completiong handler to be called after deletion and the success or error shall be passed on to the block.
 */
- (void)deleteItem:(MOItem*)item completion:(void(^)(BOOL deleted, NSError* error))completion;


/**
 Use this method to remove an accepted share (list) from local data store, after this share is removed.

 @param list The list to delete
 @param completion Completiong handler to be called after deletion and the success or error shall be passed on to the block.
 */
- (void)removeSharedList:(MOList*)list completion:(void(^)(BOOL deleted, NSError* error))completion;

/**
 Send deleteObject message to the managed object context, passing in the list object.

 @param list List to delete
 @param completion Completiong handler to be called after deletion and the success or error shall be passed on to the block.
 */
- (void)deleteList:(MOList*)list completion:(void(^)(BOOL deleted, NSError* error))completion;

/**
 Reorder items starting from the given index.

 @param items Array of items to reorder.
 @param startIndex Start index of the order (descending order)
 @param completion Completion block to be called when the reordering is completed.
 */
- (void)reorderItems:(NSArray<MOItem*>*)items fromIndex:(NSInteger)startIndex completion:(void(^)(BOOL success, NSError *error))completion;

/**
 Toggle the completion status of the item.

 @param item Item to be updated.
 @param completion Compeltiong block to be called after the update.
 */
- (void)toggleCompletionStatusForItem:(MOItem*)item completion:(void(^)(BOOL success, NSError* error))completion;

/**
 Create a new item in the specified list.

 @param name Name of the item.
 @param date Reminder date, can be nil.
 @param index Order index of the item.
 @param list The list to which the item has to be added.
 @param completion Compeltion block to which the new item and its UUID (or an error in case of failure) shall be passed on to.
 */
- (void)createItemWithName:(NSString*)name reminderDate:(NSDate*)date orderIndex:(NSInteger)index inList:(MOList*)list
				completion:(void(^)(MOItem* item, NSUUID *itemUUID, NSError* error))completion;


/**
 Update the item with the specified values for name and date.

 @param item Item to be updated.
 @param name Updated name of the item. Pass the existing name in case of no update to the name.
 @param date Updated reminder date of the item. Pass the existing reminder date in case of no update to the name. Setting/updating local notification requests for the reminder dates are not done by this data store controller.
 @param completion Completion block which will be called after updating the item.
 */
- (void)updateItem:(MOItem*)item withName:(NSString*)name reminderDate:(NSDate*)date
		completion:(void(^)(BOOL updated, NSError* error))completion;

@end
