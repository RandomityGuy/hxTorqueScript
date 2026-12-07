package console;

@:publicFields
@:autoBuild(console.ConsoleObjectMacro.build())
@:build(console.ConsoleObjectMacro.build())
class SimObject extends ConsoleObject {
	var name:String;
	var group:SimGroup;

	var id:Int;

	public function new() {
		super();
	}

	public function findObject(name:String):SimObject {
		return null;
	}

	@:consoleMethod(usage = "obj.setName(newName) - Set the global name of the object.", minArgs = 3, maxArgs = 3)
	public static function setName(vm:VM, thisObj:SimObject, args:Array<String>):Void {
		thisObj.name = args[2];
	}

	public function getName():String {
		if (name != null)
			return name;
		else
			return '${id}';
	}

	@:consoleMethod(name = "getName", usage = "obj.getName() - Get the global name of the object.", minArgs = 2, maxArgs = 2)
	public static function getName_method(vm:VM, thisObj:SimObject, args:Array<String>):String {
		return thisObj.getName();
	}

	@:consoleMethod(name = "getClassName", usage = "obj.getClassName() - Get the name of the engine class which the object is an instance of.", minArgs = 2,
		maxArgs = 2)
	public static function getClassName_method(vm:VM, thisObj:SimObject, args:Array<String>):String {
		return thisObj.getClassName();
	}

	@:consoleMethod(name = "getFieldValue", usage = "obj.getFieldValue() - Return the value of any field", minArgs = 3, maxArgs = 3)
	public static function getFieldValue_method(vm:VM, thisObj:SimObject, args:Array<String>):String {
		return thisObj.getDataField(args[2], null);
	}

	@:consoleMethod(name = "setFieldValue", usage = "obj.setFieldValue() - Set the value of any field", minArgs = 4, maxArgs = 4)
	public static function setFieldValue_method(vm:VM, thisObj:SimObject, args:Array<String>):Void {
		thisObj.setDataField(args[2], null, args[3]);
	}

	@:consoleMethod(usage = "obj.getId() - Get the underlying unique numeric ID of the object.", minArgs = 2, maxArgs = 2)
	public static function getId(vm:VM, thisObj:SimObject, args:Array<String>):Int {
		return thisObj.id;
	}

	@:consoleMethod(usage = "obj.getGroup() - Get the group that this object is contained in.", minArgs = 2, maxArgs = 2)
	public static function getGroup(vm:VM, thisObj:SimObject, args:Array<String>):Int {
		return thisObj.group != null ? thisObj.group.id : -1;
	}

	@:consoleMethod(usage = "obj.delete() - Delete and remove the object.", minArgs = 2, maxArgs = 2)
	public static function delete(vm:VM, thisObj:SimObject, args:Array<String>):Void {
		thisObj.deleteObject();
	}

	@:consoleMethod(usage = "object.schedule(time, command, <arg1...argN>) - Delay an invocation of a method.", minArgs = 4, maxArgs = 0)
	static function schedule(vm:VM, thisObj:SimObject, args:Array<String>):Int {
		var timeDelta = Std.parseInt(args[2]);
		return vm.schedule(timeDelta, thisObj, args.slice(3));
	}

	@:consoleMethod(usage = "object.call(%method, [%args]*) - Dynamically call a method by name", minArgs = 3, maxArgs = 0)
	public static function call(vm:VM, thisObj:SimObject, args:Array<String>):String {
		return vm.callFunction(thisObj, args.slice(2));
	}

	@:consoleMethod(usage = "object.isMemberOfClass(%className) - Returns true of object is of the specified class or subclass of the specified class",
		minArgs = 3, maxArgs = 3)
	public static function isMemberOfClass(vm:VM, thisObj:SimObject, args:Array<String>):Bool {
		var classObj = Type.resolveClass(args[2]);
		if (classObj == null)
			return false;
		var current:Class<Dynamic> = Type.getClass(thisObj);
		while (current != null) {
			if (current == classObj) {
				return true;
			}
			current = Type.getSuperClass(current);
		}
		return false;
	}

	@:consoleMethod(usage = "object.isMethod(%method) - Check if a method exists for this object", minArgs = 3, maxArgs = 0)
	public static function isMethod(vm:VM, thisObj:SimObject, args:Array<String>):Bool {
		return thisObj.getMethod(args[2]) != null;
	}

	@:consoleMethod(usage = "object.isChildOfGroup(%group) - Check if object is in the specified group or subgroup of it", minArgs = 3, maxArgs = 0)
	public static function isChildOfGroup(vm:VM, thisObj:SimObject, args:Array<String>):Bool {
		var groupObj = vm.findObject(args[2]);
		if (groupObj.getClassName() != "SimGroup")
			return false;
		var simGroup:SimGroup = cast groupObj;
		var temp = thisObj.group;
		while (temp != null) {
			if (temp == simGroup)
				return true;
			temp = temp.group;
		}
		return false;
	}

	public function deleteObject() {
		if (vm != null) {
			vm.idMap.remove(this.id);
			if (vm.simObjects.exists(this.name)) {
				if (vm.simObjects.get(this.name) == this) {
					vm.simObjects.remove(this.name);
				}
			}
		}
	}

	public function assignId(id:Int) {
		this.id = id;
	}

	public function assignFieldsFrom(obj:SimObject) {
		for (field in obj.fields) {
			this.fields[field] = obj.fields[field];
		}
	}

	public function processArguments(args:Array<String>) {
		return true;
	}
}
