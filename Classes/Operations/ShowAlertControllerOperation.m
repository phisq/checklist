//
//  ShowAlertControllerOperation.m
//  Easy List
//
//  Created by olive on 03/07/18.
//

#import "ShowAlertControllerOperation.h"

@interface ShowAlertControllerOperation()

@property (nonatomic, strong) UIAlertController *alertController;
@property (nonatomic, strong) UIViewController *viewController;
@property (nonatomic, strong) NSMutableArray<UIAlertAction*> *actions;

@end

//---------------------------------------------

@implementation ShowAlertControllerOperation

- (instancetype)initWithTitle:(NSString*)title message:(NSString*)message
					  context:(UIViewController* _Nonnull)viewController {
	self = [super init];
	if (self) {
		self.alertController = [UIAlertController alertControllerWithTitle:title message:message
															preferredStyle:UIAlertControllerStyleAlert];
		self.viewController = viewController;
	}
	return self;
}


- (void)addActionWithTitle:(NSString *)title style:(UIAlertActionStyle)style
				   handler:(void (^)(ShowAlertControllerOperation *operation))handler {
	__weak ShowAlertControllerOperation *weakSelf = self;
	UIAlertAction *action = [UIAlertAction actionWithTitle:title style:style handler:^(UIAlertAction * _Nonnull action) {
		if(handler) {
			handler(weakSelf);
		}
		[weakSelf finishOperation];
	}];
	[self.alertController addAction:action];
}


- (void)main {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self.viewController presentViewController:self.alertController animated:YES completion:nil];
	});
}


- (void)cancel {
	dispatch_async(dispatch_get_main_queue(), ^{
		if(self.alertController.isBeingPresented) {
			[self.viewController dismissViewControllerAnimated:self.alertController completion:nil];
		}
	});
	[super cancel];
}


@end
