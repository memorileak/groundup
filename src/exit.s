.section .data

.section .text

.globl _start

_start:
    movl $1, %eax # syscall: exit
    movl $0, %ebx # status: 0
    int $0x80     # software interrupt
