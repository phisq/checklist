//
//  Utility.m
//  Quick List
//
//  Created by olive on 24/06/18.
//

#import "Util.h"
#import <UIKit/UIKit.h>

NSString *MainStoryboard = @"Main";
NSString *AppGroupIdentifier = @"group.com.kabeera.checklist";
NSString *ItemUniqueIdKey = @"ItemUniqueIdKey";

static NSUserDefaults *sharedUserDefaults = nil;

@implementation Util

+ (void)initialize {
	if (self == [Util class]) {
		sharedUserDefaults = [[NSUserDefaults alloc] initWithSuiteName:AppGroupIdentifier];
	}
}


+ (void)showAlertWithTitle:(NSString*)title message:(NSString*)message cancelButtonTitle:(NSString*)cancelTitle inViewController:(UIViewController*)viewController {
	dispatch_async(dispatch_get_main_queue(), ^{
		UIAlertController *alertController = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
		UIAlertAction *cancel = [UIAlertAction actionWithTitle:cancelTitle style:UIAlertActionStyleCancel handler:nil];
		[alertController addAction:cancel];
		[viewController presentViewController:alertController animated:YES completion:nil];
	});
}


+(id)objectForKeyInSharedUserDefaults:(NSString*)key {
	return [sharedUserDefaults objectForKey:key];
}


+(void)setObject:(id)obj forKeyInSharedUserDefaults:(NSString*)key {
	[sharedUserDefaults setObject:obj forKey:key];
	//[sharedUserDefaults synchronize]; //Apple Doc: Waits for any pending asynchronous updates to the defaults database and returns; this method is unnecessary and shouldn't be used.
}


@end
