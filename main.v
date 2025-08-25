`timescale 1ns / 1ps

module pipe_mips32(
    input clk1,clk2
    );
    reg[31:0] PC, IF_ID_IR, IF_ID_NPC;
    reg[31:0] ID_EX_A, ID_EX_B, ID_EX_NPC, ID_EX_IR, ID_EX_Imm;
    reg[31:0] EX_MEM_IR, EX_MEM_ALUout, EX_MEM_B, EX_MEM_cond;
    reg[31:0] MEM_WB_IR, MEM_WB_ALUout, MEM_WB_LMD;
    reg [2:0] ID_EX_TYPE, EX_MEM_TYPE, MEM_WB_TYPE;

    reg [31:0] Reg[0:31];       //register bank 32*32
    reg [31:0] Mem[0:1023];     // memory 32*1024
    
    // ISA
    parameter ADD=6'b000000, SUB=6'b000001, AND=6'b000010, OR=6'b000011, 
            SLT=6'b000100, MUL=6'b000101, HLT=6'b111111, LW=6'b001000, 
            SW=6'b001001, ADDI=6'b001010, SUBI=6'b001011, SLTI=6'b001100,
            BNEQZ=6'b001101, BEQZ=6'b001110;
    
    reg HALTED,TAKEN_BRANCH;     //made to avoid unecessary fetch from memory
    initial 
        begin
            HALTED = 0;
            TAKEN_BRANCH = 0;
            PC = 0;
        end
    
    // instruction fetch
    always@(posedge clk1)
        if(HALTED==0)
            begin
                if(((EX_MEM_IR[31:26]==BEQZ) && (EX_MEM_cond==1)) || 
                ((EX_MEM_IR[31:26]==BNEQZ) && (EX_MEM_cond==0)))
                    begin
                        IF_ID_IR      <= #2 Mem[EX_MEM_ALUout];
                        TAKEN_BRANCH  <= #2 1;
                        IF_ID_NPC     <= #2 EX_MEM_ALUout +1;
                        PC            <= #2 EX_MEM_ALUout +1;
                    end
                else
                    begin
                        IF_ID_IR      <= #2 Mem[PC];
                        IF_ID_NPC     <= #2 PC+1;
                        PC            <= #2 PC+1;
                    end
            end
    
    // instruction decode

    parameter RR_ALU=3'b000 ,RI_ALU=3'b001 ,LOAD=3'b010 ,STORE=3'b011 ,
              BRANCH=3'b100 ,HALT=3'b101;

    always@(posedge clk2)  
        if(HALTED==0)
            begin   
                case(IF_ID_IR[31:26]) 
                    ADD,SUB,SLT,MUL,AND,OR :   ID_EX_TYPE<= #2 RR_ALU;
                    ADDI,SUBI,SLTI         :   ID_EX_TYPE<= #2 RI_ALU;
                    LW                     :   ID_EX_TYPE<= #2 LOAD;
                    SW                     :   ID_EX_TYPE<= #2 STORE;
                    HLT                    :   ID_EX_TYPE<= #2 HALT;
                    default                :   ID_EX_TYPE<= #2 HALT;
                endcase

                if(IF_ID_IR[25:21]==5'b00000) ID_EX_A <= 0;
                else ID_EX_A <= #2 Reg[IF_ID_IR[25:21]];        // rs

                if(IF_ID_IR[20:16]==0) ID_EX_B <= 0;
                else ID_EX_B <= #2 Reg[IF_ID_IR[20:16]];        // rt

                ID_EX_NPC <= #2 IF_ID_NPC;
                ID_EX_IR  <= #2 IF_ID_IR;
                ID_EX_Imm <= #2 {{16{IF_ID_IR[15]}},{IF_ID_IR[15:0]}};
            end


    // instruction execute
    always@(posedge clk1)
        if(HALTED==0)
            begin
                EX_MEM_IR    <= #2 ID_EX_IR;
                EX_MEM_TYPE  <= #2 ID_EX_TYPE;
                TAKEN_BRANCH <= #2 0;

                case(ID_EX_TYPE)
                    RR_ALU :begin
                                case(ID_EX_IR[31:26])
                                    ADD :  EX_MEM_ALUout <= #2 ID_EX_A + ID_EX_B;
                                    SUB :  EX_MEM_ALUout <= #2 ID_EX_A - ID_EX_B;
                                    SLT :  EX_MEM_ALUout <= #2 ID_EX_A < ID_EX_B;   //set if less than
                                    MUL :  EX_MEM_ALUout <= #2 ID_EX_A * ID_EX_B;
                                    AND :  EX_MEM_ALUout <= #2 ID_EX_A & ID_EX_B;
                                    OR  :  EX_MEM_ALUout <= #2 ID_EX_A | ID_EX_B;
                                    default :  EX_MEM_ALUout  <=  #2 32'hxxxxxxxx;
                                endcase
                            end
                    
                    RI_ALU :begin
                                case(ID_EX_IR[31:26])
                                    ADDI : EX_MEM_ALUout <= #2 ID_EX_A + ID_EX_Imm;
                                    SUBI : EX_MEM_ALUout <= #2 ID_EX_A - ID_EX_Imm;
                                    SLTI : EX_MEM_ALUout <= #2 ID_EX_A < ID_EX_Imm;
                                    default : EX_MEM_ALUout <= #2 32'hxxxxxxxx;
                                endcase
                            end
                    
                    LOAD,STORE:begin
                                  EX_MEM_ALUout   <= #2 ID_EX_A + ID_EX_Imm;
                                  EX_MEM_B        <= #2 ID_EX_B;
                                end
                    
                    BRANCH :begin
                                EX_MEM_cond    <= #2 (ID_EX_A==0);      //JEQZ,JNEZ check the registor A
                                EX_MEM_ALUout  <= #2 ID_EX_NPC + ID_EX_Imm;
                            end
                endcase
            end

    // MEMORY ACCESS
    always@(posedge clk2)
        if(HALTED==0)
            begin
                MEM_WB_IR    <= #2 EX_MEM_IR;
                MEM_WB_TYPE  <= #2 EX_MEM_TYPE;
                case(EX_MEM_TYPE)
                    RR_ALU,RI_ALU :  MEM_WB_ALUout <= #2 EX_MEM_ALUout;
                    LOAD          :  MEM_WB_LMD    <= #2 Mem[EX_MEM_ALUout];
                    STORE         :  if(TAKEN_BRANCH==0)
                                        Mem[EX_MEM_ALUout] <= #2 EX_MEM_B;
                endcase
            end

    // write back in register
    always@(posedge clk1)
        if(TAKEN_BRANCH==0)
            begin
                case(MEM_WB_TYPE)
                    RR_ALU :  Reg[MEM_WB_IR[15:11]] <= #2 MEM_WB_ALUout;
                    RI_ALU :  Reg[MEM_WB_IR[20:16]] <= #2 MEM_WB_ALUout;
                    LOAD   :  Reg[MEM_WB_IR[20:16]] <= #2 MEM_WB_LMD;
                    HALT   :  HALTED                <= #2 1;
                endcase
            end

endmodule
