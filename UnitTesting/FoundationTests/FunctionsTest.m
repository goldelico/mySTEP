//
//  Functions.m
//  UnitTests
//
//  Created by H. Nikolaus Schaller on 23.02.13.
//  Copyright 2013 Golden Delicious Computers GmbH&Co. KG. All rights reserved.
//

#import <XCTest/XCTest.h>

#ifdef __APPLE__	// & SDK before 10.5
#define sel_isEqual(A, B) ((A) == (B))
#endif

#ifdef __mySTEP__
#include <pthread.h>
#include <sys/time.h>

@interface AllocationTestObject : NSObject
{
@public
	double value;
}
@end

@implementation AllocationTestObject
@end

@interface AllocationLongDoubleTestObject : NSObject
{
@public
	long double value;
}
@end

@implementation AllocationLongDoubleTestObject
@end

@interface AllocationTest : XCTestCase
@end

// Exercise the shared reference count without NSThread or autorelease pools.
enum { RefCountWorkers = 4, RefCountIterations = 100000 };

static void *incrementRefCounts(void *arg)
{
	unsigned i;
	for(i=0; i<RefCountIterations; i++)
		NSIncrementExtraRefCount((id) arg);
	return NULL;
}

static void *decrementRefCounts(void *arg)
{
	unsigned i;
	for(i=0; i<RefCountIterations; i++)
		if(NSDecrementExtraRefCountWasZero((id) arg))
			return (void *) 1;
	return NULL;
}

static BOOL runRefCountWorkers(id obj, void *(*worker)(void *))
{
	pthread_t workers[RefCountWorkers];
	unsigned started, i;
	BOOL ok;
	for(started=0; started<RefCountWorkers; started++)
		if(pthread_create(&workers[started], NULL, worker, obj) != 0)
			break;
	ok = started == RefCountWorkers;
	for(i=0; i<started; i++)
		{
		void *result;
		if(pthread_join(workers[i], &result) != 0)
			abort(); // cannot safely reclaim the test object while threads run
		if(result)
			ok = NO;
		}
	return ok;
}


// Allocate in parallel, keep all objects live until the first snapshot,
// then deallocate in parallel. No autorelease pools or TLS are required.
enum { AllocationWorkers = 4, AllocationIterations = 8192 };
struct allocation_batch
{
	Class aClass;
	NSUInteger count;
	id objects[AllocationIterations];
};

static void *allocateBatch(void *arg)
{
	struct allocation_batch *batch = arg;
	while(batch->count < AllocationIterations)
		{
		id obj = NSAllocateObject(batch->aClass, 0, NSDefaultMallocZone());
		if(!obj)
			return (void *) 1;
		batch->objects[batch->count++] = obj;
		}
	return NULL;
}

static void *releaseBatch(void *arg)
{
	struct allocation_batch *batch = arg;
	while(batch->count)
		NSDeallocateObject(batch->objects[--batch->count]);
	return NULL;
}

static BOOL runAllocationWorkers(struct allocation_batch *batches,
	void *(*worker)(void *))
{
	pthread_t workers[AllocationWorkers];
	unsigned started, i;
	BOOL ok;
	for(started=0; started<AllocationWorkers; started++)
		if(pthread_create(&workers[started], NULL, worker, &batches[started]) != 0)
			break;
	ok = started == AllocationWorkers;
	for(i=0; i<started; i++)
		{
		void *result;
		if(pthread_join(workers[i], &result) != 0)
			abort();
		if(result)
			ok = NO;
		}
	return ok;
}

@implementation AllocationTest

- (void) testAllocationLayout
{
	NSUInteger sizes[] = { 0, 64 };
	NSUInteger i, j;
	for(i=0; i<sizeof(sizes)/sizeof(sizes[0]); i++)
		{
		AllocationTestObject *obj = (AllocationTestObject *)
			NSAllocateObject([AllocationTestObject class], sizes[i], NSDefaultMallocZone());
		unsigned char *bytes;
		XCTAssertNotNil(obj, @"allocation failed");
		if(!obj)
			return;
		XCTAssertTrue(object_getClass(obj) == [AllocationTestObject class], @"wrong class");
		XCTAssertTrue((uintptr_t) obj % __alignof__(double) == 0, @"object alignment");
		XCTAssertTrue((uintptr_t) &obj->value % __alignof__(obj->value) == 0, @"ivar alignment");
		XCTAssertEqual(obj->value, 0.0, @"ivar not zeroed");
		obj->value = 1.25;

		bytes = (unsigned char *) obj + class_getInstanceSize([AllocationTestObject class]);
		for(j=0; j<sizes[i]; j++)
			XCTAssertEqual(bytes[j], (unsigned char) 0, @"extra bytes not zeroed");
		memset(bytes, 0xa5, sizes[i]);
		XCTAssertEqual(obj->value, 1.25, @"extra bytes overlap ivar");
		XCTAssertEqual([obj retainCount], (NSUInteger) 1, @"initial retain count");
		[obj retain];
		XCTAssertEqual([obj retainCount], (NSUInteger) 2, @"after retain");
		[obj release];
		XCTAssertEqual([obj retainCount], (NSUInteger) 1, @"after release");
		[obj release];
		}
}

- (void) testAllocationOverflow
{
	NSUInteger maxSize = (NSUInteger) -1;
	NSUInteger instanceSize = class_getInstanceSize([AllocationTestObject class]);
	XCTAssertTrue(NSAllocateObject([AllocationTestObject class], maxSize, NSDefaultMallocZone()) == nil,
		@"overflow from extra storage");
	XCTAssertTrue(NSAllocateObject([AllocationTestObject class], maxSize - instanceSize, NSDefaultMallocZone()) == nil,
		@"allocation size must also include the header");
}


- (void) testCopyObject
{
	Class aClass = [AllocationTestObject class];
	NSUInteger extra = 64;
	NSUInteger i;
	AllocationTestObject *obj = (AllocationTestObject *)
		NSAllocateObject(aClass, extra, NSDefaultMallocZone());
	AllocationTestObject *copy;
	unsigned char *sourceBytes, *copyBytes;
	XCTAssertNotNil(obj, @"allocation failed");
	if(!obj)
		return;
	obj->value = 1.25;
	sourceBytes = (unsigned char *) obj + class_getInstanceSize(aClass);
	memset(sourceBytes, 0xa5, extra);
	[obj retain];

	copy = (AllocationTestObject *) NSCopyObject(obj, extra, NSDefaultMallocZone());
	XCTAssertNotNil(copy, @"copy failed");
	if(copy)
		{
		XCTAssertTrue(copy != obj, @"copy must be a separate object");
		XCTAssertTrue(object_getClass(copy) == aClass, @"wrong class");
		XCTAssertEqual(copy->value, obj->value, @"ivar not copied");
		XCTAssertEqual([obj retainCount], (NSUInteger) 2, @"source retain count");
		XCTAssertEqual([copy retainCount], (NSUInteger) 1, @"copy retain count");
		copyBytes = (unsigned char *) copy + class_getInstanceSize(aClass);
		for(i=0; i<extra; i++)
			XCTAssertEqual(copyBytes[i], (unsigned char) 0, @"extra storage not zeroed");
		memset(copyBytes, 0x5a, extra);
		for(i=0; i<extra; i++)
			XCTAssertEqual(sourceBytes[i], (unsigned char) 0xa5, @"source extra storage modified");
		[copy release];
		}
	XCTAssertTrue(NSCopyObject(obj, (NSUInteger) -1, NSDefaultMallocZone()) == nil,
		@"copy allocation overflow");
	[obj release];
	[obj release];
}


- (void) testLongDoubleAlignment
{
	Class aClass = [AllocationLongDoubleTestObject class];
	id raw = NSAllocateObject(aClass, 0, NSDefaultMallocZone());
	AllocationLongDoubleTestObject *obj, *copy;
	id rawCopy;
	BOOL aligned;
	XCTAssertNotNil(raw, @"allocation failed");
	if(!raw)
		return;
	aligned = (uintptr_t) raw % __alignof__(long double) == 0;
	XCTAssertTrue(aligned, @"object is not aligned for long double");
	if(!aligned)
		{
		[raw release];
		return;
		}
	obj = raw;
	aligned = (uintptr_t) &obj->value % __alignof__(obj->value) == 0;
	XCTAssertTrue(aligned, @"long double ivar is not aligned");
	if(!aligned)
		{
		[obj release];
		return;
		}
	XCTAssertTrue(obj->value == 0.0L, @"ivar not zeroed");
	obj->value = 1.25L;

	rawCopy = NSCopyObject(obj, 0, NSDefaultMallocZone());
	XCTAssertNotNil(rawCopy, @"copy failed");
	if(rawCopy)
		{
		aligned = (uintptr_t) rawCopy % __alignof__(long double) == 0;
		XCTAssertTrue(aligned, @"copy is not aligned for long double");
		if(aligned)
			{
			copy = rawCopy;
			XCTAssertTrue(copy->value == 1.25L, @"long double not copied");
			}
		[rawCopy release];
		}
	[obj release];
}


- (void) testAllocationCount
{
	Class aClass = [AllocationTestObject class];
	NSUInteger before = __NSGetAllocatedObjects();
	id obj = NSAllocateObject(aClass, 0, NSDefaultMallocZone());
	NSUInteger afterAlloc = __NSGetAllocatedObjects();
	id copy = obj ? NSCopyObject(obj, 0, NSDefaultMallocZone()) : nil;
	NSUInteger afterCopy = __NSGetAllocatedObjects();
	BOOL allocated = obj != nil, copied = copy != nil;
	NSUInteger afterCopyRelease, afterRelease, afterOverflow;
	id failed;

	[copy release];
	afterCopyRelease = __NSGetAllocatedObjects();
	[obj release];
	afterRelease = __NSGetAllocatedObjects();
	failed = NSAllocateObject(aClass, (NSUInteger) -1, NSDefaultMallocZone());
	afterOverflow = __NSGetAllocatedObjects();

	// Take all snapshots before assertions can allocate temporary objects.
	XCTAssertTrue(allocated, @"allocation failed");
	XCTAssertTrue(copied, @"copy failed");
	XCTAssertEqual(afterAlloc, before + 1, @"allocation count");
	XCTAssertEqual(afterCopy, before + 2, @"copy count");
	XCTAssertEqual(afterCopyRelease, before + 1, @"copy release count");
	XCTAssertEqual(afterRelease, before, @"release count");
	XCTAssertTrue(failed == nil, @"overflow allocation must fail");
	XCTAssertEqual(afterOverflow, before, @"rejected allocation count");
}


- (void) testConcurrentRefCounts
{
	id obj = [AllocationTestObject new];
	NSUInteger expected = RefCountWorkers * RefCountIterations;
	NSUInteger increased, remaining;
	BOOL incremented, decremented = NO;
	XCTAssertNotNil(obj, @"allocation failed");
	if(!obj)
		return;

	// Keep the initial reference in the main thread.
	incremented = runRefCountWorkers(obj, incrementRefCounts);
	increased = NSGetExtraRefCount(obj);
	if(incremented && increased == expected)
		decremented = runRefCountWorkers(obj, decrementRefCounts);
	remaining = NSGetExtraRefCount(obj);

	if(remaining == 0)
		[obj release];
	else
		NSDeallocateObject(obj); // test object has no owned ivars

	XCTAssertTrue(incremented, @"increment workers failed");
	XCTAssertEqual(increased, expected, @"lost increments");
	XCTAssertTrue(decremented, @"decrement workers failed or released the last reference");
	XCTAssertEqual(remaining, (NSUInteger) 0, @"lost decrements");
}


- (void) testConcurrentAllocationCount
{
	struct allocation_batch *batches = calloc(AllocationWorkers, sizeof(*batches));
	Class aClass = [AllocationTestObject class];
	NSUInteger before, afterAlloc, afterRelease, i;
	BOOL allocated, released;

	XCTAssertTrue(batches != NULL, @"batch allocation failed");
	if(!batches)
		return;
	for(i=0; i<AllocationWorkers; i++)
		batches[i].aClass = aClass;

	before = __NSGetAllocatedObjects();
	allocated = runAllocationWorkers(batches, allocateBatch);
	afterAlloc = __NSGetAllocatedObjects();
	released = runAllocationWorkers(batches, releaseBatch);
	// Also clean up batches whose release worker could not be started.
	for(i=0; i<AllocationWorkers; i++)
		releaseBatch(&batches[i]);
	afterRelease = __NSGetAllocatedObjects();
	free(batches);

	XCTAssertTrue(allocated, @"allocation workers failed");
	XCTAssertTrue(released, @"deallocation workers failed");
	XCTAssertEqual(afterAlloc, before + (NSUInteger) AllocationWorkers * AllocationIterations,
		@"concurrent allocations lost counter increments");
	XCTAssertEqual(afterRelease, before, @"concurrent deallocations lost counter decrements");
}

@end

static NSUInteger poolDrainDeallocCount;

@interface PoolDrainTestObject : NSObject
{
@public
	BOOL spawn;
}
@end

@implementation PoolDrainTestObject

- (void) dealloc
{
	poolDrainDeallocCount++;
	if(spawn)
		[[PoolDrainTestObject new] autorelease];
	[super dealloc];
}

@end

@interface AutoreleasePoolTest : XCTestCase
@end

@implementation AutoreleasePoolTest

- (void) testAutoreleaseDuringDrain
{
	NSUInteger pass, i;
	for(pass=0; pass<2; pass++)
		{
		NSAutoreleasePool *pool = [NSAutoreleasePool new];
		poolDrainDeallocCount = 0;
		for(i=0; i<40; i++)
			{
			PoolDrainTestObject *obj = [PoolDrainTestObject new];
			obj->spawn = YES;
			[obj autorelease];
			}
		[pool release];
		XCTAssertEqual(poolDrainDeallocCount, (NSUInteger) 80,
			@"objects autoreleased during pool drain must also be released");
		}
}


- (void) testThreadWithOnlyCachedPools
{
	NSThread *thread = [NSThread new];
	NSThread *current = [NSThread currentThread];
	struct autorelease_thread_vars *from = &current->_autorelease_vars;
	struct autorelease_thread_vars *to = &thread->_autorelease_vars;
	NSAutoreleasePool *pool = [NSAutoreleasePool new];
	NSUInteger count, before, after, i;

	// Fill more than one array before returning the pool to the cache.
	for(i=0; i<40; i++)
		[[NSObject new] autorelease];
	[pool release];

	// Model an exiting thread that has already closed all its pools.
	// Transfer only inactive pools, leaving the active stack untouched.
	count = from->pool_cache_count;
	to->pool_cache = from->pool_cache;
	to->pool_cache_count = count;
	to->pool_cache_size = from->pool_cache_size;
	from->pool_cache = NULL;
	from->pool_cache_count = 0;
	from->pool_cache_size = 0;

	before = __NSGetAllocatedObjects();
	[thread release];
	after = __NSGetAllocatedObjects();

	XCTAssertTrue(count > 0, @"expected at least one cached pool");
	XCTAssertEqual(before - after, count + 1,
		@"thread and all cached pool objects must be freed");

	// The current thread must still be able to create and cache pools.
	pool = [NSAutoreleasePool new];
	[pool release];
	XCTAssertTrue(from->pool_cache_count > 0, @"cache did not recover");
}


@end

enum thread_exit_mode { ReturnFromThread, ExitWithPthread, ExitWithNSThread };

struct native_thread_test
{
	NSThread *thread;
	NSUInteger deallocations;
	BOOL stable;
	BOOL multiThreaded;
	enum thread_exit_mode exitMode;
};

@interface NativeThreadTestObject : NSObject
{
@public
	struct native_thread_test *test;
	BOOL spawn;
}
@end

@implementation NativeThreadTestObject

- (void) dealloc
{
	test->deallocations++;
	if([NSThread currentThread] != test->thread)
		test->stable = NO;
	if(spawn)
		{
		NativeThreadTestObject *obj = [NativeThreadTestObject new];
		obj->test = test;
		[obj autorelease];
		}
	[super dealloc];
}

@end

static void *nativeThreadTest(void *arg)
{
	struct native_thread_test *test = arg;
	NSAutoreleasePool *pool = [NSAutoreleasePool new];
	NSAutoreleasePool *child;
	NativeThreadTestObject *obj;

	// Creating a pool must work even before explicitly asking for NSThread.
	test->thread = [[NSThread currentThread] retain];
	test->stable = test->thread != nil;
	test->multiThreaded = [NSThread isMultiThreaded];
	child = [NSAutoreleasePool new];
	obj = [NativeThreadTestObject new];
	obj->test = test;
	[obj autorelease];
	[child release]; // leave an inactive pool in the cache

	obj = [NativeThreadTestObject new];
	obj->test = test;
	[obj autorelease]; // leave the root pool active at exit
	obj = [NativeThreadTestObject new];
	obj->test = test;
	obj->spawn = YES;
	[[test->thread threadDictionary] setObject:obj forKey:@"NativeThreadTest"];
	[obj release]; // dictionary owns this object

	if([NSThread currentThread] != test->thread ||
		test->thread->_autorelease_vars.current_pool != pool)
		test->stable = NO;
	if(test->exitMode == ExitWithPthread)
		pthread_exit(NULL);
	if(test->exitMode == ExitWithNSThread)
		{
		[NSThread exit];
		test->stable = NO; // exit must not return
		}
	return NULL;
}

// objc_thread_detach does not expose a joinable pthread handle. Use
// a test-only TLS destructor to signal after Foundation's explicit cleanup.
struct managed_thread_test
{
	struct native_thread_test native;
	pthread_key_t key;
	pthread_mutex_t lock;
	pthread_cond_t condition;
	BOOL done;
	BOOL checkOwnership;
	BOOL started;
	BOOL proceed;
	BOOL ownershipStable;
	NSUInteger targetDeallocations;
	NSUInteger argumentDeallocations;
};

static void managedThreadFinished(void *arg)
{
	struct managed_thread_test *test = arg;
	pthread_mutex_lock(&test->lock);
	test->done = YES;
	pthread_cond_signal(&test->condition);
	pthread_mutex_unlock(&test->lock);
}

// Caller must hold test->lock. Fail fast rather than return while a
// detached worker could still use the stack.
static void waitManagedThreadFlag(struct managed_thread_test *test, BOOL *flag)
{
	struct timeval now;
	struct timespec deadline;
	gettimeofday(&now, NULL);
	deadline.tv_sec = now.tv_sec + 10;
	deadline.tv_nsec = now.tv_usec * 1000;
	while(!*flag)
		{
		int rc = pthread_cond_timedwait(&test->condition, &test->lock, &deadline);
		if(rc != 0 && !*flag)
			{
			fprintf(stderr, "managed thread wait failed: %d\n", rc);
			abort();
			}
		}
}

@interface ManagedThreadTestTarget : NSObject
{
@public
	struct managed_thread_test *test;
	BOOL isArgument;
}
- (void) run:(id)argument;
@end

@implementation ManagedThreadTestTarget

- (void) run:(id)argument
{
	struct managed_thread_test *context = test;
	if(pthread_setspecific(context->key, context) != 0)
		abort();
	if(context->checkOwnership)
		{
		ManagedThreadTestTarget *arg = argument;
		pthread_mutex_lock(&context->lock);
		context->started = YES;
		pthread_cond_signal(&context->condition);
		waitManagedThreadFlag(context, &context->proceed);
		pthread_mutex_unlock(&context->lock);
		if(test != context || !arg || arg->test != context || !arg->isArgument)
			context->ownershipStable = NO;
		}
	nativeThreadTest(&context->native);
	if(context->checkOwnership)
		{
		// On normal return also exercise launch-object cleanup with
		// no active pool left. Explicit exit takes the other path.
		NSThread *thread = context->native.thread;
		while(thread->_autorelease_vars.current_pool)
			[thread->_autorelease_vars.current_pool release];
		}
}

- (void) dealloc
{
	if(test->checkOwnership)
		{
		if([NSThread currentThread] != test->native.thread)
			test->ownershipStable = NO;
		if(isArgument)
			test->argumentDeallocations++;
		else
			test->targetDeallocations++;
		// Deallocation must have a usable pool even during thread exit.
		[[NSObject new] autorelease];
		}
	[super dealloc];
}

@end

struct main_thread_test
{
	NSThread *mainThread;
	BOOL valid;
};

static void *mainThreadTest(void *arg)
{
	struct main_thread_test *test = arg;
	// Merely asking for the main thread must not adopt the worker as it.
	test->mainThread = [NSThread mainThread];
	NSThread *current = [NSThread currentThread];
	test->valid = current != nil && current != test->mainThread &&
		![NSThread isMainThread] && ![current isMainThread] &&
		[test->mainThread isMainThread];
	return NULL;
}

struct run_loop_thread_test
{
	NSRunLoop *loop;
	NSRunLoop *mainLoop;
	BOOL stable;
};

static void *runLoopThreadTest(void *arg)
{
	struct run_loop_thread_test *test = arg;
	NSAutoreleasePool *pool = [NSAutoreleasePool new];
	unsigned i;
	test->loop = [[NSRunLoop currentRunLoop] retain];
	test->mainLoop = [NSRunLoop mainRunLoop];
	test->stable = test->loop != nil;
	for(i=0; i<10000; i++)
		if([NSRunLoop currentRunLoop] != test->loop ||
			[NSRunLoop mainRunLoop] != test->mainLoop)
			{
			test->stable = NO;
			break;
			}
	[pool release];
	return NULL;
}

@interface NativeThreadTest : XCTestCase
@end

@implementation NativeThreadTest

- (void) verifyThreadTest:(struct native_thread_test *)test
	mainThread:(NSThread *)mainThread pool:(NSAutoreleasePool *)mainPool
{
	XCTAssertTrue(test->stable, @"NSThread identity changed or exit returned");
	XCTAssertNotNil(test->thread, @"thread was not registered");
	if(!test->thread)
		return;
	XCTAssertTrue(test->thread != mainThread, @"threads share an identity");
	XCTAssertEqual(test->deallocations, (NSUInteger) 4,
		@"active pool and dictionary objects must be released");
	XCTAssertTrue(test->thread->_autorelease_vars.current_pool == nil,
		@"active pool remained after exit");
	XCTAssertTrue(test->thread->_autorelease_vars.pool_cache == NULL,
		@"pool cache remained after exit");
	XCTAssertTrue([NSThread currentThread] == mainThread &&
		mainThread->_autorelease_vars.current_pool == mainPool,
		@"worker changed main thread state");
	[test->thread release];
}

- (void) testNativeThreadLifecycle
{
	NSThread *mainThread = [NSThread currentThread];
	NSAutoreleasePool *mainPool = mainThread->_autorelease_vars.current_pool;
	unsigned pass;
	for(pass=0; pass<3; pass++)
		{
		struct native_thread_test test = { 0 };
		pthread_t thread;
		int rc;
		test.exitMode = (enum thread_exit_mode) pass;
		rc = pthread_create(&thread, NULL, nativeThreadTest, &test);
		XCTAssertEqual(rc, 0, @"pthread_create");
		if(rc != 0)
			return;
		if(pthread_join(thread, NULL) != 0)
			abort(); // the worker may still refer to the stack

		[self verifyThreadTest:&test mainThread:mainThread pool:mainPool];
		}
}

- (void) testManagedThreadLifecycle
{
	NSThread *mainThread = [NSThread currentThread];
	NSAutoreleasePool *mainPool = mainThread->_autorelease_vars.current_pool;
	unsigned pass;
	for(pass=0; pass<2; pass++)
		{
		struct managed_thread_test test = { 0 };
		ManagedThreadTestTarget *target = [ManagedThreadTestTarget new];
		test.native.exitMode = pass ? ExitWithNSThread : ReturnFromThread;
		if(pthread_key_create(&test.key, managedThreadFinished) != 0 ||
			pthread_mutex_init(&test.lock, NULL) != 0 ||
			pthread_cond_init(&test.condition, NULL) != 0)
			abort();

		target->test = &test;
		[NSThread detachNewThreadSelector:@selector(run:) toTarget:target withObject:nil];

		pthread_mutex_lock(&test.lock);
		waitManagedThreadFlag(&test, &test.done);
		pthread_mutex_unlock(&test.lock);

		pthread_key_delete(test.key);
		pthread_cond_destroy(&test.condition);
		pthread_mutex_destroy(&test.lock);
		[self verifyThreadTest:&test.native mainThread:mainThread pool:mainPool];
		[target release];
		}
}


- (void) testDetachedThreadOwnership
{
	NSThread *mainThread = [NSThread currentThread];
	NSAutoreleasePool *mainPool = mainThread->_autorelease_vars.current_pool;
	unsigned pass;
	for(pass=0; pass<2; pass++)
		{
		struct managed_thread_test test = { 0 };
		ManagedThreadTestTarget *target = [ManagedThreadTestTarget new];
		ManagedThreadTestTarget *argument = [ManagedThreadTestTarget new];
		BOOL targetRetained, argumentRetained;

		test.native.exitMode = pass ? ExitWithNSThread : ReturnFromThread;
		test.checkOwnership = YES;
		test.ownershipStable = YES;
		if(pthread_key_create(&test.key, managedThreadFinished) != 0 ||
			pthread_mutex_init(&test.lock, NULL) != 0 ||
			pthread_cond_init(&test.condition, NULL) != 0)
			abort();

		target->test = argument->test = &test;
		argument->isArgument = YES;
		[NSThread detachNewThreadSelector:@selector(run:) toTarget:target withObject:argument];

		pthread_mutex_lock(&test.lock);
		waitManagedThreadFlag(&test, &test.started);
		targetRetained = [target retainCount] > 1;
		argumentRetained = [argument retainCount] > 1;
		// Keep the caller's references on an unfixed implementation
		// so that the test fails without dereferencing freed objects.
		if(targetRetained && argumentRetained)
			{
			[target release];
			[argument release];
			target = argument = nil;
			}
		test.proceed = YES;
		pthread_cond_signal(&test.condition);
		waitManagedThreadFlag(&test, &test.done);
		pthread_mutex_unlock(&test.lock);

		pthread_key_delete(test.key);
		pthread_cond_destroy(&test.condition);
		pthread_mutex_destroy(&test.lock);
		XCTAssertTrue(targetRetained, @"thread did not retain its target");
		XCTAssertTrue(argumentRetained, @"thread did not retain its argument");
		XCTAssertTrue(test.ownershipStable, @"launch object used the wrong thread");
		XCTAssertEqual(test.targetDeallocations, (NSUInteger) 1,
			@"target must be released at thread exit");
		XCTAssertEqual(test.argumentDeallocations, (NSUInteger) 1,
			@"argument must be released at thread exit");
		[target release];
		[argument release];
		[self verifyThreadTest:&test.native mainThread:mainThread pool:mainPool];
		}
}

- (void) testMainThreadIdentity
{
	struct main_thread_test test = { 0 };
	pthread_t worker;
	int rc = pthread_create(&worker, NULL, mainThreadTest, &test);
	XCTAssertEqual(rc, 0, @"pthread_create");
	if(rc != 0)
		return;
	if(pthread_join(worker, NULL) != 0)
		abort();

	NSThread *main = [NSThread mainThread];
	XCTAssertNotNil(main, @"main thread missing");
	XCTAssertTrue(main == test.mainThread, @"main thread identity changed");
	XCTAssertTrue(main == [NSThread currentThread], @"wrong main thread object");
	XCTAssertTrue([NSThread isMainThread] && [main isMainThread],
		@"main thread not recognized");
	XCTAssertTrue(test.valid, @"worker confused with main thread");
}

- (void) testRunLoopIdentity
{
	enum { Workers = 4 };
	struct run_loop_thread_test tests[Workers] = { { 0 } };
	pthread_t threads[Workers];
	unsigned i, j, started;
	NSRunLoop *mainLoop;

	// Ask for the main loop in workers, possibly before the main thread.
	for(started=0; started<Workers; started++)
		if(pthread_create(&threads[started], NULL, runLoopThreadTest,
			&tests[started]) != 0)
			break;
	for(i=0; i<started; i++)
		if(pthread_join(threads[i], NULL) != 0)
			abort();
	mainLoop = [NSRunLoop mainRunLoop];
	XCTAssertEqual(started, (unsigned) Workers, @"pthread_create");
	XCTAssertNotNil(mainLoop, @"main run loop missing");
	XCTAssertTrue([NSRunLoop currentRunLoop] == mainLoop,
		@"main thread has the wrong run loop");
	for(i=0; i<started; i++)
		{
		XCTAssertTrue(tests[i].stable, @"worker run loop changed");
		XCTAssertTrue(tests[i].mainLoop == mainLoop, @"main run loop changed");
		XCTAssertTrue(tests[i].loop != mainLoop, @"worker uses main run loop");
		for(j=0; j<i; j++)
			XCTAssertTrue(tests[i].loop != tests[j].loop, @"workers share a run loop");
		}
	for(i=0; i<started; i++)
		[tests[i].loop release];
}

@end


// Run the two transition tests in separate otest processes to exercise
// both first-transition paths. If already multithreaded, expect no repeat.
@interface ThreadStatusObserver : NSObject
{
@public
	NSUInteger notifications;
	BOOL flagWasSet;
	NSThread *notificationThread;
}
- (void) becameMultiThreaded:(NSNotification *)notification;
@end

@implementation ThreadStatusObserver

- (void) becameMultiThreaded:(NSNotification *)notification
{
	notifications++;
	flagWasSet = [NSThread isMultiThreaded];
	[notificationThread release];
	notificationThread = [[NSThread currentThread] retain];
}

- (void) dealloc
{
	[notificationThread release];
	[super dealloc];
}

@end

struct thread_status_test
{
	BOOL flag;
	NSThread *thread;
};

static void *readThreadStatus(void *arg)
{
	struct thread_status_test *test = arg;
	// Do not create a pool or ask for currentThread before the status query.
	test->flag = [NSThread isMultiThreaded];
	test->thread = [[NSThread currentThread] retain];
	return NULL;
}

@interface NativeThreadStatusTest : XCTestCase
@end

@implementation NativeThreadStatusTest

- (void) testNativeThreadTransition
{
	BOOL initiallyMultiThreaded = [NSThread isMultiThreaded];
	ThreadStatusObserver *observer = [ThreadStatusObserver new];
	unsigned pass;
	fprintf(stderr, "thread status initially %s\n",
		initiallyMultiThreaded ? "YES" : "NO");
	[[NSNotificationCenter defaultCenter] addObserver:observer
		selector:@selector(becameMultiThreaded:)
		name:NSWillBecomeMultiThreadedNotification object:nil];
	for(pass=0; pass<2; pass++)
		{
		enum { Workers = 4 };
		pthread_t threads[Workers];
		struct thread_status_test tests[Workers] = { { 0 } };
		unsigned started, i;
		BOOL notifiedOnWorker = NO;

		// Several native threads may register during the first transition.
		for(started=0; started<Workers; started++)
			if(pthread_create(&threads[started], NULL, readThreadStatus,
				&tests[started]) != 0)
				break;
		for(i=0; i<started; i++)
			if(pthread_join(threads[i], NULL) != 0)
				abort();
		XCTAssertEqual(started, (unsigned) Workers, @"pthread_create");
		for(i=0; i<started; i++)
			{
			XCTAssertTrue(tests[i].flag, @"native thread not detected");
			if(observer->notificationThread == tests[i].thread)
				notifiedOnWorker = YES;
			[tests[i].thread release];
			}
		XCTAssertTrue([NSThread isMultiThreaded], @"thread status was reset");
		if(!initiallyMultiThreaded && pass == 0)
			{
			XCTAssertTrue(observer->flagWasSet, @"flag not set during notification");
			XCTAssertTrue(notifiedOnWorker,
				@"notification was not delivered on a registering thread");
			}
		XCTAssertEqual(observer->notifications,
			(NSUInteger) (initiallyMultiThreaded ? 0 : 1), @"transition notification count");
		}
	[[NSNotificationCenter defaultCenter] removeObserver:observer];
	[observer release];
}

@end

@interface ManagedThreadStatusTest : XCTestCase
@end

@implementation ManagedThreadStatusTest

- (void) testManagedThreadTransition
{
	BOOL initiallyMultiThreaded = [NSThread isMultiThreaded];
	NSThread *mainThread = [NSThread currentThread];
	ThreadStatusObserver *observer = [ThreadStatusObserver new];
	unsigned pass;
	fprintf(stderr, "thread status initially %s\n",
		initiallyMultiThreaded ? "YES" : "NO");
	[[NSNotificationCenter defaultCenter] addObserver:observer
		selector:@selector(becameMultiThreaded:)
		name:NSWillBecomeMultiThreadedNotification object:nil];
	for(pass=0; pass<2; pass++)
		{
		struct managed_thread_test test = { 0 };
		ManagedThreadTestTarget *target = [ManagedThreadTestTarget new];
		if(pthread_key_create(&test.key, managedThreadFinished) != 0 ||
			pthread_mutex_init(&test.lock, NULL) != 0 ||
			pthread_cond_init(&test.condition, NULL) != 0)
			abort();
		target->test = &test;
		[NSThread detachNewThreadSelector:@selector(run:) toTarget:target withObject:nil];
		pthread_mutex_lock(&test.lock);
		waitManagedThreadFlag(&test, &test.done);
		pthread_mutex_unlock(&test.lock);
		pthread_key_delete(test.key);
		pthread_cond_destroy(&test.condition);
		pthread_mutex_destroy(&test.lock);
		XCTAssertTrue(test.native.multiThreaded, @"managed worker did not see flag");
		XCTAssertTrue([NSThread isMultiThreaded], @"thread status was reset");
		if(!initiallyMultiThreaded)
			{
			XCTAssertTrue(observer->flagWasSet, @"flag not set during notification");
			XCTAssertTrue(observer->notificationThread == mainThread,
				@"notification must be delivered on the launching thread");
			}
		XCTAssertEqual(observer->notifications,
			(NSUInteger) (initiallyMultiThreaded ? 0 : 1), @"transition notification count");
		[test.native.thread release];
		[target release];
		}
	[[NSNotificationCenter defaultCenter] removeObserver:observer];
	[observer release];
}

@end


@interface NotificationRemovalObserver : NSObject
{
@public
	NSUInteger calls;
}
- (void) received:(NSNotification *)notification;
@end

@implementation NotificationRemovalObserver

- (void) received:(NSNotification *)notification
{
	calls++;
}

@end

@interface NotificationRemovalTest : XCTestCase
@end

@implementation NotificationRemovalTest

- (void) testRemoveObservers
{
	NSNotificationCenter *center = [NSNotificationCenter new];
	NotificationRemovalObserver *a = [NotificationRemovalObserver new];
	NotificationRemovalObserver *b = [NotificationRemovalObserver new];
	NSObject *sender = [NSObject new];

	[center removeObserver:a]; // empty tables
	[center addObserver:a selector:@selector(received:) name:@"TestRemoval" object:nil];
	[center addObserver:a selector:@selector(received:) name:@"TestRemoval" object:sender];
	[center addObserver:b selector:@selector(received:) name:@"TestRemoval" object:nil];
	[center postNotificationName:@"TestRemoval" object:sender];
	XCTAssertEqual(a->calls, (NSUInteger) 2, @"both registrations must receive");
	XCTAssertEqual(b->calls, (NSUInteger) 1, @"second observer");

	[center removeObserver:a name:@"TestRemoval" object:sender];
	[center postNotificationName:@"TestRemoval" object:sender];
	XCTAssertEqual(a->calls, (NSUInteger) 3, @"only wildcard registration remains");
	XCTAssertEqual(b->calls, (NSUInteger) 2, @"second observer unaffected");

	[center removeObserver:a];
	[center removeObserver:a]; // no matching registration
	[center postNotificationName:@"TestRemoval" object:sender];
	XCTAssertEqual(a->calls, (NSUInteger) 3, @"removed observer still notified");
	XCTAssertEqual(b->calls, (NSUInteger) 3, @"second observer remains");

	[center removeObserver:b];
	[center postNotificationName:@"TestRemoval" object:sender];
	XCTAssertEqual(b->calls, (NSUInteger) 3, @"last observer still notified");
	[center release];
	[sender release];
	[a release];
	[b release];
}

@end

#endif

@interface FunctionsTest : XCTestCase {
	
}

@end

@implementation FunctionsTest

- (void) test10_NSRect
{
	NSRect rect=NSMakeRect(10, 20, 30, 42.2);
	XCTAssertEqual(rect.origin.x, (CGFloat) 10., @"rect.origin.x");
	XCTAssertEqual(rect.origin.y, (CGFloat) 20., @"rect.origin.y");
	XCTAssertEqual(rect.size.width, (CGFloat) 30., @"rect.size.width");
	XCTAssertEqual(rect.size.height, (CGFloat) 42.2, @"rect.size.height");
	XCTAssertEqual(NSZeroRect.origin.x, (CGFloat) 0., @"rect.origin.x");
	XCTAssertEqual(NSZeroRect.origin.y, (CGFloat) 0., @"rect.origin.y");
	XCTAssertEqual(NSZeroRect.size.width, (CGFloat) 0., @"rect.size.width");
	XCTAssertEqual(NSZeroRect.size.height, (CGFloat) 0., @"rect.size.height");
	XCTAssertEqual(NSMinX(rect), (CGFloat) 10., @"NSMinX");
	XCTAssertEqual(NSMidX(rect), (CGFloat) 25., @"NSMidX");
	XCTAssertEqual(NSMaxX(rect), (CGFloat) 40., @"NSMaxX");
	XCTAssertEqual(NSMinY(rect), (CGFloat) 20., @"NSMinY");
	XCTAssertEqual(NSMidY(rect), (CGFloat) 41.1, @"NSMidY");
	XCTAssertEqual(NSMaxY(rect), (CGFloat) 62.2, @"NSMaxY");
	XCTAssertEqual(NSWidth(rect), (CGFloat) 30., @"NSWidth");
	XCTAssertEqual(NSHeight(rect), (CGFloat) 42.2, @"NSHeight");
	XCTAssertTrue(NSIsEmptyRect(NSZeroRect), @"NSIsEmptyRect");
	XCTAssertFalse(NSIsEmptyRect(rect), @"NSIsEmptyRect");
	XCTAssertTrue(NSEqualRects(rect, rect), @"NSIsEmptyRect");
	XCTAssertFalse(NSEqualRects(rect, NSZeroRect), @"NSEqualRects");
	XCTAssertEqualObjects(NSStringFromRect(rect), @"{{10, 20}, {30, 42.200000000000003}}", @"NSStringFromRect");
	XCTAssertTrue(NSEqualRects(NSRectFromString(@"{{10, 20}, {30, 42.2}}"), rect), @"NSStringFromRect");
	XCTAssertTrue(NSEqualRects(NSRectFromString(@" { { 1e1, 20.000}, { 0030, 42.200}  }  "), rect), @"NSStringFromRect");
	// check wrapping into NSValue
	// check intersection
	// check inset
	// check union (with empty and non-empty rect)
	// check containsRect
	// check NSDivideRect
	rect=NSMakeRect(10, 20, -30, 42.2);
	XCTAssertTrue(NSIsEmptyRect(rect), @"NSIsEmptyRect");	// negative width is empty
	rect=NSMakeRect(10, 20, -30, -42.2);
	XCTAssertTrue(NSIsEmptyRect(rect), @"NSIsEmptyRect");	// negative height is empty
	rect=NSMakeRect(10, 20, 0, -42.2);
	XCTAssertTrue(NSIsEmptyRect(rect), @"NSIsEmptyRect");	// zero with is empty
}

- (void) test20_NSPoint
{
	NSPoint point=NSMakePoint(10, 20.2);
	XCTAssertEqual(point.x, (CGFloat) 10., @"point.x");
	XCTAssertEqual(point.y, (CGFloat) 20.2, @"point.y");
	XCTAssertEqual(NSZeroPoint.x, (CGFloat) 0., @"point.x");
	XCTAssertEqual(NSZeroPoint.y, (CGFloat) 0., @"point.y");
	XCTAssertTrue(NSEqualPoints(point, point), @"NSEqualPoints");
	XCTAssertFalse(NSEqualPoints(point, NSZeroPoint), @"NSEqualPoints");
	XCTAssertEqualObjects(NSStringFromPoint(point), @"{10, 20.199999999999999}", @"NSStringFromPoint");
	XCTAssertTrue(NSEqualPoints(NSPointFromString(@"{10, 20.2}"), point), @"NSEqualPoints");
	XCTAssertTrue(NSEqualPoints(NSPointFromString(@"  { 1e1, 20.200}  "), point), @"NSEqualPoints");
}

- (void) test30_NSSize
{
	NSSize size=NSMakeSize(10, 20.2);
	XCTAssertEqual(size.width, (CGFloat) 10., @"");
	XCTAssertEqual(size.height, (CGFloat) 20.2, @"");
	XCTAssertEqual(NSZeroSize.width, (CGFloat) 0., @"");
	XCTAssertEqual(NSZeroSize.height, (CGFloat) 0., @"");
	XCTAssertTrue(NSEqualSizes(size, size), @"");
	XCTAssertFalse(NSEqualSizes(size, NSZeroSize), @"");
	XCTAssertEqualObjects(NSStringFromSize(size), @"{10, 20.199999999999999}", @"");
	XCTAssertTrue(NSEqualSizes(NSSizeFromString(@"{10, 20.2}"), size), @"");
	XCTAssertTrue(NSEqualSizes(NSSizeFromString(@"  { 1e1, 20.200}  "), size), @"");
}

// same for NSSize, NSPoint, NSRange
// check point in rect (corner cases!), location in range 

- (void) test60_User_and_Home
{
	if(getenv("LOGNAME"))
		XCTAssertEqualObjects(NSUserName(), [NSString stringWithUTF8String:getenv("LOGNAME")], @"");
#ifdef __mySTEP__
	XCTAssertEqualObjects(NSHomeDirectory(), @"/Users/user", @"");
	XCTAssertEqualObjects(NSHomeDirectoryForUser(NSUserName()), @"/Users/user", @"");
#else
	XCTAssertEqualObjects(NSHomeDirectory(), [NSString stringWithUTF8String:getenv("HOME")], @"");
	XCTAssertEqualObjects(NSHomeDirectoryForUser(NSUserName()), [NSString stringWithUTF8String:getenv("HOME")], @"");
#endif
	XCTAssertNotNil(NSHomeDirectoryForUser(@"root"), @"");
	XCTAssertNil(NSHomeDirectoryForUser(@"*unknown-user*"), @"");
	XCTAssertEqualObjects(NSOpenStepRootDirectory(), @"/", @"");
	// XCTAssertEqual(NSTemporaryDirectory(), @"/", @"");
}

- (void) test70_SearchPathForDirectories
{
	XCTAssertEqualObjects(NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, NO), ([NSArray arrayWithObjects:@"~/Documents", nil]), @"");
	XCTAssertEqualObjects(NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES), ([NSArray arrayWithObjects:[NSHomeDirectory() stringByAppendingPathComponent:@"Documents"], nil]), @"");
}

- (void) test80_encoding
{ // this is more like a compiler test...
	XCTAssertTrue(strcmp(@encode(char), @encode(signed char)) == 0, @"");
	XCTAssertFalse(strcmp(@encode(char), @encode(unsigned char)) == 0, @"");
	XCTAssertTrue(strcmp(@encode(int), @encode(signed int)) == 0, @"");
	XCTAssertFalse(strcmp(@encode(int), @encode(unsigned int)) == 0, @"");
}

- (void) test91_NSString_value
{ // nil object method calls
	id obj=@"0";
	XCTAssertEqualObjects([obj self], @"0", @"");
	XCTAssertEqual([obj boolValue], NO, @"");
	XCTAssertEqual([obj intValue], 0, @"");
	XCTAssertThrows([obj longValue], @"");	/* -[NSString longValue] does not exist */
	XCTAssertEqual([obj longLongValue], 0ll, @"");
	XCTAssertEqual([obj floatValue], 0.0f, @"");
	XCTAssertEqual([obj doubleValue], 0.0, @"");
	obj=@"3.14";
	XCTAssertEqualObjects([obj self], @"3.14", @"");
	XCTAssertEqual([obj boolValue], YES, @"");
	XCTAssertEqual([obj intValue], 3, @"");
	XCTAssertThrows([obj longValue], @"");	/* -[NSString longValue] does not exist */
	XCTAssertEqual([obj longLongValue], 3ll, @"");
	XCTAssertEqual([obj floatValue], 3.14f, @"");
	XCTAssertEqual([obj doubleValue], 3.14, @"");
}

- (void) test92_nil_value
{ // nil object method calls
	id obj=nil;
	XCTAssertEqualObjects([obj self], nil, @"");
	XCTAssertEqual([obj boolValue], NO, @"");
	XCTAssertEqual([obj intValue], 0, @"");
	XCTAssertEqual([obj longValue], 0l, @"");
	/* these are known to fail on all Debian */
	XCTAssertEqual([obj longLongValue], 0ll, @"known to fail");
	/* these are known to fail on Debian-i386 */
	XCTAssertEqual([obj floatValue], 0.0f, @"known to fail");
	XCTAssertEqual([obj doubleValue], 0.0, @"known to fail");
}

- (void) test90_selectors
{ // selectors and equality
	SEL s=NSSelectorFromString(@"test90_selectors");
#if 1 // this was from debugging Debian-i386
	NSLog(@"%@ -- %@", NSStringFromSelector(s), NSStringFromSelector(@selector(test90_selectors)));
	NSLog(@"1: %@", sel_isEqual(s, @selector(test90_selectors))?@"YES":@"NO");
	NSLog(@"2: %@", sel_isEqual(s, @selector(test91_NSString_value))?@"YES":@"NO");
	NSLog(@"3: %@", sel_isEqual(@selector(test90_selectors), @selector(test91_NSString_value))?@"YES":@"NO");
	NSLog(@"4: %@", !sel_isEqual(@selector(test90_selectors), @selector(test91_NSString_value))?@"YES":@"NO");
	NSLog(@"1: %d", sel_isEqual(s, @selector(test90_selectors)));
	NSLog(@"2: %d", sel_isEqual(s, @selector(test91_NSString_value)));
	NSLog(@"3: %d", sel_isEqual(@selector(test90_selectors), @selector(test91_NSString_value)));
	NSLog(@"4: %d", !sel_isEqual(@selector(test90_selectors), @selector(test91_NSString_value)));
#endif
	XCTAssertTrue(sel_isEqual(s, @selector(test90_selectors)), @"");
	XCTAssertTrue(sel_isEqual(_cmd, @selector(test90_selectors)), @"");
	XCTAssertTrue(sel_isEqual(_cmd, s), @"");
	XCTAssertFalse(sel_isEqual(_cmd, @selector(test91_NSString_value)), @"");
	XCTAssertFalse(sel_isEqual(@selector(test90_selectors), @selector(test91_NSString_value)), @"");
//	XCTAssertTrue(sel_isEqual(@selector(test90_selectors), @selector(test91_NSString_value)), @"");
//	XCTAssertFalse(sel_isEqual(@selector(test91_NSString_value), @selector(test91_NSString_value)), @"");
	XCTAssertTrue(sel_isEqual(@selector(test91_NSString_value), @selector(test91_NSString_value)), @"");
	// check if we can create nil selectors, empty selectors (""), "unknown" selctors, UTF8 selectors etc.
	// Note: on Debian-i386, SEL are not simple C-Strings
}
// NSMakeRange - test for corner cases (0 start + 0 length, >0 start + 0 length, negative start + negative length, maxint start + >0 length etc.)

@end
