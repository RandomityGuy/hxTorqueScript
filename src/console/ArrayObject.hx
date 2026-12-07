package console;

@:keep
class ArrayObject extends SimObject {
	var entries:Array<String> = [];

	public function new() {
		super();
	}

	@:consoleMethod(usage = "array.addEntry(%entry) - add an entry to the array", minArgs = 3, maxArgs = 3)
	public static function addEntry(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		thisObj.entries.push(args[2]);
	}

	@:consoleMethod(usage = "array.replaceEntryByIndex(%index, %entry) - replace an entry at an index", minArgs = 4, maxArgs = 4)
	public static function replaceEntryByIndex(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		var index = Std.parseInt(args[2]);
		if (index >= 0 && index < thisObj.entries.length)
			thisObj.entries[index] = args[3];
	}

	@:consoleMethod(usage = "array.removeEntryByIndex(%index) - remove an entry at index", minArgs = 3, maxArgs = 3)
	public static function removeEntryByIndex(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		var index = Std.parseInt(args[2]);
		if (index >= 0 && index < thisObj.entries.length)
			thisObj.entries.splice(index, 1);
	}

	@:consoleMethod(usage = "array.removeEntry(%index) - remove an entry at index", minArgs = 3, maxArgs = 3)
	public static function removeEntry(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		var index = Std.parseInt(args[2]);
		if (index >= 0 && index < thisObj.entries.length)
			thisObj.entries.splice(index, 1);
	}

	@:consoleMethod(usage = "array.removeEntryByContents(%entry) - remove an entry", minArgs = 3, maxArgs = 3)
	public static function removeEntryByContents(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		thisObj.entries.remove(args[2]);
	}

	@:consoleMethod(usage = "array.removeMatching(%entry) - remove an entry", minArgs = 3, maxArgs = 3)
	public static function removeMatching(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		thisObj.entries.remove(args[2]);
	}

	@:consoleMethod(usage = "array.clear() - clear the array", minArgs = 2, maxArgs = 2)
	public static function clear(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		thisObj.entries.resize(0);
	}

	@:consoleMethod(usage = "array.swap(%index1, %index2) - swap entries", minArgs = 4, maxArgs = 4)
	public static function swap(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		var index1 = Std.parseInt(args[2]);
		var index2 = Std.parseInt(args[3]);
		if (index1 >= 0 && index1 < thisObj.entries.length && index2 >= 0 && index2 < thisObj.entries.length) {
			var tmp = thisObj.entries[index1];
			thisObj.entries[index1] = thisObj.entries[index2];
			thisObj.entries[index2] = tmp;
		}
	}

	@:consoleMethod(usage = "array.getEntry(%index) - get an entry at index", minArgs = 3, maxArgs = 3)
	public static function getEntry(vm:VM, thisObj:ArrayObject, args:Array<String>):String {
		var index = Std.parseInt(args[2]);
		if (index >= 0 && index < thisObj.entries.length)
			return thisObj.entries[index];
		else
			return "";
	}

	@:consoleMethod(usage = "array.getEntryByIndex(%index) - get an entry at index", minArgs = 3, maxArgs = 3)
	public static function getEntryByIndex(vm:VM, thisObj:ArrayObject, args:Array<String>):String {
		var index = Std.parseInt(args[2]);
		if (index >= 0 && index < thisObj.entries.length)
			return thisObj.entries[index];
		else
			return "";
	}

	@:consoleMethod(usage = "array.getSize() - get size of the array", minArgs = 2, maxArgs = 2)
	public static function getSize(vm:VM, thisObj:ArrayObject, args:Array<String>):Int {
		return thisObj.entries.length;
	}

	@:consoleMethod(usage = "array.contains(%entry) - check if array contains this entry", minArgs = 3, maxArgs = 3)
	public static function contains(vm:VM, thisObj:ArrayObject, args:Array<String>):Bool {
		return thisObj.entries.contains(args[2]);
	}

	@:consoleMethod(usage = "array.containsEntry(%entry) - check if array contains this entry", minArgs = 3, maxArgs = 3)
	public static function containsEntry(vm:VM, thisObj:ArrayObject, args:Array<String>):Bool {
		return thisObj.entries.contains(args[2]);
	}

	@:consoleMethod(usage = "array.sort([%compareFn]) - sort the array, optionally based on comparator", minArgs = 2, maxArgs = 3)
	public static function sort(vm:VM, thisObj:ArrayObject, args:Array<String>):Void {
		if (args.length == 2)
			thisObj.entries.sort(Reflect.compare);
		if (args.length == 3) {
			// Custom torquescript fn
			thisObj.entries.sort((a, b) -> {
				return Std.parseInt(vm.callFunction(null, [args[2], a, b]));
			});
		}
	}

	public override function processArguments(args:Array<String>):Bool {
		// Add all args to entries
		for (arg in args)
			entries.push(arg);
		return super.processArguments(args);
	}
}
