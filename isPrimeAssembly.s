// Ethan O'Connor
// 11/9/2025
// Project 1

	.global isPrimeAssembly

// Save registers, save parameters, 
isPrimeAssembly:
	// Save current register state for restoring once done (good practice in case main.c is using those registers)
	// Exclamation ensures sp - 16 occurs before the store.
	stp     x29, x30, [sp, #-16]!  
	add     x29, sp, xzr		  // save Frame Pointer (FP)
	stp     x19, x20, [sp, #-16]!
	stp     x21, x22, [sp, #-16]!
	stp     x23, x24, [sp, #-16]!
	
	// Note: All (stp xM, xN, [sp, #-16]!)-esk instr.s are replacable with these calls:
	// SUB sp, sp, #16
	// STR xM, [sp, #0]
	// STR xN, [sp, #8]
	// Essentially, move SP back 16, store the two registers on the stack. They are logically equivalent. 

	// Save passed in parameters
	add     x19, x0,  xzr      // a[] address
	add     x20, x1,  xzr      // prime[] address
	add     x21, x2,  xzr      // comp[] address
	add     x22, x3,  xzr      // len[] address

	// Fill the prime[] array with 0's equal to the length of a[] (ex. eight individual 0's if len(a)=8)
	cbz     x22, after_zero_p
	add     x0,  x20, xzr      // set temp x0 to the prime base
	add     x1,  x22, xzr      // temp x1 to len of a[]

zero_p:
	str     xzr, [x0], #8	   // write 0, advance pointer by 1 value
	subs    x1,  x1,  #1	   // minus 1 from len(a) (keep count updated)
	b.ne    zero_p			   // loop until count = 0

after_zero_p:
	// Fill composite[] with zeros (same idea as zero_p above)
	add     x0,  x21, xzr      // temp ptr = comp base
	add     x1,  x22, xzr      // count = len

zero_c:
	cbz     x1,  iter_start	   // Same idea: fill with 0's until count = 0
	str     xzr, [x0], #8	   // 
	subs    x1,  x1,  #1
	b.ne    zero_c

// Initial setup done
// Time to sort the a[] array into prime / composite

iter_start:
	add     x23, xzr, xzr       // start at i = 0

main_loop:
	cmp     x23, x22		    // have I reached last value? (i = len(a)?)
	b.cs    done			    // if so: im done!

	lsl x10, x23, #3		    // Setup x10 to be the pointer to the next a[] value ((x10 = i*8) is the same as (x10 = i << 3))
	add x10, x19, x10		    // x10 = base of a[] + i*8 (basically set to first/next variable in a[])
	ldr x9, [x10]			    // load i'th element of a[] into x9

	cmp     x9,  #2				// Skip values < 2. (according to verbiage of the assignment, just ignore them completely?)
	b.lo    next_iter			

	add     x24, x9,  xzr		// Save x9 into x24, prevents clobbering by bl 

	add     x0,  x9,  xzr 		// save a[i] into x0 for bl call
	bl      isPrime2					

	cbz     w0,  store_c		// Check returned value from isPrime2 (if w0 = 0, element is composite, skip to store_c)

store_p:
	str     x24, [x20], #8		// Store a[i] into prime current address, add 8 to prime[]'s address (for next value)
	b       next_iter

store_c:						
	str     x24, [x21], #8		// Same idea, store a[i] into composite[]'s address, add 8 to composite[]'s address (for next value)

next_iter:						
	add     x23, x23, #1		// i + 1, ensure iteration num updates after one loop
	b       main_loop			// and of course loop

done:
	// Restore registers (prevent issues in main.c, also good practice to get used to)
	ldp     x23, x24, [sp], #16		
	ldp     x21, x22, [sp], #16		// This is a similar idea as stp: instead of store pair
	ldp     x19, x20, [sp], #16		// we want to load the pair, THEN increment the memory. (load first, then increment)
	ldp     x29, x30, [sp], #16		
	ret							// since values were written to memory, no need to return anything.


// isPrime2, helper for main function. calculates prime / not prime.
//   Input is X0 = a[i]
//   Output is W0, 1 if prime, 0 if composite

	.type   isPrime2, %function		// helps show isPrime2 nicely in gdb

isPrime2:
	// No need to check for < 2, already done in main_loop

	cmp     x0,  #2					// if a[i] = 2, prime  (x0 is a[i])
	b.eq    prime

	and     x9,  x0,  #1			// If a[i] & 1 == 1, it's odd
	cbz     x9,  not_prime			// So if it's 0, its even, branch and set as not_prime

	lsr     x10, x0,  #1            // it's odd, divide by 2 (1 bit shift right = /2) (x10 is a[i]/2)
	movz    w9,  #3                 // loads 3 into lower 32 bits of x9 using w9 (x9 is divisor)

div_loop:

	cmp     x9,  x10				// if divisor > (a[i]/2), it's prime (starts at 3)
	b.hi    prime
									// math to calculate prime or not:
	udiv    x11, x0,  x9            // integer = (a[i]/2) / divisor, discards remainder (x11 is "integer")
	msub    x12, x11, x9,  x0       // remainder = (a[i]/2) - (integer * divisor). (x12 is "remainder")
	
	cbz     x12, not_prime			// if remainder 0, it's not prime (clean divisor found). label as not_prime

	add     x9,  x9,  #2            // if remainder isnt 0, do divisor + 2 to check next possible value (skip even values)
	b       div_loop

prime:
	movz    w0,  #1                 // only reaches this point if divisor > a[i]/2 (divisor iterates + by 2)
	ret								// I know you said dont use mov but it works good here

not_prime:
	movz    w0,  #0                 // if divisor found, return 0 (label not prime.)
	ret
