# MIPS32 Pipeline Processor (Verilog)

## Overview
This project implements a **pipelined MIPS32 processor** in Verilog, along with a testbench to simulate instruction execution. The design demonstrates key concepts of instruction pipelining, memory initialization, and execution of basic MIPS instructions.

## Features
- 32-bit MIPS architecture
- 5-stage instruction pipeline
- Separate instruction and register memory arrays
- Support for basic instructions:
  - `ADDI` (Add Immediate)
  - `ADD` (Register addition)
  - `OR` (Bitwise OR)
  - `HLT` (Halt execution)
- Testbench included (`mips32_tb`) for simulation

## File Structure
```
├── pipe_mips32.v     # Main pipelined MIPS32 processor implementation
├── mips32_tb.v       # Testbench for simulation
```

## Requirements
To run and simulate this project, you need:
- [Icarus Verilog](http://iverilog.icarus.com/) **or** ModelSim / Xilinx Vivado
- GTKWave (optional, for waveform viewing)

## Usage
### 1. Compile the design and testbench
```bash
iverilog -o mips32_sim pipe_mips32.v mips32_tb.v
```

### 2. Run the simulation
```bash
vvp mips32_sim
```

### 3. View waveforms (optional)
```bash
gtkwave dump.vcd
```

## Example Program
The testbench (`mips32_tb.v`) initializes registers and loads the following instructions into memory:
```assembly
ADDI  R1, R0, 10     # R1 = 10
ADDI  R2, R0, 20     # R2 = 20
ADDI  R3, R0, 25     # R3 = 25
ADD   R4, R1, R2     # R4 = R1 + R2 = 30
ADD   R5, R4, R3     # R5 = R4 + R3 = 55
HLT                  # Halt execution
```

At the end of execution, register values can be observed to confirm correctness.

## Author
Developed as a learning project for **Computer Architecture & Verilog HDL**.

---

📌 Feel free to fork, improve, or use this project for educational purposes!
