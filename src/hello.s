.equ SYS_EXIT, 1
.equ SYS_WRITE, 4
.equ LINUX_SYSCALL, 0x80

.equ STDOUT_FD, 1

.section .data
  hello_msg:
    .asciz "Hello, World!\n"

.section .text
.globl _start

_start:
  movl $0, %edi

say_hello:
  # Say Hello, World! 10 times
  movl $SYS_WRITE, %eax        # syscall: sys_write
  movl $STDOUT_FD, %ebx        # file descriptor: stdout
  movl $hello_msg, %ecx        # buffer: address of hello_msg
  movl $14, %edx               # count: number of bytes to write
  int $LINUX_SYSCALL           # call kernel

  incl %edi
  cmpl $10, %edi
  jl say_hello

exit_program:
  movl $SYS_EXIT, %eax         # syscall: sys_exit
  movl $0, %ebx                # exit code: 0
  int $LINUX_SYSCALL           # call kernel
