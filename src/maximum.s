.section .data
  data_items:
    .long 3,67,34,222,45,75,54,34,44,33,22,11,66,0

.section .text

.globl _start

_start:
  movl $0, %edi                   # i = 0
  movl data_items(,%edi,4), %eax  # eax = data_items[0]
  movl %eax, %ebx                 # ebx = max = data_items[0]

start_loop:
  cmpl $0, %eax                   # compare eax with 0 (to check if we need to stop)
  je loop_exit
  incl %edi                       # i++
  movl data_items(,%edi,4), %eax  # eax = data_items[i]
  cmpl %ebx, %eax                 # compare max with data_items[i]. NOTE: right compare to left
  jle start_loop                  # if eax <= ebx (data_items[i] <= max), continue loop
  movl %eax, %ebx                 # max = data_items[i]
  jmp start_loop                  # repeat loop

loop_exit:
  movl $1, %eax      # syscall: exit
  # movl %ebx, %ebx  # ebx already contains the max value
  int $0x80          # software interrupt
