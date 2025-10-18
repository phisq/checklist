//
//  ListCell.m
//  iOSApps
//
//  Created by olive on 1/9/12.
//  Copyright (c) 2012 __MyCompanyName__. All rights reserved.
//

#import "ListCell.h"
#import "DataModelImports.h"

//---------------------------------------------------------

@interface ListCell() {
	BOOL isEditingTableView;
}

@property (nonatomic, strong) IBOutlet UILabel *folderNameLabel;
@property (nonatomic, strong) IBOutlet UILabel *pendingItemsLabel;
@property (strong, nonatomic) IBOutlet UIImageView *iconView;

@end
//---------------------------------------------------------

@implementation ListCell

- (void)awakeFromNib {
	[super awakeFromNib];
	[self setBackgroundColor:[UIColor clearColor]];
	[self.contentView setBackgroundColor:[UIColor clearColor]];
}


- (void)showList:(MOList*)list {
	/* Accessing NSManagedObject instance's properties outside its context (that is without using one of the performBlock: methods).
	 https://stackoverflow.com/questions/16641647/can-you-use-an-nsmanagedobject-outside-of-its-contexts-performblock
	 */
	__block NSString *pendingItemsText = @"";
	__block NSString *name = nil;
	__block NSUInteger iconIndex = 0;

	[list.managedObjectContext performBlockAndWait:^{
		name = list.name;
		iconIndex = list.iconIndex;

//		NSUInteger numItemsPending = list.items.count-list.numberOfCompletedTasks;
//		if(numItemsPending > 0) {
//			if(numItemsPending == 1) {
//				pendingItemsText = NSLocalizedString(@"REMAINING_TASK_COUNT_ONE_ITEM_PENDING", @"Message displayed when only one incomplete item remaining in the list");
//			} else {
//				pendingItemsText = [NSString stringWithFormat: @"%lu %@", (unsigned long)numItemsPending, NSLocalizedString(@"TEXT_ITEMS_PENDING", @"Items pending")];
//			}
//		} else if(list.items.count > 0) {
//			//if there is atleast one item & no item pending
//			pendingItemsText = NSLocalizedString(@"ALL_ITEMS_COMPLETED", @"Items count displayed in list cell when all items within the list are completed");
//		}
	}];

	[self.pendingItemsLabel setText:pendingItemsText];
	[self.folderNameLabel setText:name];
	NSString *imageName = [NSString stringWithFormat:@"%lu.png", (unsigned long)iconIndex];
	[self.iconView setImage:[UIImage imageNamed:imageName]];
	[self setAccessoryType: UITableViewCellAccessoryDisclosureIndicator];
}


- (void)setEditingMode:(BOOL)editing {
	isEditingTableView = editing;
}

@end
