package;

@:expose
class Scanner {
	var source:String;

	var tokens:Array<Token> = [];

	var start = 0;
	var current = 0;
	var line = 1;

	var keywords = [
		'datablock' => TokenType.Datablock,
		'package' => TokenType.Package,
		'function' => TokenType.Function,
		'if' => TokenType.If,
		'else' => TokenType.Else,
		'while' => TokenType.While,
		'for' => TokenType.For,
		'break' => TokenType.Break,
		'continue' => TokenType.Continue,
		'case' => TokenType.Case,
		'switch' => TokenType.Switch,
		'return' => TokenType.Return,
		'new' => TokenType.New,
		'true' => TokenType.True,
		'false' => TokenType.False,
		'default' => TokenType.Default,
		'or' => TokenType.Or
	];

	public function new(s:String) {
		source = s;
	}

	public function scanTokens():Array<Token> {
		// Skip a UTF-8 BOM if present. This is content, not syntax.
		if (source.length > 0 && StringTools.fastCodeAt(source, 0) == 0xFEFF)
			current = 1;

		while (!isAtEnd()) {
			// We are at the beginning of the next lexeme.
			start = current;

			scanToken();
		}

		// The parser relies on an explicit EOF token. Without it, peeking past
		// the end yields null/undefined and truncated input can fail open.
		tokens.push(new Token(TokenType.Eof, "", null, line, current));

		return tokens;
	}

	function isAtEnd():Bool {
		return current >= source.length;
	}

	function scanToken():Void {
		var c = advance();
		switch (c) {
			case '('.code:
				addToken(TokenType.LParen);
			case ':'.code:
				addToken(match(':') ? TokenType.DoubleColon : TokenType.Colon);
			case ')'.code:
				addToken(TokenType.RParen);
			case '{'.code:
				addToken(TokenType.LBracket);
			case '}'.code:
				addToken(TokenType.RBracket);
			case ','.code:
				addToken(TokenType.Comma);
			case '.'.code:
				if (isDigit(peek()))
					number(true);
				else
					addToken(TokenType.Dot);
			case ';'.code:
				addToken(TokenType.Semicolon);
			case '['.code:
				addToken(TokenType.LeftSquareBracket);
			case ']'.code:
				addToken(TokenType.RightSquareBracket);
			case '$'.code:
				addToken(match('=') ? TokenType.StringEquals : TokenType.Dollar);
			case '?'.code:
				addToken(TokenType.QuestionMark);
			case '+'.code:
				addToken(match('=') ? TokenType.PlusAssign : match('+') ? TokenType.PlusPlus : TokenType.Plus);
			case '-'.code:
				addToken(match('=') ? TokenType.MinusAssign : match('-') ? TokenType.MinusMinus : TokenType.Minus);
			case '*'.code:
				addToken(match('=') ? TokenType.MultiplyAssign : TokenType.Multiply);
			case '/'.code:
				if (match('/')) {
					// A comment goes until the end of the line.
					var commentBegin = start;
					while (peek() != '\n'.code && !isAtEnd()) {
						advance();
					}
					addToken(TokenType.Comment(false), source.substring(commentBegin + 2, current));
				} else if (match('*')) {
					// A comment goes until "*/".
					var commentBegin = start;
					var commentLine = line;
					while (peek() != '*'.code || peekNext() != '/'.code) {
						if (isAtEnd())
							syntaxError("Unterminated block comment", commentBegin, commentLine);
						if (peek() == '\n'.code)
							line++;
						advance();
					}
					addToken(TokenType.Comment(true), source.substring(commentBegin + 2, current));
					advance(); // Consume the "*".
					advance(); // Consume the "/".
				} else
					addToken(match('=') ? TokenType.DivideAssign : TokenType.Divide);
			case '%'.code:
				addToken(match('=') ? TokenType.ModulusAssign : TokenType.Modulus);
			case '@'.code:
				addToken(TokenType.Concat);
			case "&".code:
				addToken(match('=') ? TokenType.AndAssign : match('&') ? TokenType.LogicalAnd : TokenType.BitwiseAnd);
			case "|".code:
				addToken(match('=') ? TokenType.OrAssign : match('|') ? TokenType.LogicalOr : TokenType.BitwiseOr);
			case "^".code:
				addToken(match('=') ? TokenType.XorAssign : TokenType.BitwiseXor);
			case "~".code:
				addToken(TokenType.Tilde);
			case "!".code:
				if (match('=')) {
					addToken(TokenType.NotEqual);
				} else if (match('$')) {
					if (match('=')) {
						addToken(TokenType.StringNotEquals);
					} else {
						addToken(TokenType.Not);
						addToken(TokenType.Dollar);
					}
				} else {
					addToken(TokenType.Not);
				}
			case '='.code:
				addToken(match('=') ? TokenType.Equal : TokenType.Assign);
			case '<'.code:
				addToken(match('=') ? TokenType.LessThanEqual : match('<') ? match('=') ? TokenType.ShiftLeftAssign : TokenType.LeftBitShift : TokenType.LessThan);
			case '>'.code:
				addToken(match('=') ? TokenType.GreaterThanEqual : match('>') ? match('=') ? TokenType.ShiftRightAssign : TokenType.RightBitShift : TokenType.GreaterThan);

			case '"'.code:
				string('"'.code, TokenType.String);

			case '\''.code:
				string('\''.code, TokenType.TaggedString);

			case '0'.code:
				if (match('x')) {
					hexNumber();
				} else
					number();

			case x if ('1'.code <= x && x <= '9'.code):
				number();

			case " ".code, "\r".code, "\t".code, "\x0B".code, "\x0C".code:
				// Ignore whitespace.

			case '\n'.code:
				line++;

			default:
				if (isAlpha(c)) {
					identifier();
				} else
					syntaxError('Unexpected character ${c}', start);
		}
	}

	function advance():Int {
		if (isAtEnd())
			return 0;
		return StringTools.fastCodeAt(source, current++);
	}

	function syntaxError(message:String, position:Int, ?errorLine:Int):Void {
		var tokenLine = errorLine == null ? line : errorLine;
		var end = current;
		if (end <= position)
			end = position + 1;
		if (end > source.length)
			end = source.length;
		var lexeme = position >= 0 && position <= source.length ? source.substring(position, end) : "";
		throw new SyntaxError(message, new Token(TokenType.Unknown, lexeme, null, tokenLine, position));
	}

	function peekPrev():String {
		if (current == 0)
			return "";
		return source.charAt(current - 1);
	}

	function peekPrev2():String {
		if (current <= 1)
			return "";
		return source.charAt(current - 2);
	}

	function peek():Int {
		if (isAtEnd())
			return 0;
		return StringTools.fastCodeAt(source, current);
	}

	function addToken(type:TokenType, literal:Any = null):Void {
		var text = source.substring(start, current);
		tokens.push(new Token(type, text, literal, line, start));
	}

	function match(expected:String):Bool {
		if (isAtEnd())
			return false;
		if (source.charAt(current) != expected)
			return false;

		current++;
		return true;
	}

	function string(delimiter:Int, tokenType:TokenType) {
		var stringLine = line;
		var doingEscapeSequence = false;

		while (!isAtEnd()) {
			if (peek() == delimiter && !doingEscapeSequence)
				break;

			if (peek() == '\n'.code)
				line++;

			if (doingEscapeSequence) {
				doingEscapeSequence = false;
			} else if (peek() == '\\'.code) {
				doingEscapeSequence = true;
			}

			advance();
		}

		// Unterminated string.
		if (isAtEnd())
			syntaxError("Unterminated string", start, stringLine);

		// The closing quote.
		advance();

		// Trim the surrounding quotes.
		var raw = source.substring(start + 1, current - 1);
		var value = unescapeInternal(raw, function(message:String) {
			syntaxError(message, start, stringLine);
		});
		addToken(tokenType, value);
	}

	public static function unescape(s:String):String {
		return unescapeInternal(s, null);
	}

	static function unescapeInternal(s:String, onInvalidEscape:String->Void):String {
		var out = new StringBuf();
		var i = 0;

		while (i < s.length) {
			var c = s.charCodeAt(i);

			if (c != '\\'.code) {
				out.addChar(c);
				i++;
				continue;
			}

			if (i + 1 >= s.length) {
				// Trailing backslash: preserve it rather than inventing data.
				out.addChar('\\'.code);
				i++;
				continue;
			}

			var next = s.charCodeAt(i + 1);
			var mapped:String = null;
			var consumed = 2;

			switch (next) {
				case 't'.code:
					mapped = "\t";
				case 'n'.code:
					mapped = "\n";
				case 'r'.code:
					mapped = "\r";
				case '"'.code:
					mapped = "\"";
				case '\''.code:
					mapped = "'";
				case '\\'.code:
					mapped = "\\";
				case 'c'.code:
					if (i + 2 < s.length) {
						var code = s.charCodeAt(i + 2);
						mapped = switch (code) {
							case '0'.code: "\x01";
							case '1'.code: "\x02";
							case '2'.code: "\x03";
							case '3'.code: "\x04";
							case '4'.code: "\x05";
							case '5'.code: "\x06";
							case '6'.code: "\x07";
							case '7'.code: "\x0B";
							case '8'.code: "\x0C";
							case '9'.code: "\x0E";
							case 'r'.code: "\x0F";
							case 'p'.code: "\x10";
							case 'o'.code: "\x11";
							default: null;
						}
						if (mapped != null)
							consumed = 3;
					}
				case 'x'.code:
					if (i + 3 < s.length && isHexDigit(s.charCodeAt(i + 2)) && isHexDigit(s.charCodeAt(i + 3))) {
						var value = hexValue(s.charCodeAt(i + 2)) * 16 + hexValue(s.charCodeAt(i + 3));
						mapped = String.fromCharCode(value);
						consumed = 4;
					} else {
						if (onInvalidEscape != null)
							onInvalidEscape("Invalid \\x escape; expected exactly two hexadecimal digits");
					}
				default:
			}

			if (mapped != null) {
				out.add(mapped);
				i += consumed;
			} else {
				// Preserve unknown/invalid escapes instead of corrupting them.
				out.addChar('\\'.code);
				i++;
			}
		}

		var result = out.toString();
		if (result.length > 0 && result.charCodeAt(0) == 0x1)
			result = "\x02" + result;
		return result;
	}

	static inline function isHexDigit(c:Int):Bool {
		return (c >= '0'.code && c <= '9'.code) || (c >= 'a'.code && c <= 'f'.code) || (c >= 'A'.code && c <= 'F'.code);
	}

	static inline function hexValue(c:Int):Int {
		if (c >= '0'.code && c <= '9'.code)
			return c - '0'.code;
		if (c >= 'a'.code && c <= 'f'.code)
			return c - 'a'.code + 10;
		return c - 'A'.code + 10;
	}

	public static function escape(s:String) {
		// var escapeMap = [
		// 	"\t" => "\\t", "\n" => "\\n", "\r" => "\\r", "\"" => "\\\"", "'" => "\\'", "\\" => "\\\\", "\x01" => "\\c0", "\x02" => "\\c1", "\x03" => "\\c2",
		// 	"\x04" => "\\c3", "\x05" => "\\c4", "\x06" => "\\c5", "\x07" => "\\c6", "\x0B" => "\\c7", "\x0C" => "\\c8", "\x0E" => "\\c9", "\x0F" => "\\cr",
		// 	"\x10" => "\\cp", "\x11" => "\\co", "\x08" => "\\x08", "\x12" => "\\x12", "\x13" => "\\x13", "\x14" => "\\x14", "\x15" => "\\x15",
		// 	"\x16" => "\\x16", "\x17" => "\\x17", "\x18" => "\\x18", "\x19" => "\\x19", "\x1A" => "\\x1A", "\x1B" => "\\x1B", "\x1C" => "\\x1C",
		// 	"\x1D" => "\\x1D", "\x1E" => "\\x1E", "\x1F" => "\\x1F"
		// ];
		var escapeFrom = [
			"\\", "'", "\"", "\x1F", "\x1E", "\x1D", "\x1C", "\x1B", "\x1A", "\x19", "\x18", "\x17", "\x16", "\x15", "\x14", "\x13", "\x12", "\x11", "\x10",
			"\x0F", "\x0E", "\r", "\x0C", "\x0B", "\n", "\t", "\x08", "\x07", "\x06", "\x05", "\x04", "\x03", "\x02", "\x01"
		];

		var escapeTo = [
			"\\\\", "\\'", "\\\"", "\\x1F", "\\x1E", "\\x1D", "\\x1C", "\\x1B", "\\x1A", "\\x19", "\\x18", "\\x17", "\\x16", "\\x15", "\\x14", "\\x13",
			"\\x12", "\\co", "\\cp", "\\cr", "\\c9", "\\r", "\\c8", "\\c7", "\\n", "\\t", "\\x08", "\\c6", "\\c5", "\\c4", "\\c3", "\\c2", "\\c1", "\\c0"
		];
		var tagged = false;

		if (s.charCodeAt(0) == 0x02 && s.charCodeAt(1) == 0x01) {
			s = s.substr(1);
			tagged = true;
		}
		for (i in 0...escapeFrom.length) {
			s = StringTools.replace(s, escapeFrom[i], escapeTo[i]);
		}
		if (tagged) {
			s = "\x01" + s.substr(3);
		}
		return s;
	}

	function isDigit(cd:Int):Bool {
		return cd >= "0".code && cd <= "9".code;
	}

	function isAlpha(cd:Int):Bool {
		return ((cd >= "a".code && cd <= "z".code) || (cd >= "A".code && cd <= "Z".code) || cd == "_".code);
	}

	function isAlphaNumeric(c:Int):Bool {
		return isAlpha(c) || isDigit(c);
	}

	function peekNext():Int {
		if (current + 1 >= source.length)
			return 0;
		return StringTools.fastCodeAt(source, current + 1);
	}

	function hexNumber() {
		var digitsStart = current;

		while (isHexDigit(peek()))
			advance();

		if (current == digitsStart)
			syntaxError("Expected at least one hexadecimal digit after '0x'", start);

		addToken(TokenType.HexInt, source.substring(start, current));
	}

	function number(leadingDot:Bool = false) {
		var isFloat = leadingDot;

		if (!leadingDot) {
			while (isDigit(peek()))
				advance();

			// Look for a fractional part.
			if (peek() == '.'.code && isDigit(peekNext())) {
				isFloat = true;
				// Consume the "."
				advance();
			}
		}

		while (isDigit(peek()))
			advance();

		// Look for an exponent part.
		if (peek() == 'e'.code || peek() == 'E'.code) {
			isFloat = true;
			scanExponent();
		}

		if (isFloat)
			addToken(TokenType.Float, source.substring(start, current));
		else
			addToken(TokenType.Int, source.substring(start, current));
	}

	function scanExponent() {
		// Consume the "e" / "E".
		advance();

		if (peek() == '+'.code || peek() == '-'.code)
			advance();

		var digitsStart = current;
		while (isDigit(peek()))
			advance();

		if (current == digitsStart)
			syntaxError("Expected digits after exponent", start);
	}

	function identifier() {
		while (isAlphaNumeric(peek()))
			advance();

		var text = source.substring(start, current);
		if (this.keywords.exists(text)) {
			addToken(this.keywords.get(text), text);
		} else {
			if (text == "SPC")
				addToken(TokenType.SpaceConcat, text);
			else if (text == "NL")
				addToken(TokenType.NewlineConcat, text);
			else if (text == "TAB")
				addToken(TokenType.TabConcat, text);
			else
				addToken(TokenType.Label, text);
		}
	}
}
