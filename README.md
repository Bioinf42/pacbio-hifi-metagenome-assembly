# pbHiFi_metagenome_build tutorial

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
---
## Installation
Follow these steps to install all required tools and to set up your environment before running the pipeline.

1. **Clone the repository**
    
```bash
git clone https://github.com/Bioinf42/pbHiFi_metagenome_build.git
cd pbHiFi_metagenome_build
mkdir -p raw_data reference
```

2. **Make the scripts executable**

The directory name `pbHiFi_metagenome_build/`
     
```bash
chmod +x scripts/longQC_pipe.sh
chmod +x scripts/pbHiFi_metagenome_build_pipe.sh
```

3. **Barley, reference genome download**

The `scripts/pbHiFi_metagenome_build_pipe.sh` automatcally downloads the barley reference fasta files (chromosomes + non chromosomal contigs) and concatenates them into a single `Barley_genome.fa.gz` file located in the `reference/` directory.
Download location if you prefer to do this yourself:

```bash
https://ftp.ensemblgenomes.ebi.ac.uk/pub/plants/release-62/fasta/hordeum_vulgare/dna/
```

4. **Input data**

Place your input files in:
`pbHiFi_metagenome_build/raw_data`: 

The pipeline was designed to handle input data that fits these requirements:

- Pacbio HiFi long-read data
- `.fastq.gz` format 
- filename suffix: `.hifi_reads.fastq.gz`

An example input file `bc2057.hifi_reads.fastq.gz`.

---
## Usage
**Run the repository**

- Stay in the base directory `pbHiFi_metagenome_build/`, run the two scripts in the order below:

**Script 1** `scripts/longQC_pipe.sh`

- Uses Docker Compose to downlaod and run the prebuild LongQC container `cymbopogon/longqc`. It then performs read-level quality control on the input HiFi FASTQ files. To run:

```bash
bash scripts/longQC_pipe.sh
```

**Script 2** `scripts/pbHiFi_metagenome_build_pipe.sh`

- The script runs the main pipeline in the its custom container. It downloads the Barley reference genome and using minimap2 and samtools aligns the reads to remove host sequence contamination. MetaMDBG is then used to assemble the metagenomic contigs. 

- The number of threads is set to 12, these can be changed by going into the script and altering:

THREADS="${THREADS:-12}"

Build the pipelines docker image:
```bash
docker compose build pipeline
```
Run the pipeline:
```bash
docker compose run --rm -u "$(id -u)":"$(id -g)" pipeline scripts/pbHiFi_metagenome_build_pipe.sh
```

---
## Outputs 

There will be 5 output folder in the results directory produced for a successful run. 

**1_long_qc**: LongQC report for each input FASTQ, with one subfolder per sample. Summary plots and tables of read length distribution and quality.

**2_minimap2_index**: The minimap2 index built form the concatenated barley reference genome, containing ref.mmi.

**3_bam_out**: Host-mapping outputs for each sample containing `_sorted.bam` `_sorted.bam.csi` and `_flagstat.txt` containing mapping summary stats. 

**4_raw_no_host**: Contains host depleted reads for each sample, `_nohost.fastq.gz`.

**5_meta_assemble_contigs**: metaMDBG assembly outputs, one subfolder per sample. This contains the assembled metagenomic contigs.

---
## License

- **Code**: MIT License © 2025 <Matthew Jolly>. See `LICENSE`.
- **Text/docs/figures in this repo**: Creative Commons Attribution 4.0 International (**CC BY 4.0**).
- **Third-party tools and external genomes/annotations/data** remain under their own licenses/terms; follow the providers’ terms.

---
## Citation

**This repository**
- Matthew Jolly (Gifford Lab, University of Warwick). *pacbio-hifi-metagenome-assembly, barley too endosphere*


**Software**

- `minimap2-2.30` : Heng Li, Minimap2: pairwise alignment for nucleotide sequences, Bioinformatics, Volume 34, Issue 18, September 2018, Pages 3094–3100, https://doi.org/10.1093/bioinformatics/bty191
- `samtools-1.23` : Li H, Handsaker B, Wysoker A, et al. The Sequence Alignment/Map format and SAMtools. Bioinformatics. 2009;25(16):2078-2079. doi:10.1093/bioinformatics/btp352
- `metaMDBG-1.2` : Benoit, G., Raguideau, S., James, R. et al. High-quality metagenome assembly from long accurate reads with metaMDBG. Nat Biotechnol 42, 1378–1383 (2024). https://doi.org/10.1038/s41587-023-01983-6
