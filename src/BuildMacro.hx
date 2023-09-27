package;

#if macro
import sys.io.File;
import haxe.macro.Context;

class BuildMacro {
	public static function build() {
		Context.onAfterGenerate(() -> {
			trace("Bootstrapping js");
			var contents = File.getContent(haxe.macro.Compiler.getOutput());
			contents = StringTools.replace(contents, "__EMBED_LIB__", Scanner.escape(contents));
			File.saveContent(haxe.macro.Compiler.getOutput(), contents);
		});
	}

	public static macro function ts(markup:haxe.macro.Expr):haxe.macro.Expr {
		switch (markup) {
			case macro @:markup $v{(s : String)} :
				return macro $v{s};
			case _:
				throw "expected markup";
		}
		return null;
	}
}
#else
class BuildMacro {
	public static macro function ts(markup:haxe.macro.Expr):haxe.macro.Expr {
		switch (markup) {
			case macro @:markup $v{(s : String)} :
				var contents = s;
				contents = StringTools.replace(s, "<torquescript>", "");
				contents = StringTools.replace(s, "</torquescript>", "");
				contents = "function onRun() {" + contents + "} $ourVal = onRun();";
				var compiler = new Compiler();
				var bytesB = compiler.compile(contents);
				var vm = new VM();
				var code = new CodeBlock(vm, null);
				code.load(new BytesInput(bytesB.getBytes()));
				code.exec(0, null, null, [], false, null);
				var retVal = vm.evalState.globalVars.get("$ourVal").getStringValue();
				return macro $v{retVal};
			case _:
				throw "expected markup";
		}
		return null;
	}
}
#end
