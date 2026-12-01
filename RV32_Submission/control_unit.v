`timescale 1ns/1ps
module control_unit (
    input [31:0] inst,
    input BrEq, BrLT,
    output reg PCSel, RegWEn, BrUn, ASel, BSel, MemRW, is_jalr,
    output reg [2:0] ImmSel,
    output reg [3:0] ALUSel,
    output reg [1:0] WBSel
);
    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;
    reg valid;

    assign opcode = inst[6:0];
    assign funct3 = inst[14:12];
    assign funct7 = inst[31:25];

    always @(*) begin
        PCSel = 0;
        RegWEn = 0;
        BrUn = 0;
        ASel = 0;
        BSel = 0;
        MemRW = 0;
        is_jalr = 0;
        ImmSel = 3'b000;
        ALUSel = 4'b0000;
        WBSel = 2'b01;
        valid = 0;

        case (opcode)
            // R-type arithmetic and logic.
            7'b0110011: begin
                RegWEn = 1;
                valid = (funct7 == 7'b0000000) ||
                        ((funct7 == 7'b0100000) &&
                         ((funct3 == 3'b000) || (funct3 == 3'b101)));
                case (funct3)
                    3'b000: ALUSel = inst[30] ? 4'b0001 : 4'b0000;
                    3'b001: ALUSel = 4'b0010;
                    3'b010: ALUSel = 4'b0011;
                    3'b011: ALUSel = 4'b0100;
                    3'b100: ALUSel = 4'b0101;
                    3'b101: ALUSel = inst[30] ? 4'b0111 : 4'b0110;
                    3'b110: ALUSel = 4'b1000;
                    3'b111: ALUSel = 4'b1001;
                endcase
            end

            // I-type arithmetic and logic.
            7'b0010011: begin
                valid = 1;
                RegWEn = 1;
                BSel = 1;
                ImmSel = 3'b000;
                case (funct3)
                    3'b000: ALUSel = 4'b0000; // ADDI always adds.
                    3'b001: begin
                        ALUSel = 4'b0010;
                        valid = (funct7 == 7'b0000000);
                    end
                    3'b010: ALUSel = 4'b0011;
                    3'b011: ALUSel = 4'b0100;
                    3'b100: ALUSel = 4'b0101;
                    3'b101: begin
                        ALUSel = inst[30] ? 4'b0111 : 4'b0110;
                        valid = (funct7 == 7'b0000000) ||
                                (funct7 == 7'b0100000);
                    end
                    3'b110: ALUSel = 4'b1000;
                    3'b111: ALUSel = 4'b1001;
                endcase
            end

            // Loads: LB, LH, LW, LBU, LHU.
            7'b0000011: begin
                valid = (funct3 == 3'b000) || (funct3 == 3'b001) ||
                        (funct3 == 3'b010) || (funct3 == 3'b100) ||
                        (funct3 == 3'b101);
                RegWEn = 1;
                BSel = 1;
                ImmSel = 3'b000;
                ALUSel = 4'b0000;
                WBSel = 2'b00;
            end

            // Stores: SB, SH, SW.
            7'b0100011: begin
                valid = (funct3 == 3'b000) || (funct3 == 3'b001) ||
                        (funct3 == 3'b010);
                BSel = 1;
                ImmSel = 3'b001;
                ALUSel = 4'b0000;
                MemRW = 1;
            end

            // Branches use the ALU to compute PC + immediate.
            7'b1100011: begin
                ASel = 1;
                BSel = 1;
                ImmSel = 3'b010;
                ALUSel = 4'b0000;
                BrUn = (funct3 == 3'b110) || (funct3 == 3'b111);
                case (funct3)
                    3'b000: begin valid = 1; PCSel = BrEq;  end // BEQ
                    3'b001: begin valid = 1; PCSel = !BrEq; end // BNE
                    3'b100: begin valid = 1; PCSel = BrLT;  end // BLT
                    3'b101: begin valid = 1; PCSel = !BrLT; end // BGE
                    3'b110: begin valid = 1; PCSel = BrLT;  end // BLTU
                    3'b111: begin valid = 1; PCSel = !BrLT; end // BGEU
                    default: begin valid = 0; PCSel = 0; end
                endcase
            end

            // JAL.
            7'b1101111: begin
                valid = 1;
                PCSel = 1;
                RegWEn = 1;
                ASel = 1;
                BSel = 1;
                ImmSel = 3'b100;
                ALUSel = 4'b0000;
                WBSel = 2'b10;
            end

            // JALR.
            7'b1100111: begin
                valid = (funct3 == 3'b000);
                PCSel = 1;
                RegWEn = 1;
                BSel = 1;
                is_jalr = 1;
                ImmSel = 3'b000;
                ALUSel = 4'b0000;
                WBSel = 2'b10;
            end

            // LUI.
            7'b0110111: begin
                valid = 1;
                RegWEn = 1;
                BSel = 1;
                ImmSel = 3'b011;
                ALUSel = 4'b1010;
            end

            // AUIPC.
            7'b0010111: begin
                valid = 1;
                RegWEn = 1;
                ASel = 1;
                BSel = 1;
                ImmSel = 3'b011;
                ALUSel = 4'b0000;
            end
            default: valid = 0;
        endcase

        // No writes or redirects for unsupported instructions.
        if (!valid) begin
            PCSel = 0;
            RegWEn = 0;
            BrUn = 0;
            ASel = 0;
            BSel = 0;
            MemRW = 0;
            is_jalr = 0;
            ImmSel = 3'b000;
            ALUSel = 4'b0000;
            WBSel = 2'b01;
        end
    end
endmodule
