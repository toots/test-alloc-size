(* Generate dune rules for benchmark sizes *)

let min_size = 100
let max_size = 4096
let step = 100

let sizes =
  let rec loop acc n =
    if n > max_size then List.rev acc
    else loop (n :: acc) (n + step)
  in
  let sizes = loop [] min_size in
  (* Make sure we include max_size if step doesn't land on it *)
  if List.hd (List.rev sizes) <> max_size then
    sizes @ [max_size]
  else
    sizes

let () =
  (* Generate individual rules - paths relative to bench subdirectory *)
  List.iter (fun size ->
    Printf.printf {|
(rule
 (deps ../bench.exe)
 (target result_%d.dat)
 (action (with-stdout-to %%{target} (run ../bench.exe %d))))
|} size size
  ) sizes;

  (* Generate combine rule *)
  let deps = String.concat " " (List.map (fun s -> Printf.sprintf "result_%d.dat" s) sizes) in
  let cats = String.concat "\n    " (List.map (fun s -> Printf.sprintf "(cat result_%d.dat)" s) sizes) in

  Printf.printf {|
(rule
 (deps %s)
 (target results.dat)
 (action
  (with-stdout-to %%{target}
   (progn
    (echo "# alloc_size wall_time cpu_time peak_memory\n")
    %s))))

(rule
 (alias bench)
 (deps results.dat ../plot.gp)
 (targets results.png)
 (action (run gnuplot ../plot.gp)))
|} deps cats
