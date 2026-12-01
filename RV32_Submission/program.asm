# RV32I program corresponding exactly to program.hex.
# Assemble as RV32I without compressed instructions; place .text at address 0.
# All instructions below are real instructions, not pseudo-instructions.
# Lnn denotes instruction index nn; its byte address is 4*nn.
.text
.globl _start
_start:
L00: addi x1, x0, 10
L01: addi x2, x0, 20
L02: add x3, x1, x2
L03: sw x3, 0(x0)
L04: lw x4, 0(x0)
L05: beq x3, x4, L07
L06: addi x5, x0, 1       # Must be skipped.
L07: jal x6, L09
L08: addi x5, x0, 2       # Must be skipped.
L09: lui x7, 0x12345
L10: auipc x8, 1
L11: addi x9, x0, -1
L12: slt x10, x9, x1
L13: sltu x11, x9, x1
L14: slli x12, x1, 2
L15: srli x13, x9, 4
L16: srai x14, x9, 4
L17: sb x9, 4(x0)
L18: lb x15, 4(x0)
L19: lbu x16, 4(x0)
L20: sh x9, 6(x0)
L21: lh x17, 6(x0)
L22: lhu x18, 6(x0)
L23: sub x19, x2, x1
L24: and x20, x1, x2
L25: or x21, x1, x2
L26: xor x22, x1, x2
L27: addi x23, x0, 1
L28: sll x24, x1, x23
L29: srl x25, x9, x23
L30: sra x26, x9, x23
L31: slti x27, x9, 0
L32: sltiu x28, x9, 1
L33: andi x29, x9, 0x55
L34: ori x30, x0, 0x55
L35: xori x31, x30, 15
L36: bne x1, x2, L38
L37: addi x5, x0, 3       # Must be skipped.
L38: blt x9, x1, L40
L39: addi x5, x0, 4       # Must be skipped.
L40: bge x2, x1, L42
L41: addi x5, x0, 5       # Must be skipped.
L42: bltu x1, x9, L44
L43: addi x5, x0, 6       # Must be skipped.
L44: bgeu x9, x1, L46
L45: addi x5, x0, 7       # Must be skipped.
L46: addi x23, x0, 197    # Address of L49 (196) with bit 0 set.
L47: jalr x6, 0(x23)      # Target becomes 196; return address is 192.
L48: addi x5, x0, 8       # Must be skipped.
L49: addi x0, x0, 123     # Must not change x0.
L50: beq x1, x2, L52      # Not taken.
L51: bne x1, x1, L53      # Not taken.
L52: blt x2, x1, L54      # Not taken.
L53: bge x9, x1, L55      # Not taken.
L54: bltu x9, x1, L56     # Not taken.
L55: bgeu x1, x9, L57     # Not taken.
L56: addi x23, x0, 3
L57: addi x23, x23, -1
L58: bne x23, x0, L57
L59: jal x0, L59          # Intentional final loop at PC=0xEC.
