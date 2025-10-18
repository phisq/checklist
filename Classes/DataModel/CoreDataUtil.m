//
//  CoreDataUtil.m
//  Aquarium Logs
//
//  Created by olive on 30/08/16.
//  Copyright © 2016 Parabolic Apps. All rights reserved.
//

#import "CoreDataUtil.h"
#import <CoreData/CoreData.h>
#import "ErrorUtil.h"
#import <UIKit/UIKit.h>


@implementation CoreDataUtil

+ (void)saveManagedObjectContext:(NSManagedObjectContext*)context {
	[context performBlock:^(){
		NSError *error = nil;
		BOOL saved = [context save:&error];
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			if(!saved) {
				[self showContextSaveError:error];
			}
		});
	}];
}


+ (void)saveManagedObjectContextAndWait:(NSManagedObjectContext*)context {
	__block NSError *error = nil;
	__block BOOL saved = NO;
	[context performBlockAndWait:^(){
		saved = [context save:&error];
	}];
	if(!saved) {
		[self showContextSaveError:error];
	}
}


+ (void)showContextSaveError:(NSError*)error inViewController:(UIViewController*)viewController {
	/* There user-provided data validation failures are handled by the respective view controllers. So, unless there is a programming error, there shouldn't be any save operation failure. If such an error occurs in the released app, this error alert gets displayed, so that the error details can be reported by the user.
	 Read this: http://matthewmorey.com/nsmanagedobjectcontext-save-error/
	 */

	NSString *title = [NSString stringWithFormat:@"Error Code:%d", PEManagedObjectContextFailedToSave];
	NSString *message = error.localizedDescription?error.localizedDescription:
	[ErrorUtil messageForErrorCode:PEManagedObjectContextFailedToSave];

	dispatch_async(dispatch_get_main_queue(), ^{
		UIAlertController *alert = [UIAlertController
									alertControllerWithTitle:title message:message
									preferredStyle:UIAlertControllerStyleAlert];
		UIAlertAction *dismiss = [UIAlertAction actionWithTitle:@"Dismiss"
														  style:UIAlertActionStyleCancel handler:nil];
		[alert addAction:dismiss];
		[viewController presentViewController:alert animated:YES completion:nil];
	});
}


+ (void)showContextSaveError:(NSError*)error {
	UIViewController *viewController = [UIApplication sharedApplication].keyWindow.rootViewController;
	if(viewController.presentedViewController) {
		viewController = viewController.presentedViewController;
	}
	[self showContextSaveError:error inViewController:viewController];
}


@end

