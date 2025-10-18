//
//  SyncProgressView.h
//  Easy List
//
//  Created by olive on 10/07/18.
//

#import <UIKit/UIKit.h>

@interface SyncProgressView : UIView

- (void)showMessage:(NSString*)message;
- (void)showActivityIndicator:(BOOL)flag;

@end
