//
//  ListCell.h
//  iOSApps
//
//  Created by olive on 1/9/12.
//  Copyright (c) 2012 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class MOList;

@interface ListCell : UITableViewCell

- (void)showList:(MOList*)list;
- (void)setEditingMode:(BOOL) isEditing;

@end
