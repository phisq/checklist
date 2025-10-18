//
//  CoreDataUtil.h
//  Aquarium Logs
//
//  Created by olive on 30/08/16.
//  Copyright © 2016 Parabolic Apps. All rights reserved.
//

#import <Foundation/Foundation.h>

@class NSManagedObjectContext, UIViewController;

@interface CoreDataUtil:NSObject

+ (void)saveManagedObjectContext:(NSManagedObjectContext*)context;
+ (void)saveManagedObjectContextAndWait:(NSManagedObjectContext*)context;
+ (void)showContextSaveError:(NSError*)error inViewController:(UIViewController*)viewController;
+ (void)showContextSaveError:(NSError*)error;

@end

