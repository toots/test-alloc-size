set terminal png size 1200,800
set output 'results.png'

set multiplot layout 2,2 title "Pipe Allocation Benchmark Results"

set style line 1 lc rgb '#0060ad' lt 1 lw 2 pt 7 ps 0.5

# Plot 1: Wall time vs alloc size
set xlabel "Allocation Size (bytes)"
set ylabel "Wall Time (seconds)"
set title "Wall Time vs Allocation Size"
plot 'results.dat' using 1:2 smooth csplines ls 1 title "Wall Time"

# Plot 2: CPU time vs alloc size
set xlabel "Allocation Size (bytes)"
set ylabel "CPU Time (seconds)"
set title "CPU Time vs Allocation Size"
plot 'results.dat' using 1:3 smooth csplines ls 1 title "CPU Time"

# Plot 3: Peak memory vs alloc size
set xlabel "Allocation Size (bytes)"
set ylabel "Peak Memory (MiB)"
set title "Peak Memory vs Allocation Size"
plot 'results.dat' using 1:($4/1048576.0) smooth csplines ls 1 title "Peak Memory"

# Plot 4: Memory per byte of alloc size
set xlabel "Allocation Size (bytes)"
set ylabel "Memory (MiB) / Alloc Size (KiB)"
set title "Memory Efficiency"
plot 'results.dat' using 1:(($4/1048576.0)/($1/1024.0)) smooth csplines ls 1 title "MiB per KiB"

unset multiplot
