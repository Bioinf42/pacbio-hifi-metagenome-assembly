# pacbio-hifi-metagenome-assembly
---
## Overview
This pipeline processes PacBio HiFi long-read metagenomic DNA data. It runs read level quality control using LongQC, removes host DNA contamination by mapping to the barley reference genome using minimap2 and samtools, and assembles using metaMDBG the remaining reads into metagenomic contigs. The workflow was developed using filtered Barley root endosphere DNA samples and is packaged with Docker for reproducibility and deployment ease. 

---
## Table of Contents
- [Overview](#overview)
- [Prerequisites](#prerequisites)  
- [Repository Contents](#repository-contents)  
- [Directory structures](#directory-structures)
- [Installation](#installation)  
- [Usage](#usage)  
- [Outputs](#outputs)  
- [License](#license)  
- [Citation](#citation) 

---
## Prerequisites
- System: Linux (e.g., Ubuntu)
- Docker 
- Docker Compose

### Software included (`env.yaml`)
- `Python-3.11` : Used to support tooling/scripts in the container
- `minimap2-2.30` : Host-read mapping to the barley reference genome 
- `samtools-1.23` : BAM processing (convert/sort/index), mapping stats, and extracting host-depleted reads 
- `metaMDBG-1.2` : Assembly of host-depleted HiFi reads into metagenomic contigs 
- `wget` : Downloads the barley reference FASTA files 
- `pigz` : Faster gzip compression/decompression 

### Software included (Docker image)

- LongQC (cymbopogon/longqc:latest) : Read-level QC for PacBio HiFi long reads

---
### Hardware Recommendations 
- Multi-core CPU (12+ threads recommended)
- RAM at least 32GB
- Sufficient disk space for FASTQ and output files.

---
### Repository Contents
- docker-compose.yml: Defines the two services used in the workflow (longqc and pipeline) and mounts input/output folders.
- Dockerfile: Builds the custom pipeline image (installs tools via micromamba/conda from env.yaml).
- env.yaml: Conda environment recipe (pinned tools used by the pipeline container).
- scripts/longQC_pipe.sh: Host-run script that loops over FASTQs and runs LongQC via Docker (writes QC output to results/1_long_qc/).
- scripts/pbHiFi_metagenome_build_pipe.sh: Main end-to-end pipeline script (downloads barley reference, builds minimap2 index, maps reads, extracts host-depleted reads, assembles contigs with metaMDBG).

---
## Directory structures

The repository has the following structure upon download:

```bash
pbHiFi_metagenome_build/
├── docker-compose.yml
├── Dockerfile
├── env.yaml
├── scripts/
│   ├── longQC_pipe.sh
│   └── pbHiFi_metagenome_build_pipe.sh
├── raw_data/
├── reference/
├── results/
├── README.md
└── LICENSE
```

The repository after running the pipeline:

```bash
pbHiFi_metagenome_build/
├── docker-compose.yml
├── Dockerfile
├── env.yaml
├── scripts/
│   ├── longQC_pipe.sh
│   └── pbHiFi_metagenome_build_pipe.sh
├── raw_data/
│   ├── bc2057.hifi_reads.fastq.gz
│   ├── bc2058.hifi_reads.fastq.gz
│   └── ...
├── reference/
│   ├── Hordeum_vulgare.MorexV3_pseudomolecules_assembly.dna.nonchromosomal.fa.gz
│   ├── Hordeum_vulgare.MorexV3_pseudomolecules_assembly.dna.primary_assembly.1H.fa.gz
│   ├── ...
│   └── Barley_genome.fa.gz
├── results/
│   ├── 1_long_qc/
│   │   ├── bc2057/
│   │   ├── bc2058/
│   │   └── ...
│   ├── 2_minimap2_index/
│   │   └── ref.mmi
│   ├── 3_bam_out/
│   │   ├── bc2057_sorted.bam
│   │   ├── bc2057_sorted.bam.csi
│   │   ├── bc2057_flagstat.txt
│   │   └── ...
│   ├── 4_raw_no_host/
│   │   ├── bc2057_nohost.fastq.gz
│   │   └── ...
│   └── 5_meta_assemble_contigs/
│       ├── bc2057/
│       │   └── (metaMDBG assembly outputs, e.g. contigs FASTA)
│       └── ...
├── README.md
└── LICENSE

```
