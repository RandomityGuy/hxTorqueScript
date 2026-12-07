package console;

#if sys
import sys.io.FileInput;
import sys.io.FileOutput;
import sys.io.File;

enum FileMode {
	Unopened;
	Read;
	Write;
}

@:keep
class FileObject extends SimObject {
	var fi:FileInput;
	var fo:FileOutput;
	var mode:FileMode;

	public function new() {
		super();
	}

	@:consoleMethod(usage = "fo.openForRead(fileName) - Open a file for reading.", minArgs = 3, maxArgs = 3)
	public static function openForRead(vm:VM, thisObj:FileObject, args:Array<String>):Bool {
		try {
			thisObj.fi = File.read(args[2]);
			thisObj.mode = Read;
			return true;
		} catch (e) {
			return false;
		}
	}

	@:consoleMethod(usage = "fo.openForWrite(fileName) - Open a file for writing.", minArgs = 3, maxArgs = 3)
	public static function openForWrite(vm:VM, thisObj:FileObject, args:Array<String>):Bool {
		try {
			thisObj.fo = File.write(args[2]);
			thisObj.mode = Write;
			return true;
		} catch (e) {
			return false;
		}
	}

	@:consoleMethod(usage = "fo.openForAppend(fileName) - Open a file for appending.", minArgs = 3, maxArgs = 3)
	public static function openForAppend(vm:VM, thisObj:FileObject, args:Array<String>):Bool {
		try {
			thisObj.fo = File.append(args[2]);
			thisObj.mode = Write;
			return true;
		} catch (e) {
			return false;
		}
	}

	@:consoleMethod(usage = "fo.isEOF() - Check if it reached end of file.", minArgs = 2, maxArgs = 2)
	public static function isEOF(vm:VM, thisObj:FileObject, args:Array<String>):Bool {
		if (thisObj.mode == Read)
			return thisObj.fi.eof();
		return false;
	}

	@:consoleMethod(usage = "fo.peekLine() - Peek a line from file.", minArgs = 2, maxArgs = 2)
	public static function peekLine(vm:VM, thisObj:FileObject, args:Array<String>):String {
		if (thisObj.mode == Read) {
			var pos = thisObj.fi.tell();
			var line = thisObj.fi.readLine();
			thisObj.fi.seek(pos, SeekBegin);
			return line;
		} else {
			return "";
		}
	}

	@:consoleMethod(usage = "fo.readLine() - Read a line from file.", minArgs = 2, maxArgs = 2)
	public static function readLine(vm:VM, thisObj:FileObject, args:Array<String>):String {
		if (thisObj.mode == Read) {
			return thisObj.fi.readLine();
		} else {
			return "";
		}
	}

	@:consoleMethod(usage = "fo.writeLine(%line) - Write a line to File", minArgs = 3, maxArgs = 3)
	public static function writeLine(vm:VM, thisObj:FileObject, args:Array<String>):Void {
		if (thisObj.mode == Write) {
			thisObj.fo.writeString(args[2] + "\r\n");
		}
	}

	@:consoleMethod(usage = "fo.close() - Close the file.", minArgs = 2, maxArgs = 2)
	public static function close(vm:VM, thisObj:FileObject, args:Array<String>):Void {
		if (thisObj.mode == Read)
			thisObj.fi.close();
		if (thisObj.mode == Write)
			thisObj.fo.close();
		thisObj.mode = Unopened;
	}
}
#end
