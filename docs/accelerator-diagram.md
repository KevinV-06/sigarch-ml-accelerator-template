# Accelerator diagram

Updated as the design is built. Built on the SIGARCH ML accelerator template.

**Colors:** green = working, yellow = in progress, gray = planned, blue = provided by the template (outside our chip)

## Whole chip

Starting target: 1 core, no scratchpad.

```mermaid
flowchart TB
  HOST["Host CPU<br/>runs the main program"]
  HBM["HBM<br/>main memory: kernels and data"]

  subgraph TOP["accel_top (our chip)"]
    CSR["Host registers<br/>accel_csr"]
    CORE["Control core<br/>fetches and runs kernel instructions"]
    VPU["Vector unit<br/>256-bit vectors of bf16"]
    MXU["Matrix unit<br/>16x16 tiles, multiply-accumulate"]
    MEM["Memory port<br/>AXI4 master"]
  end

  HOST <-->|"AXI4-Lite, 32-bit"| CSR
  CSR -->|"start, arguments"| CORE
  CORE -->|"done, error"| CSR
  CORE -->|"vector ops"| VPU
  CORE -->|"matrix ops"| MXU
  CORE <-->|"instructions, scalar data"| MEM
  VPU <-->|"vector data"| MEM
  MXU <-->|"tile data"| MEM
  MEM <-->|"AXI4, 256-bit"| HBM

  classDef done fill:#b7e4c7,stroke:#2d6a4f,color:#000
  classDef wip fill:#ffe08a,stroke:#b07d00,color:#000
  classDef plan fill:#e5e7eb,stroke:#6b7280,color:#000
  classDef given fill:#bfdbfe,stroke:#1d4ed8,color:#000
  class HOST,HBM given
  class CSR wip
  class CORE,VPU,MXU,MEM plan
```

## Inside `accel_csr`: how the host reads a register

```mermaid
flowchart LR
  Q["Question from host<br/>araddr, arvalid"]
  DEC["Address decode<br/>picks the register"]
  SLOT["Answer slot (flip-flops)<br/>rdata, rvalid"]
  A["Answer to host"]
  INV["NOT gate"]

  Q -->|"12-bit address"| DEC
  DEC -->|"32-bit value"| SLOT
  SLOT -->|"32-bit rdata"| A
  SLOT -->|"rvalid"| INV
  INV -->|"arready: slot is empty"| Q

  classDef wip fill:#ffe08a,stroke:#b07d00,color:#000
  classDef given fill:#bfdbfe,stroke:#1d4ed8,color:#000
  class Q,A given
  class DEC,SLOT,INV wip
```

The slot holds one answer at a time, so a new question is accepted only when the slot is empty.

## Progress

| Step | Test | Block it adds | Status |
|---|---|---|---|
| 1 | `hello` | Host registers | In progress |
| 2 | `vadd` | Control core, memory port, first vector ops | Planned |
| 3 | `scalar_ops`, `errors` | Remaining scalar instructions, error reporting | Planned |
| 4 | `vector_ops` | Full vector unit | Planned |
| 5 | `matmul`, `gemm`, `layouts` | Matrix unit | Planned |
| 6 | `lenet` | Everything together, then synthesis and score | Planned |
