module Main where

import qualified Scanner
import qualified Parser

import Interpreter (Context, execute)

import System.Environment (getArgs)
import qualified Data.Map.Strict as Map


main :: IO ()
main = do
  files <- getArgs
  processFiles files Map.empty


-- Process each file while preserving the variable context
processFiles :: [FilePath] -> Context -> IO ()
processFiles [] _ = return ()

processFiles (file:remaining) context = do
  input <- readFile file

  case Scanner.scan input >>= Parser.parse of
    Left err -> do
      print err

    Right ast -> do
      updatedContext <- execute ast context
      processFiles remaining updatedContext
