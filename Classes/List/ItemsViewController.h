//
//  ItemsViewController.h
//  MyBookmarks
//
//  Created by olive on 2/2/11.
//  Copyright 2011 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class DataStoreController, MOList;

@interface ItemsViewController : UIViewController

- (void)setList:(MOList*)list dataStoreController:(DataStoreController*)controller;

@end
