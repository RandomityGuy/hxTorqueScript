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
class ConstantFoldingPass implements IOptimizerPass {
	public function new() {}

	public function optimize(ast:Array<Stmt>) {
		for (stmt in ast) {
			stmt.visitStmt(this);
		}
	}

	// Strips parens and follows folded nodes until nothing more can be unwrapped,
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

	public function visitStmt(stmt:Stmt) {}

	public function visitBreakStmt(stmt:BreakStmt) {}

	public function visitContinueStmt(stmt:ContinueStmt) {}

	public function visitExpr(expr:Expr) {}

	public function visitParenthesisExpr(expr:ParenthesisExpr) {}

	public function visitReturnStmt(stmt:ReturnStmt) {}

	public function visitIfStmt(stmt:IfStmt) {}

	public function visitLoopStmt(stmt:LoopStmt) {}

	public function visitBinaryExpr(expr:BinaryExpr) {}

	public function visitFloatBinaryExpr(expr:FloatBinaryExpr) {
		expr.left = resolveExpr(expr.left);
		expr.right = resolveExpr(expr.right);

		// Check if both left and right expr can be properly folded
		if ((Std.isOfType(expr.left, IntExpr) || Std.isOfType(expr.left, FloatExpr) || Std.isOfType(expr.left, StringConstExpr))
			&& (Std.isOfType(expr.right, IntExpr) || Std.isOfType(expr.right, FloatExpr) || Std.isOfType(expr.right, StringConstExpr))) {
			var lValue:Float = 0;
			var rValue:Float = 0;

			if (Std.isOfType(expr.left, IntExpr))
				lValue = cast(expr.left, IntExpr).value;
			else if (Std.isOfType(expr.left, FloatExpr))
				lValue = cast(expr.left, FloatExpr).value;
			else if (Std.isOfType(expr.left, StringConstExpr))
				lValue = Compiler.stringToNumber(cast(expr.left, StringConstExpr).value);

			if (Std.isOfType(expr.right, IntExpr))
				rValue = cast(expr.right, IntExpr).value;
			else if (Std.isOfType(expr.right, FloatExpr))
				rValue = cast(expr.right, FloatExpr).value;
			else if (Std.isOfType(expr.right, StringConstExpr))
				rValue = Compiler.stringToNumber(cast(expr.right, StringConstExpr).value);

			var result:Float = switch (expr.op.type) {
				case Plus:
					lValue + rValue;

				case Minus:
					lValue - rValue;

				case Divide:
					lValue / rValue;

				case Multiply:
					lValue * rValue;

				default:
					0;
			}

			// x / 0 gives inf/NaN; leave it for the runtime to produce
			if (!Math.isFinite(result))
				return;

			expr.optimized = true;
			expr.optimizedExpr = new FloatExpr(expr.lineNo, result);
		}
	}

	public function visitIntBinaryExpr(expr:IntBinaryExpr) {
		expr.left = resolveExpr(expr.left);
		expr.right = resolveExpr(expr.right);

		// Check if both left and right expr can be properly folded
		if ((Std.isOfType(expr.left, IntExpr) || Std.isOfType(expr.left, FloatExpr) || Std.isOfType(expr.left, StringConstExpr))
			&& (Std.isOfType(expr.right, IntExpr) || Std.isOfType(expr.right, FloatExpr) || Std.isOfType(expr.right, StringConstExpr))) {
			expr.getSubTypeOperand();
			if (expr.subType == ReqFloat) {
				var lValue:Float = 0;
				var rValue:Float = 0;

				if (Std.isOfType(expr.left, IntExpr))
					lValue = cast(expr.left, IntExpr).value;
				else if (Std.isOfType(expr.left, FloatExpr))
					lValue = cast(expr.left, FloatExpr).value;
				else if (Std.isOfType(expr.left, StringConstExpr))
					lValue = Compiler.stringToNumber(cast(expr.left, StringConstExpr).value);

				if (Std.isOfType(expr.right, IntExpr))
					rValue = cast(expr.right, IntExpr).value;
				else if (Std.isOfType(expr.right, FloatExpr))
					rValue = cast(expr.right, FloatExpr).value;
				else if (Std.isOfType(expr.right, StringConstExpr))
					rValue = Compiler.stringToNumber(cast(expr.right, StringConstExpr).value);

				var result:Int = switch (expr.op.type) {
					case TokenType.LessThan:
						lValue < rValue ? 1 : 0;

					case LessThanEqual:
						lValue <= rValue ? 1 : 0;

					case GreaterThan:
						lValue > rValue ? 1 : 0;

					case GreaterThanEqual:
						lValue >= rValue ? 1 : 0;

					case Equal:
						lValue == rValue ? 1 : 0;

					case NotEqual:
						lValue != rValue ? 1 : 0;

					default:
						0;
				}

				expr.optimized = true;
				expr.optimizedExpr = new IntExpr(expr.lineNo, result);
				return;
			}

			if (expr.subType == ReqInt) {
				var lValue:Int = 0;
				var rValue:Int = 0;

				if (Std.isOfType(expr.left, IntExpr))
					lValue = cast(expr.left, IntExpr).value;
				else if (Std.isOfType(expr.left, FloatExpr))
					lValue = cast cast(expr.left, FloatExpr).value;
				else if (Std.isOfType(expr.left, StringConstExpr))
					lValue = cast Compiler.stringToNumber(cast(expr.left, StringConstExpr).value);

				if (Std.isOfType(expr.right, IntExpr))
					rValue = cast(expr.right, IntExpr).value;
				else if (Std.isOfType(expr.right, FloatExpr))
					rValue = cast cast(expr.right, FloatExpr).value;
				else if (Std.isOfType(expr.right, StringConstExpr))
					rValue = cast Compiler.stringToNumber(cast(expr.right, StringConstExpr).value);

				var result:Int = switch (expr.op.type) {
					case TokenType.BitwiseXor:
						lValue ^ rValue;

					case TokenType.Modulus:
						rValue == 0 ? 0 : lValue % rValue; // engine yields 0 for % 0

					case TokenType.BitwiseAnd:
						lValue & rValue;

					case TokenType.BitwiseOr:
						lValue | rValue;

					case TokenType.LogicalOr:
						((lValue != 0 || rValue != 0) ? 1 : 0);

					case TokenType.LogicalAnd:
						((lValue != 0 && rValue != 0) ? 1 : 0);

					case TokenType.LeftBitShift:
						lValue << rValue;

					case TokenType.RightBitShift:
						lValue >>> rValue;

					default:
						0;
				}

				expr.optimized = true;
				expr.optimizedExpr = new IntExpr(expr.lineNo, result);
				return;
			}
		}
	}

	public function visitStrEqExpr(expr:StrEqExpr) {
		expr.left = resolveExpr(expr.left);
		expr.right = resolveExpr(expr.right);

		// Check if both left and right expr can be properly folded
		if ((Std.isOfType(expr.left, IntExpr) || Std.isOfType(expr.left, FloatExpr) || Std.isOfType(expr.left, StringConstExpr))
			&& (Std.isOfType(expr.right, IntExpr) || Std.isOfType(expr.right, FloatExpr) || Std.isOfType(expr.right, StringConstExpr))) {
			var lValue:String = "";
			var rValue:String = "";

			if (Std.isOfType(expr.left, IntExpr))
				lValue = '${cast (expr.left, IntExpr).value}';
			else if (Std.isOfType(expr.left, FloatExpr))
				lValue = '${cast (expr.left, FloatExpr).value}';
			else if (Std.isOfType(expr.left, StringConstExpr))
				lValue = '${cast (expr.left, StringConstExpr).value}';

			if (Std.isOfType(expr.right, IntExpr))
				rValue = '${cast (expr.right, IntExpr).value}';
			else if (Std.isOfType(expr.right, FloatExpr))
				rValue = '${cast (expr.right, FloatExpr).value}';
			else if (Std.isOfType(expr.right, StringConstExpr))
				rValue = cast(expr.right, StringConstExpr).value;

			var result = switch (expr.op.type) {
				case TokenType.StringEquals:
					lValue.toLowerCase() == rValue.toLowerCase() ? 1 : 0;

				case TokenType.StringNotEquals:
					lValue.toLowerCase() != rValue.toLowerCase() ? 1 : 0;

				default:
					0;
			}

			expr.optimized = true;
			expr.optimizedExpr = new IntExpr(expr.lineNo, cast result);
		}
	}

	public function visitStrCatExpr(expr:StrCatExpr) {
		expr.left = resolveExpr(expr.left);
		expr.right = resolveExpr(expr.right);

		// Check if both left and right expr can be properly folded
		if ((Std.isOfType(expr.left, IntExpr) || Std.isOfType(expr.left, FloatExpr) || Std.isOfType(expr.left, StringConstExpr))
			&& (Std.isOfType(expr.right, IntExpr) || Std.isOfType(expr.right, FloatExpr) || Std.isOfType(expr.right, StringConstExpr))) {
			var lValue:String = "";
			var rValue:String = "";

			if (Std.isOfType(expr.left, IntExpr))
				lValue = '${cast (expr.left, IntExpr).value}';
			else if (Std.isOfType(expr.left, FloatExpr))
				lValue = '${cast (expr.left, FloatExpr).value}';
			else if (Std.isOfType(expr.left, StringConstExpr))
				lValue = '${cast (expr.left, StringConstExpr).value}';

			if (Std.isOfType(expr.right, IntExpr))
				rValue = '${cast (expr.right, IntExpr).value}';
			else if (Std.isOfType(expr.right, FloatExpr))
				rValue = '${cast (expr.right, FloatExpr).value}';
			else if (Std.isOfType(expr.right, StringConstExpr))
				rValue = cast(expr.right, StringConstExpr).value;

			var result = switch (expr.op.type) {
				case Concat:
					lValue + rValue;

				case SpaceConcat:
					lValue + " " + rValue;

				case TabConcat:
					lValue + "\t" + rValue;

				case NewlineConcat:
					lValue + "\n" + rValue;

				default:
					"";
			}

			expr.optimized = true;
			expr.optimizedExpr = new StringConstExpr(expr.lineNo, result, false);
		}
	}

	public function visitCommatCatExpr(expr:CommaCatExpr) {}

	public function visitConditionalExpr(expr:ConditionalExpr) {}

	public function visitIntUnaryExpr(expr:IntUnaryExpr) {
		expr.expr = resolveExpr(expr.expr);

		if (Std.isOfType(expr.expr, IntExpr) || Std.isOfType(expr.expr, FloatExpr) || Std.isOfType(expr.expr, StringConstExpr)) {
			var value:Float = 0;

			if (Std.isOfType(expr.expr, IntExpr))
				value = cast(expr.expr, IntExpr).value;
			else if (Std.isOfType(expr.expr, FloatExpr))
				value = cast(expr.expr, FloatExpr).value;
			else if (Std.isOfType(expr.expr, StringConstExpr))
				value = Compiler.stringToNumber(cast(expr.expr, StringConstExpr).value);

			var result:Int = switch (expr.op.type) {
				case TokenType.Not:
					(value == 0 ? 1 : 0);

				case TokenType.Tilde:
					~cast value;

				default:
					0;
			}

			expr.optimized = true;
			expr.optimizedExpr = new IntExpr(expr.lineNo, result);
		}
	}

	public function visitFloatUnaryExpr(expr:FloatUnaryExpr) {
		expr.expr = resolveExpr(expr.expr);

		if (Std.isOfType(expr.expr, IntExpr) || Std.isOfType(expr.expr, FloatExpr) || Std.isOfType(expr.expr, StringConstExpr)) {
			var value:Float = 0;

			if (Std.isOfType(expr.expr, IntExpr))
				value = cast(expr.expr, IntExpr).value;
			else if (Std.isOfType(expr.expr, FloatExpr))
				value = cast(expr.expr, FloatExpr).value;
			else if (Std.isOfType(expr.expr, StringConstExpr))
				value = Compiler.stringToNumber(cast(expr.expr, StringConstExpr).value);

			var result:Float = -value;

			expr.optimized = true;
			expr.optimizedExpr = new FloatExpr(expr.lineNo, result);
		}
	}

	public function visitVarExpr(expr:VarExpr) {}

	public function visitIntExpr(expr:IntExpr) {}

	public function visitFloatExpr(expr:FloatExpr) {}

	public function visitStringConstExpr(expr:StringConstExpr) {}

	public function visitConstantExpr(expr:ConstantExpr) {}

	public function visitAssignExpr(expr:AssignExpr) {}

	public function visitAssignOpExpr(expr:AssignOpExpr) {}

	public function visitFuncCallExpr(expr:FuncCallExpr) {}

	public function visitSlotAccessExpr(expr:SlotAccessExpr) {}

	public function visitSlotAssignExpr(expr:SlotAssignExpr) {}

	public function visitSlotAssignOpExpr(expr:SlotAssignOpExpr) {}

	public function visitObjectDeclExpr(expr:ObjectDeclExpr) {}

	public function visitFunctionDeclStmt(stmt:FunctionDeclStmt) {}

	public function getLevel():Int {
		return 1;
	}
}
