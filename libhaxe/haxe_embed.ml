(* The compilation server without the socket, for libhaxe.c *)
open Server

let sctx = lazy (
	let sctx = ServerCompilationContext.create false in
	enable_cache_mode sctx;
	sctx
)

(* Compiles with the arguments, one per line. Gives if it worked and the messages *)
let compile args =
	let out = Buffer.create 0 in
	let has_error = ref false in
	let write s = if s = "\x02\n" then has_error := true else Buffer.add_string out s in
	begin try
		let sctx = Lazy.force sctx in
		(* Text after \001 is the unsaved file, for "@0" requests of editors *)
		let args = match String.index_opt args '\001' with
			| Some i ->
				current_stdin := Some (String.sub args (i + 1) (String.length args - i - 1));
				String.sub args 0 i
			| None ->
				args
		in
		process sctx (Communication.create_pipe sctx write) (Helper.parse_hxml_data args)
	with e ->
		has_error := true;
		Buffer.add_string out (Printexc.to_string e)
	end;
	current_stdin := None;
	(not !has_error, Buffer.contents out)

let () = Callback.register "haxe_compile" compile
