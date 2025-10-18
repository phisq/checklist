
#import "ListViewController.h"
#import "ListCell.h"
#import "ThemeManager.h"
#import "Util.h"
#import "QCListEditingCell.h"
#import "QCListAction.h"
#import <UserNotifications/UserNotifications.h>
#import "UserNotificationsManager.h"
#import "DataModelImports.h"
#import "NSDate+Util.h"
#import "Constants.h"
#import "ItemsViewController.h"
#import "MOList+Util.h"
#import "DataStoreController.h"
#import "SyncController.h"
#import "CloudManager.h"
#import "CoreDataManager.h"
#import "SyncProgressView.h"
#import "ShareController.h"

NSString *ReuseIdListEditingCell = @"ReuseIdListEditingCell";
NSString *ReuseIdListCell = @"ReuseIdListCell";

//-------------------------------------------------

@interface ListViewController () <QCListEditingCellDelegate, UITableViewDelegate, UITableViewDataSource> {
}

@property (nonatomic, strong) NSMutableArray<MOList*> *lists;

@property (nonatomic, strong) NSManagedObjectID *managedObjectID;

@property QCListAction *listAction;
@property (strong, nonatomic) IBOutlet UIBarButtonItem *flexibleSpaceItem;
@property (strong, nonatomic) IBOutlet UIBarButtonItem *addFolderItem;
@property (strong, nonatomic) IBOutlet UIBarButtonItem *addTaskItem;
@property (strong, nonatomic) UIBarButtonItem *syncItem;
@property BOOL refreshTheme;
@property (nonatomic, strong) IBOutlet UITableView *tableView;

@property (weak, nonatomic) IBOutlet SyncProgressView *syncProgressView;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *syncViewHeightCOnstraint;

@property (nonatomic, strong) DataStoreController *dataStoreController;

@end
//-------------------------------------------------

@implementation ListViewController

#pragma mark - View Management
- (void)viewDidLoad {
	[super viewDidLoad];

	//color settings
	[self.navigationController.navigationBar setTintColor:[UIColor blackColor]];	//color of navigation item

	self.syncItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh target:self
																  action:@selector(handleSyncAction:)];
	[self.syncItem setEnabled:NO];
	self.navigationItem.rightBarButtonItems = @[self.syncItem];

	//back navigation item
	NSString *backItemTitle = NSLocalizedString(@"TITLE_NAVBAR_BACK_BUTTON", @"Title of back button on navigation bar");
	UIBarButtonItem *customBackButton = [[UIBarButtonItem alloc] initWithTitle:backItemTitle style:UIBarButtonItemStyleDone target:nil action:nil];
	[self.navigationItem setBackBarButtonItem:customBackButton];

	//register for color change notification
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ThemeDidChangeColorNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(themeChanged:) name:ListViewPreferencesDidChangeNotification object:nil];
	self.refreshTheme = YES;
	[self setTitle:@"Checklists"];
	[self showSyncProgressView:NO];
}


- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncWillStartNotification:)
												 name:SyncWillStartNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncErrorNotification:)
												 name:SyncErrorOccurredNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncDidCompleteNotification:)
												 name:SyncDidCompleteNotification object:nil];
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleSyncDidFailNotification:)
												 name:SyncDidFailNotification object:nil];

	//share accepted notification
	[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleAcceptedShareNotification:)
												 name:ShareControllerDidAcceptShareNotification object:nil];

	[self setToolbarItems:@[self.flexibleSpaceItem, self.addFolderItem, self.flexibleSpaceItem]];
	[self.navigationController setToolbarHidden:NO];
	if(self.refreshTheme) {
		[self applyTheme];
		self.refreshTheme = NO;
	}
}


- (void) viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	if(self.dataStoreController) {
		[self fetchLists];
	}
}


- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncWillStartNotification object:nil];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncDidCompleteNotification object:nil];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncDidFailNotification object:nil];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:SyncErrorOccurredNotification object:nil];
	[[NSNotificationCenter defaultCenter] removeObserver:self name:ShareControllerDidAcceptShareNotification object:nil];
}


#pragma mark - Public Methods
- (void)setSyncController:(SyncController *)controller {
	_syncController = controller;
	dispatch_async(dispatch_get_main_queue(), ^{
		[self.syncItem setEnabled:(controller!=nil)];
	});
}


- (void)fetchLists {
	NSFetchRequest *request = [NSFetchRequest fetchRequestWithEntityName:[MOList entityName]];
	NSSortDescriptor *sortOrdering = [NSSortDescriptor sortDescriptorWithKey:@"orderIndex" ascending:NO];
	[request setSortDescriptors:@[sortOrdering]];

	[self.dataStoreController fetchAllLists:^(NSArray<MOList *> *lists, NSError *error) {
		if(error) {
			[Util showAlertWithTitle:@"Failed to fetch lists!" message:error.localizedDescription cancelButtonTitle:@"Cancel"
					inViewController:self];
		} else {
			self.lists = [NSMutableArray arrayWithArray:lists];
			dispatch_async(dispatch_get_main_queue(), ^{
				if(self.lists.count>0) {
					[self showEditBarButtonItem:YES];
				}
				[self.tableView reloadData];
			});
		}
	}];
}


#pragma mark - Public Methods
- (void)setDataStoreController:(DataStoreController*)controller {
	_dataStoreController = controller;
	dispatch_async(dispatch_get_main_queue(), ^{
		if(self.viewLoaded) {
			if(self.view.window) {
				[self fetchLists];
			}
		}
	});
}


#pragma mark - UITableViewDataSource
// Customize the number of sections in the table view.
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}


// Customize the number of rows in the table view.
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if([self.listAction isInsertListAction]) {
		return self.lists.count+1;
	}
	return self.lists.count;
}


// Customize the appearance of table view cells.
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if([self.listAction isInsertListAction] && (indexPath.row == self.listAction.row) &&
	   (indexPath.section == self.listAction.section)) {
		QCListEditingCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdListEditingCell];
		[cell resetCell];
		return cell;
	}
	NSUInteger rowOffset = 0;
	if([self.listAction isInsertListAction]) {
		if(indexPath.row > self.listAction.row) {
			rowOffset = 1;
		}
	}
	NSInteger row = indexPath.row-rowOffset;
	MOList *list = self.lists[row];
	//list
	if([self.listAction isEditListAction] && (indexPath.row == [self.listAction row])) {
		QCListEditingCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdListEditingCell];
		[cell showList:list];
		return cell;
	} else {
		ListCell *cell = [tableView dequeueReusableCellWithIdentifier:ReuseIdListCell];
		[cell showList:list];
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
	return (tableView.editing&&![self.listAction isEditListAction])?UITableViewCellEditingStyleDelete:UITableViewCellEditingStyleNone;
}


- (NSString *)tableView:(UITableView *)tableView titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath {
	MOList *listToDelete = self.lists[indexPath.row];
	__block BOOL sharedList = NO;
	[listToDelete.managedObjectContext performBlockAndWait:^{
		sharedList = listToDelete.shared;
	}];
	if(sharedList) {
		return @"Remove Share";
	} else {
		return NSLocalizedString(@"BUTTON_DELETE_LIST", @"Title of button to delete a list in table view");
	}
}


// Override to support editing the table view.
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if(editingStyle == UITableViewCellEditingStyleDelete) {
		MOList *listToDelete = self.lists[indexPath.row];

		__block BOOL sharedList = NO;
		[listToDelete.managedObjectContext performBlockAndWait:^{
			sharedList = listToDelete.shared;
		}];
		if(sharedList) {
			[[ShareController sharedController] removeSharedList:listToDelete];
			[self.dataStoreController removeSharedList:listToDelete completion:^(BOOL deleted, NSError *error) {
				dispatch_async(dispatch_get_main_queue(), ^{
					if(deleted) {
						[self.lists removeObject:listToDelete];
						[tableView deleteRowsAtIndexPaths:[NSArray arrayWithObject:indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
						if(self.lists.count == 0) {
							[self setEditing:NO animated:YES];
							[self showEditBarButtonItem:NO];
						}
					} else {
						[Util showAlertWithTitle:@"Failed to delete list." message:error.localizedDescription cancelButtonTitle:@"Cancel" inViewController:self];
					}
				});
			}];
		} else {
			[self.dataStoreController deleteList:listToDelete completion:^(BOOL deleted, NSError *error) {
				dispatch_async(dispatch_get_main_queue(), ^{
					if(deleted) {
						[self.lists removeObject:listToDelete];
						[tableView deleteRowsAtIndexPaths:[NSArray arrayWithObject:indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
						if(self.lists.count == 0) {
							[self setEditing:NO animated:YES];
							[self showEditBarButtonItem:NO];
						}
					} else {
						[Util showAlertWithTitle:@"Failed to delete list." message:error.localizedDescription cancelButtonTitle:@"Cancel" inViewController:self];
					}
				});
			}];
		}
    }
}


#pragma mark - UITableViewDelegate
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	if([self.listAction isInsertListAction]&&
	   (indexPath.row == self.listAction.row)) {
		QCListEditingCell *inputCell = (QCListEditingCell *)cell;
		[inputCell setDelegate:self];
		[inputCell.textField becomeFirstResponder];
		[inputCell flashScrollIndicator];
	} else if([self.listAction isEditListAction]&&
			  (indexPath.row == self.listAction.row)&&
			  (indexPath.section == self.listAction.section)) {
		QCListEditingCell *inputCell = (QCListEditingCell *)cell;
		[inputCell setDelegate:self];
		[inputCell.textField becomeFirstResponder];
		[inputCell flashScrollIndicator];
	}
}


- (NSIndexPath *)tableView:(UITableView *)tableView targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)sourceIndexPath toProposedIndexPath:(NSIndexPath *)proposedDestinationIndexPath {
	return proposedDestinationIndexPath;
}


// Override to support rearranging the table view.
- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)fromIndexPath toIndexPath:(NSIndexPath *)toIndexPath {
	MOList *listToMove = self.lists[fromIndexPath.row];
	[self.lists removeObject:listToMove];
	[self.lists insertObject:listToMove atIndex:toIndexPath.row];

	[self.dataStoreController reorderLists:self.lists fromIndex:self.lists.count-1 completion:^(BOOL success, NSError *error) {
		if(!success) {
			MOList *listToRestore = self.lists[toIndexPath.row];
			[self.lists removeObject:listToRestore];
			[self.lists insertObject:listToRestore atIndex:fromIndexPath.row];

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
	return self.editing&&![self.listAction isEditListAction];
}


#pragma mark - UITableViewDelegate
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[self.tableView deselectRowAtIndexPath:indexPath animated:YES];
	MOList *list = self.lists[indexPath.row];
	if([tableView isEditing]) {
		__block BOOL sharedList = NO;
		[list.managedObjectContext performBlockAndWait:^{
			sharedList = list.shared;
		}];
		if(sharedList) {
			[Util showAlertWithTitle:@"Cannot rename a shared list." message:@"Only the owner of this list can rename it."
				   cancelButtonTitle:@"OK" inViewController:self];
		} else {
			self.listAction = [QCListAction editListActionAtIndexPath:indexPath];
			[self editManagedObject];
		}
	} else {
		UIStoryboard *storyboard = [UIStoryboard storyboardWithName:MainStoryboard bundle:[NSBundle mainBundle]];
		ItemsViewController *itemsViewController = [storyboard instantiateViewControllerWithIdentifier:NSStringFromClass([ItemsViewController class])];
		[itemsViewController setList:list dataStoreController:self.dataStoreController];
		NSString *title = [self.dataStoreController attributeValueForkey:@"name" inManagedObject:list];
		[itemsViewController setTitle:title];
		[self.navigationController pushViewController:itemsViewController animated:YES];
	}
}


- (void)disableTableViewInteraction:(BOOL)disable {
	[self.tableView setUserInteractionEnabled:!disable];

	for(UIBarButtonItem *item in self.navigationItem.rightBarButtonItems) {
		[item setEnabled:!disable];
	}
	[self.navigationItem.leftBarButtonItem setEnabled:(!disable&&!self.editing)];
}


- (IBAction)handleAddFolderAction:(id)sender {
	[self setActionMode:YES];
	[self observeKeyboardNotifications:YES];
	NSIndexPath *indexPath = [NSIndexPath indexPathForRow:0 inSection:0];
	self.listAction = [QCListAction insertListActionAtIndexPath:indexPath];
	[self.tableView insertRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
	if([self.tableView numberOfRowsInSection:0] > 0) {
		[self.tableView scrollToRowAtIndexPath:indexPath atScrollPosition:UITableViewScrollPositionTop animated:NO];
	}
}

- (void) buttonClickedBACK: (id) sender {
	[self.navigationController popViewControllerAnimated: YES];
}


#pragma mark - Overridden
- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
	if(editing&&(self.lists.count == 0)) {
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

	[self.navigationController setToolbarHidden:editing animated:YES];
	[self.navigationItem.leftBarButtonItem setEnabled:!editing];
	[self.navigationItem setHidesBackButton:editing animated:YES];

	[super setEditing:editing animated:animated];

	[self.tableView setAllowsSelectionDuringEditing:YES];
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
	__weak ListViewController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf.navigationController setToolbarHidden:YES animated:YES];
		[weakSelf disableTableViewInteraction:YES];
		[weakSelf showSyncProgressView:YES];
	});
}


- (void)handleSyncDidCompleteNotification:(NSNotification*)notification {
	__weak ListViewController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf.syncProgressView showMessage:@"Completed Uploading changes"];
		[weakSelf showSyncProgressView:NO];
		[weakSelf.navigationController setToolbarHidden:NO animated:YES];
		[weakSelf disableTableViewInteraction:NO];
	});
	[self.dataStoreController refreshContext:^{
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			[weakSelf fetchLists];
		});
	}];
}


- (void)handleSyncDidFailNotification:(NSNotification*)notification {
	__weak ListViewController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf.syncProgressView showMessage:@"Sync failed due to an error, will after some time."];
		[weakSelf showSyncProgressView:NO];
		[weakSelf.navigationController setToolbarHidden:NO animated:YES];
		[weakSelf disableTableViewInteraction:NO];
	});
	[self.dataStoreController refreshContext:^{
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			[weakSelf fetchLists];
		});
	}];
}


- (void)handleSyncErrorNotification:(NSNotification*)notification {
	NSError *error = notification.userInfo[SyncErrorKey];
	if(error) {
		__weak ListViewController *weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf.syncProgressView showMessage:error.localizedDescription];
		});
	}
}


#pragma mark - Share Notification
- (void)handleAcceptedShareNotification:(NSNotification*)notification {
	CKRecord *record = notification.userInfo[ShareControllerSharedRecordKey];
	[self.dataStoreController.context performBlock:^{
		MOList *insertedList = [MOList insertEntityForRecord:record context:self.dataStoreController.context];
		if(insertedList) {
			[self fetchLists];
		} else {
			//to do
		}
	}];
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


#pragma mark - TextInputCellDelegate
- (void)listEditingCellDidCancel:(QCListEditingCell*)cell {
	if([self.listAction isEditListAction]) {
		[self observeKeyboardNotifications:NO];
		NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
		self.listAction = nil; //reset listAction before reloading cell
		[self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
		[self setActionMode:NO];
	} else if([self.listAction isInsertListAction]) {
		NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
		self.listAction = nil; //reset listAction before deleting cell
		[self.tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
		[self setActionMode:NO];
	}
}


- (void)listEditingCell:(QCListEditingCell *)cell didInputListName:(NSString *)name iconIndex:(NSUInteger)index {
	NSUInteger row = self.listAction.row;
	self.listAction = nil;

	[self.dataStoreController createListWithName:name iconIndex:index orderIndex:self.lists.count completion:^(MOList *list, NSError *error) {
		//update UI
		dispatch_async(dispatch_get_main_queue(), ^{
			[self.tableView beginUpdates];
			NSIndexPath *indexPath = [NSIndexPath indexPathForRow:row inSection:0];
			[self.tableView deleteRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];

			if(error) {
				[Util showAlertWithTitle:@"Failed to save new list!" message:error.localizedDescription cancelButtonTitle:@"Cancel" inViewController:self];
			} else {
				[self.lists insertObject:list atIndex:0];
				if(self.lists.count==1) {
					//the edit button won't be visible in an empty lists screen. Now that a list is added, show the edit button
					[self showEditBarButtonItem:YES];
				}
				NSIndexPath *insertionIndexPath = [NSIndexPath indexPathForRow:row inSection:0];
				[self.tableView insertRowsAtIndexPaths:@[insertionIndexPath] withRowAnimation:UITableViewRowAnimationNone];
			}
			[self.tableView endUpdates];
			[self setActionMode:NO];
		});
	}];
}


- (void)listEditingCell:(QCListEditingCell *)cell didUpdateListName:(NSString *)name iconIndex:(NSUInteger)index {
	[self observeKeyboardNotifications:NO];

	MOList *list = self.lists[self.listAction.row];
	[self.dataStoreController updateList:list withName:name iconIndex:index completion:^(BOOL updated, NSError *error) {
		dispatch_async(dispatch_get_main_queue(), ^{
			NSUInteger row = self.listAction.row;
			self.listAction = nil;
			[self setActionMode:NO];

			if(updated) {
				NSIndexPath *reloadIndexPath = [NSIndexPath indexPathForRow:row inSection:0];
				[self.tableView reloadRowsAtIndexPaths:@[reloadIndexPath] withRowAnimation:UITableViewRowAnimationAutomatic];
			} else {
				[Util showAlertWithTitle:@"Failed to save new list!" message:error.localizedDescription cancelButtonTitle:@"Cancel"
						inViewController:self];
			}
		});
	}];
}


- (void)listEditingCellNeedsReload:(QCListEditingCell*)cell {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self.tableView beginUpdates];
		[self.tableView endUpdates];
	});
}


- (BOOL)listEditingCell:(QCListEditingCell *)cell canCreateListWithName:(NSString *)name validtionMessage:(NSString **)message {
	BOOL valid = NO;
	if(name.length < FOLDER_NAME_MIN_LENGTH) {
		*message = [NSString stringWithFormat:@"Folder name should be at least %d characters", FOLDER_NAME_MIN_LENGTH];
	} else if([name characterAtIndex:0] == ' ') {
		*message = @"Folder name should not begin with a whitespace.";
	} else if([self isDuplicateName:name]) {
		*message = NSLocalizedString(@"ALERT_MSG_DUPLICATE_NAME",
											  @"Message displayed when user enters a new folder name that already exists within the containing folder.");
	} else {
		valid = YES;
	}

	return valid;
}


#pragma mark - Other Methods
- (void)handleSyncAction:(id)sender {
	[self.syncController performSync];
}


- (void)showEditBarButtonItem:(BOOL)flag {
	if(flag) {
		self.navigationItem.rightBarButtonItems = @[self.editButtonItem, self.syncItem];
	} else {
		self.navigationItem.rightBarButtonItems = @[self.syncItem];
	}
}


- (void)editManagedObject {
	[self observeKeyboardNotifications:YES];
	[self setActionMode:YES];
	NSIndexPath *indexPath = [NSIndexPath indexPathForRow:self.listAction.row inSection:self.listAction.section];
	[self.tableView reloadRowsAtIndexPaths:@[indexPath] withRowAnimation:UITableViewRowAnimationNone];
}


- (BOOL)isDuplicateName:(NSString*)name {
	//check for duplicate names for lists
	__block BOOL duplicate = NO;
	[self.lists enumerateObjectsUsingBlock:^(MOList * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
		if([obj.name isEqualToString:name]) {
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
	[self.tableView setAllowsSelection:!flag];
	[self.tableView setAllowsSelectionDuringEditing:!flag];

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
