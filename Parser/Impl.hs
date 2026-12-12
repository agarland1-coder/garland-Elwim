
module Parser.Impl (parse) where

import Control.Applicative (many, some, optional, (<|>))

import Parser.Ast
import Parser.Precedence

import qualified Stream
import qualified Source
import qualified Scanner
import Scanner (Token(..), PosToken(..), TokenItr)
import Scanner.Token (Operator(..))


-- Token helper functions

isIdentifier :: Token -> Bool
isIdentifier (Identifier _) = True
isIdentifier _ = False

isNumber :: Token -> Bool
isNumber (Number _) = True
isNumber _ = False

isUnaryOperator :: Token -> Bool
isUnaryOperator (Operator op) = isUnary op
isUnaryOperator _ = False


type Parser = Stream.Processor Scanner.TokenItr


parseToken :: Token -> Parser Token
parseToken = Stream.satisfy . (==)


requireToken :: Token -> Parser Token
requireToken token =
  Stream.require (parseToken token) ("expected: " ++ show token)


requirePrimary :: Parser Expression
requirePrimary =
  Stream.require parsePrimary "expected expression"


requireExpression :: Parser Expression
requireExpression =
  Stream.require parseExpr "expected expression"


requireStatement :: Parser Statement
requireStatement =
  Stream.require parseStatement "expected statement"


-- Expressions

parseVariable :: Parser Expression
parseVariable = do
  token <- Stream.satisfy isIdentifier
  case token of
    Identifier name -> return $ VariableExpr name
    _ -> fail "expected variable"


parseNumber :: Parser Expression
parseNumber = do
  token <- Stream.satisfy isNumber
  case token of
    Number value -> return $ NumberExpr value
    _ -> fail "expected number"


parseUnary :: Parser Expression
parseUnary = do
  opToken <- Stream.satisfy isUnaryOperator
  case opToken of
    Operator op -> do
      expr <- requirePrimary
      return $ UnaryExpr op expr
    _ -> fail "expected unary operator"


parseNested :: Parser Expression
parseNested = do
  parseToken LeftParen
  expr <- requireExpression
  requireToken RightParen
  return expr


parsePrimary :: Parser Expression
parsePrimary =
  parseNumber <|> parseVariable <|> parseUnary <|> parseNested


parseExpr :: Parser Expression
parseExpr = do
  expr <- parsePrimary
  moreOperators expr 0
  where
    moreOperators lhs minPrecedence = do
      next <- optional Stream.peekNext
      case next of
        Just (Operator op)
          | isBinary op && precedenceOf op > minPrecedence -> do
              Stream.getNext
              rhs <- requirePrimary
              rhsExpanded <- moreOperators rhs (precedenceOf op)
              moreOperators
                (BinaryExpr op lhs rhsExpanded)
                minPrecedence
        _ -> return lhs


-- Statements

parsePrint :: Parser Statement
parsePrint = do
  parseToken Print
  expr <- requireExpression
  requireToken Semicolon
  return $ PrintStmt expr


parseScan :: Parser Statement
parseScan = do
  parseToken Scan
  var <- Stream.require
    (Stream.satisfy isIdentifier)
    "expected variable"
  requireToken Semicolon
  case var of
    Identifier name -> return $ ScanStmt name
    _ -> fail "expected variable"


parseAssignment :: Parser Statement
parseAssignment = do
  var <- Stream.satisfy isIdentifier
  requireToken Assign
  value <- requireExpression
  requireToken Semicolon
  case var of
    Identifier name -> return $ AssignStmt name value
    _ -> fail "expected variable"


parseBlock :: Parser Statement
parseBlock = do
  parseToken LeftBrace
  stmts <- many parseStatement
  requireToken RightBrace
  return $ BlockStmt stmts


parseIf :: Parser Statement
parseIf = do
  parseToken If
  requireToken LeftParen
  expr <- requireExpression
  requireToken RightParen
  thenStmt <- requireStatement
  maybeElse <- optional parseElse
  case maybeElse of
    Just elseStmt ->
      return $ IfElseStmt expr thenStmt elseStmt
    Nothing ->
      return $ IfStmt expr thenStmt
  where
    parseElse = do
      parseToken Else
      requireStatement


parseWhile :: Parser Statement
parseWhile = do
  parseToken While
  requireToken LeftParen
  expr <- requireExpression
  requireToken RightParen
  stmt <- requireStatement
  return $ WhileStmt expr stmt


parseDoWhile :: Parser Statement
parseDoWhile = do
  parseToken Do
  stmt <- requireStatement
  requireToken While
  requireToken LeftParen
  expr <- requireExpression
  requireToken RightParen
  requireToken Semicolon
  return $ DoWhileStmt stmt expr


parseStatement :: Parser Statement
parseStatement =
  parsePrint
  <|> parseScan
  <|> parseAssignment
  <|> parseBlock
  <|> parseIf
  <|> parseWhile
  <|> parseDoWhile


-- Parse the entire program

parseAll :: Parser Statement
parseAll = do
  statements <- many parseStatement
  eof <- Stream.getEof
  if eof
    then return $ BlockStmt statements
    else do
      token <- Stream.peekNext
      fail $ "unexpected: " ++ show token


parse :: [PosToken] -> Either (Source.Position, String) Statement
parse tokens =
  Stream.processResult parseAll (Scanner.begin tokens)
