package optimizer;

import expr.Expr;
import expr.Expr.ParenthesisExpr;
import expr.Expr.ReturnStmt;
import expr.Expr.IfStmt;
import expr.Expr.LoopStmt;
import expr.Expr.BinaryExpr;
import expr.Expr.FloatBinaryExpr;
import expr.Expr.IntBinaryExpr;
import expr.Expr.StrEqExpr;
import expr.Expr.StrCatExpr;
import expr.Expr.CommaCatExpr;
import expr.Expr.ConditionalExpr;
import expr.Expr.IntUnaryExpr;
import expr.Expr.FloatUnaryExpr;
import expr.Expr.VarExpr;
import expr.Expr.IntExpr;
import expr.Expr.FloatExpr;
import expr.Expr.StringConstExpr;
import expr.Expr.ConstantExpr;
import expr.Expr.AssignExpr;
import expr.Expr.AssignOpExpr;
import expr.Expr.FuncCallExpr;
import expr.Expr.SlotAccessExpr;
import expr.Expr.SlotAssignExpr;
import expr.Expr.SlotAssignOpExpr;
import expr.Expr.ObjectDeclExpr;
import expr.Expr.FunctionDeclStmt;
import expr.Expr.Stmt;

@:expose
@:keep
class ConstEvalPass implements IOptimizerPass {
	var globals:Map<String, Expr> = [];

	// per-function state
	var locals:Map<String, Expr> = [];
	var assignCounts:Map<String, Int> = [];
	var dynamicBases:Array<String> = [];
	var topLevelAssigns:Array<AssignExpr> = [];

	var inFunction:Bool = false;
	var scanning:Bool = false;

	var folder:ConstantFoldingPass = new ConstantFoldingPass();

	public function new() {}

	public function optimize(ast:Array<Stmt>) {
		for (stmt in ast) {
			inFunction = Std.isOfType(stmt, FunctionDeclStmt);
			stmt.visitStmt(this);
		}
		inFunction = false;
	}

	public function addGlobal(name:String, expr:Expr) {
		if (name.charAt(0) == "$")
			name = name.substr(1);
		globals.set(name.toLowerCase(), expr);
	}

	function isConst(e:Expr):Bool {
		return Std.isOfType(e, IntExpr)
			|| Std.isOfType(e, FloatExpr)
			|| (Std.isOfType(e, StringConstExpr) && !cast(e, StringConstExpr).tag);
	}

	function cloneConst(e:Expr, lineNo:Int):Expr {
		if (Std.isOfType(e, IntExpr))
			return new IntExpr(lineNo, cast(e, IntExpr).value);
		if (Std.isOfType(e, FloatExpr))
			return new FloatExpr(lineNo, cast(e, FloatExpr).value);
		return new StringConstExpr(lineNo, cast(e, StringConstExpr).value, false);
	}

	function resolveExpr(expr:Expr):Expr {
		while (true) {
			if (Std.isOfType(expr, ParenthesisExpr)) {
				expr = cast(expr, ParenthesisExpr).expr;
				continue;
			}
			if (Std.isOfType(expr, BinaryExpr) && cast(expr, BinaryExpr).optimized) {
				expr = cast(expr, BinaryExpr).optimizedExpr;
				continue;
			}
			if (Std.isOfType(expr, IntUnaryExpr) && cast(expr, IntUnaryExpr).optimized) {
				expr = cast(expr, IntUnaryExpr).optimizedExpr;
				continue;
			}
			if (Std.isOfType(expr, FloatUnaryExpr) && cast(expr, FloatUnaryExpr).optimized) {
				expr = cast(expr, FloatUnaryExpr).optimizedExpr;
				continue;
			}
			return expr;
		}
	}

	function varKey(v:VarExpr):Null<String> {
		var key = v.name.lexeme;
		if (v.arrayIndex != null) {
			var idx = resolveExpr(v.arrayIndex);
			if (Std.isOfType(idx, IntExpr))
				key += cast(idx, IntExpr).value;
			else if (Std.isOfType(idx, FloatExpr))
				key += cast(idx, FloatExpr).value;
			else if (Std.isOfType(idx, StringConstExpr))
				key += cast(idx, StringConstExpr).value;
			else
				return null;
		}
		return key.toLowerCase();
	}

	function lookupVar(v:VarExpr):Null<Expr> {
		var key = varKey(v);
		if (key == null)
			return null;
		if (v.type == Global)
			return globals.get(key);
		if (inFunction && !scanning)
			return locals.get(key);
		return null;
	}

	function sub(e:Expr):Expr {
		if (e == null)
			return null;
		var r = resolveExpr(e);
		if (isConst(r))
			return r;
		if (Std.isOfType(r, VarExpr)) {
			var c = lookupVar(cast(r, VarExpr));
			if (c != null)
				return cloneConst(c, e.lineNo);
		}
		return e; // keep original shape (and its parens)
	}

	function aliasedByDynamicWrite(key:String):Bool {
		for (b in dynamicBases)
			if (StringTools.startsWith(key, b))
				return true;
		return false;
	}

	// scan phase only
	function countWrite(v:VarExpr) {
		if (v.type != Local)
			return;
		var key = varKey(v);
		if (key == null) {
			// %a[%i] = ... may hit any %a<something>
			dynamicBases.push(v.name.lexeme.toLowerCase());
			return;
		}
		assignCounts.set(key, (assignCounts.exists(key) ? assignCounts.get(key) : 0) + 1);
	}

	// -------------------------------------------------------------- visitors

	public function visitStmt(stmt:Stmt) {}

	public function visitBreakStmt(stmt:BreakStmt) {}

	public function visitContinueStmt(stmt:ContinueStmt) {}

	public function visitExpr(expr:Expr) {
		if (Std.isOfType(expr, CommaCatExpr)) {
			var c = cast(expr, CommaCatExpr);
			c.left.visitStmt(this);
			c.right.visitStmt(this);
			c.left = sub(c.left);
			c.right = sub(c.right);
		}
	}

	public function visitParenthesisExpr(expr:ParenthesisExpr) {}

	public function visitReturnStmt(stmt:ReturnStmt) {
		if (stmt.expr != null)
			stmt.expr = sub(stmt.expr);
	}

	public function visitIfStmt(stmt:IfStmt) {
		stmt.condition = sub(stmt.condition);
	}

	public function visitLoopStmt(stmt:LoopStmt) {
		stmt.condition = sub(stmt.condition);
	}

	public function visitBinaryExpr(expr:BinaryExpr) {}

	public function visitFloatBinaryExpr(expr:FloatBinaryExpr) {
		expr.left = sub(expr.left);
		expr.right = sub(expr.right);
		folder.visitFloatBinaryExpr(expr);
	}

	public function visitIntBinaryExpr(expr:IntBinaryExpr) {
		expr.left = sub(expr.left);
		expr.right = sub(expr.right);
		folder.visitIntBinaryExpr(expr);
	}

	public function visitStrEqExpr(expr:StrEqExpr) {
		expr.left = sub(expr.left);
		expr.right = sub(expr.right);
		folder.visitStrEqExpr(expr);
	}

	public function visitStrCatExpr(expr:StrCatExpr) {
		expr.left = sub(expr.left);
		expr.right = sub(expr.right);
		folder.visitStrCatExpr(expr);
	}

	public function visitCommatCatExpr(expr:CommaCatExpr) {}

	public function visitConditionalExpr(expr:ConditionalExpr) {
		expr.condition = sub(expr.condition);
		expr.trueExpr = sub(expr.trueExpr);
		expr.falseExpr = sub(expr.falseExpr);
	}

	public function visitIntUnaryExpr(expr:IntUnaryExpr) {
		expr.expr = sub(expr.expr);
		folder.visitIntUnaryExpr(expr);
	}

	public function visitFloatUnaryExpr(expr:FloatUnaryExpr) {
		expr.expr = sub(expr.expr);
		folder.visitFloatUnaryExpr(expr);
	}

	public function visitVarExpr(expr:VarExpr) {
		if (expr.arrayIndex != null)
			expr.arrayIndex = sub(expr.arrayIndex);
	}

	public function visitIntExpr(expr:IntExpr) {}

	public function visitFloatExpr(expr:FloatExpr) {}

	public function visitStringConstExpr(expr:StringConstExpr) {}

	public function visitConstantExpr(expr:ConstantExpr) {}

	public function visitAssignExpr(expr:AssignExpr) {
		expr.expr = sub(expr.expr);

		var v = expr.varExpr;
		if (v.type != Local || !inFunction)
			return;

		if (scanning) {
			countWrite(v);
			return;
		}

		var key = varKey(v);
		if (key == null || aliasedByDynamicWrite(key))
			return;

		if (assignCounts.get(key) == 1 && topLevelAssigns.indexOf(expr) != -1) {
			var rhs = resolveExpr(expr.expr);
			if (isConst(rhs))
				locals.set(key, cloneConst(rhs, rhs.lineNo));
		}
	}

	public function visitAssignOpExpr(expr:AssignOpExpr) {
		expr.expr = sub(expr.expr);
		if (scanning && inFunction)
			countWrite(expr.varExpr); // +=, ++ etc. disqualify the variable
	}

	public function visitFuncCallExpr(expr:FuncCallExpr) {
		for (i in 0...expr.args.length)
			expr.args[i] = sub(expr.args[i]);
	}

	public function visitSlotAccessExpr(expr:SlotAccessExpr) {
		expr.objectExpr = sub(expr.objectExpr);
		expr.arrayExpr = sub(expr.arrayExpr);
	}

	public function visitSlotAssignExpr(expr:SlotAssignExpr) {
		expr.objectExpr = sub(expr.objectExpr);
		expr.arrayExpr = sub(expr.arrayExpr);
		expr.expr = sub(expr.expr);
	}

	public function visitSlotAssignOpExpr(expr:SlotAssignOpExpr) {
		expr.objectExpr = sub(expr.objectExpr);
		expr.arrayExpr = sub(expr.arrayExpr);
		expr.expr = sub(expr.expr);
	}

	public function visitObjectDeclExpr(expr:ObjectDeclExpr) {
		expr.objectNameExpr = sub(expr.objectNameExpr);
		for (i in 0...expr.args.length)
			expr.args[i] = sub(expr.args[i]);
	}

	public function visitFunctionDeclStmt(stmt:FunctionDeclStmt) {
		inFunction = true;
		locals = [];
		assignCounts = [];
		dynamicBases = [];
		topLevelAssigns = [];

		for (arg in stmt.args)
			assignCounts.set(arg.name.lexeme.toLowerCase(), 1);

		for (s in stmt.stmts)
			if (Std.isOfType(s, AssignExpr))
				topLevelAssigns.push(cast(s, AssignExpr));

		scanning = true;
		for (s in stmt.stmts)
			s.visitStmt(this);
		scanning = false;
	}

	public function getLevel():Int {
		return 2;
	}
}
