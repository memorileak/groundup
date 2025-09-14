.section .data

.section .text

.globl _start

_start:
  pushl $4
  call factorial
  add $4, %esp         # clean up the stack by moving esp back by 4 bytes (1 argument * 4 bytes each)
  movl %eax, %ebx      # move the return value of factorial (in eax) to ebx, which will be used as exit status
  movl $1, %eax        # syscall: exit
  int $0x80            # software interrupt

.type factorial, @function
factorial:
  pushl %ebp           # save old base pointer
  movl %esp, %ebp      # set new base pointer, which is now pointing to the stack address of the old base pointer value
                       # stack now looks like this:
                       # | arg1 (n)         | <- ebp + 8
                       # | return address   | <- ebp + 4
                       # | old ebp          | <- ebp <- esp

  movl 8(%ebp), %eax   # copy the first argument (n) to eax
  cmpl $1, %eax        # compare n with 1, if n <= 1, it's the base case
  jle base_case        # if n <= 1, jump to base_case

  decl %eax            # decrease 1 from eax (eax is now n-1)
  pushl %eax           # push (n-1) to the stack as argument for the recursive call
  call factorial       # recursive call

  movl 8(%ebp), %ebx   # copy the first argument (n) to ebx
  imull %ebx, %eax     # multiply the return value of factorial(n-1) with n (in ebx)
  jmp end_factorial    # jump to end_factorial

base_case:
  movl $1, %eax        # return 1 for base case
  jmp end_factorial

end_factorial:
  movl %ebp, %esp      # move stack pointer back to base pointer (deallocate local variables)
  popl %ebp            # restore old base pointer
  ret                  # return to caller



