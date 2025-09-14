.section .data

.section .text

.globl _start

_start:
  pushl $3          # push second argument to the stack (exponent)
  pushl $2          # push first argument to the stack (base)
  call power        # call power function. 
                    # `call` pushes return address to the stack, which is address of the next instruction after `call`

  addl $8, %esp     # clean up the stack by moving esp back by 8 bytes (2 arguments * 4 bytes each)
  pushl %eax        # push the return value of power (in eax) to the stack
  
  pushl $2          # push second argument to the stack (exponent)
  pushl $5          # push first argument to the stack (base)
  call power        # call power function

  addl $8, %esp     # clean up the stack by moving esp back by 8 bytes (2 arguments * 4 bytes each)
  popl %ebx         # pop the return value of the first power call from the stack to ebx

  addl %eax, %ebx   # add the return value of the second power call (in eax) to ebx
                    # after this, ebx contains the final result and will be returned as exit status

  movl $1, %eax     # syscall: exit
  int $0x80         # software interrupt


.type power, @function
power:
  pushl %ebp            # save old base pointer
  movl %esp, %ebp       # set new base pointer, which is now pointing to the stack address of the old base pointer value
                        # stack now looks like this:
                        # | arg2 (exponent)  | <- ebp + 12
                        # | arg1 (base)      | <- ebp + 8
                        # | return address   | <- ebp + 4
                        # | old ebp          | <- ebp <- esp

  subl $4, %esp         # allocate space for 1 local variable (result) with 4 bytes
  movl 8(%ebp), %ebx    # copy the first argument (base) to ebx
  movl 12(%ebp), %ecx   # copy the second argument (exponent) to ecx
  movl %ebx, -4(%ebp)   # result = base

power_loop_start:
  cmpl $1, %ecx         # compare exponent with 1. If exponent is 1, we are done
  je end_power          # if exponent == 1, jump to end_power
  movl -4(%ebp), %eax   # copy result to eax
  imull %ebx, %eax      # result *= base (eax = eax * ebx)
  movl %eax, -4(%ebp)   # store result back to local variable
  decl %ecx             # exponent--
  jmp power_loop_start  # repeat loop

end_power:
  movl -4(%ebp), %eax   # move result to eax (return value)
  movl %ebp, %esp       # move stack pointer back to base pointer (deallocate local variables)
  popl %ebp             # pop out the top of the stack and store the value into ebp, 
                        # which is the old base pointer value before calling this function
  ret                   # `ret` instruction will pop out the top value of the stack 
                        # and set the instruction pointer eip to that value 
                        # which is the return address has been set by the `call` instruction before
                        # after this `ret`, the stack will look like this:
                        # | arg2 (exponent)  | <- esp + 4
                        # | arg1 (base)      | <- esp
                        # This later needs to be cleaned up by the caller function, move the esp back by 8 bytes


