//
//  ItemsListViewController.h
//  MyBookmarks
//
//  Created by olive on 2/2/11.
//  Copyright 2011 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class DataStoreController, SyncController;

@interface ListViewController : UIViewController

@property (nonatomic, strong) SyncController *syncController;

- (void)setDataStoreController:(DataStoreController*)controller;

@end
