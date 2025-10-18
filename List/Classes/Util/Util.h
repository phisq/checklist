//
//  Utility.h
//  Quick List
//
//  Created by olive on 24/06/18.
//

#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString * MainStoryboard;
@class UIViewController;

@interface Util : NSObject

+ (void)showAlertWithTitle:(NSString*)title message:(NSString*)message cancelButtonTitle:(NSString*)cancelTitle inViewController:(UIViewController*)viewController;
+(id)objectForKeyInSharedUserDefaults:(NSString*)key;
+(void)setObject:(id)obj forKeyInSharedUserDefaults:(NSString*)key;

@end
