
#import "ItemsViewController.h"
#import "ItemCell.h"
#import "QCItemEditingCell.h"
#import "ThemeManager.h"
#import "Util.h"
#import "QCListAction.h"
#import <UserNotifications/UserNotifications.h>
#import "UserNotificationsManager.h"
#import "DataModelImports.h"
#import "NSDate+Util.h"
#import "Constants.h"
#import "DataStoreController.h"
#import "SyncProgressView.h"
#import "SyncController.h"
#import "ShareController.h"
#import <CloudKit/CloudKit.h>

NSString *ReuseIdItemEditingCell = @"ReuseIdItemEditingCell";
NSString *ReuseIdItemCell = @"ReuseIdItemCell";

@interface ItemsViewController () <UITableViewDelegate, UITableViewDataSource, QCItemEditingCellDelegate> {
}

@property BOOL canEditItems;
@property (nonatomic, strong) NSMutableArray *items;
@property (nonatomic, strong) DataStoreController *dataStoreController;
@property (nonatomic, strong) MOList *list;
@property QCListAction *listAction;
@property (strong, nonatomic) IBOutlet UIBarButtonItem *flexibleSpaceItem;
@property (strong, nonatomic) IBOutlet UIBarButtonItem *addTaskItem;
@property BOOL refreshTheme;
@property (nonatomic, strong) IBOutlet UIBarButtonItem *shareItem;
@property (nonatomic, strong) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *syncViewHeightCOnstraint;
@property (weak, nonatomic) IBOutlet SyncProgressView *syncProgressView;

@end
//-------------------------------------------------

@implementation ItemsViewController

#pragma mark - View Management
- (void)viewDidLoad {
	[super viewDidLoad];

	//color settings
	[self.navigationController.navigationBar setTintColor:[UIColor blackColor]];	//color of navigation item

	//back navigation item
	NSString *backItemTitle = NSLocalizedString(@"TITLE_NAVBAR_BACK_BUTTON", @"Title of back button on navigation bar");
	UIBarButtonItem *customBackButton = [[UIBarButtonItem alloc] initWithTitle:backItemTitle style:UIBarButtonItemStyleDone target:nil action:nil];
	[self.navigationItem setBackBarButtonItem:customBackButton];

	//register for color change notification
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ThemeDidChangeColorNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ListViewPreferencesDidChangeNotification object:nil];
	self.refreshTheme = YES;
	[self showSyncProgressView:NO];
}


- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncWillStartNotification:)
												 name:SyncWillStartNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncErrorNotification:)
												 name:SyncErrorOccurredNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncDidFailNotification:)
												 name:SyncDidFailNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncDidCompleteNotification:)
												 name:SyncDidCompleteNotification object:nil];
	[self setToolbarItems:@[self.flexibleSpaceItem, self.addTaskItem, self.flexibleSpaceItem]];
	[self.navigationController setToolbarHidden:self.canEditItems?NO:YES];
	[self.tableView setAllowsSelection:self.canEditItems];
	[self.tableView setAllowsSelectionDuringEditing:self.canEditItems];

	if(self.refreshTheme) {
		[self applyTheme];
		self.refreshTheme = NO;
	}

	if(self.dataStoreController) {
		[self fetchItems];
	}
}


- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncWillStartNotification object:nil];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncDidCompleteNotification object:nil];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncDidFailNotification object:nil];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncErrorOccurredNotification object:nil];
}


#pragma mark - Public Methods
- (void)setList:(MOList*)list dataStoreController:(DataStoreController*)controller {
	self.list = list;
	self.dataStoreController = controller;
	if(self.list.shared) {
		if(self.list.sharePermission == CKShareParticipantPermissionReadWrite) {
			self.navigationItem.rightBarButtonItems = @[self.editButtonItem];
			self.canEditItems = YES;
		} else {
			self.canEditItems = NO;
		}
	} else {
		self.navigationItem.rightBarButtonItems = @[self.editButtonItem, self.shareItem];
		self.canEditItems = YES;
	}

	if(self.viewLoaded) {
		if(self.view.window) {
			[self fetchItems];
		}
	}
}


#pragma mark - Fetch Items

- (void)fetchItems {
	[self.dataStoreController fetchItemsFromList:self.list compeltion:^(NSArray<MOItem *> *items, NSError *error) {
		if(error) {
			NSLog(@"Error while fetching items in list: %@", self.title);
			dispatch_async(dispatch_get_main_queue(), ^{
				UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"Failed to fetch items!" message:error.localizedDescription preferredStyle:UIAlertControllerStyleAlert];
				UIAlertAction *cancel = [UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:^(UIAlertAction * _Nonnull action) {
					[self.navigationController popViewControllerAnimated:YES];
				}];
				[alertController addAction:cancel];
				[self presentViewController:alertController animated:YES completion:nil];
			});
		} else {
			self.items = [NSMutableArray arrayWithArray:items];
			dispatch_async(dispatch_get_main_queue(), ^{
				if(self.items.count>0) {
//					self.navigationItem.rightBarButtonItem = self.editButtonItem;
					[self.editButtonItem setEnabled:YES];
				}
				[self.tableView reloadData];
			});
		}
	}];
}


#pragma mark - UITableViewDataSource
// Customize the number of sections in the table view.
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}


// Customize the number of rows in the table view.
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if([self.listAction isInsertItemAction]) {
		return self.items.count+1;
	}
	return self.items.count;
}


// Customize the appearance of table view cells.
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if([self.listAction isInsertItemAction] && (indexPath.row == self.listAction.row)) {
		QCItemEditingCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdItemEditingCell forIndexPath:indexPath];
		[cell resetCell];
		return cell;
	}

	NSUInteger rowOffset = 0;
	if([self.listAction isInsertItemAction]) {
		if(indexPath.row > self.listAction.row) {
			rowOffset = 1;
		}
	}
	NSInteger row = indexPath.row-rowOffset;

	MOItem *item = self.items[row];
	//item
	if([self.listAction isEditItemAction] && (indexPath.row == [self.listAction row])) {
		QCItemEditingCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdItemEditingCell];
		[cell showItem:item];
		return cell;
	} else {
		ItemCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdItemCell];
		[cell showItem:item];
		return cell;
	}
}


// Override to support conditional editing of the table view.
- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
	return self.tableView.isEditing;
}


- (BOOL)tableView:(UITableView *)tableView shouldIndentWhileEditingRowAtIndexPath:(NSIndexPath *)indexPath {
	return (indexPath.row != [self.listAction row]);
}


- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)indexPath {
	return (tableView.editing&&![self.listAction isEditItemAction])?UITableViewCellEditingStyleDelete:UITableViewCellEditingStyleNone;
}


- (NSString *)tableView:(UITableView *)tableView titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath {
	return NSLocalizedString(@"BUTTON_DELETE_ITEM", @"Title of button to delete an item in table view");
}


// Override to support editing the table view.
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (editingStyle == UITableViewCellEditingStyleDelete) {
		// Delete the row from the data source.
		MOItem *itemToDelete = self.items[indexPath.row];
		[self.dataStoreController deleteItem:itemToDelete completion:^(BOOL deleted, NSError *error) {
			dispatch_async(dispatch_get_main_queue(), ^{
				if(deleted) {
					[self.items removeObject:itemToDelete];
					[tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
					if(self.items.count == 0) {
						[self setEditing:NO animated:YES];
						//self.navigationItem.rightBarButtonItem = nil;
						self.editButtonItem.enabled = NO;
					}
				} else {
					[Util showAlertWithTitle:@"Failed to delete item." message:error.localizedDescription
						   cancelButtonTitle:@"Cancel" inViewController:self];
				}
			});
		}];
	}
}


#pragma mark - UITableViewDelegate
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	if([self.listAction isInsertItemAction]&&(indexPath.row == self.listAction.row)) {
		QCItemEditingCell *inputCell = (QCItemEditingCell *)cell;
		[inputCell setDelegate:self];
		[inputCell.textField becomeFirstResponder];
	} else if([self.listAction isEditItemAction]&&(indexPath.row == self.listAction.row)) {
		QCItemEditingCell *inputCell = (QCItemEditingCell *)cell;
		[inputCell setDelegate:self];
		[inputCell.textField becomeFirstResponder];
	}
}


- (NSIndexPath *)tableView:(UITableView *)tableView targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)sourceIndexPath toProposedIndexPath:(NSIndexPath *)proposedDestinationIndexPath {
	MOItem *itemAtSource = self.items[sourceIndexPath.row];
	MOItem *itemAtDestination = self.items[proposedDestinationIndexPath.row];
	return (itemAtSource.completed?
			(itemAtDestination.completed?proposedDestinationIndexPath:sourceIndexPath) :
			(itemAtDestination.completed?sourceIndexPath:proposedDestinationIndexPath));
}


// Override to support rearranging the table view.
- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)fromIndexPath toIndexPath:(NSIndexPath *)toIndexPath {
	MOItem *itemToMove = self.items[fromIndexPath.row];
	[self.items removeObject:itemToMove];
	[self.items insertObject:itemToMove atIndex:toIndexPath.row];
	[self.dataStoreController reorderItems:self.items fromIndex:self.items.count-1 completion:^(BOOL success, NSError *error) {
		if(!success) {
			MOItem *itemToRestore = self.items[toIndexPath.row];
			[self.items removeObject:itemToRestore];
			[self.items insertObject:itemToRestore atIndex:fromIndexPath.row];

			dispatch_async(dispatch_get_main_queue(), ^{
				[Util showAlertWithTitle:@"Failed to rearrange lists." message:error.localizedDescription
					   cancelButtonTitle:@"Cancel" inViewController:self];
				[self.tableView reloadData];
			});
		}
	}];
}


// Override to support conditional rearranging of the table view.
- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)indexPath {
	return self.editing&&![self.listAction isEditItemAction];
}


#pragma mark - UITableViewDelegate
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[self.tableView deselectRowAtIndexPath:indexPath animated:YES];

	if(tableView.isEditing) {
		self.listAction = [QCListAction editItemActionAtIndexPath:indexPath];
		[self editManagedObject];
		return;
	} else {
		//toggle status and move the checked item to the end
		MOItem *item = self.items[indexPath.row];
		[self.dataStoreController toggleCompletionStatusForItem:item completion:^(BOOL success, NSError *error) {
			if(success) {
				dispatch_async(dispatch_get_main_queue(), ^{
					[self _repositionToggledItem:item atIndexPath:indexPath];
				});
			} else {
				[Util showAlertWithTitle:@"Failed to update item status." message:error.localizedDescription cancelButtonTitle:@"Cancel" inViewController:self];
			}
		}];
	}
}


- (void)_repositionToggledItem:(MOItem*)item atIndexPath:(NSIndexPath*)indexPath {
	[self.items removeObject:item];
	__block NSUInteger destinationIndex = 0;
	[item.managedObjectContext performBlockAndWait:^{
		for(MOItem *item in self.items) {
			if(item.completed) {
				break;
			}
			destinationIndex++;
		}
	}];

	[self.items insertObject:item atIndex:destinationIndex];

	[self.dataStoreController reorderItems:self.items fromIndex:self.items.count-1 completion:^(BOOL success, NSError *error) {
		if(success) {
			dispatch_async(dispatch_get_main_queue(), ^{
				NSIndexPath *destinationIndexPath = [NSIndexPath indexPathForRow:destinationIndex inSection:0];
				if(destinationIndex != indexPath.row) {
					[self.tableView moveRowAtIndexPath:indexPath toIndexPath:destinationIndexPath];
				}
				[self.tableView reloadRowsAtIndexPaths:@[destinationIndexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
			});
		} else {
			dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
				[self fetchItems];
			});
		}
	}];
}


- (void)disableTableViewInteraction:(BOOL)disable {
	[self.tableView setUserInteractionEnabled:!disable];

	for(UIBarButtonItem *item in self.navigationItem.rightBarButtonItems) {
		[item setEnabled:!disable];
	}
	[self.navigationItem.leftBarButtonItem setEnabled:(!disable&&!self.editing)];
}


- (IBAction)handleInsertItemAction:(id)sender {
	[self setActionMode:YES];
	[self observeKeyboardNotifications:YES];
	NSIndexPath *indexPath = [NSIndexPath indexPathForRow:0 inSection:0];
	self.listAction = [QCListAction insertItemActionAtIndexPath:indexPath];
	[self.tableView insertRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
	if([self.tableView numberOfRowsInSection:0] > 0) {
		//scroll to the inserted row so that it becomes visible, and only when it is visible, the "tabelView:cellForRowAtIndexPath:" gets called for the inserted row. Only when the inserted cell is displayed (tableView:willDisplayCell: delegate method), the text field of the cell in the inserted row becomes first responder, and the keyboard-did-show notificaion gets triggerred
		[self.tableView scrollToRowAtIndexPath:indexPath atScrollPosition:UITableViewScrollPositionTop animated:NO];
	}
}


#pragma mark - Overridden
- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
	if(editing&&(self.items.count == 0)) {
		//why edit (means delete or sort) when no elements in table view
		return;
	}

	[self.tableView setEditing:editing animated:animated];

//	if(editing) {
//		NSString *message = NSLocalizedString(@"HELP_MESSAGE_ABOUT_RENAMING_ITEM_OR_LIST", @"Help message about renaming list/item");
//		UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"" message:message preferredStyle:UIAlertControllerStyleAlert];
//		UIAlertAction *dismiss = [UIAlertAction actionWithTitle:NSLocalizedString(@"DISMISS_ALERT", @"Dismiss Alert") style:UIAlertActionStyleCancel handler:nil];
//		[alertController addAction:dismiss];
//		dispatch_async(dispatch_get_main_queue(), ^{
//			[self presentViewController:alertController animated:YES completion:nil];
//		});
//	}

	[self.navigationController setToolbarHidden:self.canEditItems?editing:YES animated:YES];
	[self.navigationItem.leftBarButtonItem setEnabled:!editing];
	[self.navigationItem setHidesBackButton:editing animated:YES];

	[super setEditing:editing animated:animated];

	[self.tableView setAllowsSelectionDuringEditing:self.canEditItems?YES:NO];
	[self.tableView reloadData];
}


#pragma mark - Keyboard Notifications
- (void)handleKeyboardDidShowNotification:(NSNotification*)notification {
	NSDictionary* info = [notification userInfo];
	CGRect keyboardRect = [[info objectForKey:UIKeyboardFrameEndUserInfoKey] CGRectValue];
	[self.tableView setContentInset:UIEdgeInsetsMake(0, 0, keyboardRect.size.height, 0)];
	if(self.listAction) {
		NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
		[self.tableView scrollToRowAtIndexPath:indexPath atScrollPosition:UITableViewScrollPositionTop animated:NO];
	}
}


- (void)handleKeyboardWillHideNotification:(NSNotification*)notification {
	[self.tableView setContentInset:UIEdgeInsetsZero];
}


#pragma mark - DataSync Notifications
- (void)handleSyncWillStartNotification:(NSNotification*)notification {
	__weak ItemsViewController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf.navigationController setToolbarHidden:YES animated:YES];
		[weakSelf disableTableViewInteraction:YES];
		[weakSelf showSyncProgressView:YES];
	});
}


- (void)handleSyncDidCompleteNotification:(NSNotification*)notification {
	__weak ItemsViewController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf.syncProgressView showMessage:@"Completed Uploading changes"];
		[weakSelf showSyncProgressView:NO];
		[weakSelf.navigationController setToolbarHidden:weakSelf.canEditItems?NO:YES animated:YES];
		[weakSelf disableTableViewInteraction:NO];
	});

	[self.dataStoreController refreshContext:^{
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			[weakSelf fetchItems];
		});
	}];
}


- (void)handleSyncDidFailNotification:(NSNotification*)notification {
	__weak ItemsViewController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf.syncProgressView showMessage:@"Sync failed due to an error, will after some time."];
		[weakSelf showSyncProgressView:NO];
		[weakSelf.navigationController setToolbarHidden:NO animated:YES];
		[weakSelf disableTableViewInteraction:NO];
	});
	[self.dataStoreController refreshContext:^{
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			[weakSelf fetchItems];
		});
	}];
}


- (void)handleSyncErrorNotification:(NSNotification*)notification {
	NSError *error = notification.userInfo[SyncErrorKey];
	if(error) {
		__weak ItemsViewController *weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf.syncProgressView showMessage:error.localizedDescription];
		});
	}
}


#pragma mark - Theme Change Notification
- (void) themeChanged:(NSNotification*)notification {
	self.refreshTheme = YES;
	if(self.viewIfLoaded.window) {
		[self applyTheme];
		self.refreshTheme = NO;
	}
}


- (void)applyTheme {
	ThemeManager *themeManager = [ThemeManager sharedManager];
	[self.navigationController.navigationBar setBarTintColor:themeManager.themeColor];
	[self.navigationController.toolbar setBarTintColor:themeManager.themeColor];

	if(themeManager.showSeparatorLinesInList) {
		[self.tableView setSeparatorStyle:UITableViewCellSeparatorStyleSingleLine];
		[self.tableView setSeparatorColor:[UIColor.lightGrayColor colorWithAlphaComponent:0.5f]];
	} else {
		[self.tableView setSeparatorStyle:UITableViewCellSeparatorStyleNone];
	}
	if(themeManager.fillColor) {
		[self.tableView setBackgroundColor:[themeManager.themeColor colorWithAlphaComponent:0.1f]];
	} else {
		[self.tableView setBackgroundColor:[UIColor whiteColor]];
	}
	[self.syncProgressView setBackgroundColor:themeManager.themeColor];
	[self.tableView reloadData];
}


#pragma mark - QCItemEditingCellDelegate
- (void)itemEditingCellNeedsReload:(QCItemEditingCell*)cell {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self.tableView beginUpdates];
		[self.tableView endUpdates];
	});
}


- (void)itemEditingCellDidCancel:(QCItemEditingCell *)cell {
	if([self.listAction isEditItemAction]) {
		[self observeKeyboardNotifications:NO];
		NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
		self.listAction = nil; //reset listAction before reloading cell
		[self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
		[self setActionMode:NO];
	} else if([self.listAction isInsertItemAction]) {
		NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
		self.listAction = nil; //reset listAction before deleting cell
		[self.tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
		[self setActionMode:NO];
		[cell.textField resignFirstResponder];
	}
}


- (BOOL)itemEditingCell:(QCItemEditingCell *)cell canCreateItemWithName:(NSString *)name validtionMessage:(NSString *__autoreleasing *)message {
	BOOL valid = NO;
	if(name.length < FOLDER_NAME_MIN_LENGTH) {
		*message = [NSString stringWithFormat:@"Item name should be at least %d characters", FOLDER_NAME_MIN_LENGTH];
	} else if([name characterAtIndex:0] == ' ') {
		*message = @"Item name should not begin with a whitespace.";
	} else if([self isDuplicateName:name]) {
		*message = NSLocalizedString(@"ALERT_MSG_DUPLICATE_NAME", @"Message displayed when user enters a duplicate item name.");
	} else {
		valid = YES;
	}
	return valid;
}


- (void)itemEditingCell:(QCItemEditingCell*)cell didInputItemName:(NSString*)name withReminder:(NSDate *)date addNext:(BOOL)addNext {
	[self.dataStoreController createItemWithName:name reminderDate:date orderIndex:self.items.count inList:self.list completion:^(MOItem *item, NSUUID *itemUUID, NSError *error) {
		if(!error) {
			//schedule notification for reminder date
			if(date) {
				dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
					[[UserNotificationsManager sharedManager] addNotificationRequestWithIdentifier:itemUUID.UUIDString body:name date:date];
				});
			}
			//update local items array
			[self.items insertObject:item atIndex:0];
		}

		//update UI
		dispatch_async(dispatch_get_main_queue(), ^{
			if(!error) {
				//insert new row for the new item
				if(addNext) {
					NSIndexPath *indexPathForInsertedItem = [NSIndexPath indexPathForRow:self.listAction.row+1
																			   inSection:self.listAction.section];
					[self.tableView insertRowsAtIndexPaths:@[indexPathForInsertedItem] withRowAnimation:UITableViewRowAnimationNone];

					//clear editing cell
					NSIndexPath *indexPathForEditingItemCell = [NSIndexPath indexPathForRow:self.listAction.row
																				  inSection:self.listAction.section];
					QCItemEditingCell *cell = [self.tableView cellForRowAtIndexPath:indexPathForEditingItemCell];
					[cell resetCell];
				} else {
					NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row
																inSection:self.listAction.section];
					self.listAction = nil;
					[self setActionMode:NO];
					[self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
				}
				
				if(self.items.count == 1) {
					//display edit button if adding new item to an empty table view
//					self.navigationItem.rightBarButtonItem = self.editButtonItem;
					self.editButtonItem.enabled = YES;
				}
			} else {
				NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
				self.listAction = nil;
				[self setActionMode:NO];
				[self.tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
				[Util showAlertWithTitle:@"Failed to save item!" message:error.localizedDescription cancelButtonTitle:@"Cancel" inViewController:self];
			}
		});
	}];
}


- (void)itemEditingCell:(QCItemEditingCell*)cell didUpdateItemName:(NSString*)name withReminder:(NSDate *)date {
	[self observeKeyboardNotifications:NO];

	MOItem *item = self.items[self.listAction.row];
	__block BOOL shouldUpdateNotificationRequest = NO;
	__block BOOL removeExistingNotificationRequest = NO;
	__block NSString *itemIdentifier = nil;
	[item.managedObjectContext performBlockAndWait:^{
		itemIdentifier = item.uuid.UUIDString;

		if(item.reminderDate) {
			if(date) {
				shouldUpdateNotificationRequest = [item.reminderDate compare:date]!=NSOrderedSame;
				removeExistingNotificationRequest = shouldUpdateNotificationRequest;
			} else {
				removeExistingNotificationRequest = YES;
			}
		} else {
			if(date) {
				shouldUpdateNotificationRequest = YES;
			} else {
				//both are NO (initlaised values)
			}
		}
	}];

	[self.dataStoreController updateItem:item withName:name reminderDate:date completion:^(BOOL success, NSError *error) {
		if(success) {
			//update local notification requests
			dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
				if(removeExistingNotificationRequest) {
					[[UserNotificationsManager sharedManager] removeNotificationRequestWithIdentifier:itemIdentifier];
				}
				if(shouldUpdateNotificationRequest&&date) {
					[[UserNotificationsManager sharedManager] addNotificationRequestWithIdentifier:itemIdentifier
																							  body:name date:date];
				}
			});

			//update UI
			dispatch_async(dispatch_get_main_queue(), ^{
				if(success) {
					NSIndexPath *reloadIndexPath = [NSIndexPath indexPathForRow:self.listAction.row
																	  inSection:self.listAction.section];
					self.listAction = nil;
					[self setActionMode:NO];
					[self.tableView reloadRowsAtIndexPaths:@[reloadIndexPath]
										  withRowAnimation:UITableViewRowAnimationAutomatic];
				} else {
					[Util showAlertWithTitle:@"Failed to save item." message:error.localizedDescription
						   cancelButtonTitle:@"Cancel" inViewController:self];
				}
			});
		}
	}];
}


#pragma mark - IB Actions
- (IBAction)handleShareAction:(id)sender {
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		[[ShareController sharedController] presentSharingPaneForList:self.list inviewController:self sender:sender];
	});
}


#pragma mark - Other Methods
- (void)editManagedObject {
	[self observeKeyboardNotifications:YES];
	[self setActionMode:YES];
	NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
	[self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}


- (BOOL)isDuplicateName:(NSString*)name {
	//invalidate repeated names for sub-folders/items within the same folder
	__block BOOL duplicate = NO;
	[self.items enumerateObjectsUsingBlock:^(MOItem * item, NSUInteger idx, BOOL * stop) {
		if([item.name isEqualToString:name]) {
			if(self.editing) {
				if(self.listAction.row != idx) {
					duplicate = YES;
					*stop = YES;
				}
			} else {
				duplicate = YES;
				*stop = YES;
			}
		}
	}];

	return duplicate;
}


- (void)setActionMode:(BOOL)flag {
	[self.tableView setScrollEnabled:!flag];
	[self.tableView setAllowsSelection:self.canEditItems?!flag:NO];
	[self.tableView setAllowsSelectionDuringEditing:self.canEditItems?!flag:NO];

	for(UIBarButtonItem *item in self.navigationItem.rightBarButtonItems) {
		[item setEnabled:!flag];
	}
	[self.navigationItem.leftBarButtonItem setEnabled:!self.editing&&!flag];

	if(!self.tableView.editing) {
		//appearance of back button while toggling editing mode is handled separately
		[self.navigationItem setHidesBackButton:flag];
	}
}


- (void)observeKeyboardNotifications:(BOOL)flag {
	if(flag) {
		[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleKeyboardDidShowNotification:) name:UIKeyboardDidShowNotification object:nil];
		[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleKeyboardWillHideNotification:) name:UIKeyboardWillHideNotification object:nil];
	} else {
		[[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardDidShowNotification object:nil];
		[[NSNotificationCenter defaultCenter] removeObserver:self name:UIKeyboardWillHideNotification object:nil];
	}
}


#pragma mark - Segue
- (IBAction)handleExitSegue:(id)sender {
	
}


#pragma mark - Sync UI
- (void)showSyncProgressView:(BOOL)show {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self.syncProgressView showMessage:@"Sync in progress..."];
		[self.syncProgressView showActivityIndicator:show];
		[self.syncViewHeightCOnstraint setConstant:show?kSyncViewHeight:0];
		[UIView animateWithDuration:0.2f animations:^{
			[self.view layoutIfNeeded];
		}];
	});
}

@end
