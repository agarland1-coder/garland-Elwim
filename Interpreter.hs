module Interpreter
  ( Context
  , evaluate
  , execute
  ) where

import qualified Data.Map.Strict as Map
import Control.Monad (foldM)

import Parser.Ast
import Scanner.Token (Operator(..))
import MoreIO (promptNumber)


-- Stores variable names and their values
type Context = Map.Map String Double


-- Evaluates whether a value is considered true
isTrue :: Double -> Bool
isTrue value = value /= 0


-- Implements the modulo operation
fmod :: Double -> Double -> Double
fmod x y = x - y * fromIntegral (truncate (x / y))


-- Evaluates expressions
evaluate :: Expression -> Context -> Double

evaluate (NumberExpr value) _ =
  value

evaluate (VariableExpr name) context =
  Map.findWithDefault 0 name context

evaluate (UnaryExpr op expr) context =
  let value = evaluate expr context
  in case op of
       Sub -> negate value
       Not -> if isTrue value then 0 else 1
       _   -> error "Invalid unary operator"

evaluate (BinaryExpr op left right) context =
  let x = evaluate left context
      y = evaluate right context
  in case op of
       Add -> x + y
       Sub -> x - y
       Mul -> x * y
       Div -> x / y
       Mod -> fmod x y

       Eq  -> if x == y then 1 else 0
       Ne  -> if x /= y then 1 else 0
       Lt  -> if x < y then 1 else 0
       Ge  -> if x >= y then 1 else 0
       Gt  -> if x > y then 1 else 0
       Le  -> if x <= y then 1 else 0

       And -> if isTrue x && isTrue y then 1 else 0
       Or  -> if isTrue x || isTrue y then 1 else 0

       Not -> error "Invalid binary operator"


-- Executes statements
execute :: Statement -> Context -> IO Context

-- Assignment
execute (AssignStmt name expr) context = do
  let value = evaluate expr context
  return $ Map.insert name value context


-- Print
execute (PrintStmt expr) context = do
  print (evaluate expr context)
  return context


-- Scan
execute (ScanStmt name) context = do
  value <- promptNumber name
  return $ Map.insert name value context


-- Block
execute (BlockStmt statements) context =
  foldM (flip execute) context statements


-- If
execute (IfStmt condition statement) context =
  if isTrue (evaluate condition context)
    then execute statement context
    else return context


-- If-else
execute (IfElseStmt condition thenStmt elseStmt) context =
  if isTrue (evaluate condition context)
    then execute thenStmt context
    else execute elseStmt context


-- While
execute (WhileStmt condition statement) context =
  if isTrue (evaluate condition context)
    then do
      updatedContext <- execute statement context
      execute (WhileStmt condition statement) updatedContext
    else
      return context


-- Do-while
execute (DoWhileStmt statement condition) context = do
  updatedContext <- execute statement context
  if isTrue (evaluate condition updatedContext)
    then execute (DoWhileStmt statement condition) updatedContext
    else return updatedContext
