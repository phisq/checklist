//
//  DataStoreController.m
//  QuickChecklist
//
//  Created by olive on 30/06/18.
//

#import "DataStoreController.h"
#import "DataModelImports.h"

@interface DataStoreController()

@property (nonatomic, strong) NSManagedObjectContext *context;

@end

//-----------------------------------------------
@implementation DataStoreController

#pragma mark - Instantiation

+(instancetype)dataStoreControllerWithManagedObjectContext:(NSManagedObjectContext*)context {
	return [[self alloc] initWithManagedObjectContext:context];
}


- (instancetype)initWithManagedObjectContext:(NSManagedObjectContext*)context {
	self = [super init];
	if (self) {
		self.context = context;
	}
	return self;
}


#pragma mark - Public Methods

- (void)fetchAllLists:(void(^)(NSArray<MOList*> *lists, NSError* error))completion {
	NSFetchRequest *request = [NSFetchRequest fetchRequestWithEntityName:[MOList entityName]];
	NSSortDescriptor *sortOrdering = [NSSortDescriptor sortDescriptorWithKey:@"orderIndex" ascending:NO];
	[request setSortDescriptors:@[sortOrdering]];

	[self.context performBlock:^{
		NSError *fetchError = nil;
		NSError *saveError = nil;
		NSArray *fetchedLists = [self.context executeFetchRequest:request error:&fetchError];
		if(!fetchError) {
			if(fetchedLists.count > 1) {
				//Reassign order indexes to lists. This is because lists added via Sirikit does not follow incremental order. They all set the order index to a predefined huge value (so that all new lists appear at the top of list)
				NSUInteger i = fetchedLists.count-1;
				for(MOList *list in fetchedLists) {
					if(list.orderIndex != i) {
						list.orderIndex = i;
						list.modifiedLocally = YES;
						list.timestamp = [NSDate date];
					}
					i--;
				}
				BOOL saved = [self.context save:&saveError];
				if(saved) {
					dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
						completion(fetchedLists, nil);
					});
					return;
				} else {
					[self.context rollback];
					dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
						completion(nil, saveError);
					});
					return;
				}
			} else {
				dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
					completion(fetchedLists, nil); //array with zero or one list
				});
				return;
			}
		} else {
			dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
				completion(nil, fetchError);
			});
			return;
		}
	}];
}


- (void)createListWithName:(NSString*)name iconIndex:(NSUInteger)iconIndex orderIndex:(NSInteger)orderIndex
				completion:(void(^)(MOList* list, NSError *error))completion {
	[self.context performBlock:^{
		MOList *list = [MOList insertEntityWithName:name iconIndex:iconIndex orderIndex:orderIndex context:self.context];
		list.addedLocally = YES;
		list.timestamp = [NSDate date];

		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved?list:nil, error);
		});
	}];
}


- (void)updateList:(MOList*)list withName:(NSString*)name iconIndex:(NSUInteger)iconIndex
		completion:(void(^)(BOOL updated, NSError *error))completion {
	[self.context performBlock:^{
		//update list attributes
		list.name = name;
		list.iconIndex = iconIndex;
		list.modifiedLocally = YES;
		list.timestamp = [NSDate date];

		//save changes
		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (void)reorderLists:(NSArray<MOList*>*)lists fromIndex:(NSInteger)startIndex
		  completion:(void(^)(BOOL success, NSError *error))completion {
	[self.context performBlock:^{
		NSUInteger i = startIndex;
		for(MOList *list in lists) {
			if(list.orderIndex != i) {
				list.orderIndex = i;
				list.modifiedLocally = YES;
				list.timestamp = [NSDate date];
			}
			i--;
		}

		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (id)attributeValueForkey:(NSString*)key inManagedObject:(NSManagedObject*)managedObject {
	__block id value = nil;
	NSAssert(managedObject.managedObjectContext==self.context,
			 @"[<%@> <%@>]: The managed object must belong to the context of the data store controller (%@)",
			 NSStringFromClass([self class]), NSStringFromSelector(_cmd), NSStringFromClass([self class]));
	[self.context performBlockAndWait:^{
		value = [managedObject valueForKey:key];
	}];
	return value;
}


- (void)fetchItemsFromList:(MOList*)list compeltion:(void(^)(NSArray<MOItem*>*items, NSError*error))completion {
	[self.context performBlock:^{
		NSFetchRequest *request = [MOItem fetchRequest];
		NSSortDescriptor *sortOrdering = [NSSortDescriptor sortDescriptorWithKey:@"orderIndex" ascending:NO];
		[request setSortDescriptors:@[sortOrdering]];
		NSPredicate *predicate = [NSPredicate predicateWithFormat:@"listUUID == %@", list.uuid];
		[request setPredicate:predicate];

		NSError *fetchError = nil;
		NSArray *fetchedItems = [self.context executeFetchRequest:request error:&fetchError];

		if(fetchError) {
			NSLog(@"Error in fetching items in list: %@", list.name);
			dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
				completion(nil, fetchError);
			});
			return;
		} else {
			if(fetchedItems.count <= 1) {
				dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
					completion([NSArray arrayWithArray:fetchedItems], nil);
				});
				return;
			} else {
				NSMutableArray *pendingItems = [NSMutableArray array];
				NSMutableArray *completedItems = [NSMutableArray array];
				[fetchedItems enumerateObjectsUsingBlock:^(MOItem *item, NSUInteger idx, BOOL * stop) {
					if(item.completed) {
						[completedItems addObject:item];
					} else {
						[pendingItems addObject:item];
					}
				}];

				[pendingItems addObjectsFromArray:completedItems];
				NSUInteger i = pendingItems.count-1;
				for(MOItem *item in pendingItems) {
					if(item.orderIndex != i) {
						item.orderIndex = i;
						item.modifiedLocally = YES;
						item.timestamp = [NSDate date];
					}
					i--;
				}
				NSError *saveError = nil;
				BOOL saved = [self.context save:&saveError];
				dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
					if(saved) {
						completion([NSArray arrayWithArray:pendingItems], nil);
					} else {
						completion(nil, saveError);
					}
				});
				return;
			}
		}
	}];
}


- (void)removeSharedList:(MOList*)list completion:(void(^)(BOOL deleted, NSError* error))completion {
	[self.context performBlock:^{
		[self.context deleteObject:list];
		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (void)deleteList:(MOList*)list completion:(void(^)(BOOL deleted, NSError* error))completion {
	[self.context performBlock:^{
		[self.context deleteObject:list];
		[MODeletedRecord insertEntityWithAbstractItem:list timestamp:[NSDate date] context:self.context];
		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (void)deleteItem:(MOItem*)item completion:(void(^)(BOOL deleted, NSError* error))completion {
	[self.context performBlock:^{
		[self.context deleteObject:item];

		[MODeletedRecord insertEntityWithAbstractItem:item timestamp:[NSDate date] context:self.context];
		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (void)reorderItems:(NSArray<MOItem*>*)items fromIndex:(NSInteger)startIndex completion:(void(^)(BOOL success, NSError *error))completion {
	[self.context performBlock:^{
		NSUInteger i = startIndex;
		for(MOItem *item in items) {
			if(item.orderIndex != i) {
				item.orderIndex = i;
				item.modifiedLocally = YES;
				item.timestamp = [NSDate date];
			}
			i--;
		}

		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (void)toggleCompletionStatusForItem:(MOItem*)item completion:(void(^)(BOOL success, NSError* error))completion {
	[self.context performBlock:^{
		item.completed = !item.completed;
		item.modifiedLocally = YES;
		item.timestamp = [NSDate date];

		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (void)createItemWithName:(NSString*)name reminderDate:(NSDate*)date orderIndex:(NSInteger)index inList:(MOList*)list
				completion:(void(^)(MOItem* item, NSUUID *itemUUID, NSError* error))completion {
	[self.context performBlock:^{
		MOItem *item = [MOItem insertEntityWithName:name orderIndex:index reminder:date listObjectID:list.objectID context:self.context];
		item.addedLocally = YES;
		item.timestamp = [NSDate date];

		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		NSUUID *itemUUID = item.uuid;
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			if(saved) {
				completion(item, itemUUID, nil);
			} else {
				completion(nil, nil, error);
			}
		});
		
	}];
}


- (void)updateItem:(MOItem*)item withName:(NSString*)name reminderDate:(NSDate*)date
	   completion:(void(^)(BOOL updated, NSError* error))completion {
	[self.context performBlock:^{
		item.name = name;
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
		item.modifiedLocally = YES;
		item.timestamp = [NSDate date];

		//save changes
		NSError *error = nil;
		BOOL saved = [self.context save:&error];
		if(!saved) {
			[self.context rollback];
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion(saved, error);
		});
	}];
}


- (void)refreshContext:(void(^)(void))completion {
	[self.context performBlock:^{
		[self.context refreshAllObjects];
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			completion();
		});
	}];
}


@end
