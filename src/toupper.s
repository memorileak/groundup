.section .text

######CONSTANTS######

# Linux system call numbers for x86
.equ SYS_OPEN, 5
.equ SYS_WRITE, 4
.equ SYS_READ, 3
.equ SYS_CLOSE, 6
.equ SYS_EXIT, 1

# Options for open syscall
# cat /usr/include/asm-generic/fcntl.h 
# Combine values by adding or OR-ing them
.equ O_RDONLY, 0
.equ O_CREAT_WRONLY_TRUNC, 03101  # O_APPEND | O_TRUNC | O_CREAT | O_WRONLY

# Standard file descriptors
.equ STDIN, 0
.equ STDOUT, 1
.equ STDERR, 2

# System call interrupt
.equ LINUX_SYSCALL, 0x80

.equ END_OF_FILE, 0 # EOF character

.equ NUMBER_ARGUMENTS, 2

.section .bss

# Buffer for storing data read from file and converted to uppercase write to output file
# Its size should never exceed 16000 for various reasons (Need to find out why)
.equ BUFFER_SIZE, 500
.lcomm BUFFER_DATA, BUFFER_SIZE

.section .text

# Stack positions
.equ ST_SIZE_RESERVE, 8

.equ ST_ARGV_2, 12  # Output file name
.equ ST_ARGV_1, 8   # Input file name
.equ ST_ARGV_0, 4   # Name of the program
.equ ST_ARGC, 0     # Number of arguments
.equ ST_FD_IN, -4
.equ ST_FD_OUT, -8

# When a Linux Assembly program begins, the stack is set up by the operating system and the C runtime library. The stack contains information that the program needs to execute, including the command-line arguments and environment variables. For a program taking two arguments, the stack content looks like this:
# 
# ## Stack Content
# At the point when the `_start` label (the program's entry point) is called, the stack pointer (`rsp` on x86-64) points to the top of the stack. The stack is arranged with the following items, from **lowest memory address to highest**:
# 
# * **Argument count (`argc`)**: A 64-bit integer representing the number of arguments, which is 3 in this case (program name + 2 arguments).
# * **Argument vector (`argv`)**: A series of 64-bit pointers to each command-line argument string. These pointers are stored in order, with `argv[0]` pointing to the program name, `argv[1]` pointing to the first argument, and so on.
# * **A NULL terminator**: A 64-bit null value (0) that marks the end of the `argv` array.
# * **Environment vector (`envp`)**: A series of 64-bit pointers to the environment variable strings.
# * **Another NULL terminator**: A 64-bit null value (0) that marks the end of the `envp` array.
# 
# The actual string data for the arguments and environment variables are located elsewhere on the stack, at higher memory addresses. The pointers in the `argv` and `envp` arrays simply point to these strings. This setup allows the program to easily access its command-line arguments and environment.

.globl _start

_start:
    movl %esp, %ebp                    # Save the stack pointer address to base pointer
    subl $ST_SIZE_RESERVE, %esp        # Reserve space on stack for file descriptors

open_files:
open_fd_in:
  # Setup system call to open input file
  movl $SYS_OPEN, %eax                 # syscall: sys_open
  movl ST_ARGV_1(%ebp), %ebx           # filename: input file name
  movl $O_RDONLY, %ecx                 # flags: read only
  movl $0666, %edx                     # mode (not needed for read only, but good practice)
  int $LINUX_SYSCALL                   # call kernel

store_fd_in:
  movl %eax, ST_FD_IN(%ebp)            # save the returned file descriptor to its place on stack

open_fd_out:
  # Setup system call to open output file
  movl $SYS_OPEN, %eax                 # syscall: sys_open
  movl ST_ARGV_2(%ebp), %ebx           # filename: output file name
  movl $O_CREAT_WRONLY_TRUNC, %ecx     # flags: create if not exists, write only, truncate if exists
  movl $0666, %edx                     # mode: rw-rw-rw- (read and write for everyone)
  int $LINUX_SYSCALL                   # call kernel

store_fd_out:
  movl %eax, ST_FD_OUT(%ebp)           # save the returned file descriptor to its place on stack

read_loop_begin:
  # Setup system call to read from input file
  movl $SYS_READ, %eax                  # syscall: sys_read
  movl ST_FD_IN(%ebp), %ebx             # file descriptor: input file descriptor
  movl $BUFFER_DATA, %ecx               # buffer: address of buffer to store read data
  movl $BUFFER_SIZE, %edx               # count: number of bytes to read
  int $LINUX_SYSCALL                    # call kernel

check_eof:
  cmpl $END_OF_FILE, %eax               # check if number of bytes read is 0 (EOF reached)
  jle end_read_loop                     # if EOF reached (0) or error (<0), exit loop

continue_read_loop:
  pushl $BUFFER_DATA                    # push address of buffer onto stack
  pushl %eax                            # push number of bytes read (result of the previous read system call) onto stack

  call convert_to_upper                 # call convert_to_upper function 
                                        # after this call, stack should look like this:
                                        # | arg2 (buf address) | <- esp + 4
                                        # | arg1 (buf length)  | <- esp

  popl %eax                             # pop out number of bytes read and store it in eax
  addl $4, %esp                         # restore stack pointer esp after function call

  # Setup system call to write to output file
  movl %eax, %edx                       # count: number of bytes to write (same as number of bytes read)
  movl $SYS_WRITE, %eax                 # syscall: sys_write
  movl ST_FD_OUT(%ebp), %ebx            # file descriptor: output file descriptor
  movl $BUFFER_DATA, %ecx               # buffer: address of buffer containing data to write
  int $LINUX_SYSCALL                    # call kernel
  jmp read_loop_begin                   # repeat read loop

end_read_loop:
  # Setup system call to close output file
  movl $SYS_CLOSE, %eax                 # syscall: sys_close
  movl ST_FD_OUT(%ebp), %ebx            # file descriptor: output file descriptor
  int $LINUX_SYSCALL                    # call kernel

  # Setup system call to close input file
  movl $SYS_CLOSE, %eax                 # syscall: sys_close
  movl ST_FD_IN(%ebp), %ebx             # file descriptor: input file descriptor
  int $LINUX_SYSCALL                    # call kernel

exit_program:
  # Setup system call to exit program
  movl $SYS_EXIT, %eax                  # syscall: sys_exit
  movl $0, %ebx                         # exit code: 0
  int $LINUX_SYSCALL                    # call kernel

.equ LOWERCASE_A, 'a'
.equ LOWERCASE_Z, 'z'
.equ UPPER_CONVERSION, 'A' - 'a'        # Difference between uppercase and lowercase letters

.equ ST_BUFFER, 12                      # Address of the buffer
.equ ST_BUFFER_LEN, 8                   # Length of the buffer

.type convert_to_upper, @function
convert_to_upper:
  pushl %ebp                            # Save old base pointer
  movl %esp, %ebp                       # Set new base pointer
                                        # Stack now looks like this:
                                        # | arg2 (buf address) | <- ebp + 12 
                                        # | arg1 (buf length)  | <- ebp + 8
                                        # | return address     | <- ebp + 4
                                        # | old ebp            | <- ebp <- esp


  # Setup variables initialization before loop
  movl ST_BUFFER(%ebp), %eax            # eax contains buffer address
  movl ST_BUFFER_LEN(%ebp), %ebx        # ebx contains length of the buffer
  movl $0, %edi                         # edi contains current index, i = 0

  cmpl $0, %ebx                         # compare length with 0
  je end_convert_loop                   # if length is 0, nothing to convert, exit

convert_loop:
  movb (%eax, %edi, 1), %cl             # load byte at buffer[i] into cl
  cmpb $LOWERCASE_A, %cl                # compare with 'a'
  jl next_byte                          # if cl < 'a', not a lowercase letter, skip conversion
  cmpb $LOWERCASE_Z, %cl                # compare with 'z'
  jg next_byte                          # if cl > 'z', not a lowercase letter, skip conversion
  addb $UPPER_CONVERSION, %cl           # convert to uppercase by adding the difference
  movb %cl, (%eax, %edi, 1)             # store converted byte back to buffer[i]

next_byte:
  incl %edi                             # i++
  cmpl %ebx, %edi                       # compare i with length
  jl convert_loop                       # if i < length, continue loop
  
end_convert_loop:
  movl %ebp, %esp                       # move stack pointer back to base pointer (deallocate local variables)
  popl %ebp                             # restore old base pointer
  ret                                   # return to caller
