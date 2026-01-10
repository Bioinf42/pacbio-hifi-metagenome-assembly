#Metagenomic pacbio HiFi read metagenomic contig filtering and assembly

#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

#Set the directories used in the pipeline. 
ROOT="${ROOT:-/work}"
RAW="$ROOT/raw_data"
REF="$ROOT/reference"
RES="$ROOT/results"
MMI="$ROOT/results/2_minimap2_index"
BAMO="$ROOT/results/3_bam_out"
RNH="$ROOT/results/4_raw_no_host"
MAO="$ROOT/results/5_meta_assemble_contigs"

#Make directories 
mkdir -p \
  "$ROOT" \
  "$RAW" \
  "$REF" \
  "$RES" \
  "$MMI" \
  "$BAMO" \
  "$RNH" \
  "$MAO"

#Set the default number of threads used
THREADS="${THREADS:-12}"

#Minimap2
#Minimap2 will align any barley reads in the sequencing data to the barley genome outputting a sam file with aligned reads.

#Download the barley genome files:
cd "$REF"
wget -nc https://ftp.ensemblgenomes.ebi.ac.uk/pub/plants/release-62/fasta/hordeum_vulgare/dna/Hordeum_vulgare.MorexV3_pseudomolecules_assembly.dna.nonchromosomal.fa.gz
for i in {1..7}; do
   wget -nc https://ftp.ensemblgenomes.ebi.ac.uk/pub/plants/release-62/fasta/hordeum_vulgare/dna/Hordeum_vulgare.MorexV3_pseudomolecules_assembly.dna.primary_assembly.${i}H.fa.gz
done

#Concatenate all these files into one genome file
cat Hordeum_* > Barley_genome.fa.gz

#quality check the concatenation worked
#checks gzip stream, should say zero if ok. 
gzip -t Barley_genome.fa.gz

##Minimap and samtools

minimap2 -d "$MMI/ref.mmi" "$REF/Barley_genome.fa.gz"

for i in "$RAW"/*.hifi_reads.fastq.gz; do
  j="$(basename "$i" .hifi_reads.fastq.gz)"
  
  minimap2 -t 14 -ax map-hifi "$MMI/ref.mmi" "$i" \
    | samtools view -@ 8 -b \
    | samtools sort -@ 8 -o "$BAMO/${j}_sorted.bam"

  samtools index -c "$BAMO/${j}_sorted.bam"

  #check the mapping (need to ask chatgpt to print to an output file)
  samtools flagstat "$BAMO/${j}_sorted.bam" > "$BAMO/${j}_flagstat.txt"
done


## Remove the mapped sequences from the sample:
# -f 4 means keep reads with flag 4 = unmapped

for i in "$BAMO"/*_sorted.bam; do
  j="$(basename "$i" _sorted.bam)"
  
  samtools fastq -@ 8 -f 4 "$i" | gzip > "$RNH/${j}_nohost.fastq.gz"
done


#Assemble the unmapped reads using metaMDBG 

for i in "$RNH"/*_nohost.fastq.gz; do
  j="$(basename "$i" _nohost.fastq.gz)"
  metaMDBG asm \
  --out-dir "$MAO/${j}" \
  --in-hifi "$i" \
  --threads 14
done