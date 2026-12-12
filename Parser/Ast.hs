module Parser.Ast where

import Scanner.Token (Operator)

-- Expressions
data Expression
  = NumberExpr Double
  | VariableExpr String
  | UnaryExpr Operator Expression
  | BinaryExpr Operator Expression Expression
  deriving (Eq, Show)


-- Statements
data Statement
  = AssignStmt String Expression
  | PrintStmt Expression
  | ScanStmt String
  | BlockStmt [Statement]
  | IfStmt Expression Statement
  | IfElseStmt Expression Statement Statement
  | WhileStmt Expression Statement
  | DoWhileStmt Statement Expression
  deriving (Eq, Show)
