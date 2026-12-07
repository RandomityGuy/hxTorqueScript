package console;

import console.Namespace.NamespaceEntry;
import VM.Variable;

#if js
@:keep
class JSObject extends SimObject {
	var obj:js.lib.Object;
	var tempFields:Map<String, String> = [];
	var tempArrayFields:Map<String, Map<String, String>> = [];

	public function new() {
		super();
	}

	public override function register(vm:VM) {
		super.register(vm);
		for (key => value in tempFields) {
			setDataField(key, null, value);
		}
		tempFields.clear();
		for (akey => avalue in tempArrayFields) {
			for (key => value in avalue) {
				setDataField(akey, key, value);
			}
		}
		tempArrayFields.clear();
	}

	static function toJSObject(vm:VM, obj:String):Dynamic {
		// See if we have any existing js objects named this
		var jobj = vm.findObject(obj);
		if (jobj != null && jobj is JSObject) {
			return cast(jobj, JSObject).obj;
		} else {
			return obj;
		}
	}

	static function fromJSObject(vm:VM, obj:Dynamic):String {
		if (obj is String)
			return obj;
		if (obj is js.lib.Object) {
			// Check if we have already bound this object, so we can reuse it
			var dyn:Dynamic = cast obj;
			if (dyn.__tsObj is JSObject) {
				var dynObj = cast(dyn.__tsObj, JSObject);
				return '${dynObj.id}';
			}

			var jobj = new JSObject();
			jobj.obj = cast obj;
			jobj.bindToNativeObject();
			vm.registerObject(jobj);
			return '${jobj.id}';
		}
		return '${obj}';
	}

	public override function getDataField(field:String, arrayIdx:String):Null<String> {
		if (arrayIdx == null) {
			return fromJSObject(vm, js.Syntax.field(obj, field));
		} else {
			var dyn = js.Syntax.field(obj, field);
			return fromJSObject(vm, js.Syntax.field(dyn, arrayIdx));
		}
	}

	public override function setDataField(field:String, arrayIdx:String, value:String) {
		if (arrayIdx == null) {
			if (vm == null) {
				tempFields[field] = value;
			} else {
				var dyn:haxe.DynamicAccess<Dynamic> = cast obj;
				dyn[field] = toJSObject(vm, value);
			}
		} else {
			if (vm == null) {
				if (!tempArrayFields.exists(field))
					tempArrayFields.set(field, []);
				tempArrayFields[field][arrayIdx] = value;
			} else {
				var dyn:haxe.DynamicAccess<Dynamic> = js.Syntax.field(obj, field);
				dyn[arrayIdx] = toJSObject(vm, value);
			}
		}
	}

	public override function getMethod(methodName:String):NamespaceEntry {
		var field = js.Syntax.field(obj, methodName);
		if (field == null) {
			return null;
		}
		if (!(field is js.lib.Function)) {
			return null;
		}

		var func = cast(field, js.lib.Function);

		var entry = new NamespaceEntry(null, name, FunctionType.JSFunctionType((params) -> return callNative(func, params)), func.length + 2, 32, "", null);
		return entry;
	}

	function callNative(func:js.lib.Function, params:Array<Variable>):String {
		// [funcName, this, ... args]
		var scriptParams = params.slice(2);
		var jsParams:Array<Dynamic> = [];

		for (param in scriptParams) {
			jsParams.push(toJSObject(vm, param.getStringValue()));
		}
		var result = func.apply(obj, jsParams);
		return fromJSObject(vm, result);
	}

	public override function processArguments(args:Array<String>):Bool {
		if (args.length == 0) {
			obj = js.lib.Object.create({});
		} else {
			// The first argument is the name of the object we want to find
			var varName = args[0];
			var wnd:haxe.DynamicAccess<Dynamic> = cast js.Browser.window;
			obj = wnd[varName];
			if (obj == null)
				return false;
		}
		this.bindToNativeObject();
		return super.processArguments(args);
	}

	inline function bindToNativeObject() {
		var dyn:Dynamic = cast obj;
		dyn.__tsObj = this;
	}
}
#end

#if sys
@:keep
class JSObject extends SimObject {
	public function new() {
		super();
	}
}
#end
