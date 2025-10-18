//
//  DataManager.m
//  Aquarium Logs
//
//  Created by olive on 09/10/15.
//  Copyright (c) 2015 Parabolic Apps. All rights reserved.
//

#import "CoreDataManager.h"
#import <CoreData/CoreData.h>
#import "NSManagedObject+EntityName.h"
#import "MOList+CoreDataProperties.h"

NSString *kAppGroupId = @"group.com.kabeera.checklist";
NSString *kPersistentStorageFileName = @"checklist.sqlite";
NSString *kPersistentContainerName = @"checklist";

@interface CoreDataManager()

@property (nonatomic, strong) NSPersistentContainer *persistentContainer;
@property (nonatomic, strong) NSError *initialSetupError;

@end

//-------------------------------------------------------------------
@implementation CoreDataManager

+ (CoreDataManager*)sharedManager {
	static CoreDataManager* manager = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		manager = [[CoreDataManager alloc] init];
	});
	return manager;
}


#pragma mark - Initial Setup
- (BOOL)performInitialSetup {
	static BOOL success = NO;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		success = [self _initialSetup];
	});
	return success;
}


- (NSString*)entityNameForClass:(Class)aClass {
	if([aClass respondsToSelector:@selector(entityName)]) {
		return [aClass entityName];
	}
	return nil;
}


#pragma mark - MOContext Instances
- (NSManagedObjectContext*)viewContext {
	return self.persistentContainer.viewContext;
}


- (NSManagedObjectContext*)backgroundContext {
	return [self.persistentContainer newBackgroundContext];
}


- (void)performBackgroundTask:(void(^)(NSManagedObjectContext*))block {
	[self.persistentContainer performBackgroundTask:block];
}


#pragma mark - MOContext Actions
- (id)insertManagedObjectOfClass:(Class)aClass inContext:(NSManagedObjectContext*)context {
	NSString *entityName = [self entityNameForClass:aClass];
	if(entityName) {
		return [NSEntityDescription insertNewObjectForEntityForName:entityName inManagedObjectContext:context];
	}
	return nil;
}


- (NSArray*)fetchEntitiesForClass:(Class)aClass withPredicate:(NSPredicate*)predicate inManagedObjectContext:(NSManagedObjectContext*)managedObjectContext {
	NSError* error = nil;
	NSFetchRequest* fetchRequest = [[NSFetchRequest alloc] init];
	NSEntityDescription* entityDescription =
	[NSEntityDescription entityForName:[self entityNameForClass:aClass]
				inManagedObjectContext:managedObjectContext];
	[fetchRequest setEntity:entityDescription];
	[fetchRequest setPredicate:predicate];

	NSArray* items = [managedObjectContext executeFetchRequest:fetchRequest error:&error];
	if(error) {
		NSLog(@"Error in executeFetchRequest: %@", [error localizedDescription]);
		return nil;
	}

	return items;
}


#pragma mark - Initial Setup
- (BOOL)_initialSetup {
	//https://cocoacasts.com/building-the-perfect-core-data-stack-with-nspersistentcontainer/
	NSURL *containerURL = [[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:kAppGroupId];
	NSURL *storageURL = [containerURL URLByAppendingPathComponent:kPersistentStorageFileName];
	
	NSPersistentStoreDescription *description = [NSPersistentStoreDescription
												 persistentStoreDescriptionWithURL:storageURL];
	description.shouldInferMappingModelAutomatically = YES;
	description.shouldMigrateStoreAutomatically = YES;
	description.shouldAddStoreAsynchronously = NO;
	
	NSPersistentContainer *container = [NSPersistentContainer persistentContainerWithName:kPersistentContainerName];
	[container setPersistentStoreDescriptions:@[description]];
	__block CoreDataManager *tempSelf = self;
	/* The shouldAddStoreAsynchronously defaults to NO, and thus, the completion block of method "loadPersistentStoresWithCompletionHandler" is executed synchronously.
	 However, if the shouldAddStoreAsynchronously is set to YES, the method returns and execution continues with the successive statements, and the compeltion block is called asynchronously.
	 The same has been tested using NSLog statements.
	 Reference Link to the same issue in SO:
	 https://stackoverflow.com/questions/45398230/does-the-completionhandler-of-loadpersistentstores-of-nspersistentcontainer-run
	 */
	__block BOOL success = NO;
	[container loadPersistentStoresWithCompletionHandler:^(NSPersistentStoreDescription * _Nonnull storeDescription, NSError * _Nullable error) {
		if(error) {
			tempSelf.initialSetupError = error;
		}
		success = (error == nil);
	}];
	if(success) {
		self.persistentContainer = container;
	}
	return success;
}

@end
