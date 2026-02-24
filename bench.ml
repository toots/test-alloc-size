(* Benchmark to measure memory and CPU usage for different buffer allocation sizes
   when doing pipe I/O operations with separate reader/writer threads. *)

let num_iterations = 30_000
let num_pipes = 10

let peak_memory = ref 0
let peak_memory_mutex = Mutex.create ()

let update_peak_memory () =
  let info = Mem_usage.info () in
  Mutex.lock peak_memory_mutex;
  if info.process_physical_memory > !peak_memory then
    peak_memory := info.process_physical_memory;
  Mutex.unlock peak_memory_mutex

let rec really_write fd buf off len =
  if len > 0 then begin
    let n = Unix.write fd buf off len in
    really_write fd buf (off + n) (len - n)
  end

let rec really_read fd buf off len =
  if len > 0 then begin
    let n = Unix.read fd buf off len in
    if n = 0 then failwith "unexpected EOF";
    really_read fd buf (off + n) (len - n)
  end

let writer_thread alloc_size write_fd =
  for _ = 1 to num_iterations do
    (* Allocate fresh buffer for write *)
    let write_buf = Bytes.make alloc_size 'x' in
    really_write write_fd write_buf 0 alloc_size
  done

let reader_thread alloc_size read_fd =
  for i = 1 to num_iterations do
    (* Allocate fresh buffer for read *)
    let read_buf = Bytes.create alloc_size in
    really_read read_fd read_buf 0 alloc_size;
    (* Periodically check memory *)
    if i mod 1000 = 0 then update_peak_memory ()
  done

let run_benchmark alloc_size =
  (* Create pipes *)
  let pipes = Array.init num_pipes (fun _ -> Unix.pipe ()) in

  let start_time = Unix.gettimeofday () in
  let start_cpu = Sys.time () in

  (* Start writer and reader threads for each pipe *)
  let threads = Array.concat [
    Array.map (fun (_, write_fd) ->
      Thread.create (fun () -> writer_thread alloc_size write_fd) ()
    ) pipes;
    Array.map (fun (read_fd, _) ->
      Thread.create (fun () -> reader_thread alloc_size read_fd) ()
    ) pipes;
  ] in

  (* Wait for all threads *)
  Array.iter Thread.join threads;

  let end_time = Unix.gettimeofday () in
  let end_cpu = Sys.time () in

  (* Final memory check *)
  update_peak_memory ();

  (* Close pipes *)
  Array.iter (fun (read_fd, write_fd) ->
    Unix.close read_fd;
    Unix.close write_fd
  ) pipes;

  let wall_time = end_time -. start_time in
  let cpu_time = end_cpu -. start_cpu in

  (wall_time, cpu_time, !peak_memory)

let () =
  if Array.length Sys.argv <> 2 then begin
    Printf.eprintf "Usage: %s <alloc_size>\n" Sys.argv.(0);
    exit 1
  end;

  let alloc_size = int_of_string Sys.argv.(1) in
  let (wall_time, cpu_time, peak_mem) = run_benchmark alloc_size in

  (* Output: alloc_size wall_time cpu_time peak_memory_bytes *)
  Printf.printf "%d\t%.4f\t%.4f\t%d\n" alloc_size wall_time cpu_time peak_mem
