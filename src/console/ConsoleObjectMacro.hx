package console;

import haxe.macro.TypeTools;
import haxe.macro.Expr.Field;
import haxe.macro.Context;
import haxe.macro.Expr.TypePath;

class ConsoleObjectMacro {
	public static var defClasses:Array<haxe.macro.Type.ClassType> = [];

	macro static function build():Array<Field> {
		var c = Context.getLocalClass().get();

		var fields = Context.getBuildFields();

		var vmInstallExprs = [];
		var vmDocExprs = [];

		var className = c.name;
		var parentClass = c.superClass;
		var parentClassName = parentClass != null ? parentClass.t.get().name : null;

		// Console method support
		for (field in fields) {
			switch (field.kind) {
				case FFun(f):
					if (field.meta != null) {
						for (meta in field.meta) {
							if (meta.name != ":consoleMethod")
								continue;

							var fnName = field.name;
							var funUsage:String = "";
							var minArgs = 0;
							var maxArgs = 0;
							for (param in meta.params) {
								switch (param.expr) {
									case EBinop(OpAssign, {expr: EConst(CIdent("usage"))}, {expr: EConst(CString(s, kind))}):
										funUsage = s;
									case EBinop(OpAssign, {expr: EConst(CIdent("minArgs"))}, {expr: EConst(CInt(v))}):
										minArgs = Std.parseInt(v);
									case EBinop(OpAssign, {expr: EConst(CIdent("maxArgs"))}, {expr: EConst(CInt(v))}):
										maxArgs = Std.parseInt(v);
									case EBinop(OpAssign, {expr: EConst(CIdent("name"))}, {expr: EConst(CString(s, kind))}):
										fnName = s;
									case _:
										continue;
								}
							}

							switch (f.ret) {
								case TPath({name: retType}):
									var installExpr = macro {
										vmObj.addConsoleMethod($v{className}, $v{fnName}, $v{funUsage}, $v{minArgs}, $v{maxArgs},
											$i{retType + "CallbackType"}((vm, s, arr) -> $i{field.name}(vm, cast s, arr)));
									}
									vmInstallExprs.push(installExpr);
									var docExpr = macro {
										docList.push({funcname: $v{fnName}, funcusage: $v{funUsage}});
									}
									vmDocExprs.push(docExpr);
								case _:
									continue;
							}
						}
					}
				case _:
					false;
			}
		}

		var p:TypePath = {
			pack: c.pack,
			name: c.name
		};

		var cls = macro class {
			@:keep
			static function __init__() {
				console.ConsoleObjectConstructors.register({
					className: $v{className},
					superClassName: $v{parentClassName},
					constructor: () -> new $p(),
					installFunc: (vmObj) -> install(vmObj),
					docFunc: () -> gatherDocs()
				});
			}

			public static function install(vmObj:VM) {
				$b{vmInstallExprs}
			}

			public static function gatherDocs() {
				var docList:Array<{funcname:String, funcusage:String}> = [];
				$b{vmDocExprs} return {
					classname: $v{className},
					doesextends: $v{parentClassName != null},
					extendsclass: $v{parentClassName == null ? "" : parentClassName},
					classfuncs: docList
				};
			}
		}

		fields = fields.concat(cls.fields);

		if (fields.filter(x -> x.name == "getClassName").length == 0) {
			var cls = macro class {
				public override function getClassName() {
					return $v{className};
				}

				override function assignClassName() {
					this.className = $v{className};
				}
			}

			fields = fields.concat(cls.fields);
		}

		return fields;
	}
}
