//
//  ListNavigator.m
//  QuickChecklist
//
//  Created by olive on 21/06/18.
//

#import "ListManager.h"
#import "DataModelImports.h"
#import "Constants.h"
#import "UserNotificationsManager.h"
#import "Util.h"
#import "CoreDataManager.h"
#import <Intents/Intents.h>
#import "ExtensionUtil.h"

NSString *kChecklistErrorDomain = @"com.kabeera.checklist";
//-----------------------------------------------
@interface ListManager()

@end

//-----------------------------------------------
@implementation ListManager

#pragma mark - Singleton
+ (ListManager*)sharedManager {
	static ListManager *navigator = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		navigator = [[ListManager alloc] init];
	});
	return navigator;
}


#pragma mark - Public Methods
- (void)updateItemWithUUIDString:(NSString*)uuidText name:(NSString*)name reminder:(NSDate*)date
				completionStatus:(BOOL)flag completion:(ListActionCompletionBlock)completion {
	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	[context performBlockAndWait:^{
		//fetch item managed object
		NSFetchRequest *request = [MOItem fetchRequest];
		NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:uuidText];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid == %@", uuid];
		[request setPredicate:predicate];

		MOItem *item = nil;
		NSError *fetchError = nil;
		NSArray *results = [context executeFetchRequest:request error:&fetchError];
		if(!fetchError) {
			item = results.firstObject;
			//update attributes with new values
			item.name = name;
			item.completed = flag;
			BOOL updateDate = NO;
			BOOL removeExistingNotification = NO;
			if(item.reminderDate) {
				if(date) {
					updateDate = [item.reminderDate compare:date]!=NSOrderedSame;
					removeExistingNotification = [item.reminderDate compare:date]!=NSOrderedSame;
				} else {
					removeExistingNotification = YES;
				}
			} else {
				if(date) {
					updateDate = YES;
				} else {
					//both are NO (initlaised values)
				}
			}
			item.reminderDate = date;

			//save changes
			NSError *error = nil;
			BOOL saved = [context save:&error];
			if(saved) {
				//update local notification requests
				NSString *itemName = item.name;
				NSString *itemIdentifier = item.uuid.UUIDString;
				dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
					if(removeExistingNotification) {
						//remove previous date's scheduled notification
						[[UserNotificationsManager sharedManager] removeNotificationRequestWithIdentifier:itemIdentifier];
					}
					if(updateDate && date) {
						//add local notification request
						[[UserNotificationsManager sharedManager] addNotificationRequestWithIdentifier:itemIdentifier
																								  body:itemName date:date];
					}
				});
				completion(YES, nil, nil);
			} else {
				[context rollback];
				completion(NO, error, nil);
			}
		} else {
			NSLog(@"error in fetchItemsWithName: %@", fetchError.localizedDescription);
			completion(NO, fetchError, nil);
		}
	}];
}


- (NSManagedObjectID*)fetchItemWithIdentifier:(NSString*)identifier {
	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	__block NSManagedObjectID *itemObjId = nil;
	[context performBlockAndWait:^{
		NSFetchRequest *request = [MOItem fetchRequest];
		NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:identifier];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid == %@", uuid];
		[request setPredicate:predicate];
		NSError *error = nil;
		NSArray *results = [context executeFetchRequest:request error:&error];
		if(!error) {
			MOItem *item = results.firstObject;
			itemObjId = item.objectID;
		} else {
			NSLog(@"error in fetchItemWithIdentifier: %@", error.localizedDescription);
		}
	}];
	return itemObjId;
}


- (void)fetchItemsWithName:(NSString*)name exactMatch:(BOOL)flag
				completion:(ListActionCompletionBlock)completion {
	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	__block NSArray<NSManagedObjectID*> *itemObjIds = nil;
	__block NSError *error = nil;
	[context performBlockAndWait:^{
		NSFetchRequest *request = [MOItem fetchRequest];
		NSPredicate *predicate = nil;
		if(flag) {
			predicate = [NSPredicate predicateWithFormat:@"name LIKE %@", name];
		} else {
			predicate = [NSPredicate predicateWithFormat:@"name CONTAINS %@", name];
		}
		[request setPredicate:predicate];
		NSArray *results = [context executeFetchRequest:request error:&error];
		if(!error) {
			NSArray *items = [NSArray arrayWithArray:results];
			NSMutableArray *temp = [NSMutableArray array];
			for(MOItem *item in items) {
				[temp addObject:item.objectID];
			}
			itemObjIds = [NSArray arrayWithArray:temp];
			NSLog(@"items found = %@", items);
		}
	}];
	completion(error==nil, error, itemObjIds);
}


- (NSArray<NSManagedObjectID*>*)fetchAllLists:(NSError**)error {
	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	__block NSError *tempError = nil;
	__block NSArray *results = nil;
	[context performBlockAndWait:^{
		NSFetchRequest *request = [MOList fetchRequest];
		results = [context executeFetchRequest:request error:&tempError];
	}];

	if(tempError&&error) {
		*error = tempError;
		NSLog(@"error in fetcEntriesWithNameContainingText: %@", tempError.localizedDescription);
	}

	NSArray<NSManagedObjectID*> *listObjIds = nil;
	if(!tempError) {
		NSMutableArray *temp = [NSMutableArray array];
		for(MOList *list in results) {
			[temp addObject:list.objectID];
		}
		listObjIds = [NSArray arrayWithArray:temp];
	}
	return listObjIds;
}


- (void)findListsWithName:(NSString*)name exactMatch:(BOOL)flag completion:(ListActionCompletionBlock)completion {
	__block NSArray<NSManagedObjectID*> *listObjIds = nil;
	__block NSError *error = nil;
	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	[context performBlockAndWait:^{
		NSFetchRequest *request = [MOList fetchRequest];
		NSPredicate *predicate = nil;
		if(flag) {
			predicate = [NSPredicate predicateWithFormat:@"name LIKE %@", name];
		} else {
			predicate = [NSPredicate predicateWithFormat:@"name CONTAINS %@", name];
		}
		[request setPredicate:predicate];

		NSArray *result = [context executeFetchRequest:request error:&error];
		//get obj IDs of fetched lists
		if(result&&!error) {
			NSMutableArray *temp = [NSMutableArray array];
			for(MOList *list in result) {
				[temp addObject:list.objectID];
			}
			listObjIds = [NSArray arrayWithArray:temp];
		}
		completion(error==nil, error, listObjIds);
	}];
}


- (void)validateNameForNewList:(NSString *)name completion:(void(^)(BOOL valid, NSString *message))completion {
	NSString *message = nil;
	if(name.length < FOLDER_NAME_MIN_LENGTH) {
		message = [NSString stringWithFormat:@"List name should be at least %d characters", FOLDER_NAME_MIN_LENGTH];
		completion(NO, message);
	} else if([name characterAtIndex:0] == ' ') {
		message = @"List name should not begin with a whitespace.";
		completion(NO, message);
	} else if(name.length > FOLDER_NAME_MAX_LENGTH) {
		message = [NSString stringWithFormat:@"List name can have at most %d characters", FOLDER_NAME_MAX_LENGTH];
		completion(NO, message);
	} else {
		__block BOOL duplicate = NO;
		__block NSString *message = nil;

		NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
		[context performBlockAndWait:^{
			NSFetchRequest *request = [NSFetchRequest fetchRequestWithEntityName:[MOList entityName]];
			NSSortDescriptor *sortOrdering = [NSSortDescriptor sortDescriptorWithKey:@"orderIndex" ascending:NO];
			[request setSortDescriptors:@[sortOrdering]];
			NSError *error = nil;
			NSArray *fetchedLists = [context executeFetchRequest:request error:&error];

			if(!error) {
				[fetchedLists enumerateObjectsUsingBlock:^(MOList *list, NSUInteger idx, BOOL * _Nonnull stop) {
					if([list.name isEqualToString:name]) {
						duplicate = YES;
						message = NSLocalizedString(@"ALERT_MSG_DUPLICATE_NAME",
													@"Message displayed when user enters a new List name that already exists within the containing folder.");
						*stop = YES;
					}
				}];
			} else {
				message = [NSString stringWithFormat:@"Validation failed:%@", error.localizedDescription];
			}
			if(duplicate) {
				completion(NO, message);
			} else {
				completion(YES, nil);
			}
		}];
	}
}


- (BOOL)isValidNameForItem:(NSString *)name {
	return ((name.length >= FOLDER_NAME_MIN_LENGTH) &&
			(name.length <= FOLDER_NAME_MAX_LENGTH) &&
			([name characterAtIndex:0] != ' '));
}


- (void)createListWithName:(NSString*)name iconIndex:(NSInteger)index items:(NSArray<NSString*>*)itemNames completion:(ListActionCompletionBlock)completion {
	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	[context performBlockAndWait:^{
		MOList *list = [MOList insertEntityWithName:name iconIndex:index
										 orderIndex:1000 context:context];
		for(NSString *itemName in itemNames) {
			[MOItem insertEntityWithName:itemName orderIndex:0 reminder:nil
							listObjectID:list.objectID context:context];
		}

		NSError *error = nil;
		BOOL saved = [context save:&error];
		if(!saved) {
			[context rollback];
			completion(NO, error, nil);
		} else {
			completion(YES, nil, list.objectID);
		}
	}];
}


- (void)addItems:(NSArray*)itemNames toListWithUUIDString:(NSString*)uuidString reminderDate:(NSDate*)date completion:(ListActionCompletionBlock)completion {
	NSManagedObjectContext *context = [CoreDataManager sharedManager].backgroundContext;
	[context performBlockAndWait:^{
		NSFetchRequest *request = [MOList fetchRequest];
		NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:uuidString];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid == %@", uuid];
		[request setPredicate:predicate];

		MOList *list = nil;
		NSError *error = nil;
		NSArray *results = [context executeFetchRequest:request error:&error];
		if(error) {
			completion(NO, error, nil);
		} else if(results.count == 0) {
			NSString *message = [NSString stringWithFormat:@"There is no list with id %@", uuidString];
			NSDictionary *info = @{NSLocalizedDescriptionKey:message};
			NSError *error = [NSError errorWithDomain:kChecklistErrorDomain code:ErrCodeListNotFound userInfo:info];
			completion(NO, error, nil);
		} else {
			list = results.firstObject;
			NSMutableArray *itemsAdded = [NSMutableArray array];
			for(NSString *itemName in itemNames) {
				MOItem *item = [MOItem insertEntityWithName:itemName orderIndex:0 reminder:date
											   listObjectID:list.objectID context:context];
				[itemsAdded addObject:item];
			}

			NSError *error = nil;
			BOOL saved = [context save:&error];
			if(saved) {
				if(date) {
					for(MOItem *item in itemsAdded) {
						//add local notification request
						NSString *identifier = item.uuid.UUIDString;
						NSString *body = [NSString stringWithString:item.name];
						NSDate *date = item.reminderDate;
						
						dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
							NSLog(@"identifier = %@", identifier);
							[[UserNotificationsManager sharedManager] addNotificationRequestWithIdentifier:identifier body:body date:date];
						});
					}
				}
				completion(YES, nil, nil);
			} else {
				[context rollback];
				completion(NO, error, nil);
			}
		}
	}];
}



- (void)markItemAsCompleted:(NSString*)itemId {
	/*
	 Declaring Your Actionable Notification Types
	 https://developer.apple.com/documentation/usernotifications/declaring_your_actionable_notification_types?language=objc
	 ... When the user selects an action, the system launches your app in the background and notifies the shared UNUserNotificationCenter object, which notifies its delegate. Use your delegate object's userNotificationCenter:didReceiveNotificationResponse:withCompletionHandler: method to identify the selected action and provide an appropriate response.
	 */
	/* NOTE: Since the app is already launched in the background, as mentioned in the quoted text above, the CoreDataManager's performInitialSetup would have been called in the didFinishLaunching method, so no need to re-perform the initial setup.
	 */

	CoreDataManager *manager = [CoreDataManager sharedManager];
	NSManagedObjectContext *context = manager.backgroundContext;

	NSFetchRequest *request = [MOItem fetchRequest];
	NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:itemId];
	NSPredicate *predicate = [NSPredicate predicateWithFormat:@"uuid == %@", uuid];
	[request setPredicate:predicate];

	NSLog(@"marking task with id %@ as complete ... ", itemId);
	[context performBlockAndWait:^{
		NSError *error = nil;
		NSArray* items = [context executeFetchRequest:request error:&error];
		if(!error) {
			MOItem *item = items.firstObject; //there is only one MOItem with the unique identifier specified using the predicate
			if(item) {
				item.completed = YES;
				NSError *saveError = nil;
				BOOL saved = [context save:&saveError];
				if(!saved) {
					[context rollback];
					NSLog(@"saveError = %@", saveError.localizedDescription);
				}
			}
		}
	}];
}


@end
