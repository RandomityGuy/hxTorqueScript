package console;

@:structInit
@:publicFields
class ConsoleClassRegistration {
	var superClassName:String;
	var className:String;
	var constructor:() -> ConsoleObject;
	var installFunc:(vm:VM) -> Void;
	var docFunc:() -> {
		extendsclass: String,
		doesextends: Bool,
		classname: String,
		classfuncs: Array<{funcusage:String, funcname:String}>
	};
}

@:publicFields
class ConsoleObjectConstructors {
	static var classRegistry:Map<String, ConsoleClassRegistration> = [];

	public static function register(registration:ConsoleClassRegistration) {
		if (classRegistry == null)
			classRegistry = [];
		classRegistry.set(registration.className, registration);
	}

	public static function install(vm:VM) {
		for (className => reg in classRegistry)
			reg.installFunc(vm);
		for (className => reg in classRegistry)
			if (reg.superClassName != null)
				vm.linkNamespaces(reg.superClassName, reg.className);
	}

	public static function gatherDocs() {
		var doclist = [];
		for (className => reg in classRegistry)
			doclist.push(reg.docFunc());
		return doclist;
	}

	public static function construct(c:String) {
		var reg = classRegistry.get(c);

		if (reg != null) {
			return reg.constructor();
		}
		return null;
	}
}
