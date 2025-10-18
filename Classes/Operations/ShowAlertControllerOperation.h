//
//  ShowAlertControllerOperation.h
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "ConcurrentOperation.h"

@interface ShowAlertControllerOperation : ConcurrentOperation

- (instancetype)initWithTitle:(NSString*)title message:(NSString*)message
					  context:(UIViewController* _Nonnull)viewController;
- (void)addActionWithTitle:(NSString *)title style:(UIAlertActionStyle)style
				   handler:(void (^)(ShowAlertControllerOperation *operation))handler;

@end
