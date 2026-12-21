//
//  NSMutableArrayTest.m
//  UnitTests
//
//  Created by H. Nikolaus Schaller on 27.07.17.
//  Copyright 2013 Golden Delicious Computers GmbH&Co. KG. All rights reserved.
//

#import <XCTest/XCTest.h>


@interface NSMutableArrayTest : XCTestCase {
	NSMutableArray *t;
}

@end

@implementation NSMutableArrayTest

- (void) setUp
{
}

- (void) tearDown
{
}

- (void) test01
{
	NSMutableArray *has=[NSMutableArray array];
	XCTAssertNotNil(has, @"");
	XCTAssertEqual([has count], 0, @"");
	XCTAssertThrowsSpecific([has removeObjectsAtIndexes:nil], NSException);
	XCTAssertThrowsSpecific([has insertObjects:t atIndexes:nil], NSException);
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	XCTAssertThrowsSpecific([has insertObjects:nil atIndexes:idx], NSException);
	// FIXME: this is a method of NSArray and not NSMutableArray...
	XCTAssertThrowsSpecific([has objectsAtIndexes:nil], NSException);
}

- (void) test02
{ // indexes are as before removeObjectsAtIndexes begins
	// like at https://developer.apple.com/documentation/foundation/nsmutablearray/1410154-removeobjectsatindexes
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"a", @"two", @"b", @"three", @"four", nil];
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	NSArray *wants;
	[idx addIndex:3];
	[has removeObjectsAtIndexes:idx];
	wants=[NSArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	XCTAssertEqualObjects(has, wants, @"has: %@", has);
}

- (void) test03
{ // indexes are after inserting previous indexes
  // like https://developer.apple.com/documentation/foundation/nsmutablearray/1416482-insertobjects
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	NSArray *add=[NSArray arrayWithObjects: @"a", @"b", nil];
	NSArray *wants;
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	[idx addIndex:3];
	[has insertObjects:add atIndexes:idx];
	wants=[NSArray arrayWithObjects: @"one", @"a", @"two", @"b", @"three", @"four", nil];
	XCTAssertEqualObjects(has, wants, @"has: %@", has);
}

- (void) test04
{ // indexes may all append to end
  // like https://developer.apple.com/documentation/foundation/nsmutablearray/1416482-insertobjects
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	NSArray *add=[NSArray arrayWithObjects: @"a", @"b", nil];
	NSArray *wants;
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:5];
	[idx addIndex:4];
	[has insertObjects:add atIndexes:idx];
	wants=[NSArray arrayWithObjects: @"one", @"two", @"three", @"four", @"a", @"b", nil];
	XCTAssertEqualObjects(has, wants, @"has: %@", has);
}

- (void) test05
{
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	NSArray *gets, *wants;
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	[idx addIndex:3];
	gets=[has objectsAtIndexes:idx];
	wants=[NSArray arrayWithObjects: @"two", @"four", nil];
	XCTAssertEqualObjects(gets, wants, @"has: %@", gets);
}

@end

#ifdef __mySTEP__

// Verify that the variadic constructor uses the designated initializer.
static BOOL arrayDesignatedInitializerCalled;

@interface VariadicTestArray : NSMutableArray
@end

@implementation VariadicTestArray

- (id) initWithObjects:(id *)objects count:(NSUInteger)count
{
	arrayDesignatedInitializerCalled = YES;
	return [super initWithObjects:objects count:count];
}

@end

static NSUInteger arrayCopyLiveObjects;

@interface ArrayCopyTestObject : NSObject <NSCopying>
{
@public
	BOOL failCopy;
}
@end

@implementation ArrayCopyTestObject

- (id) init
{
	self = [super init];
	if (self)
		arrayCopyLiveObjects++;
	return self;
}

- (id) copyWithZone:(NSZone *)zone
{
	if (failCopy)
		[NSException raise:NSInvalidArgumentException format:@"Intentional copy failure"];
	return [[ArrayCopyTestObject allocWithZone:zone] init];
}

- (void) dealloc
{
	arrayCopyLiveObjects--;
	[super dealloc];
}

@end

@interface ArrayAllocationTest : XCTestCase
@end

@implementation ArrayAllocationTest

- (void) testCapacityOverflow
{
	// On the old implementation this count wraps to one pointer's bytes.
	NSUInteger oversized = (NSUInteger) -1 / sizeof(id) + 2;
	id none = nil;
	XCTAssertThrowsSpecificNamed([NSMutableArray arrayWithCapacity:oversized],
		NSException, NSMallocException, @"capacity multiplication must not wrap");
	// A nil first element avoids reading beyond the test buffer even
	// on the old implementation; the size must be rejected first.
	XCTAssertThrowsSpecificNamed([NSArray arrayWithObjects:&none count:oversized],
		NSException, NSMallocException, @"immutable array size must be checked first");
	XCTAssertThrowsSpecificNamed([NSMutableArray arrayWithObjects:&none count:oversized],
		NSException, NSMallocException, @"mutable array size must be checked first");
}

- (void) testPartialInitialization
{
	NSObject *object = [NSObject new];
	id objects[2] = { object, nil };
	NSUInteger before = [object retainCount];
	XCTAssertThrowsSpecificNamed([NSArray arrayWithObjects:objects count:2],
		NSException, NSInvalidArgumentException, @"nil element");
	XCTAssertEqual([object retainCount], before, @"immutable array leaked an element");
	XCTAssertThrowsSpecificNamed([NSMutableArray arrayWithObjects:objects count:2],
		NSException, NSInvalidArgumentException, @"nil element");
	XCTAssertEqual([object retainCount], before, @"mutable array leaked an element");
	[object release];
}

- (void) testArrayGrowth
{
	NSMutableArray *append = [NSMutableArray arrayWithCapacity:0];
	NSMutableArray *insert = [NSMutableArray arrayWithCapacity:1];
	NSUInteger i;
	for(i=0; i<128; i++)
		{
		NSNumber *number = [NSNumber numberWithUnsignedInt:(unsigned) i];
		[append addObject:number];
		[insert insertObject:number atIndex:0];
		}
	XCTAssertEqual([append count], (NSUInteger) 128, @"append count");
	XCTAssertEqual([insert count], (NSUInteger) 128, @"insert count");
	for(i=0; i<128; i++)
		XCTAssertEqualObjects([append objectAtIndex:i],
			[insert objectAtIndex:127-i], @"growth damaged array contents");
}

- (void) testVariadicInitialization
{
	NSArray *expected = [NSArray arrayWithObjects: @"a", @"b", nil];
	NSArray *array = [[[NSArray alloc] initWithObjects:@"a", @"b", nil] autorelease];
	XCTAssertEqualObjects(array, expected, @"variadic immutable initializer");
	XCTAssertEqual([[NSArray arrayWithObjects:nil] count], (NSUInteger) 0,
		@"empty variadic factory");
	array = [[[NSArray alloc] initWithObjects:nil] autorelease];
	XCTAssertEqual([array count], (NSUInteger) 0, @"empty variadic initializer");

	arrayDesignatedInitializerCalled = NO;
	array = [[[VariadicTestArray alloc] initWithObjects:@"a", @"b", nil] autorelease];
	XCTAssertTrue(arrayDesignatedInitializerCalled, @"must dispatch to designated initializer");
	XCTAssertEqualObjects(array, expected, @"subclass initializer contents");

	array = [NSArray arrayWithObjects:@"0", @"1", @"2", @"3", @"4", @"5", @"6", @"7",
		@"8", @"9", @"10", @"11", @"12", @"13", @"14", @"15", @"16", nil];
	XCTAssertEqual([array count], (NSUInteger) 17, @"variadic heap buffer");
	XCTAssertEqualObjects([array lastObject], @"16", @"last variadic argument");
	expected = array;
	array = [[[NSArray alloc] initWithObjects:@"0", @"1", @"2", @"3", @"4", @"5", @"6", @"7",
		@"8", @"9", @"10", @"11", @"12", @"13", @"14", @"15", @"16", nil] autorelease];
	XCTAssertEqualObjects(array, expected, @"variadic initializer with heap buffer");
}

- (void) testVariadicMutableGrowth
{
	NSMutableArray *array = [[[NSMutableArray alloc] initWithObjects:@"a", @"b", nil] autorelease];
	NSArray *expected = [NSArray arrayWithObjects: @"a", @"x", @"b", @"c", nil];
	[array insertObject:@"x" atIndex:1];
	[array addObject:@"c"];
	XCTAssertEqualObjects(array, expected, @"mutable variadic initializer and growth");

	array = [[[NSMutableArray alloc] initWithObjects:nil] autorelease];
	[array insertObject:@"a" atIndex:0];
	XCTAssertEqualObjects(array, [NSArray arrayWithObject:@"a"], @"empty mutable initializer");
	array = [NSMutableArray arrayWithObjects:nil];
	[array addObject:@"a"];
	XCTAssertEqualObjects(array, [NSArray arrayWithObject:@"a"], @"empty mutable factory");
}

- (void) testArrayAddition
{
	NSObject *object = [[[NSObject alloc] init] autorelease];
	NSMutableArray *source = [NSMutableArray arrayWithObjects:object, @"a", nil];
	NSArray *expected = [NSArray arrayWithObjects:object, @"a", @"b", nil];
	NSArray *result = [source arrayByAddingObject:@"b"];
	NSArray *joined = [source arrayByAddingObjectsFromArray:[NSArray arrayWithObject:@"b"]];
	NSArray *doubled = [source arrayByAddingObjectsFromArray:source];

	XCTAssertEqualObjects(result, expected, @"append object");
	XCTAssertEqualObjects(joined, expected, @"append array");
	XCTAssertEqualObjects(doubled, ([NSArray arrayWithObjects:object, @"a", object, @"a", nil]),
		@"append own contents");
	XCTAssertFalse([result isKindOfClass:[NSMutableArray class]], @"immutable result");
	XCTAssertEqualObjects([source arrayByAddingObjectsFromArray:[NSArray array]], source,
		@"append empty array");
	XCTAssertEqualObjects([[NSArray array] arrayByAddingObjectsFromArray:source], source,
		@"append to empty array");
	XCTAssertEqual([[[NSArray array] arrayByAddingObjectsFromArray:[NSArray array]] count],
		(NSUInteger) 0, @"two empty arrays");
	XCTAssertThrowsSpecificNamed([source arrayByAddingObject:nil],
		NSException, NSInvalidArgumentException, @"reject nil object");
	[source removeAllObjects];
	XCTAssertEqualObjects(result, expected, @"independent result after source mutation");
	XCTAssertEqualObjects(joined, expected, @"independent joined array");
}

- (void) testLargeArrayAddition
{
	NSMutableArray *source = [NSMutableArray arrayWithCapacity:32768];
	NSArray *result, *doubled;
	NSUInteger i;
	for (i = 0; i < 32768; i++)
		[source addObject:@"a"];
	result = [source arrayByAddingObject:@"end"];
	doubled = [source arrayByAddingObjectsFromArray:source];
	XCTAssertEqual([result count], (NSUInteger) 32769, @"large append count");
	XCTAssertEqual([doubled count], (NSUInteger) 65536, @"large join count");
	XCTAssertEqualObjects([result objectAtIndex:32767], @"a", @"last original object");
	XCTAssertEqualObjects([result lastObject], @"end", @"appended object");
	XCTAssertEqualObjects([doubled lastObject], @"a", @"last joined object");
	XCTAssertEqual([source count], (NSUInteger) 32768, @"source unchanged");
}

- (void) testArrayCopyItems
{
	NSMutableArray *item = [NSMutableArray arrayWithObject:@"a"];
	NSArray *source = [NSArray arrayWithObject:item];
	NSArray *shallow = [[[NSArray alloc] initWithArray:source copyItems:NO] autorelease];
	NSMutableArray *copied = [[[NSMutableArray alloc] initWithArray:source copyItems:YES] autorelease];
	XCTAssertTrue([shallow objectAtIndex:0] == item, @"retain original item");
	XCTAssertFalse([copied objectAtIndex:0] == item, @"copy item independently");
	XCTAssertEqualObjects([copied objectAtIndex:0], item, @"copy contents");

	[item addObject:@"b"];
	XCTAssertEqual([[shallow objectAtIndex:0] count], (NSUInteger) 2, @"shared item");
	XCTAssertEqual([[copied objectAtIndex:0] count], (NSUInteger) 1, @"independent item");
	[copied insertObject:@"c" atIndex:1];
	XCTAssertEqual([copied count], (NSUInteger) 2, @"mutable result capacity");

	shallow = [[[NSArray alloc] initWithArray:[NSArray array] copyItems:YES] autorelease];
	XCTAssertEqual([shallow count], (NSUInteger) 0, @"copy empty array");
}

- (void) testArrayCopyItemsFailure
{
	NSUInteger before = arrayCopyLiveObjects;
	ArrayCopyTestObject *first = [ArrayCopyTestObject new];
	ArrayCopyTestObject *second = [ArrayCopyTestObject new];
	NSArray *source = [[NSArray alloc] initWithObjects:first, second, nil];
	NSUInteger firstCount = [first retainCount];
	NSUInteger secondCount = [second retainCount];
	second->failCopy = YES;
	XCTAssertThrowsSpecificNamed([[NSArray alloc] initWithArray:source copyItems:YES],
		NSException, NSInvalidArgumentException, @"copy failure");
	XCTAssertEqual(arrayCopyLiveObjects, before + 2, @"release successful copy on failure");
	XCTAssertEqual([first retainCount], firstCount, @"restore first source reference count");
	XCTAssertEqual([second retainCount], secondCount, @"restore second source reference count");
	[source release];
	[first release];
	[second release];
	XCTAssertEqual(arrayCopyLiveObjects, before, @"release original objects");
}

@end

@interface ArrayRangeTest : XCTestCase
@end

@implementation ArrayRangeTest

- (void) testGetObjectsRange
{
	NSArray *array = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];
	id objects[2] = { nil, nil };
	[array getObjects:objects range:NSMakeRange(1, 2)];
	XCTAssertEqualObjects(objects[0], @"b", @"first object");
	XCTAssertEqualObjects(objects[1], @"c", @"second object");
	[array getObjects:objects range:NSMakeRange(3, 0)];
	XCTAssertThrowsSpecificNamed([array getObjects:objects range:NSMakeRange(3, 1)],
		NSException, NSRangeException, @"range beyond end");
	XCTAssertThrowsSpecificNamed([array getObjects:objects range:NSMakeRange(4, 0)],
		NSException, NSRangeException, @"location beyond end");
}

- (void) testSubarrayRange
{
	NSArray *array = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];
	NSArray *tail = [NSArray arrayWithObjects: @"b", @"c", nil];
	XCTAssertEqualObjects([array subarrayWithRange:NSMakeRange(1, 2)], tail,
		@"ordinary subarray");
	XCTAssertEqualObjects([array subarrayWithRange:NSMakeRange(1, (NSUInteger) -1)],
		tail, @"preserve range clipping without adding location and length");
	XCTAssertEqual([[array subarrayWithRange:NSMakeRange(0, 0)] count],
		(NSUInteger) 0, @"empty range");
	XCTAssertEqual([[array subarrayWithRange:NSMakeRange(3, 0)] count],
		(NSUInteger) 0, @"empty range at end");
}

- (void) testReplaceRange
{
	NSArray *original = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];
	NSMutableArray *array = [NSMutableArray arrayWithArray:original];
	XCTAssertThrowsSpecificNamed([array replaceObjectsInRange:NSMakeRange(1, (NSUInteger) -1)
		withObjectsFromArray:[NSArray array]], NSException, NSRangeException,
		@"invalid replacement range");
	XCTAssertEqualObjects(array, original, @"invalid range must leave array unchanged");
}

- (void) testReplaceRangeDifferentLengths
{
	NSMutableArray *array = [NSMutableArray arrayWithObjects: @"a", @"b", @"c", @"d", nil];
	NSArray *insert = [NSArray arrayWithObjects: @"x", @"y", nil];
	NSArray *expected = [NSArray arrayWithObjects: @"a", @"x", @"y", @"c", @"d", nil];
	[array replaceObjectsInRange:NSMakeRange(1, 1) withObjectsFromArray:insert];
	XCTAssertEqualObjects(array, expected, @"longer replacement");

	[array replaceObjectsInRange:NSMakeRange(1, 2)
		withObjectsFromArray:[NSArray arrayWithObject:@"b"]];
	expected = [NSArray arrayWithObjects: @"a", @"b", @"c", @"d", nil];
	XCTAssertEqualObjects(array, expected, @"shorter replacement");
}

- (void) testReplaceEmptyRanges
{
	NSMutableArray *array = [NSMutableArray arrayWithObjects: @"a", @"b", @"c", nil];
	NSArray *expected = [NSArray arrayWithObjects: @"a", @"x", @"b", @"c", nil];
	[array replaceObjectsInRange:NSMakeRange(1, 0)
		withObjectsFromArray:[NSArray arrayWithObject:@"x"]];
	XCTAssertEqualObjects(array, expected, @"insert into empty range");

	[array replaceObjectsInRange:NSMakeRange(1, 2)
		withObjectsFromArray:[NSArray array]];
	expected = [NSArray arrayWithObjects: @"a", @"c", nil];
	XCTAssertEqualObjects(array, expected, @"remove using empty source");

	[array replaceObjectsInRange:NSMakeRange(2, 0) withObjectsFromArray:[NSArray array]];
	XCTAssertEqualObjects(array, expected, @"empty replacement at end");
}

- (void) testReplaceRangeFromSelf
{
	NSMutableArray *array = [NSMutableArray arrayWithObjects: @"a", @"b", @"c", @"d", nil];
	NSArray *expected = [NSArray arrayWithObjects: @"a", @"a", @"b", @"c", @"d", @"d", nil];
	[array replaceObjectsInRange:NSMakeRange(1, 2) withObjectsFromArray:array];
	XCTAssertEqualObjects(array, expected, @"replace from original contents");

	array = [NSMutableArray arrayWithObjects: @"a", @"b", @"c", @"d", nil];
	[array replaceObjectsInRange:NSMakeRange(0, 1)
		withObjectsFromArray:array range:NSMakeRange(1, 2)];
	expected = [NSArray arrayWithObjects: @"b", @"c", @"b", @"c", @"d", nil];
	XCTAssertEqualObjects(array, expected, @"replace from overlapping source range");
}

- (void) testSearchClippedRange
{
	NSObject *object = [[[NSObject alloc] init] autorelease];
	NSArray *array = [NSArray arrayWithObjects:object, @"a", object, nil];
	NSRange tail = NSMakeRange(1, (NSUInteger) -1);
	NSRange empty = NSMakeRange(3, 0);
	NSRange outside = NSMakeRange(4, 1);
	XCTAssertEqual([array indexOfObject:object inRange:tail], (NSUInteger) 2,
		@"search clipped tail");
	XCTAssertEqual([array indexOfObjectIdenticalTo:object inRange:tail], (NSUInteger) 2,
		@"identity search clipped tail");
	XCTAssertEqual([array indexOfObject:object inRange:empty], (NSUInteger) NSNotFound,
		@"empty range");
	XCTAssertEqual([array indexOfObjectIdenticalTo:object inRange:outside], (NSUInteger) NSNotFound,
		@"outside range");
}

- (void) testRemoveObjectClippedRange
{
	NSObject *object = [[[NSObject alloc] init] autorelease];
	NSArray *original = [NSArray arrayWithObjects:object, @"a", object, object, nil];
	NSArray *expected = [NSArray arrayWithObjects:object, @"a", nil];
	NSMutableArray *array = [NSMutableArray arrayWithArray:original];
	NSRange tail = NSMakeRange(1, (NSUInteger) -1);
	[array removeObject:object inRange:tail];
	XCTAssertEqualObjects(array, expected, @"remove equal objects in clipped tail");
	array = [NSMutableArray arrayWithArray:original];
	[array removeObjectIdenticalTo:object inRange:tail];
	XCTAssertEqualObjects(array, expected, @"remove identical objects in clipped tail");
	[array removeObject:object inRange:NSMakeRange(3, 1)];
	[array removeObjectIdenticalTo:object inRange:NSMakeRange(2, 0)];
	XCTAssertEqualObjects(array, expected, @"no removal outside array");
}

- (void) testRemoveObjectsClippedRange
{
	NSMutableArray *array = [NSMutableArray arrayWithObjects: @"a", @"b", @"c", nil];
	NSArray *expected = [NSArray arrayWithObject:@"a"];
	[array removeObjectsInRange:NSMakeRange(1, (NSUInteger) -1)];
	XCTAssertEqualObjects(array, expected, @"remove clipped tail");
	[array removeObjectsInRange:NSMakeRange(1, 0)];
	[array removeObjectsInRange:NSMakeRange(2, 1)];
	XCTAssertEqualObjects(array, expected, @"empty and outside ranges");
}

@end

#endif
