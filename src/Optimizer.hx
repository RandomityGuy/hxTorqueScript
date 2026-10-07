package;

import optimizer.ConstantFoldingPass;
import expr.Expr.Stmt;

@:expose
class Optimizer {
	var ast:Array<Stmt>;

	var optimizerPasses:Array<IOptimizerPass>;

	public function new(ast:Array<Stmt>) {
		this.ast = ast;
		optimizerPasses = [];
	}

	public function addOptimizerPass(pass:IOptimizerPass) {
		optimizerPasses.push(pass);
	}

	public function optimize(level:Int) {
		for (pass in optimizerPasses) {
			if (pass.getLevel() <= level)
				pass.optimize(ast);
		}
	}

	public function getAST() {
		return ast;
	}
}
