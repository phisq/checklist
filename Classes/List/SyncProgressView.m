//
//  SyncProgressView.m
//  Easy List
//
//  Created by olive on 10/07/18.
//

#import "SyncProgressView.h"

@interface SyncProgressView()

@property (nonatomic, weak) IBOutlet UILabel *messageLabel;
@property (nonatomic, weak) IBOutlet UIActivityIndicatorView *activityIndicator;

@end
//---------------------------------------------------------------

@implementation SyncProgressView

- (void)setMessageColor:(UIColor*)color {
	[self.messageLabel setTextColor:color];
}


- (void)showMessage:(NSString*)message {
	[self.messageLabel setText:message];
}


- (void)showActivityIndicator:(BOOL)flag {
	if(flag) {
		[self.activityIndicator startAnimating];
	} else {
		[self.activityIndicator stopAnimating];
	}
}


@end
