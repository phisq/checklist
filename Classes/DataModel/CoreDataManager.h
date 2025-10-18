
//
//  DataManager.h
//  Aquarium Logs
//
//  Created by olive on 09/10/15.
//  Copyright (c) 2015 Parabolic Apps. All rights reserved.
//

#import <Foundation/Foundation.h>

@class NSManagedObjectContext, NSPersistentContainer;

@interface CoreDataManager:NSObject

/**
 If the initial setup fails, the related error is provided by this property.
 */
@property (readonly) NSError *initialSetupError;

+ (CoreDataManager*)sharedManager;

- (BOOL)performInitialSetup;

- (NSManagedObjectContext*)viewContext;
- (NSManagedObjectContext*)backgroundContext;
- (void)performBackgroundTask:(void(^)(NSManagedObjectContext*))block;

- (NSString*)entityNameForClass:(Class)aClass;
- (id)insertManagedObjectOfClass:(Class)aClass inContext:(NSManagedObjectContext*)context;

@end
